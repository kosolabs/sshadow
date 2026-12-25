import CoreKit
import Foundation
import SwiftRussh
import Testing

/// The server from ci_scripts/linux_test_server, which `just test` and CI start.
package enum TestServer {
    package static let host = "127.0.0.1"
    package static let port: UInt16 = 2249
    package static let user = "test"

    package static var hostKey: SSHHostKey {
        get throws {
            let key = try contents(of: "linux_test_server_host_key.pub")
            return try #require(
                SSHHostKey(key.trimmingCharacters(in: .whitespacesAndNewlines))
            )
        }
    }

    package static var privateKey: String {
        get throws { try contents(of: "id_ed25519") }
    }

    private static func contents(of resource: String) throws -> String {
        let url = try #require(
            Bundle(for: TestSandbox.self)
                .url(forResource: resource, withExtension: nil)
        )
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// Every sandbox shares this connection. The tests all run at once, and the
    /// server runs out of memory if each opens another.
    static let files = Task {
        let auth = try SSHAuthMethod.privateKey(
            contents: privateKey,
            passphrase: nil
        )
        let expectedKey = try hostKey
        return try await withConnectRetries {
            () async throws(ConnectionError) -> SFTPClient in
            do {
                return try await SSHClient.connect(
                    host: host,
                    port: port,
                    user: user,
                    auth: auth,
                    hostKey: .expecting(expectedKey),
                    timeout: .seconds(60)
                ).sftp()
            } catch {
                throw ConnectionError(from: error)
            }
        }
    }
}
