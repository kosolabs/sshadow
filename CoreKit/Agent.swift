import Common
import CryptoKit
import Foundation
import SwiftRussh

private let logger = Logger(category: "Agent")

/// Where the agents bundled with SSHadow are, and where they're installed on
/// the server.
package struct AgentInstall: Sendable {
    /// Holds each agent gzipped as `<uname -s>-<uname -m>.gz`.
    let bundled: URL
    /// Relative to the login directory, unless absolute.
    let serverDirectory: String

    package init(bundled: URL, serverDirectory: String) {
        self.bundled = bundled
        self.serverDirectory = serverDirectory
    }

    package init(bundle: Bundle, serverDirectory: String) {
        self.init(
            bundled: (bundle.resourceURL ?? bundle.bundleURL)
                .appending(path: "Agents"),
            serverDirectory: serverDirectory
        )
    }

    static let app = AgentInstall(bundle: .main, serverDirectory: ".cache/sshadow")
}

/// The SSHadow agent, running on the server over an SSH exec channel next to
/// the SFTP channel.
package final class Agent: Sendable {
    package enum Unavailable: Error, Equatable {
        case unsupportedPlatform(String)
        case installFailed(String)
        case launchFailed(String)
    }

    private struct Hello: Decodable {
        let version: Int

        enum CodingKeys: String, CodingKey {
            case version = "protocol"
        }
    }

    private struct Output {
        let status: SSHExitStatus
        let stdout: Data
        let stderr: Data

        var text: String {
            String(decoding: stdout, as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        var failure: String {
            let stderr = String(decoding: stderr, as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return "\(status)\(stderr.isEmpty ? "" : ": \(stderr)")"
        }
    }

    static let protocolVersion = 1

    private let channel: Task<Void, Never>

    private init(channel: Task<Void, Never>) {
        self.channel = channel
    }

    deinit {
        channel.cancel()
    }

    func exited() async {
        await channel.value
    }
}

// MARK: - Starting

extension Agent {
    /// Installs the agent for the server's platform if it isn't there yet,
    /// then starts it on `root` and waits for its hello.
    static func start(
        ssh: SSHClient,
        root: String,
        install: AgentInstall
    ) async throws -> Agent {
        let platform = try await run("uname -sm", on: ssh).text
        let bundled = install.bundled.appending(
            path: "\(platform.replacingOccurrences(of: " ", with: "-")).gz"
        )
        guard let gzipped = try? Data(contentsOf: bundled) else {
            throw Unavailable.unsupportedPlatform(platform)
        }

        let path = "\(install.serverDirectory)/agent-\(contentHash(gzipped))"
        if try await run("test -x \(quoted(path))", on: ssh).status != .exited(code: 0) {
            try await installAgent(gzipped, at: path, ssh: ssh)
        }
        return try await launch(path, root: root, ssh: ssh)
    }

    private static func contentHash(_ data: Data) -> String {
        SHA256.hash(data: data).prefix(8)
            .map { String(format: "%02x", $0) }
            .joined()
    }

    /// Writes to a temporary file and renames it into place, so a server
    /// never runs a partly written agent, even when two Macs install at once.
    private static func installAgent(
        _ gzipped: Data,
        at path: String,
        ssh: SSHClient
    ) async throws {
        let directory = quoted((path as NSString).deletingLastPathComponent)
        let script = """
            mkdir -p \(directory) && tmp=\(directory)/.install-$$ \
            && gzip -dc >"$tmp" && chmod 755 "$tmp" && mv -f "$tmp" \(quoted(path)) \
            || { rm -f "$tmp"; exit 1; }
            """
        let output = try await run("sh -c \(quoted(script))", input: gzipped, on: ssh)
        guard output.status == .exited(code: 0) else {
            throw Unavailable.installFailed(output.failure)
        }
        logger.notice("Agent installed: \(path)")
    }

    private static func launch(
        _ path: String,
        root: String,
        ssh: SSHClient
    ) async throws -> Agent {
        let (hello, helloSent) = AsyncStream<Result<Void, any Error>>.makeStream()
        let channel = Task {
            var started = false
            do {
                try await ssh.execute("\(quoted(path)) \(quoted(root))") { channel in
                    var lines = Lines(channel.stdout.makeAsyncIterator())
                    try await checkHello(lines.next(), channel: channel)
                    started = true
                    helloSent.yield(.success(()))
                    while try await lines.next() != nil {}
                }
                logger.notice("Agent exited: \(path)")
            } catch {
                if started {
                    logger.notice("Agent stopped: \(path), \(error)")
                } else {
                    helloSent.yield(.failure(error))
                }
            }
            helloSent.finish()
        }
        for await result in hello {
            try result.get()
            return Agent(channel: channel)
        }
        throw Unavailable.launchFailed("exited without a hello")
    }

    private static func checkHello(_ line: Data?, channel: SSHChannel) async throws {
        guard let line else {
            var stderr = Data()
            for try await chunk in channel.stderr { stderr.append(chunk) }
            let status = try await channel.exitStatus()
            throw Unavailable.launchFailed(
                Output(status: status, stdout: Data(), stderr: stderr).failure
            )
        }
        let hello = try? JSONDecoder().decode(Hello.self, from: line)
        guard hello?.version == protocolVersion else {
            throw Unavailable.launchFailed(
                "unexpected hello: \(String(decoding: line, as: UTF8.self))"
            )
        }
    }
}

// MARK: - Shell

extension Agent {
    /// Runs a short command, closing its stdin after `input`, so a server
    /// that runs something else for every command (such as
    /// `ForceCommand internal-sftp`) still ends it.
    private static func run(
        _ command: String,
        input: Data = Data(),
        on ssh: SSHClient
    ) async throws -> Output {
        try await ssh.execute(command) { channel in
            if !input.isEmpty {
                try await channel.write(input)
            }
            try await channel.sendEOF()
            var stdout = Data()
            for try await chunk in channel.stdout { stdout.append(chunk) }
            var stderr = Data()
            for try await chunk in channel.stderr { stderr.append(chunk) }
            return Output(
                status: try await channel.exitStatus(),
                stdout: stdout,
                stderr: stderr
            )
        }
    }

    private static func quoted(_ argument: String) -> String {
        "'\(argument.replacingOccurrences(of: "'", with: #"'\''"#))'"
    }
}

/// Splits a channel's output into lines.
private struct Lines {
    private let chunks: SSHChannel.Output.Iterator
    private var buffer = Data()

    init(_ chunks: SSHChannel.Output.Iterator) {
        self.chunks = chunks
    }

    mutating func next() async throws -> Data? {
        while true {
            if let newline = buffer.firstIndex(of: UInt8(ascii: "\n")) {
                let line = buffer[..<newline]
                buffer = buffer[(newline + 1)...]
                return Data(line)
            }
            guard let chunk = try await chunks.next() else {
                defer { buffer = Data() }
                return buffer.isEmpty ? nil : buffer
            }
            buffer.append(chunk)
        }
    }
}
