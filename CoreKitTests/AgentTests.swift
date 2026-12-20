import Foundation
import SwiftRussh
import TestKit
import Testing

@testable import CoreKit

struct AgentTests {
    @Test func startInstallsTheAgentAndReadsItsHello() async throws {
        let sandbox = TestSandbox()
        let ssh = try await connect(sandbox)

        _ = try await start(sandbox, ssh: ssh)

        #expect(try installed(in: sandbox).count == 1)
        await ssh.close()
    }

    @Test func startRunsAnAgentAlreadyInstalled() async throws {
        let sandbox = TestSandbox()
        let ssh = try await connect(sandbox)
        _ = try await start(sandbox, ssh: ssh)
        let agent = try #require(try installed(in: sandbox).first)
        let stub = "#!/bin/sh\necho '{\"protocol\":1}'\ncat >/dev/null\n"
        try stub.write(to: agent, atomically: false, encoding: .utf8)

        _ = try await start(sandbox, ssh: ssh)

        #expect(try String(contentsOf: agent, encoding: .utf8) == stub)
        await ssh.close()
    }

    @Test func startFailsWhenTheAgentDoesNotSayHello() async throws {
        let sandbox = TestSandbox()
        let ssh = try await connect(sandbox)
        _ = try await start(sandbox, ssh: ssh)
        let agent = try #require(try installed(in: sandbox).first)
        try "#!/bin/sh\necho nope\n".write(to: agent, atomically: false, encoding: .utf8)

        await #expect(throws: Agent.Unavailable.launchFailed("unexpected hello: nope")) {
            try await start(sandbox, ssh: ssh)
        }
        await ssh.close()
    }

    @Test func startFailsOnAPlatformWithoutABundledAgent() async throws {
        let sandbox = TestSandbox()
        let ssh = try await connect(sandbox)
        let install = AgentInstall(
            bundled: sandbox.url(for: "no-agents", in: .group),
            serverDirectory: sandbox.url(for: "agents", in: .group).path()
        )

        let error = await #expect(throws: Agent.Unavailable.self) {
            try await Agent.start(ssh: ssh, root: sandbox.config.path(), install: install)
        }

        guard case .unsupportedPlatform(let platform) = error else {
            Issue.record("Expected unsupportedPlatform, got \(String(describing: error))")
            return
        }
        #expect(platform.hasPrefix("Darwin "))
        await ssh.close()
    }

    @Test func startedSessionStartsTheAgentWhenTheConnectionUsesIt() async throws {
        let sandbox = TestSandbox()
        sandbox.usesAgent = true
        let provider = try await sandbox.sessionProvider()
        let session = try await provider(try sandbox.config) { _ in }

        await session.start()

        await expect(eventually: { (try? installed(in: sandbox).count) == 1 })
        await session.close()
    }
}

private func connect(_ sandbox: TestSandbox) async throws -> SSHClient {
    let config = try sandbox.config
    let (ssh, sftp) = try await withConnectRetries {
        () async throws(ConnectionError) -> (SSHClient, SFTPClient) in
        try await SSHClient.connect(config: config)
    }
    await sftp.close()
    return ssh
}

private func start(_ sandbox: TestSandbox, ssh: SSHClient) async throws -> Agent {
    try await Agent.start(
        ssh: ssh,
        root: sandbox.config.path(),
        install: sandbox.agentInstall
    )
}

private func installed(in sandbox: TestSandbox) throws -> [URL] {
    let directory = URL(filePath: sandbox.agentInstall.serverDirectory)
    return try FileManager.default.contentsOfDirectory(
        at: directory,
        includingPropertiesForKeys: nil,
        options: .skipsHiddenFiles
    )
}
