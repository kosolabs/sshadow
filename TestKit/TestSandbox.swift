import Common
import FileProvider
import Foundation
import SwiftData
import SwiftRussh
import Testing
import XPC

@testable import CoreKit

private let logger = Logger(category: "TestData")

struct NoopXPCBroker: XPCBroker {
    func broker(
        exporting service: CoreService,
        onUnreachable: @escaping UnreachableHandler
    ) async {}
    func ready() async -> Bool { true }
    func teardown() async {}
}

struct NoopExtensionController: ExtensionController {
    func resume() async {}
    func suspend(
        reason: String,
        options: NSFileProviderManager.DisconnectionOptions
    ) async {}
    func remove() async -> URL? { nil }
    func retryUnreachable() async {}
}

extension ConnectionError {
    fileprivate var isTransient: Bool {
        switch self {
        case .connectionRefused, .connectionTimedOut, .hostUnreachable,
            .connectionLost, .unknown:
            true
        case .unknownHost, .invalidPrivateKey, .authenticationFailed,
            .hostKeyChanged, .remotePathNotFound, .remotePathNotDirectory,
            .cancelled:
            false
        }
    }
}

package func withConnectRetries<T>(
    attempts: Int = 5,
    backoff: Duration = .milliseconds(100),
    _ connect: () async throws(ConnectionError) -> T
) async throws(ConnectionError) -> T {
    var delay = backoff
    for attempt in 1..<attempts {
        do {
            return try await connect()
        } catch {
            guard error.isTransient else { throw error }
            logger.notice(
                "Connect attempt \(attempt) of \(attempts) failed: \(error)"
            )
            try? await Task.sleep(for: delay)
            delay *= 2
        }
    }
    return try await connect()
}

package class TestSandbox {
    /// A folder on this Mac. The remote folder is on the test server.
    package enum Location {
        case local
        case group
    }

    package let id: UUID
    package let name: String
    package let host = TestServer.host
    package let port = TestServer.port
    package let user = TestServer.user
    package var ignoreFilenames: [String]
    package var poll: PollSettings?
    package var connectTimeout: Duration
    package var maxReconnectDelay: Duration
    package var usesAgent: Bool
    package let agentInstall: AgentInstall
    package let domain: NSFileProviderDomain
    package let materializedItems = FakeMaterializedItems()
    package let events = Events<ContinuousClock>()
    package let eventStore: ModelContainer = try! makeEventStore()

    private let root: URL
    private let local: URL
    private let group: URL

    private var connection: NSXPCConnection?
    private var _supervisor: SessionSupervisor?
    private var _client: CoreClient?

    package init() async throws {
        self.id = UUID()
        self.name = "test"
        self.ignoreFilenames = [".sshadowignore"]
        self.poll = nil
        self.connectTimeout = .seconds(60)
        self.maxReconnectDelay = .seconds(60)
        self.usesAgent = false

        self.root = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
        self.agentInstall = AgentInstall(
            bundle: Bundle(for: TestSandbox.self),
            serverDirectory: "/sandboxes/\(id)/agents"
        )
        self.local = mkdir("local", in: root)
        self.group = mkdir("group", in: root)
        self.domain = NSFileProviderDomain(id: id, displayName: "Test")

        try await serverFiles.createDirectoryRecursively(at: remotePath)
    }

    deinit {
        self.connection?.invalidate()
        try? FileManager.default.removeItem(at: root)
    }

    package var config: ConnectionConfig {
        get throws {
            try ConnectionConfig(
                id: id,
                name: name,
                host: host,
                port: port,
                user: user,
                path: remotePath,
                authMethod: .privateKey(
                    contents: TestServer.privateKey,
                    passphrase: nil
                ),
                ignoreFilenames: ignoreFilenames,
                hostKey: TestServer.hostKey,
                usesAgent: usesAgent,
                poll: poll,
                connectTimeout: connectTimeout,
                maxReconnectDelay: maxReconnectDelay
            )
        }
    }

    private var remotePath: String {
        "/sandboxes/\(id)/remote"
    }

    /// Where `path` in the remote folder is on the server.
    package func serverPath(_ path: String = "") -> String {
        path.isEmpty ? remotePath : "\(remotePath)/\(path)"
    }

    /// For setting up and checking the server's files.
    package var serverFiles: SFTPClient {
        get async throws { try await TestServer.files.value }
    }

    package func sessionProvider() async throws -> Session.Provider {
        await events.persist(in: eventStore)
        let provider = try await Session.provider(
            agentInstall: agentInstall,
            domainDb: DomainDB.open(
                config: ModelConfiguration(isStoredInMemoryOnly: true)
            ),
            groupUrl: group,
            signalChanges: { _ in },
            retryIgnored: { _ in },
            materializedItems: { [materializedItems] _ in
                try materializedItems.enumerator()
            },
            evictItem: { [materializedItems] _, itemId in
                try materializedItems.evict(itemId)
            },
            transfers: Transfers(),
            events: events
        )
        return { config, handler in
            try await withConnectRetries {
                () async throws(ConnectionError) -> Session in
                try await provider(config, handler)
            }
        }
    }

    package var supervisor: SessionSupervisor {
        get async throws {
            if let _supervisor {
                return _supervisor
            }

            let config = try config

            let supervisor = SessionSupervisor(
                domain: domain,
                openSession: try await sessionProvider(),
                xpc: NoopXPCBroker(),
                ext: NoopExtensionController(),
                onStatusChange: { _ in }
            )

            try await supervisor.connect(config: config)

            self._supervisor = supervisor
            return supervisor
        }
    }

    package func ready() async throws {
        try await connection?.ready()
    }

    package func pollAll() async throws {
        try await supervisor.withSession { try await $0.pollAll() }
    }

    package var client: CoreClient {
        get async throws {
            if let _client {
                return _client
            }

            let (client, connection) = try await attachClient()
            self.connection = connection
            try await connection.ready()

            var folders: [NSFileProviderItemIdentifier] = [.rootContainer]
            while !folders.isEmpty {
                let folder = folders.removeFirst()
                let items = try await client.list(for: folder)
                for item in items {
                    if item.kind == .folder,
                        let flags = item.flags,
                        flags.contains(.executable)
                    {
                        folders.append(item.id)
                    }
                }
            }

            try await connection.detach()

            self._client = client
            return client
        }
    }

    package func attachClient() async throws -> (CoreClient, NSXPCConnection) {
        let service = CoreService(supervisor: try await supervisor)
        let client = CoreClient(domain: domain, groupUrl: group)

        let connection = NSXPCConnection(
            listenerEndpoint: try client.makeListenerEndpoint()
        )
        connection.exportedInterface = NSXPCInterface(with: CoreXPC.self)
        connection.exportedObject = service
        connection.remoteObjectInterface = NSXPCInterface(with: ExtXPC.self)
        connection.resume()

        try await connection.attach()
        return (client, connection)
    }

}

extension TestSandbox {
    package func url(for path: String = "", in location: Location) -> URL {
        let base =
            switch location {
            case .local: local
            case .group: group
            }
        return path.isEmpty ? base : base.appending(path: path)
    }

    package func setPermissions(
        _ permissions: mode_t,
        of path: String,
        in location: Location
    ) throws {
        try FileManager.default.setAttributes(
            [.posixPermissions: permissions],
            ofItemAtPath: url(for: path, in: location).path()
        )
    }

    @discardableResult
    package func createFolder(
        at path: String,
        in location: Location
    ) throws -> URL {
        let folder = url(for: path, in: location)
        try FileManager.default.createDirectory(
            at: folder,
            withIntermediateDirectories: true
        )
        return folder
    }

    @discardableResult
    package func createSymlink(
        at path: String,
        in location: Location,
        target: String
    ) throws -> URL {
        let link = url(for: path, in: location)
        try createParent(of: link)
        try FileManager.default.createSymbolicLink(
            atPath: link.path(),
            withDestinationPath: target
        )
        return link
    }

    @discardableResult
    package func createFile(
        at path: String,
        in location: Location,
        contents: String = "",
        modifyDate: Date? = nil
    ) throws -> URL {
        let file = url(for: path, in: location)
        try createParent(of: file)
        try Data(contents.utf8).write(to: file)
        if let modifyDate {
            try FileManager.default.setAttributes(
                [.modificationDate: modifyDate],
                ofItemAtPath: file.path()
            )
        }
        return file
    }

    private func createParent(of url: URL) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
    }
}

/// The files in the remote folder.
extension TestSandbox {
    package func exists(at path: String) async throws -> Bool {
        try await serverFiles.attributesIfExists(at: serverPath(path)) != nil
    }

    package func permissions(of path: String) async throws -> mode_t {
        try await #require(attributes(of: path).permissions) & 0o7777
    }

    package func modifyDate(of path: String) async throws -> Date {
        try await #require(attributes(of: path).modifyTime)
    }

    package func accessDate(of path: String) async throws -> Date {
        try await #require(attributes(of: path).accessTime)
    }

    private func attributes(of path: String) async throws -> SFTPAttributes {
        try await serverFiles.attributes(
            at: serverPath(path),
            followSymlinks: false
        )
    }

    package func target(of path: String) async throws -> String {
        try await serverFiles.symlinkTarget(at: serverPath(path))
    }

    package func contents(of path: String) async throws -> String {
        try await String(decoding: data(at: path), as: UTF8.self)
    }

    package func data(at path: String) async throws -> Data {
        try await serverFiles.withFile(
            at: serverPath(path),
            access: .readOnly
        ) { try await $0.read() }
    }

    package func names(in path: String) async throws -> [String] {
        try await serverFiles.withDirectory(at: serverPath(path)) { entries in
            var names: [String] = []
            for try await entry in entries { names.append(entry.name) }
            return names
        }
    }

    package func move(from src: String, to dest: String) async throws {
        try await serverFiles.move(from: serverPath(src), to: serverPath(dest))
    }

    package func removeItem(at path: String) async throws {
        let files = try await serverFiles
        let path = serverPath(path)
        guard let existing = try await files.attributesIfExists(at: path)
        else { return }
        if existing.type == .directory {
            try await files.removeDirectoryRecursively(at: path)
        } else {
            try await files.removeFile(at: path)
        }
    }

    package func touch(
        _ path: String,
        permissions: mode_t? = nil,
        modifyDate: Date? = nil
    ) async throws {
        guard permissions != nil || modifyDate != nil else { return }
        try await serverFiles.setAttributes(
            at: serverPath(path),
            followSymlinks: false,
            permissions: permissions,
            accessTime: modifyDate,
            modifyTime: modifyDate
        )
    }

    package func createFolder(
        at path: String,
        permissions: mode_t? = nil,
        modifyDate: Date? = nil
    ) async throws {
        try await withAncestors(of: path, modifyDate: modifyDate) {
            try await serverFiles.createDirectory(at: serverPath(path))
            try await touch(
                path,
                permissions: permissions,
                modifyDate: modifyDate
            )
        }
    }

    package func createSymlink(
        at path: String,
        target: String,
        modifyDate: Date? = nil
    ) async throws {
        try await withAncestors(of: path, modifyDate: modifyDate) {
            try await removeItem(at: path)
            try await serverFiles.createSymlink(
                to: target,
                at: serverPath(path)
            )
            try await touch(path, modifyDate: modifyDate)
        }
    }

    package func createFile(
        at path: String,
        contents: String = "",
        permissions: mode_t? = nil,
        modifyDate: Date? = nil
    ) async throws {
        try await createFile(
            at: path,
            data: Data(contents.utf8),
            permissions: permissions,
            modifyDate: modifyDate
        )
    }

    package func createFile(
        at path: String,
        data: Data,
        permissions: mode_t? = nil,
        modifyDate: Date? = nil
    ) async throws {
        try await withAncestors(of: path, modifyDate: modifyDate) {
            try await serverFiles.withFile(
                at: serverPath(path),
                access: .writeOnly,
                options: [.create, .truncate]
            ) { try await $0.write(contentsOf: data, at: 0) }
            try await touch(
                path,
                permissions: permissions,
                modifyDate: modifyDate
            )
        }
    }

    /// Creates the folders `path` needs, and dates them once `operation`, which
    /// changes their dates, is done.
    private func withAncestors(
        of path: String,
        modifyDate: Date?,
        perform operation: () async throws -> Void
    ) async throws {
        var missing: [String] = []
        var parent = (path as NSString).deletingLastPathComponent
        while !parent.isEmpty, try await !exists(at: parent) {
            missing.append(parent)
            parent = (parent as NSString).deletingLastPathComponent
        }
        for folder in missing.reversed() {
            try await serverFiles.createDirectory(at: serverPath(folder))
        }
        try await operation()
        for folder in missing {
            try await touch(folder, modifyDate: modifyDate)
        }
    }
}

private func mkdir(_ name: String, in root: URL) -> URL {
    let url = root.appending(path: name)
    try? FileManager.default.createDirectory(
        at: url,
        withIntermediateDirectories: true
    )
    return url
}
