import Common
import FileProvider
import Foundation
import SwiftRussh
import TestKit
import Testing
import os

@testable import CoreKit

struct AgentTests {
    @Test func startInstallsTheAgentOnce() async throws {
        let sandbox = try await TestSandbox()
        let ssh = try await connect(sandbox)

        let installs = OSAllocatedUnfairLock<[String]>(initialState: [])
        for _ in 1...2 {
            _ = try await start(sandbox, ssh: ssh) { path in
                installs.withLock { $0.append(path) }
            }
        }

        #expect(try await installed(in: sandbox) == installs.withLock { $0 })
        #expect(installs.withLock { $0.count } == 1)
        await ssh.close()
    }

    @Test func startRunsAnAgentAlreadyInstalled() async throws {
        let sandbox = try await TestSandbox()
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
        let sandbox = try await TestSandbox()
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
        let sandbox = try await TestSandbox()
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
        let sandbox = try await TestSandbox()
        let ssh = try await connect(sandbox)
        let install = AgentInstall(
            bundled: sandbox.url(for: "no-agents", in: .group),
            serverDirectory: sandbox.url(for: "agents", in: .group).path()
        )

        let error = await #expect(throws: Agent.Unavailable.self) {
            try await Agent.start(
                ssh: ssh,
                root: sandbox.config.path(),
                install: install,
                heartbeat: .standard,
                onInstall: { _ in }
            )
        }

        guard case .unsupportedPlatform(let platform) = error else {
            Issue.record("Expected unsupportedPlatform, got \(String(describing: error))")
            return
        }
        #expect(platform.hasPrefix("Linux "))
        await ssh.close()
    }

    @Test func startedSessionReportsTheAgentWhenTheConnectionUsesIt() async throws {
        let sandbox = try await TestSandbox()

        let session = try await startSession(in: sandbox)

        await session.close()
    }
}

struct AgentRecoveryTests {
    @Test func answeringAgentKeepsRunning() async throws {
        let sandbox = try await TestSandbox()
        let ssh = try await connect(sandbox)
        let agent = try await start(
            sandbox,
            ssh: ssh,
            heartbeat: Heartbeat(interval: .milliseconds(50), timeout: .seconds(2))
        )

        try await Task.sleep(for: .seconds(3))

        #expect(try await agent.watch([""]) == [])
        await ssh.close()
    }

    @Test(.timeLimit(.minutes(1))) func agentThatDoesNotAnswerIsStopped() async throws {
        let sandbox = try await TestSandbox()
        try await wrapAgent(in: sandbox, with: "echo '{\"protocol\":1}'\nexec sleep 300")
        let ssh = try await connect(sandbox)
        let agent = try await start(
            sandbox,
            ssh: ssh,
            heartbeat: Heartbeat(interval: .milliseconds(50), timeout: .milliseconds(500))
        )

        for await _ in agent.events {}

        #expect(try await agent.watch([""]) == [""])
        await ssh.close()
    }

    @Test func sessionRestartsAnAgentThatStopped() async throws {
        let sandbox = try await TestSandbox()
        sandbox.poll = AgentWatchTests.neverDue
        let runs = "\(sandbox.agentInstall.serverDirectory)/.runs"
        try await wrapAgent(
            in: sandbox,
            with: """
                echo run >>\(runs)
                case $(wc -l <\(runs)) in
                1) echo '{"protocol":1}' ;;
                2) echo "can't start" ;;
                *) exec "$AGENT" "$1" ;;
                esac
                """
        )
        let notices = OSAllocatedUnfairLock<[Session.Notice]>(initialState: [])
        let session = try await startSession(in: sandbox) { notice in
            notices.withLock { $0.append(notice) }
        }
        try await sandbox.createFile(at: "watching.txt")
        await expect(eventually: { await has("watching.txt", in: session) })

        try await sandbox.createFile(at: "new.txt")

        await expect(eventually: { await has("new.txt", in: session) })
        #expect(
            notices.withLock { $0 } == [
                .agent(.running), .agent(.stopped),
                .agent(
                    .unavailable(
                        reason: "Couldn't start the agent: unexpected hello: can't start"
                    )
                ),
                .agent(.running),
            ]
        )
        await session.close()
    }

    @Test func agentEndedByALostConnectionIsNotReported() async throws {
        let sandbox = try await TestSandbox()
        try await wrapAgent(
            in: sandbox,
            with: """
                echo '{"protocol":1}'
                sleep 1
                pid=$$
                until grep -q '^sshd' /proc/$pid/comm; do
                    pid=$(awk '/^PPid:/ {print $2}' /proc/$pid/status)
                done
                kill $pid
                """
        )
        let notices = OSAllocatedUnfairLock<[Session.Notice]>(initialState: [])

        let session = try await startSession(in: sandbox) { notice in
            notices.withLock { $0.append(notice) }
        }

        await expect(eventually: {
            notices.withLock { $0 }.contains {
                if case .connectionLost = $0 { true } else { false }
            }
        })
        try await Task.sleep(for: .seconds(2))
        #expect(!notices.withLock { $0 }.contains(.agent(.stopped)))
        await session.close()
    }
}

struct AgentUploadTests {
    @Test func editReplacesTheServerFile() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: "notes.txt", contents: "first")
        let session = try await startSession(in: sandbox)

        try await edit("notes.txt", to: "mac", in: session, of: sandbox)

        #expect(try await sandbox.contents(of: "notes.txt") == "mac")
        #expect(try await sandbox.names(in: ".sshadow/uploads") == [])
        #expect(try await sandbox.names(in: ".sshadow") == ["uploads"])
        #expect(try await session.reconcileAll() == [])
        await session.close()
    }

    @Test func editReplacesTheServerPackage() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.serverFiles
            .createDirectoryRecursively(at: sandbox.serverPath("Doc.rtfd"))
        try await sandbox.createFile(at: "Doc.rtfd/text.rtf", contents: "first")
        let session = try await startSession(in: sandbox)
        let edited = try sandbox.createFolder(at: "Doc.rtfd", in: .group)
        try sandbox.createFile(at: "Doc.rtfd/text.rtf", in: .group, contents: "mac")

        try await upload(edited, as: "Doc.rtfd", in: session)

        #expect(try await sandbox.contents(of: "Doc.rtfd/text.rtf") == "mac")
        #expect(try await sandbox.names(in: ".sshadow/uploads") == [])
        #expect(try await sandbox.names(in: ".sshadow") == ["uploads"])
        await session.close()
    }

    @Test func serverChangeJustBeforeTheSwapMovesToTrash() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: "notes.txt", contents: "first")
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

        #expect(try await sandbox.contents(of: "notes.txt") == "mac")
        #expect(try await sandbox.contents(of: ".sshadow/trash/notes.txt") == "SERVER")
        #expect(try await sandbox.names(in: ".sshadow/uploads") == [])
        #expect(try await session.child(name: "notes.txt") == notesId)
        #expect(
            try await session.child(of: .trashContainer, name: "notes.txt") != notesId
        )
        await session.close()
    }

    @Test func editUsesSFTPWhenTheServerCannotSwap() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: "notes.txt", contents: "first")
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

        #expect(try await sandbox.contents(of: "notes.txt") == "mac")
        await session.close()
    }

    // Renaming the upload into place after a swap that did happen would put the
    // old version back.
    @Test func editFailsWithoutRevertingWhenTheAgentStopsBeforeAnswering()
        async throws
    {
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: "notes.txt", contents: "first")
        try await wrapAgent(
            in: sandbox,
            with: """
                echo '{"protocol":1}'
                read -r line
                printf '%s\\n' "$line" | "$AGENT" "$1" >/dev/null
                """
        )
        let session = try await startSession(in: sandbox)

        await #expect(throws: CoreError.interrupted) {
            try await edit("notes.txt", to: "mac", in: session, of: sandbox)
        }

        #expect(try await sandbox.contents(of: "notes.txt") == "mac")
        await session.close()
    }
}

struct AgentWatchTests {
    /// Never due, so only the agent can find changes.
    fileprivate static let neverDue = PollSettings(
        interval: .seconds(86_400),
        idleThreshold: .seconds(86_400),
        watchedInterval: .seconds(86_400),
        watchedIdleThreshold: .seconds(86_400)
    )

    @Test func serverChangesAppearInListedFolders() async throws {
        let sandbox = try await TestSandbox()
        sandbox.poll = Self.neverDue
        try await sandbox.serverFiles
            .createDirectoryRecursively(at: sandbox.serverPath("sub"))
        let session = try await startSession(in: sandbox)
        try await sandbox.createFile(at: "watching.txt")
        await expect(eventually: { await has("watching.txt", in: session) })

        try await sandbox.createFile(at: "new.txt")
        await expect(eventually: { await has("new.txt", in: session) })

        let subId = try await session.child(name: "sub")
        _ = try await session.list(for: subId)
        try await sandbox.createFile(at: "sub/watching.txt")
        await expect(eventually: { await has("watching.txt", in: session, subId) })

        try await sandbox.serverFiles
            .removeFile(at: sandbox.serverPath("sub/watching.txt"))
        await expect(eventually: { await !has("watching.txt", in: session, subId) })
        await session.close()
    }

    @Test func ignoredFoldersAreNotWatched() async throws {
        let sandbox = try await TestSandbox()
        sandbox.poll = Self.neverDue
        try await sandbox.serverFiles
            .createDirectoryRecursively(at: sandbox.serverPath("build/out"))
        try await sandbox.serverFiles
            .createDirectoryRecursively(at: sandbox.serverPath("src"))
        let requests = "\(sandbox.agentInstall.serverDirectory)/requests"
        try await wrapAgent(in: sandbox, with: "tee \(requests) | \"$AGENT\" \"$1\"")
        let session = try await startSession(in: sandbox)
        let buildId = try await session.child(name: "build")
        _ = try await session.list(for: buildId)
        _ = try await session.list(for: session.child(of: buildId, name: "out"))
        await expect(eventually: {
            await lastWatched(requests, in: sandbox) == ["", "build", "build/out"]
        })

        try await sandbox.createFile(at: ".sshadowignore", contents: "build/")
        _ = try await session.list(for: session.child(name: "src"))

        await expect(eventually: { await lastWatched(requests, in: sandbox) == ["", "src"] })
        await session.close()
    }

    @Test func missedChangesAreFoundByAFullPoll() async throws {
        let sandbox = try await TestSandbox()
        sandbox.poll = Self.neverDue
        try await wrapAgent(
            in: sandbox,
            with: """
                echo '{"protocol":1}'
                read -r line
                echo '{"id":1,"ok":{"unwatched":[]}}'
                sleep 2
                touch "$1/late.txt"
                echo '{"event":"missed"}'
                cat >/dev/null
                """
        )
        let session = try await startSession(in: sandbox)

        await expect(eventually: { await has("late.txt", in: session) })
        await session.close()
    }
}

private func has(
    _ name: String,
    in session: Session,
    _ parentId: NSFileProviderItemIdentifier = .rootContainer
) async -> Bool {
    (try? await session.child(of: parentId, name: name)) != nil
}

/// The folders in the last watch request a wrapped agent wrote to `requests`.
private func lastWatched(_ requests: String, in sandbox: TestSandbox) async -> [String]? {
    struct Watch: Decodable {
        let paths: [String]
    }
    guard let lines = try? await contents(of: requests, in: sandbox).split(separator: "\n"),
        let last = lines.last
    else { return nil }
    return try? JSONDecoder().decode(Watch.self, from: Data(last.utf8)).paths
}

/// Opens a session and waits until its agent runs.
private func startSession(
    in sandbox: TestSandbox,
    onNotice: @escaping @Sendable (Session.Notice) -> Void = { _ in }
) async throws -> Session {
    sandbox.usesAgent = true
    let running = OSAllocatedUnfairLock(initialState: false)
    let provider = try await sandbox.sessionProvider()
    let session = try await provider(try sandbox.config) { notice in
        onNotice(notice)
        if notice == .agent(.running) {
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

private func connect(_ sandbox: TestSandbox) async throws -> SSHClient {
    let config = try sandbox.config
    let (ssh, sftp) = try await withConnectRetries {
        () async throws(ConnectionError) -> (SSHClient, SFTPClient) in
        try await SSHClient.connect(config: config)
    }
    await sftp.close()
    return ssh
}

private func start(
    _ sandbox: TestSandbox,
    ssh: SSHClient,
    heartbeat: Heartbeat = .standard,
    onInstall: @Sendable (String) async -> Void = { _ in }
) async throws -> Agent {
    try await Agent.start(
        ssh: ssh,
        root: sandbox.config.path(),
        install: sandbox.agentInstall,
        heartbeat: heartbeat,
        onInstall: onInstall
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
