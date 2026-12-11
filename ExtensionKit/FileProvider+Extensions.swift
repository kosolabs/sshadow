import Common
import FileProvider

private let logger = Logger(category: "FileProvider")

extension NSFileProviderItem {
    public var desc: String {
        var components: [String] = []
        components.append("id: \(id)")
        components.append("parentId: \(parentId)")
        components.append("filename: \(filename)")

        if let contentType = contentType {
            components.append("contentType: \(contentType)")
        }
        if let symlinkTargetPath = symlinkTargetPath ?? nil {
            components.append(
                "target: \(symlinkTargetPath)"
            )
        }
        if let typeAndCreator = typeAndCreator {
            if typeAndCreator.type != 0 || typeAndCreator.creator != 0 {
                components.append("typeAndCreator: \(typeAndCreator)")
            }
        }
        if let capabilities = capabilities {
            components.append("capabilities: \(capabilities)")
        }
        if let fileSystemFlags = fileSystemFlags {
            components.append("fileSystemFlags: \(fileSystemFlags)")
        }
        if let s = documentSize, let size = s {
            components.append("size: \(size)")
        }
        if let c = childItemCount, let children = c {
            components.append("children: \(children)")
        }
        if let ct = creationDate, let createTime = ct {
            components.append("createTime: \(createTime)")
        }
        if let mt = contentModificationDate, let modifyTime = mt {
            components.append("modifyTime: \(modifyTime)")
        }
        if let at = lastUsedDate, let accessTime = at {
            components.append("accessTime: \(accessTime)")
        }
        if let extendedAttributes = extendedAttributes {
            if !extendedAttributes.isEmpty {
                components.append("extendedAttributes: \(extendedAttributes)")
            }
        }
        if isUploaded == true {
            components.append("uploaded")
        }
        if isUploading == true {
            components.append("uploading")
        }
        if let e = uploadingError, let error = e {
            components.append("uploadingError: \(error)")
        }
        if isDownloaded == true {
            components.append("downloaded")
        }
        if isDownloading == true {
            components.append("downloading")
        }
        if let e = downloadingError, let error = e {
            components.append("downloadingError: \(error)")
        }
        if isMostRecentVersionDownloaded == true {
            components.append("mostRecentVersionDownloaded")
        }
        if isShared == true {
            components.append("shared")
        }
        if isSharedByCurrentUser == true {
            components.append("sharedByCurrentUser")
        }
        if let o = ownerNameComponents, let owner = o {
            components.append("owner: \(owner)")
        }
        if let e = mostRecentEditorNameComponents, let editor = e {
            components.append("editor: \(editor)")
        }
        if let ui = userInfo, let userInfo = ui {
            components.append("userInfo: \(userInfo)")
        }
        return "FPItem(\(components.joined(separator: ", ")))"
    }

    public var id: NSFileProviderItemIdentifier {
        itemIdentifier
    }

    public var parentId: NSFileProviderItemIdentifier {
        parentItemIdentifier
    }
}

public let allItemFields: [(NSFileProviderItemFields, String)] = [
    (.contents, "contents"),
    (.filename, "filename"),
    (.parentItemIdentifier, "parentItemIdentifier"),
    (.lastUsedDate, "lastUsedDate"),
    (.tagData, "tagData"),
    (.favoriteRank, "favoriteRank"),
    (.creationDate, "creationDate"),
    (.contentModificationDate, "contentModificationDate"),
    (.fileSystemFlags, "fileSystemFlags"),
    (.extendedAttributes, "extendedAttributes"),
    (.typeAndCreator, "typeAndCreator"),
]

extension NSFileProviderItemFields:
    @retroactive CustomStringConvertible
{
    public var description: String {
        var result: [String] = []
        result.append("rawValue: \(rawValue)")
        for (field, name) in allItemFields where self.contains(field) {
            result.append(name)
        }
        return "FPItemFields(\(result.joined(separator: ", ")))"
    }

    public static let nameFields: NSFileProviderItemFields = [
        .parentItemIdentifier, .filename,
    ]

    public static let attrFields: NSFileProviderItemFields = [
        .creationDate, .contentModificationDate, .lastUsedDate,
        .fileSystemFlags, .typeAndCreator,
    ]

    /// macOS keeps these on the local copy only while `FPItem` doesn't
    /// report them; reporting them would make the server the source of truth.
    public static let localFields: NSFileProviderItemFields = [
        .tagData, .extendedAttributes,
    ]

    public static let writeFields: NSFileProviderItemFields = [
        .contents
    ]

    public func intersects(with members: NSFileProviderItemFields) -> Bool {
        return !intersection(members).isEmpty
    }
}

extension NSFileProviderRequest {
    public override var description: String {
        var result = [String]()
        if let requestingExecutable {
            result.append("requestingExecutable: \(requestingExecutable)")
        }
        if isFileViewerRequest {
            result.append("isFileViewerRequest")
        }
        if isSystemRequest {
            result.append("isSystemRequest")
        }
        return "FPRequest(\(result.joined(separator: ", ")))"
    }
}

extension NSFileProviderFetchContentsOptions:
    @retroactive CustomStringConvertible
{
    public var description: String {
        var result = [String]()
        result.append("rawValue: \(rawValue)")
        if contains(.strictVersioning) {
            result.append("strictVersioning")
        }
        return "FPFetchContentsOptions(\(result.joined(separator: ", ")))"
    }
}

extension NSFileProviderCreateItemOptions:
    @retroactive CustomStringConvertible
{
    public var description: String {
        var result = [String]()
        result.append("rawValue: \(rawValue)")
        if contains(.mayAlreadyExist) {
            result.append("mayAlreadyExist")
        }
        if contains(.deletionConflicted) {
            result.append("deletionConflicted")
        }
        return "FPCreateItemOptions(\(result.joined(separator: ", ")))"
    }
}

extension NSFileProviderModifyItemOptions:
    @retroactive CustomStringConvertible
{
    public var description: String {
        var result = [String]()
        result.append("rawValue: \(rawValue)")
        if contains(.mayAlreadyExist) {
            result.append("mayAlreadyExist")
        }
        return "FPModifyItemOptions(\(result.joined(separator: ", ")))"
    }
}

extension NSFileProviderItemCapabilities:
    @retroactive CustomStringConvertible
{
    public var description: String {
        var result = [String]()
        result.append("rawValue: \(rawValue)")
        if contains(.allowsReading) {
            result.append("reading")
        }
        if contains(.allowsWriting) {
            result.append("writing")
        }
        if contains(.allowsReparenting) {
            result.append("reparenting")
        }
        if contains(.allowsRenaming) {
            result.append("renaming")
        }
        if contains(.allowsTrashing) {
            result.append("trashing")
        }
        if contains(.allowsDeleting) {
            result.append("deleting")
        }
        if contains(.allowsExcludingFromSync) {
            result.append("noSync")
        }
        return "FPItemCapabilities(\(result.joined(separator: ", ")))"
    }
}

extension NSFileProviderFileSystemFlags:
    @retroactive CustomStringConvertible
{
    public var description: String {
        var flags = [String]()
        flags.append("rawValue: \(rawValue)")
        if contains(.userExecutable) {
            flags.append("executable")
        }
        if contains(.userReadable) {
            flags.append("readable")
        }
        if contains(.userWritable) {
            flags.append("writable")
        }
        if contains(.hidden) {
            flags.append("hidden")
        }
        if contains(.pathExtensionHidden) {
            flags.append("pathExtensionHidden")
        }
        return "FPFileSystemFlags(\(flags.joined(separator: ", ")))"
    }

    public static let rwx: NSFileProviderFileSystemFlags = [
        .userExecutable, .userReadable, .userWritable,
    ]

    public static let rw: NSFileProviderFileSystemFlags = [
        .userReadable, .userWritable,
    ]

    public init(from flags: Item.Flags) {
        self = []
        if flags.contains(.executable) {
            self.insert(.userExecutable)
        }
        if flags.contains(.readable) {
            self.insert(.userReadable)
        }
        if flags.contains(.writable) {
            self.insert(.userWritable)
        }
    }
}

extension NSFileProviderSyncAnchor:
    @retroactive CustomStringConvertible
{
    public var description: String {
        "FPSyncAnchor(\(value))"
    }

    public init(_ value: UInt64) {
        self.init(rawValue: withUnsafeBytes(of: value) { Data($0) })
    }

    public var value: UInt64 {
        switch rawValue.count {
        case 0:
            return 0
        case MemoryLayout<UInt64>.size:
            return rawValue.withUnsafeBytes {
                $0.loadUnaligned(as: UInt64.self)
            }
        default:
            logger.fatal("Unexpected sync anchor: \(rawValue as NSData)")
        }
    }
}
