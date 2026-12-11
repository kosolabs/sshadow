import CoreKit
import Foundation

extension Event.Level {
    var title: LocalizedStringResource {
        switch self {
        case .info: "Info"
        case .notice: "Notice"
        case .warning: "Warning"
        case .error: "Error"
        }
    }
}

extension Event.Category {
    var title: LocalizedStringResource {
        switch self {
        case .connection: "Connection"
        case .sync: "Sync"
        case .file: "File"
        case .diagnostic: "Diagnostic"
        }
    }
}
