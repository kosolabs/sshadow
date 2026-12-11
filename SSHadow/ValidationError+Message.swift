import CoreKit
import Foundation

extension ConnectionConfig.ValidationError {
    var message: LocalizedStringResource {
        switch self {
        case .hostMissing:
            "Hostname is required."
        case .passwordMissing:
            "Password is required."
        case .privateKeyMissing:
            "Private key is required."
        case .privateKeyUnreadable:
            "The selected file isn't a readable private key."
        case .passphraseRequired:
            "This private key requires a passphrase."
        case .privateKeyInvalid:
            "Private key is invalid or the passphrase is incorrect."
        case .ignoreFilenameInvalid:
            "Ignore file names can't be empty or contain slashes."
        case .hostKeyUnknown:
            "The server's host key hasn't been checked yet."
        }
    }

    var isMissingInput: Bool {
        switch self {
        case .hostMissing, .passwordMissing, .privateKeyMissing,
            .passphraseRequired:
            true
        case .privateKeyUnreadable, .privateKeyInvalid,
            .ignoreFilenameInvalid, .hostKeyUnknown:
            false
        }
    }
}
