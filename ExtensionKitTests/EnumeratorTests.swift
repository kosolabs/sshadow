import Common
import FileProvider
import Synchronization
import TestKit
import Testing

@testable import CoreKit
@testable import ExtensionKit

extension TestSandbox {
    fileprivate func getEnumerator(
        for name: String
    ) async throws -> Enumerator {
        let client = try await client
        let itemId = try await client.child(name: name)
        return Enumerator(client: client, itemIdentifier: itemId)
    }

    fileprivate func getEnumerator(
        for itemId: NSFileProviderItemIdentifier
    ) async throws -> Enumerator {
        let client = try await client
        return Enumerator(client: client, itemIdentifier: itemId)
    }

    fileprivate func reconcileWatchedUntilUpdated() async throws -> [String] {
        let deadline = ContinuousClock.now + .seconds(5)
        while ContinuousClock.now < deadline {
            let changes = try await supervisor.withSession {
                try await $0.reconcileWatched()
            }
            let names = changes.compactMap { change -> String? in
                guard case .update(let item) = change else { return nil }
                return item.name
            }
            if !names.isEmpty { return names }
            try await Task.sleep(for: .milliseconds(10))
        }
        return []
    }
}

extension Enumerator {
    fileprivate func enumerateItems() async throws -> (
        items: [any NSFileProviderItemProtocol], nextPage: NSFileProviderPage?
    ) {
        let items = Mutex<[any NSFileProviderItemProtocol]>([])
        let next = try await enumerateItems(
            startingAt: NSFileProviderPage.initialPageSortedByName
                as NSFileProviderPage
        ) { batch in
            items.withLock { items in items.append(contentsOf: batch) }
        }
        return (items.withLock { items in items }, next)
    }

    fileprivate func enumerateChanges(
        from anchor: NSFileProviderSyncAnchor
    ) async -> Result<[String], any Error> {
        await withCheckedContinuation { continuation in
            enumerateChanges(
                for: ChangeObserver { continuation.resume(returning: $0) },
                from: anchor
            )
        }
    }

    fileprivate func currentSyncAnchor() async -> NSFileProviderSyncAnchor? {
        await withCheckedContinuation { continuation in
            currentSyncAnchor { anchor in
                continuation.resume(returning: anchor)
            }
        }
    }
}

struct EnumeratorTests {
    @Test func enumerateFolderReturnsChildren() async throws {
        // ls enumerator-list
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: "enumerator-list/a.txt")
        try await sandbox.createFile(at: "enumerator-list/b.txt")
        try await sandbox.createFolder(at: "enumerator-list/sub")
        let enumerator = try await sandbox.getEnumerator(for: "enumerator-list")

        // Enumerate <id>
        let (items, nextPage) = try await enumerator.enumerateItems()
        let names = Set(items.map(\.filename))

        #expect(names == ["a.txt", "b.txt", "sub"])
        #expect(nextPage == nil)
    }

    @Test func enumerateEmptyFolderReturnsNothing() async throws {
        // ls enumerator-empty
        let sandbox = try await TestSandbox()
        try await sandbox.createFolder(at: "enumerator-empty")
        let enumerator = try await sandbox.getEnumerator(
            for: "enumerator-empty"
        )

        // Enumerate <id>
        let (items, nextPage) = try await enumerator.enumerateItems()

        #expect(items.isEmpty)
        #expect(nextPage == nil)
    }

    @Test func enumerateWorkingSetReturnsNothing() async throws {
        let sandbox = try await TestSandbox()
        let enumerator = try await sandbox.getEnumerator(for: .workingSet)

        // Enumerate .workingSet
        let (items, nextPage) = try await enumerator.enumerateItems()

        #expect(items.isEmpty)
        #expect(nextPage == nil)
    }

    @Test func enumerateTrashContainerWhenAbsentReturnsNothing() async throws {
        // ls .Trash
        let sandbox = try await TestSandbox()
        let enumerator = try await sandbox.getEnumerator(for: .trashContainer)

        // Enumerate .trashContainer
        let (items, nextPage) = try await enumerator.enumerateItems()

        #expect(items.isEmpty)
        #expect(nextPage == nil)
    }

    @Test func enumerateTrashContainerReturnsChildren() async throws {
        // ls .Trash
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: ".sshadow/trash/trashed.txt")
        let enumerator = try await sandbox.getEnumerator(for: .trashContainer)

        // Enumerate .trashContainer
        let (items, nextPage) = try await enumerator.enumerateItems()
        let names = items.map(\.filename)

        #expect(names == ["trashed.txt"])
        #expect(nextPage == nil)
    }

    @Test func sshadowContainerIsHiddenFromRootEnumeration() async throws {
        // ls
        let sandbox = try await TestSandbox()
        try await sandbox.createFile(at: ".sshadow/trash/trashed.txt")
        let enumerator = try await sandbox.getEnumerator(for: .rootContainer)

        // Enumerate .rootContainer
        let (items, _) = try await enumerator.enumerateItems()

        #expect(items.isEmpty)
    }

    @Test func currentSyncAnchorReflectsCoreState() async throws {
        let sandbox = try await TestSandbox()
        let enumerator = try await Enumerator(
            client: sandbox.client,
            itemIdentifier: .rootContainer
        )

        let initial = try #require(await enumerator.currentSyncAnchor())
        #expect(initial.value == 0)

        // touch new.txt
        try await sandbox.createFolder(at: "new.txt")
        try await sandbox.pollAll()

        let advanced = try #require(await enumerator.currentSyncAnchor())
        #expect(advanced.value > initial.value)
    }

    @Test func emptyAnchorEnumeratesChangesFromStart() async throws {
        let sandbox = try await TestSandbox()
        let enumerator = try await sandbox.getEnumerator(for: .workingSet)
        try await sandbox.createFolder(at: "new")
        try await sandbox.pollAll()

        let updated = try await enumerator.enumerateChanges(
            from: NSFileProviderSyncAnchor(rawValue: Data())
        ).get()

        #expect(updated == ["new"])
    }

    @Test func folderStaysWatchedUntilLastEnumeratorInvalidates()
        async throws
    {
        let sandbox = try await TestSandbox()
        try await sandbox.createFolder(at: "watched")
        let first = try await sandbox.getEnumerator(for: "watched")
        let second = try await sandbox.getEnumerator(for: "watched")
        first.invalidate()

        try await sandbox.createFile(at: "watched/new.txt")
        let updated = try await sandbox.reconcileWatchedUntilUpdated()

        #expect(updated == ["new.txt"])
        second.invalidate()
    }

    @Test func readyResendsWatchedFolders() async throws {
        let sandbox = try await TestSandbox()
        try await sandbox.createFolder(at: "watched")
        let enumerator = try await sandbox.getEnumerator(for: "watched")
        try await sandbox.createFile(at: "watched/first.txt")
        _ = try await sandbox.reconcileWatchedUntilUpdated()
        try await sandbox.supervisor.withSession { await $0.setWatched([]) }

        try await sandbox.ready()
        try await sandbox.createFile(at: "watched/second.txt")
        let updated = try await sandbox.reconcileWatchedUntilUpdated()

        #expect(updated == ["second.txt"])
        enumerator.invalidate()
    }
}

private final class ChangeObserver: NSObject, NSFileProviderChangeObserver,
    Sendable
{
    private let updated = Mutex<[String]>([])
    private let finished: @Sendable (Result<[String], any Error>) -> Void

    init(
        finished: @escaping @Sendable (Result<[String], any Error>) -> Void
    ) {
        self.finished = finished
    }

    func didUpdate(_ updatedItems: [any NSFileProviderItemProtocol]) {
        updated.withLock { $0.append(contentsOf: updatedItems.map(\.filename)) }
    }

    func didDeleteItems(
        withIdentifiers deletedItemIdentifiers: [NSFileProviderItemIdentifier]
    ) {}

    func finishEnumeratingChanges(
        upTo anchor: NSFileProviderSyncAnchor,
        moreComing: Bool
    ) {
        finished(.success(updated.withLock { $0 }))
    }

    func finishEnumeratingWithError(_ error: any Error) {
        finished(.failure(error))
    }
}
