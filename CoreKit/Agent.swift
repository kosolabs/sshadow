import Common
import CryptoKit
import Foundation
import SwiftRussh
import Synchronization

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

/// How often to check that a running agent still answers, and how long to wait
/// for the answer.
package struct Heartbeat: Sendable {
    let interval: Duration
    let timeout: Duration

    static let standard = Heartbeat(interval: .seconds(15), timeout: .seconds(30))
}

/// The SSHadow agent, running on the server over an SSH exec channel next to
/// the SFTP channel.
package final class Agent: Sendable {
    package enum Unavailable: LocalizedError, Equatable {
        case unsupportedPlatform(String)
        case installFailed(String)
        case launchFailed(String)

        package var errorDescription: String? {
            switch self {
            case .unsupportedPlatform(let platform):
                "There's no agent for this server: \(platform)"
            case .installFailed(let failure):
                "Couldn't install the agent: \(failure)"
            case .launchFailed(let failure):
                "Couldn't start the agent: \(failure)"
            }
        }
    }

    /// What the agent reports on its own, as it watches folders.
    enum Event: Equatable {
        /// The contents of the folders at these paths changed.
        case changed([String])
        /// Changes happened that the agent can't name.
        case missed
    }

    /// The agent stopped before answering, so whether it carried out the
    /// request is unknown.
    struct Unanswered: Error {}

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

    /// Ends when the agent stops.
    let events: AsyncStream<Event>

    private let channel: SSHChannel
    private let requests: Requests
    private let reader: Task<Void, Never>
    private let monitor: Task<Void, Never>

    private init(
        events: AsyncStream<Event>,
        channel: SSHChannel,
        requests: Requests,
        reader: Task<Void, Never>,
        monitor: Task<Void, Never>
    ) {
        self.events = events
        self.channel = channel
        self.requests = requests
        self.reader = reader
        self.monitor = monitor
    }

    deinit {
        reader.cancel()
        monitor.cancel()
    }
}

// MARK: - Starting

extension Agent {
    /// Installs the agent for the server's platform if it isn't there yet,
    /// then starts it on `root` and waits for its hello.
    static func start(
        ssh: SSHClient,
        root: String,
        install: AgentInstall,
        heartbeat: Heartbeat,
        onInstall: @Sendable (_ path: String) async -> Void
    ) async throws -> Agent {
        let platform = try await run("uname -sm", on: ssh).text
        let bundled = install.bundled.appending(
            path: "\(platform.replacingOccurrences(of: " ", with: "-")).gz"
        )
        guard let gzipped = try? Data(contentsOf: bundled) else {
            throw Unavailable.unsupportedPlatform(platform)
        }

        let path = "\(install.serverDirectory)/agent-\(contentHash(gzipped))"
        if try await !isInstalled(at: path, ssh: ssh) {
            try await installAgent(gzipped, at: path, ssh: ssh)
            await onInstall(path)
        }
        return try await launch(path, root: root, heartbeat: heartbeat, ssh: ssh)
    }

    private static func contentHash(_ data: Data) -> String {
        SHA256.hash(data: data).prefix(8)
            .map { String(format: "%02x", $0) }
            .joined()
    }

    /// Marks an installed agent as used, and removes the versions no Mac has
    /// started in a month.
    private static func isInstalled(
        at path: String,
        ssh: SSHClient
    ) async throws -> Bool {
        let directory = quoted((path as NSString).deletingLastPathComponent)
        let script = """
            test -x \(quoted(path)) || exit 1
            touch \(quoted(path)) \
            && find \(directory) -type f -name 'agent-*' -mtime +30 -exec rm -f {} +
            exit 0
            """
        return try await run("sh -c \(quoted(script))", on: ssh).status
            == .exited(code: 0)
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
        heartbeat: Heartbeat,
        ssh: SSHClient
    ) async throws -> Agent {
        let (hello, helloSent) = AsyncStream<Result<SSHChannel, any Error>>.makeStream()
        let (events, eventSent) = AsyncStream<Event>.makeStream()
        let requests = Requests()
        let reader = Task {
            var started = false
            do {
                try await ssh.execute("\(quoted(path)) \(quoted(root))") { channel in
                    var lines = Lines(channel.stdout.makeAsyncIterator())
                    try await checkHello(lines.next(), channel: channel)
                    started = true
                    helloSent.yield(.success(channel))
                    while let line = try await lines.next() {
                        if let event = try? JSONDecoder().decode(Event.self, from: line) {
                            eventSent.yield(event)
                        } else {
                            requests.receive(line)
                        }
                    }
                }
                logger.notice("Agent exited: \(path)")
            } catch {
                if started {
                    logger.notice("Agent stopped: \(path), \(error)")
                } else {
                    helloSent.yield(.failure(error))
                }
            }
            requests.stop()
            eventSent.finish()
            helloSent.finish()
        }
        for await result in hello {
            let channel = try result.get()
            let monitor = Task {
                await waitUntilUnresponsive(channel, requests: requests, heartbeat: heartbeat)
                requests.stop()
                eventSent.finish()
                // Closing the channel would leave the reader waiting forever.
                // This ends the agent, and that ends the reader.
                try? await channel.sendEOF()
            }
            return Agent(
                events: events,
                channel: channel,
                requests: requests,
                reader: reader,
                monitor: monitor
            )
        }
        throw Unavailable.launchFailed("exited without a hello")
    }

    /// Also returns once the agent stops or the task is cancelled.
    private static func waitUntilUnresponsive(
        _ channel: SSHChannel,
        requests: Requests,
        heartbeat: Heartbeat
    ) async {
        while (try? await Task.sleep(for: heartbeat.interval)) != nil {
            let expiry = Task {
                try await Task.sleep(for: heartbeat.timeout)
                logger.notice("Agent didn't answer within \(heartbeat.timeout)")
                requests.stop()
            }
            defer { expiry.cancel() }
            let response = try? await requests.send(over: channel) { Request.Ping(id: $0) }
            guard response != nil else { return }
        }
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

// MARK: - Requests

extension Agent {
    /// Atomically swaps two paths relative to the root. Returns false if
    /// nothing was swapped: the server can't, a path doesn't exist, or the
    /// agent had already stopped.
    func swap(_ a: String, _ b: String) async throws -> Bool {
        let response = try await requests.send(over: channel) { id in
            Request.Swap(id: id, a: a, b: b)
        }
        guard let response else { return false }
        if let error = response.error {
            logger.info("Agent didn't swap: \(error.code), \(error.message)")
            return false
        }
        return true
    }

    /// Watches these folders, given by their paths relative to the root,
    /// instead of the current ones. Returns the ones the agent couldn't watch.
    func watch(_ paths: [String]) async throws -> [String] {
        let response = try await requests.send(over: channel) { id in
            Request.Watch(id: id, paths: paths)
        }
        if let error = response?.error {
            logger.info("Agent can't watch: \(error.code), \(error.message)")
        }
        return response?.ok?.unwatched ?? paths
    }
}

extension Agent.Event: Decodable {
    private enum CodingKeys: CodingKey {
        case event
        case paths
    }

    private enum Name: String, Decodable {
        case changed
        case missed
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(Name.self, forKey: .event) {
        case .changed:
            self = .changed(try container.decode([String].self, forKey: .paths))
        case .missed:
            self = .missed
        }
    }
}

private enum Request {
    struct Swap: Encodable {
        let id: UInt64
        var op = "swap"
        let a: String
        let b: String
    }

    struct Ping: Encodable {
        let id: UInt64
        var op = "ping"
    }

    struct Watch: Encodable {
        let id: UInt64
        var op = "watch"
        let paths: [String]
    }
}

private struct Response: Decodable {
    struct Failure: Decodable {
        let code: String
        let message: String
    }

    struct Watching: Decodable {
        let unwatched: [String]
    }

    let id: UInt64
    let ok: Watching?
    let error: Failure?
}

/// Matches the agent's responses to the requests waiting for them.
private final class Requests: Sendable {
    private typealias Waiter = CheckedContinuation<Response?, any Error>

    private struct State {
        var lastId: UInt64 = 0
        var waiting: [UInt64: Waiter] = [:]
        var stopped = false
    }

    private let state = Mutex(State())

    /// Returns nil without sending if the agent has stopped.
    func send(
        over channel: SSHChannel,
        _ request: (UInt64) -> some Encodable
    ) async throws -> Response? {
        let id = state.withLock { state in
            state.lastId += 1
            return state.lastId
        }
        let line = try JSONEncoder().encode(request(id)) + Data("\n".utf8)

        return try await withCheckedThrowingContinuation { waiter in
            let waiting = state.withLock { state in
                guard !state.stopped else { return false }
                state.waiting[id] = waiter
                return true
            }
            guard waiting else {
                waiter.resume(returning: nil)
                return
            }
            Task {
                do {
                    try await channel.write(line)
                } catch {
                    take(id)?.resume(throwing: Agent.Unanswered())
                }
            }
        }
    }

    func receive(_ line: Data) {
        guard let response = try? JSONDecoder().decode(Response.self, from: line) else {
            logger.error("Unexpected line from the agent: \(String(decoding: line, as: UTF8.self))")
            return
        }
        take(response.id)?.resume(returning: response)
    }

    func stop() {
        let waiting = state.withLock { state in
            state.stopped = true
            defer { state.waiting = [:] }
            return state.waiting
        }
        for waiter in waiting.values {
            waiter.resume(throwing: Agent.Unanswered())
        }
    }

    private func take(_ id: UInt64) -> Waiter? {
        state.withLock { $0.waiting.removeValue(forKey: id) }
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
