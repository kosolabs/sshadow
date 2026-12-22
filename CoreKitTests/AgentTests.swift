import Common
import FileProvider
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

    @Test func startRemovesOnlyAgentsUnusedForAMonth() async throws {
        let sandbox = try await TestSandbox.linux()
        let ssh = try await connect(sandbox)
        _ = try await start(sandbox, ssh: ssh)
        let agent = try #require(try await installed(in: sandbox).first)
        let directory = sandbox.agentInstall.serverDirectory
        let unused = "\(directory)/agent-unused"
        let recent = "\(directory)/agent-recent"
        try await create(unused, with: "", in: sandbox)
        try await create(recent, with: "", in: sandbox)
        for (path, days) in [(agent, 40.0), (unused, 40.0), (recent, 20.0)] {
            try await sandbox.serverFiles.setAttributes(
                at: path,
                accessTime: Date(timeIntervalSinceNow: -days * 24 * 60 * 60),
                modifyTime: Date(timeIntervalSinceNow: -days * 24 * 60 * 60)
            )
        }

        _ = try await start(sandbox, ssh: ssh)

        #expect(try await Set(installed(in: sandbox)) == [agent, recent])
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

        let session = try await startSession(in: sandbox)

        await session.close()
    }
}

struct AgentUploadTests {
    @Test func editReplacesTheServerFile() async throws {
        let sandbox = try await TestSandbox.linux()
        try await write("first", to: "notes.txt", in: sandbox)
        let session = try await startSession(in: sandbox)

        try await edit("notes.txt", to: "mac", in: session, of: sandbox)

        #expect(try await read("notes.txt", in: sandbox) == "mac")
        #expect(try await names(in: ".sshadow/uploads", of: sandbox) == [])
        #expect(try await names(in: ".sshadow", of: sandbox) == ["uploads"])
        #expect(try await session.reconcileAll() == [])
        await session.close()
    }

    @Test func editReplacesTheServerPackage() async throws {
        let sandbox = try await TestSandbox.linux()
        try await sandbox.serverFiles
            .createDirectoryRecursively(at: sandbox.serverPath("Doc.rtfd"))
        try await write("first", to: "Doc.rtfd/text.rtf", in: sandbox)
        let session = try await startSession(in: sandbox)
        let edited = try sandbox.createFolder(at: "Doc.rtfd", in: .group)
        try sandbox.createFile(at: "Doc.rtfd/text.rtf", in: .group, contents: "mac")

        try await upload(edited, as: "Doc.rtfd", in: session)

        #expect(try await read("Doc.rtfd/text.rtf", in: sandbox) == "mac")
        #expect(try await names(in: ".sshadow/uploads", of: sandbox) == [])
        #expect(try await names(in: ".sshadow", of: sandbox) == ["uploads"])
        await session.close()
    }

    @Test func serverChangeJustBeforeTheSwapMovesToTrash() async throws {
        let sandbox = try await TestSandbox.linux()
        try await write("first", to: "notes.txt", in: sandbox)
        try await wrapAgent(
            in: sandbox,
            with: """
                while read -r line; do
                    printf SERVER >"$1/notes.txt"
                    printf '%s\\n' "$line"
                done | "$AGENT" "$1"
                """
        )
        let session = try await startSession(in: sandbox)
        let notesId = try await session.child(name: "notes.txt")

        try await edit("notes.txt", to: "mac", in: session, of: sandbox)

        #expect(try await read("notes.txt", in: sandbox) == "mac")
        #expect(try await read(".sshadow/trash/notes.txt", in: sandbox) == "SERVER")
        #expect(try await names(in: ".sshadow/uploads", of: sandbox) == [])
        #expect(try await session.child(name: "notes.txt") == notesId)
        #expect(
            try await session.child(of: .trashContainer, name: "notes.txt") != notesId
        )
        await session.close()
    }

    @Test func editUsesSFTPWhenTheServerCannotSwap() async throws {
        let sandbox = try await TestSandbox.linux()
        try await write("first", to: "notes.txt", in: sandbox)
        try await wrapAgent(
            in: sandbox,
            with: """
                echo '{"protocol":1}'
                id=0
                while read -r line; do
                    id=$((id + 1))
                    printf '{"id":%d,"error":{"code":"unsupported","message":""}}\\n' "$id"
                done
                """
        )
        let session = try await startSession(in: sandbox)

        try await edit("notes.txt", to: "mac", in: session, of: sandbox)

        #expect(try await read("notes.txt", in: sandbox) == "mac")
        await session.close()
    }

    // Renaming the upload into place after a swap that did happen would put the
    // old version back.
    @Test func editFailsWithoutRevertingWhenTheAgentStopsBeforeAnswering()
        async throws
    {
        let sandbox = try await TestSandbox.linux()
        try await write("first", to: "notes.txt", in: sandbox)
        try await wrapAgent(
            in: sandbox,
            with: """
                echo '{"protocol":1}'
                read -r line
                printf '%s\\n' "$line" | "$AGENT" "$1" >/dev/null
                """
        )
        let session = try await startSession(in: sandbox)

        await #expect(throws: CoreError.cannotSynchronize) {
            try await edit("notes.txt", to: "mac", in: session, of: sandbox)
        }

        #expect(try await read("notes.txt", in: sandbox) == "mac")
        await session.close()
    }
}

/// Opens a session and waits until its agent runs.
private func startSession(in sandbox: TestSandbox) async throws -> Session {
    sandbox.usesAgent = true
    let running = OSAllocatedUnfairLock(initialState: false)
    let provider = try await sandbox.sessionProvider()
    let session = try await provider(try sandbox.config) { notice in
        if case .agent(running: true) = notice {
            running.withLock { $0 = true }
        }
    }
    _ = try await session.list(for: .rootContainer)
    await session.start()
    await expect(eventually: { running.withLock { $0 } })
    return session
}

private func edit(
    _ name: String,
    to contents: String,
    in session: Session,
    of sandbox: TestSandbox
) async throws {
    let file = try sandbox.createFile(at: name, in: .group, contents: contents)
    try await upload(file, as: name, in: session)
}

private func upload(_ file: URL, as name: String, in session: Session) async throws {
    _ = try await session.upload(
        name,
        to: .rootContainer,
        file: file,
        baseRevision: session.item(for: session.child(name: name)).revision,
        snapshot: nil,
        progress: Progress()
    )
}

/// Installs the agent, then puts a shell script in its place that can run the
/// real one as `$AGENT`.
private func wrapAgent(in sandbox: TestSandbox, with script: String) async throws {
    let ssh = try await connect(sandbox)
    _ = try await start(sandbox, ssh: ssh)
    await ssh.close()
    let agent = try #require(try await installed(in: sandbox).first)
    let real = "\(sandbox.agentInstall.serverDirectory)/.real"
    try await sandbox.serverFiles.move(from: agent, to: real)
    try await create(agent, with: "#!/bin/sh\nAGENT=\(real)\n\(script)\n", in: sandbox)
}

private func write(
    _ contents: String,
    to path: String,
    in sandbox: TestSandbox
) async throws {
    try await create(sandbox.serverPath(path), with: contents, in: sandbox)
}

private func read(_ path: String, in sandbox: TestSandbox) async throws -> String {
    try await contents(of: sandbox.serverPath(path), in: sandbox)
}

private func names(in path: String, of sandbox: TestSandbox) async throws -> [String] {
    try await sandbox.serverFiles.withDirectory(at: sandbox.serverPath(path)) { entries in
        var names: [String] = []
        for try await entry in entries { names.append(entry.name) }
        return names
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
    return try await sandbox.serverFiles.withDirectory(at: directory) { entries in
        var paths: [String] = []
        for try await entry in entries where !entry.name.hasPrefix(".") {
            paths.append("\(directory)/\(entry.name)")
        }
        return paths
    }
}

/// Replaces an installed agent with `script`. It removes the old file first,
/// because Linux won't write to an agent that's still running.
private func replace(
    _ path: String,
    with script: String,
    in sandbox: TestSandbox
) async throws {
    try await sandbox.serverFiles.removeFile(at: path)
    try await create(path, with: script, in: sandbox)
}

private func create(
    _ path: String,
    with contents: String,
    in sandbox: TestSandbox
) async throws {
    try await sandbox.serverFiles.withFile(
        at: path,
        access: .writeOnly,
        options: .create,
        permissions: 0o755
    ) {
        try await $0.write(contentsOf: Data(contents.utf8), at: 0)
    }
}

private func contents(of path: String, in sandbox: TestSandbox) async throws -> String {
    try await sandbox.serverFiles.withFile(at: path, access: .readOnly) {
        String(decoding: try await $0.read(), as: UTF8.self)
    }
}
