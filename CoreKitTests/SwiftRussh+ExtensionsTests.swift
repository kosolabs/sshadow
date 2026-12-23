import Common
import Foundation
import SwiftData
import SwiftRussh
import TestKit
import Testing
import XPC

@testable import CoreKit

@Suite struct SSHClientExtensionTests {
    @Test func testThrowsUnknownHost() async throws {
        let config = ConnectionConfig(
            id: UUID(),
            name: "test",
            host: "unknown",
            port: 22,
            user: "user",
            path: "/home/user",
            authMethod: .none,
            ignoreFilenames: [],
            hostKey: unrelatedHostKey,
            usesAgent: false,
            poll: nil,
            connectTimeout: .seconds(60),
            maxReconnectDelay: .seconds(60)
        )

        await #expect(throws: ConnectionError.unknownHost) {
            try await SSHClient.connect(config: config)
        }
    }

    @Test func testThrowsConnectionRefused() async throws {
        let config = ConnectionConfig(
            id: UUID(),
            name: "test",
            host: "localhost",
            port: 2223,
            user: "user",
            path: "/home/user",
            authMethod: .none,
            ignoreFilenames: [],
            hostKey: unrelatedHostKey,
            usesAgent: false,
            poll: nil,
            connectTimeout: .seconds(60),
            maxReconnectDelay: .seconds(60)
        )

        await #expect(throws: ConnectionError.connectionRefused) {
            try await SSHClient.connect(config: config)
        }
    }

    @Test func connectGivesUpAfterTheConnectTimeout() async throws {
        let listener = try SilentListener()
        defer { listener.close() }
        let config = ConnectionConfig(
            id: UUID(),
            name: "test",
            host: "127.0.0.1",
            port: listener.port,
            user: "user",
            path: "/home/user",
            authMethod: .none,
            ignoreFilenames: [],
            hostKey: unrelatedHostKey,
            usesAgent: false,
            poll: nil,
            connectTimeout: .seconds(1),
            maxReconnectDelay: .seconds(60)
        )

        let start = ContinuousClock.now
        await #expect(throws: ConnectionError.connectionTimedOut) {
            try await SSHClient.connect(config: config)
        }
        #expect(ContinuousClock.now - start < .seconds(10))
    }

    @Test func testThrowsAuthenticationFailed() async throws {
        let sandbox = try await TestSandbox()
        let config = try sandbox.config(
            authMethod: .privateKey(contents: unauthorizedKey, passphrase: nil)
        )

        await #expect(throws: ConnectionError.authenticationFailed) {
            try await connect(config)
        }
    }

    @Test func testThrowsRemotePathNotFound() async throws {
        let sandbox = try await TestSandbox()
        let config = try sandbox.config(path: "missing")

        await #expect(throws: ConnectionError.remotePathNotFound) {
            try await connect(config)
        }
    }

    @Test func testThrowsRemotePathNotDirectory() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: "file", contents: "data")
        let config = try sandbox.config(path: "file")

        await #expect(throws: ConnectionError.remotePathNotDirectory) {
            try await connect(config)
        }
    }

    @Test func connectWithServerHostKeySucceeds() async throws {
        let sandbox = try await TestSandbox()
        let config = try sandbox.config

        let (ssh, _) = try await connect(config)
        let served = ssh.hostKey
        await ssh.close()

        #expect(served == config.hostKey)
    }

    @Test func connectWithChangedHostKeyThrowsHostKeyChanged() async throws {
        let sandbox = try await TestSandbox()
        let config = try sandbox.config(hostKey: unrelatedHostKey)

        await #expect(throws: ConnectionError.hostKeyChanged(try TestServer.hostKey)) {
            try await connect(config)
        }
    }

    @Test func serverHostKeyReturnsTheServersKey() async throws {
        let sandbox = try await TestSandbox()
        let config = try sandbox.config

        let hostKey = try await withConnectRetries {
            () async throws(ConnectionError) -> SSHHostKey in
            try await SSHClient.serverHostKey(host: config.host, port: config.port)
        }

        #expect(hostKey == config.hostKey)
    }

    @Test func serverHostKeyForUnknownHostThrowsUnknownHost() async throws {
        await #expect(throws: ConnectionError.unknownHost) {
            try await SSHClient.serverHostKey(host: "unknown", port: 22)
        }
    }

    @Test func serverHostKeyForRefusedPortThrowsConnectionRefused() async throws {
        await #expect(throws: ConnectionError.connectionRefused) {
            try await SSHClient.serverHostKey(host: "localhost", port: 2223)
        }
    }

    private func connect(
        _ config: ConnectionConfig
    ) async throws(ConnectionError) -> (SSHClient, SFTPClient) {
        try await withConnectRetries {
            () async throws(ConnectionError) -> (SSHClient, SFTPClient) in
            try await SSHClient.connect(config: config)
        }
    }
}

extension TestSandbox {
    fileprivate func config(
        path: String? = nil,
        authMethod: ConnectionConfig.AuthMethod? = nil,
        hostKey: SSHHostKey? = nil
    ) throws -> ConnectionConfig {
        let base = try config
        return ConnectionConfig(
            id: base.id,
            name: base.name,
            host: base.host,
            port: base.port,
            user: base.user,
            path: path.map { serverPath($0) }
                ?? base.path,
            authMethod: authMethod ?? base.authMethod,
            ignoreFilenames: base.ignoreFilenames,
            hostKey: hostKey ?? base.hostKey,
            usesAgent: base.usesAgent,
            poll: base.poll,
            connectTimeout: base.connectTimeout,
            maxReconnectDelay: base.maxReconnectDelay
        )
    }
}

// A key that isn't in the test server's authorized_keys.
private let unauthorizedKey = """
    -----BEGIN OPENSSH PRIVATE KEY-----
    b3BlbnNzaC1rZXktdjEAAAAABG5vbmUAAAAEbm9uZQAAAAAAAAABAAAAMwAAAAtzc2gtZW
    QyNTUxOQAAACDiWiiqTxtHb1ER8sBiQb/OqssiLOC9uAzaW7zfqEyWvgAAAKC11KnUtdSp
    1AAAAAtzc2gtZWQyNTUxOQAAACDiWiiqTxtHb1ER8sBiQb/OqssiLOC9uAzaW7zfqEyWvg
    AAAEBLb7xoFO4wzyXzDTcgUK3eauyQH1200BzhfszYuDhqUeJaKKpPG0dvURHywGJBv86q
    yyIs4L24DNpbvN+oTJa+AAAAHXNzaGFkb3ctdW5hdXRob3JpemVkLXRlc3Qta2V5
    -----END OPENSSH PRIVATE KEY-----

    """

@Suite struct SFTPClientExtensionTests {
    private func connect(
        _ sandbox: TestSandbox
    ) async throws -> (SSHClient, SFTPClient) {
        let config = try sandbox.config
        return try await withConnectRetries {
            () async throws(ConnectionError) -> (SSHClient, SFTPClient) in
            try await SSHClient.connect(config: config)
        }
    }

    private func path(_ name: String, in sandbox: TestSandbox) -> String {
        sandbox.serverPath(name)
    }

    @Test func makeDirectoryOverFolderThrowsAlreadyExists() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFolder(at: "dir")
        let (_, sftp) = try await connect(sandbox)

        await #expect {
            try await sftp.makeDirectory(
                at: path("dir", in: sandbox),
                mode: 0o755
            )
        } throws: { ($0 as? SSHError)?.sftpStatus == .fileAlreadyExists }
    }

    @Test func makeDirectoryOverFileThrowsAlreadyExists() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: "file")
        let (_, sftp) = try await connect(sandbox)

        await #expect {
            try await sftp.makeDirectory(
                at: path("file", in: sandbox),
                mode: 0o755
            )
        } throws: { ($0 as? SSHError)?.sftpStatus == .fileAlreadyExists }
    }

    @Test func makeDirectoryOverSymlinkThrowsAlreadyExists() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFolder(at: "target-dir")
        try await sandbox.createSymlink(at: "link-dir", target: "target-dir")
        let (_, sftp) = try await connect(sandbox)

        await #expect {
            try await sftp.makeDirectory(
                at: path("link-dir", in: sandbox),
                mode: 0o755
            )
        } throws: { ($0 as? SSHError)?.sftpStatus == .fileAlreadyExists }
    }

    @Test func makeDirectoryWithMissingParentIsNotACollision() async throws {
        let sandbox = try await TestSandbox()
        let (_, sftp) = try await connect(sandbox)

        await #expect {
            try await sftp.makeDirectory(
                at: path("missing/dir", in: sandbox),
                mode: 0o755
            )
        } throws: { ($0 as? SSHError)?.sftpStatus != .fileAlreadyExists }
    }

    @Test func makeSymlinkOverFileThrowsAlreadyExists() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: "file")
        let (_, sftp) = try await connect(sandbox)

        await #expect {
            try await sftp.makeSymlink(
                to: "target",
                at: path("file", in: sandbox)
            )
        } throws: { ($0 as? SSHError)?.sftpStatus == .fileAlreadyExists }
    }

    @Test func writeFileOverFolderThrowsAlreadyExists() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFolder(at: "dir")
        let (_, sftp) = try await connect(sandbox)

        await #expect {
            try await sftp.writeFile(
                at: path("dir", in: sandbox),
                mode: 0o644
            ) {
                try await $0.write(contentsOf: Data("data".utf8), at: 0)
            }
        } throws: { ($0 as? SSHError)?.sftpStatus == .fileAlreadyExists }
    }

    @Test func writeFileOverFileOverwrites() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: "file", contents: "old contents")
        let (_, sftp) = try await connect(sandbox)

        try await sftp.writeFile(at: path("file", in: sandbox), mode: 0o644) {
            try await $0.write(contentsOf: Data("new".utf8), at: 0)
        }

        #expect(try await sandbox.contents(of: "file") == "new")
    }

    @Test func attributesIfExistsReturnsFileAttributes() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: "file", contents: "data")
        let (_, sftp) = try await connect(sandbox)

        let attrs = try await sftp.attributesIfExists(
            at: path("file", in: sandbox)
        )
        #expect(attrs?.type == .regular)
        #expect(attrs?.size == 4)
    }

    @Test func attributesIfExistsReturnsFolderAttributes() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFolder(at: "dir")
        let (_, sftp) = try await connect(sandbox)

        let attrs = try await sftp.attributesIfExists(
            at: path("dir", in: sandbox)
        )
        #expect(attrs?.type == .directory)
    }

    @Test func attributesIfExistsDoesNotFollowSymlinks() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFolder(at: "target-dir")
        try await sandbox.createSymlink(at: "link-dir", target: "target-dir")
        let (_, sftp) = try await connect(sandbox)

        let attrs = try await sftp.attributesIfExists(
            at: path("link-dir", in: sandbox)
        )
        #expect(attrs?.type == .symlink)
    }

    @Test func attributesIfExistsReturnsDanglingSymlink() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createSymlink(at: "link", target: "missing")
        let (_, sftp) = try await connect(sandbox)

        let attrs = try await sftp.attributesIfExists(
            at: path("link", in: sandbox)
        )
        #expect(attrs?.type == .symlink)
    }

    @Test func attributesIfExistsReturnsNilForMissingPath() async throws {
        let sandbox = try await TestSandbox()
        let (_, sftp) = try await connect(sandbox)

        let attrs = try await sftp.attributesIfExists(
            at: path("missing", in: sandbox)
        )
        #expect(attrs == nil)
    }

    @Test func attributesIfExistsReturnsNilForMissingParent() async throws {
        let sandbox = try await TestSandbox()
        let (_, sftp) = try await connect(sandbox)

        let attrs = try await sftp.attributesIfExists(
            at: path("missing/file", in: sandbox)
        )
        #expect(attrs == nil)
    }

    @Test func isDirectoryIsTrueForFolder() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFolder(at: "dir")
        let (_, sftp) = try await connect(sandbox)

        #expect(try await sftp.isDirectory(at: path("dir", in: sandbox)))
    }

    @Test func isDirectoryIsFalseForFile() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: "file")
        let (_, sftp) = try await connect(sandbox)

        #expect(try await !sftp.isDirectory(at: path("file", in: sandbox)))
    }

    @Test func isDirectoryIsFalseForSymlinkToFolder() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFolder(at: "target-dir")
        try await sandbox.createSymlink(at: "link-dir", target: "target-dir")
        let (_, sftp) = try await connect(sandbox)

        #expect(
            try await !sftp.isDirectory(at: path("link-dir", in: sandbox))
        )
    }

    @Test func isDirectoryIsFalseForMissingPath() async throws {
        let sandbox = try await TestSandbox()
        let (_, sftp) = try await connect(sandbox)

        #expect(try await !sftp.isDirectory(at: path("missing", in: sandbox)))
    }
}

// Accepts TCP connections into its backlog but never speaks SSH.
struct SilentListener {
    let port: UInt16
    private let fd: Int32

    init() throws {
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        try #require(fd >= 0)
        var address = sockaddr_in()
        address.sin_family = sa_family_t(AF_INET)
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        let bound = withUnsafeMutablePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                bind(fd, $0, length) == 0 && listen(fd, 1) == 0
                    && getsockname(fd, $0, &length) == 0
            }
        }
        try #require(bound)
        self.fd = fd
        self.port = UInt16(bigEndian: address.sin_port)
    }

    func close() {
        Darwin.close(fd)
    }
}
