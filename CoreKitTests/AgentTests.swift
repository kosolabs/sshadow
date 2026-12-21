import Foundation
import SwiftRussh
import TestKit
import Testing
import os

@testable import CoreKit

struct AgentTests {
    @Test func startInstallsTheAgentAndReadsItsHello() async throws {
        let sandbox = try await TestSandbox.linux()
        let ssh = try await connect(sandbox)

        _ = try await start(sandbox, ssh: ssh)

        #expect(try await installed(in: sandbox).count == 1)
        await ssh.close()
    }

    @Test func startRunsAnAgentAlreadyInstalled() async throws {
        let sandbox = try await TestSandbox.linux()
        let ssh = try await connect(sandbox)
        _ = try await start(sandbox, ssh: ssh)
        let agent = try #require(try await installed(in: sandbox).first)
        let stub = "#!/bin/sh\necho '{\"protocol\":1}'\ncat >/dev/null\n"
        try await replace(agent, with: stub, in: sandbox)

        _ = try await start(sandbox, ssh: ssh)

        #expect(try await contents(of: agent, in: sandbox) == stub)
        await ssh.close()
    }

    @Test func startFailsWhenTheAgentDoesNotSayHello() async throws {
        let sandbox = try await TestSandbox.linux()
        let ssh = try await connect(sandbox)
        _ = try await start(sandbox, ssh: ssh)
        let agent = try #require(try await installed(in: sandbox).first)
        try await replace(agent, with: "#!/bin/sh\necho nope\n", in: sandbox)

        await #expect(throws: Agent.Unavailable.launchFailed("unexpected hello: nope")) {
            try await start(sandbox, ssh: ssh)
        }
        await ssh.close()
    }

    @Test func startFailsOnAPlatformWithoutABundledAgent() async throws {
        let sandbox = try await TestSandbox.linux()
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
        #expect(platform.hasPrefix("Linux "))
        await ssh.close()
    }

    @Test func startedSessionReportsTheAgentWhenTheConnectionUsesIt() async throws {
        let sandbox = try await TestSandbox.linux()
        sandbox.usesAgent = true
        let running = OSAllocatedUnfairLock(initialState: false)
        let provider = try await sandbox.sessionProvider()
        let session = try await provider(try sandbox.config) { notice in
            if case .agent(running: true) = notice {
                running.withLock { $0 = true }
            }
        }

        await session.start()

        await expect(eventually: { running.withLock { $0 } })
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

private func installed(in sandbox: TestSandbox) async throws -> [String] {
    let directory = sandbox.agentInstall.serverDirectory
    return try await sandbox.withServerFiles { sftp in
        try await sftp.withDirectory(at: directory) { entries in
            var paths: [String] = []
            for try await entry in entries where !entry.name.hasPrefix(".") {
                paths.append("\(directory)/\(entry.name)")
            }
            return paths
        }
    }
}

/// Replaces an installed agent with `script`. It removes the old file first,
/// because Linux won't write to an agent that's still running.
private func replace(
    _ path: String,
    with script: String,
    in sandbox: TestSandbox
) async throws {
    try await sandbox.withServerFiles { sftp in
        try await sftp.removeFile(at: path)
        try await sftp.withFile(
            at: path,
            access: .writeOnly,
            options: .create,
            permissions: 0o755
        ) {
            try await $0.write(contentsOf: Data(script.utf8), at: 0)
        }
    }
}

private func contents(of path: String, in sandbox: TestSandbox) async throws -> String {
    try await sandbox.withServerFiles { sftp in
        try await sftp.withFile(at: path, access: .readOnly) {
            String(decoding: try await $0.read(), as: UTF8.self)
        }
    }
}
