import Common
import FileProvider

private let logger = Logger(category: "FinderApproval")

/// macOS keeps a newly installed app's File Provider domains turned off until
/// the user clicks Enable in Finder. The connection to the server still works.
@MainActor
@Observable
public final class FinderApproval {
    nonisolated public static let shared = FinderApproval()

    private var pending: Set<UUID> = []

    nonisolated init() {}

    public func isPending(id: UUID) -> Bool {
        pending.contains(id)
    }

    public func monitor() async {
        await refresh()
        let changes = NotificationCenter.default
            .notifications(named: .fileProviderDomainDidChange)
            .map { _ in () }
        for await _ in changes {
            await refresh()
        }
    }

    public func refresh() async {
        let domains = await NSFileProviderDomain.all()
        let latest = Set(domains.filter { !$0.userEnabled }.map(\.id))
        guard latest != pending else { return }
        pending = latest
        logger.notice("Waiting for Enable in Finder: \(latest)")
    }
}
