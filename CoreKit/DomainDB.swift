import Common
import FileProvider
import Foundation
import SwiftData

private let logger = Logger(category: "DomainDB")

@ModelActor
actor DomainDB {
    private static let factory = Factory()

    /// Increases whenever `enumeratedFolders` may have changed.
    private(set) var foldersRevision = 0

    private actor Factory {
        func open(config: ModelConfiguration) async throws -> DomainDB {
            let db = try DomainDB(
                modelContainer: ModelContainer(
                    for: Schema([ItemModel.self]),
                    configurations: config
                )
            )
            try await db.configure()
            return db
        }
    }

    static func open(domainId: UUID) async throws -> DomainDB {
        try await open(config: ModelConfiguration(url: url(for: domainId)))
    }

    static func open(config: ModelConfiguration) async throws -> DomainDB {
        try await factory.open(config: config)
    }

    static func delete(id: UUID) {
        let basePath = url(for: id).path

        for suffix in ["", "-shm", "-wal"] {
            let path = basePath + suffix
            if FileManager.default.fileExists(atPath: path) {
                do {
                    try FileManager.default.removeItem(atPath: path)
                } catch {
                    logger.error("Failed to remove file: \(path)")
                }
            }
        }
    }

    private static func url(for id: UUID) -> URL {
        SSHadow.groupUrl.appendingPathComponent(
            "DomainDB-\(id.uuidString).store"
        )
    }

    private func configure() throws {
        try upsert(
            ItemModel(
                id: .rootContainer,
                name: ""
            )
        )
        try upsert(
            ItemModel(
                id: .trashContainer,
                name: ".sshadow/trash"
            )
        )
    }

    func item(for id: NSFileProviderItemIdentifier) throws -> Item {
        return try Item(from: model(for: id))
    }

    func name(of id: NSFileProviderItemIdentifier) throws -> String {
        try model(for: id).name
    }

    func children(of id: NSFileProviderItemIdentifier) throws -> [Item] {
        try model(for: id).children.map { Item(from: $0) }
    }

    func child(
        of parentId: NSFileProviderItemIdentifier = .rootContainer,
        name: String
    ) throws -> Item {
        let parent = try model(for: parentId)
        if let child = parent.child(named: name) {
            return Item(from: child)
        }
        throw CoreError.itemNotFound
    }

    func parent(of id: NSFileProviderItemIdentifier) throws -> Item {
        if let parent = try model(for: id).parent {
            return Item(from: parent)
        }
        throw CoreError.itemNotFound
    }

    func path(for id: NSFileProviderItemIdentifier) throws -> String {
        try sequence(first: model(for: id), next: \.parent)
            .prefix(while: { $0.id != .rootContainer })
            .map(\.name)
            .reversed()
            .joined(separator: "/")
    }

    func path(
        for name: String,
        in parentId: NSFileProviderItemIdentifier
    ) throws -> String {
        let parentPath = try path(for: parentId)
        return [parentPath, name].filter { !$0.isEmpty }.joined(separator: "/")
    }

    func move(
        _ id: NSFileProviderItemIdentifier,
        toParent parentId: NSFileProviderItemIdentifier,
        name newName: String
    ) throws {
        let item = try model(for: id)
        foldersChange(with: item)
        item.parent = try model(for: parentId)
        item.name = newName

        // Renaming a directory can turn it into a package or back. Either
        // way its recorded children no longer apply.
        if item.kind == .folder || item.kind == .package {
            let kind = Item.Kind(directoryNamed: newName)
            if kind != item.kind {
                item.kind = kind
                item.enumeratedAt = nil
                for child in item.children {
                    modelContext.delete(child)
                }
            }
        }
        try modelContext.save()
    }

    func remove(_ id: NSFileProviderItemIdentifier) throws {
        try remove([id])
    }

    func remove(_ ids: [NSFileProviderItemIdentifier]) throws {
        for item in try ids.map(model) {
            foldersChange(with: item)
            modelContext.delete(item)
        }
        try modelContext.save()
    }

    func setAttributes(
        for id: NSFileProviderItemIdentifier,
        flags: Item.Flags? = nil,
        accessTime: Date? = nil,
        modifyTime: Date? = nil
    ) throws {
        let item = try model(for: id)
        if let flags = flags {
            item.flags = flags
        }
        if let accessTime = accessTime {
            item.accessTime = accessTime.truncate()
        }
        if let modifyTime = modifyTime {
            item.modifyTime = modifyTime.truncate()
        }
        try modelContext.save()
    }

    func markContentChanged(_ id: NSFileProviderItemIdentifier) throws -> Item {
        let item = try model(for: id)
        item.revision += 1
        try modelContext.save()
        return Item(from: item)
    }

    func isEnumerated(_ id: NSFileProviderItemIdentifier) throws -> Bool {
        try model(for: id).enumeratedAt != nil
    }

    func markEnumerated(
        _ id: NSFileProviderItemIdentifier,
        at date: Date = Date()
    ) throws {
        let item = try model(for: id)
        item.enumeratedAt = date
        foldersChange(with: item)
        try modelContext.save()
    }

    /// The folders whose contents are known, by path.
    func enumeratedFolders() throws -> [String: NSFileProviderItemIdentifier] {
        let descriptor = FetchDescriptor<ItemModel>(
            predicate: #Predicate { $0.enumeratedAt != nil }
        )
        let folders = try modelContext.fetch(descriptor).filter { $0.kind == .folder }
        return try Dictionary(
            folders.map { (try path(for: $0.id), $0.id) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    private func foldersChange(with item: ItemModel) {
        if item.enumeratedAt != nil {
            foldersRevision += 1
        }
    }

    func refresh(
        _ id: NSFileProviderItemIdentifier,
        size: UInt64?,
        flags: Item.Flags?,
        accessTime: Date?,
        modifyTime: Date?,
        createTime: Date?
    ) throws {
        let item = try model(for: id)
        item.size = size
        item.flags = flags
        item.accessTime = accessTime?.truncate()
        item.modifyTime = modifyTime?.truncate()
        item.createTime = createTime?.truncate()
        try modelContext.save()
    }

    @discardableResult
    func upsert(
        parentId: NSFileProviderItemIdentifier = .rootContainer,
        name: String,
        kind: Item.Kind,
        size: UInt64? = nil,
        flags: Item.Flags? = nil,
        accessTime: Date? = nil,
        modifyTime: Date? = nil,
        createTime: Date? = nil
    ) throws -> Item {
        let sshItem = SSHItem(
            name: name,
            kind: kind,
            size: size,
            flags: flags,
            accessTime: accessTime,
            modifyTime: modifyTime,
            createTime: createTime
        )
        return try upsert(parentId: parentId, sshItems: [sshItem])[0]
    }

    /// Returns the stored items in the order of `sshItems`.
    @discardableResult
    func upsert(
        parentId: NSFileProviderItemIdentifier,
        sshItems: [SSHItem]
    ) throws -> [Item] {
        let parent = try model(for: parentId)
        var children = Dictionary(
            parent.children.map { ($0.name, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        var added: [ItemModel] = []

        let models = sshItems.map { sshItem in
            if let child = children[sshItem.name] {
                child.update(from: sshItem)
                return child
            }
            let child = ItemModel(from: sshItem)
            modelContext.insert(child)
            children[sshItem.name] = child
            added.append(child)
            return child
        }

        // Setting `parent` on each child instead rewrites the whole
        // relationship every time, which is quadratic in the folder's size.
        if !added.isEmpty {
            parent.children.append(contentsOf: added)
        }
        if modelContext.hasChanges {
            try modelContext.save()
        }
        return models.map { Item(from: $0) }
    }

    private func model(
        for id: NSFileProviderItemIdentifier
    ) throws -> ItemModel {
        let rawId = id.rawValue
        let descriptor = FetchDescriptor<ItemModel>(
            predicate: #Predicate { row in
                row.rawId == rawId
            }
        )
        if let model = try modelContext.fetch(descriptor).first {
            return model
        }
        throw CoreError.itemNotFound(id)
    }

    @discardableResult
    private func upsert(_ item: ItemModel) throws -> ItemModel {
        modelContext.insert(item)
        try modelContext.save()
        return item
    }
}

extension Date {
    func truncate() -> Date {
        Date(
            timeIntervalSince1970:
                self.timeIntervalSince1970.rounded(.towardZero)
        )
    }
}
