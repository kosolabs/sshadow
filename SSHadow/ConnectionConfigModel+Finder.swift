import AppKit
import Common
import CoreKit
import FileProvider

private let logger = Logger(category: "ConnectionConfigModel+Finder")

extension ConnectionConfigModel {
    func setEnabled(_ enabled: Bool) {
        Task {
            guard enabled else {
                await disable()
                return
            }
            await enable()
            await FinderApproval.shared.refresh()
            if FinderApproval.shared.isPending(id: id) {
                await showInFinder()
            }
        }
    }

    func showInFinder() async {
        guard let folderUrl = await resolveFolderUrl() else { return }
        NSWorkspace.shared.activateFileViewerSelecting([folderUrl])
    }

    func resolveFolderUrl() async -> URL? {
        guard isEnabled() else { return nil }
        do {
            return try await domain.manager.getUserVisibleURL(
                for: .rootContainer
            )
        } catch {
            logger.error("Failed to resolve URL for \(self): \(error)")
            return nil
        }
    }
}
