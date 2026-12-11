import CoreKit
import Foundation

extension ConnectionError {
    var localizedMessage: LocalizedStringResource {
        switch self {
        case .unknownHost: "Unknown host"
        case .connectionRefused: "Connection refused"
        case .connectionTimedOut: "Connection timed out"
        case .hostUnreachable: "Host unreachable"
        case .connectionLost: "Connection lost"
        case .invalidPrivateKey: "Invalid private key"
        case .authenticationFailed: "Authentication failed"
        case .hostKeyChanged: "Host key changed"
        case .remotePathNotFound: "Remote path does not exist"
        case .remotePathNotDirectory: "Remote path is not a directory"
        case .cancelled: "Cancelled"
        case .unknown(_, _, let message): "Other: \(message)"
        }
    }

    var systemImage: String {
        switch self {
        case .invalidPrivateKey, .authenticationFailed:
            "lock.circle"
        case .hostKeyChanged:
            "exclamationmark.shield"
        case .unknownHost, .connectionRefused, .connectionTimedOut,
            .hostUnreachable, .connectionLost:
            "network.slash"
        case .remotePathNotFound, .remotePathNotDirectory:
            "questionmark.folder"
        case .cancelled, .unknown:
            "bolt.slash"
        }
    }
}
