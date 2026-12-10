import Common
import Foundation
import SwiftRussh

@MainActor
@Observable
public final class Connections {
    typealias HostKeyFetch = Task<Result<SSHHostKey, ConnectionError>, Never>

    nonisolated public static let shared: Connections = Connections()

    private var statuses: [UUID: ConnectionStatus] = [:]
    private var hostKeyChecks: [UUID: ConnectionStatus] = [:]
    private var hostKeyFetches: [UUID: HostKeyFetch] = [:]

    nonisolated public init() {}

    public func status(for id: UUID) -> ConnectionStatus {
        hostKeyChecks[id] ?? statuses[id] ?? .offline(.disabled)
    }

    /// Shows the connection as connecting until `endHostKeyCheck`, which also
    /// stops a `fetch` that's still running.
    func checkHostKey(
        id: UUID,
        fetch: @escaping @Sendable () async throws(ConnectionError) -> SSHHostKey
    ) async throws(ConnectionError) -> SSHHostKey {
        let task = HostKeyFetch {
            do throws(ConnectionError) {
                return .success(try await fetch())
            } catch {
                return .failure(error)
            }
        }
        hostKeyChecks[id] = .connecting
        hostKeyFetches[id] = task
        let result = await task.value
        guard hostKeyFetches[id] == task else { throw .cancelled }
        hostKeyFetches[id] = nil
        if case .failure(let error) = result {
            hostKeyChecks[id] = .offline(.failed(error))
        }
        return try result.get()
    }

    func endHostKeyCheck(id: UUID) {
        hostKeyFetches.removeValue(forKey: id)?.cancel()
        hostKeyChecks[id] = nil
    }

    nonisolated func update(_ status: ConnectionStatus, for id: UUID) {
        Task { @MainActor in
            self.statuses[id] = status
        }
    }

    public func isBusy(id: UUID) -> Bool {
        switch status(for: id) {
        case .connecting, .disconnecting:
            return true
        default:
            return false
        }
    }

    public func isOffline(id: UUID) -> Bool {
        if case .offline = status(for: id) { true } else { false }
    }
}
