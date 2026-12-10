import Common
import FileProvider
import Foundation
import SwiftData

extension Item {
    init(from item: ItemModel) {
        self.init(
            id: item.rawId,
            parentId: item.parent?.rawId,
            name: item.name,
            kind: item.kind,
            size: item.size,
            flags: item.flags,
            accessTime: item.accessTime,
            modifyTime: item.modifyTime,
            createTime: item.createTime,
            revision: item.revision,
            enumeratedAt: item.enumeratedAt
        )
    }
}

@Model
class ItemModel {
    @Attribute(.unique) var rawId: String
    var name: String
    var kind: Item.Kind
    var size: UInt64?
    var flags: Item.Flags?
    var accessTime: Date?
    var modifyTime: Date?
    var createTime: Date?
    var revision = 0
    var enumeratedAt: Date?

    @Relationship(deleteRule: .cascade, inverse: \ItemModel.parent)
    var children: [ItemModel] = []

    @Relationship
    var parent: ItemModel?

    init(
        id: NSFileProviderItemIdentifier =
            NSFileProviderItemIdentifier(UUID().uuidString),
        parent: ItemModel? = nil,
        name: String,
        kind: Item.Kind = .folder,
        size: UInt64? = nil,
        flags: Item.Flags? = nil,
        accessTime: Date? = nil,
        modifyTime: Date? = nil,
        createTime: Date? = nil,
        enumeratedAt: Date? = nil
    ) {
        self.rawId = id.rawValue
        self.parent = parent
        self.name = name
        self.kind = kind
        self.size = size
        self.flags = flags
        self.accessTime = accessTime
        self.modifyTime = modifyTime
        self.createTime = createTime
        self.enumeratedAt = enumeratedAt
    }

    var id: NSFileProviderItemIdentifier {
        NSFileProviderItemIdentifier(rawId)
    }

    func child(named: String) -> ItemModel? {
        children.first(where: { $0.name == named })
    }
}

extension ItemModel {
    convenience init(from sshItem: SSHItem) {
        self.init(
            name: sshItem.name,
            kind: sshItem.kind,
            size: sshItem.size,
            flags: sshItem.flags,
            accessTime: sshItem.accessTime?.truncate(),
            modifyTime: sshItem.modifyTime?.truncate(),
            createTime: sshItem.createTime?.truncate()
        )
    }

    func update(from sshItem: SSHItem) {
        let modifyTime = sshItem.modifyTime?.truncate()
        if size != sshItem.size || self.modifyTime != modifyTime {
            revision += 1
        }
        set(\.kind, to: sshItem.kind)
        set(\.size, to: sshItem.size)
        set(\.flags, to: sshItem.flags)
        set(\.accessTime, to: sshItem.accessTime?.truncate())
        set(\.modifyTime, to: modifyTime)
        set(\.createTime, to: sshItem.createTime?.truncate())
    }

    // SwiftData saves a row on any assignment, even of an equal value.
    private func set<Value: Equatable>(
        _ keyPath: ReferenceWritableKeyPath<ItemModel, Value>,
        to value: Value
    ) {
        if self[keyPath: keyPath] != value {
            self[keyPath: keyPath] = value
        }
    }
}
