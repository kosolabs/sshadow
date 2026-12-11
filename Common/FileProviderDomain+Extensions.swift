import FileProvider

private let logger = Logger(category: "Domain")

extension NSFileProviderDomain {
    public convenience init(id: UUID, displayName: String) {
        self.init(
            identifier: NSFileProviderDomainIdentifier(id.uuidString),
            displayName: displayName
        )
    }

    public var id: UUID {
        guard let domainId = UUID(uuidString: identifier.rawValue) else {
            logger.fatal("Invalid domain id: \(identifier.rawValue)")
        }
        return domainId
    }

    public var manager: NSFileProviderManager {
        get throws {
            guard let manager = NSFileProviderManager(for: self) else {
                logger.error("Failed to get file provider manager")
                throw NSFileProviderError(.providerNotFound)
            }
            return manager
        }
    }

    public var service: NSFileProviderService {
        get async throws {
            guard
                let service = try await manager.service(
                    named: SSHadow.extensionServiceName,
                    for: .rootContainer
                )
            else {
                logger.error("Failed to get file provider service")
                throw NSFileProviderError(.providerNotFound)
            }
            return service
        }
    }

    public static func all() async -> [NSFileProviderDomain] {
        do {
            return try await NSFileProviderManager.domains()
        } catch {
            logger.error("Failed to list domains: \(error)")
            return []
        }
    }

    /// Returns the folder macOS moved files to that weren't on the server, if
    /// there were any.
    public func remove() async -> URL? {
        do {
            let kept = try await NSFileProviderManager.remove(
                self,
                mode: .preserveDirtyUserData
            )
            logger.notice("Domain removed: \(self)")
            // macOS returns a location even when it didn't keep anything.
            guard let kept, FileManager.default.fileExists(atPath: kept.path)
            else { return nil }
            logger.notice(
                "Kept unsynced files: \(kept.path(percentEncoded: false))"
            )
            return kept
        } catch {
            logger.error("Failed to remove domain \(self): \(error)")
            return nil
        }
    }

    public func suspend(
        reason: String,
        options: NSFileProviderManager.DisconnectionOptions
    ) async {
        do {
            try await manager.disconnect(reason: reason, options: options)
            logger.notice("Sync suspended: \(self): \"\(reason)\"")
        } catch {
            logger.error("Failed to suspend \(self): \(error)")
        }
    }

    public func resume() async {
        do {
            try await manager.reconnect()
            logger.notice("Sync resumed: \(self)")
        } catch {
            logger.error("Failed to resume \(self): \(error)")
        }
    }

    public func signalChanges() {
        Task {
            do {
                try await manager.signalEnumerator(for: .workingSet)
            } catch {
                logger.error("Failed to signal changes \(self): \(error)")
            }
        }
    }

    public func retryUnreachable() {
        Task {
            do {
                try await manager.signalErrorResolved(
                    NSFileProviderError(.serverUnreachable)
                )
                logger.info("Retrying unreachable items: \(self)")
            } catch {
                logger.error(
                    "Failed to retry unreachable items for \(self): \(error)"
                )
            }
        }
    }

    public func retryIgnored() {
        Task {
            do {
                try await manager.signalErrorResolved(
                    NSFileProviderError(.excludedFromSync)
                )
                logger.info("Retrying ignored items: \(self)")
            } catch {
                logger.error(
                    "Failed to retry ignored items for \(self): \(error)"
                )
            }
        }
    }

    public override var description: String {
        var fields = [
            "identifier: \(identifier.rawValue)",
            "displayName: \(displayName)",
        ]
        if userEnabled { fields.append("enabled") }
        if isDisconnected { fields.append("disconnected") }
        if isReplicated { fields.append("replicated") }
        if supportsSyncingTrash { fields.append("syncTrash") }
        if !(userInfo?.isEmpty ?? true) { fields.append("userInfo") }
        return "NSFileProviderDomain(\(fields.joined(separator: ", ")))"
    }
}
