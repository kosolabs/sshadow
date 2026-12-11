import Common
import CoreKit
import SwiftUI

struct RichMenuProfileToggle: View {
    @Environment(Connections.self) private var connections
    @Environment(FinderApproval.self) private var approval
    @Environment(ConnectionsNavigation.self) private var connectionsNavigation
    @Environment(\.openWindow) private var openWindow

    let config: ConnectionConfigModel

    @State private var isHovered = false
    @State private var folderUrl: URL?

    private var enabled: Binding<Bool> {
        Binding<Bool>(
            get: { config.isEnabled() },
            set: { config.setEnabled($0) }
        )
    }

    private var status: ConnectionStatus {
        connections.status(for: config.id)
    }

    private var isFailed: Bool {
        switch status {
        case .offline(.failed), .offline(.xpcUnreachable):
            true
        default: false
        }
    }

    var body: some View {
        VStack(alignment: .leading) {
            HStack(spacing: 8) {
                ConnectionStatusButton(config: config, status: status)

                HStack {
                    ConnectionLabel(config: config)

                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    config.isEnabled() ? openInFinder() : editConnection()
                }
                .help(
                    config.isEnabled() ? "Show in Finder" : "Edit Connection"
                )
                .draggable(ifAvailable: folderUrl.map(\.shellEscapedPath))

                Toggle(isOn: enabled) {}
                    .toggleStyle(.switch)
                    .disabled(connections.isBusy(id: config.id))
            }

            switch status {
            case .reconnecting, .offline(.failed):
                ConnectionStatusText(status: status)
                    .font(.caption)
                    .padding(.leading, 28)
            case .offline(.xpcUnreachable(let otherExtension)):
                HStack(spacing: 4) {
                    ConnectionStatusText(status: status)
                    Button("How to Fix…") {
                        showFix(otherExtension: otherExtension)
                    }
                    .buttonStyle(.link)
                }
                .font(.caption)
                .padding(.leading, 28)
            case .online where approval.isPending(id: config.id):
                HStack(spacing: 4) {
                    FinderApprovalLabel()
                    Button("Show in Finder", action: openInFinder)
                        .buttonStyle(.link)
                }
                .font(.caption)
                .padding(.leading, 28)
            default:
                EmptyView()
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .menuHighlight(isHovered)
        .onHover { isHovered = $0 }
        .contextMenu {
            Button("Show in Finder", action: openInFinder)
                .disabled(folderUrl == nil)
            Button("Edit Connection…", action: editConnection)

            Divider()

            if let action = ConnectionStatusAction(
                config: config,
                status: status
            ) {
                Button {
                    Task { await action.perform() }
                } label: {
                    Text(action.title)
                }
            }
            if case .offline(.xpcUnreachable(let otherExtension)) = status {
                Button("How to Fix…") {
                    showFix(otherExtension: otherExtension)
                }
            }
            Button("Clear Status") {
                Task { await config.clearFailure() }
            }
            .disabled(!isFailed)
            Button("Check for Remote Changes") {
                Task { await config.poll() }
            }
            .disabled(status != .online)

            Divider()

            Button("Copy SSH Command") {
                NSPasteboard.general.copy(config.sshCommand)
            }
            .disabled(config.host.isEmpty)
            Button("Copy Path") {
                if let folderUrl {
                    NSPasteboard.general.copy(
                        folderUrl.path(percentEncoded: false)
                    )
                }
            }
            .disabled(folderUrl == nil)
        }
        .task(id: config.isEnabled()) {
            folderUrl = await config.resolveFolderUrl()
        }
    }

    private func openInFinder() {
        guard let folderUrl else { return }
        NSApp.dismissMenuBarExtra()
        NSWorkspace.shared.activateFileViewerSelecting([folderUrl])
    }

    private func editConnection() {
        NSApp.dismissMenuBarExtra()
        connectionsNavigation.selectedConfig = config
        openWindow.inFront(id: "connections")
    }

    private func showFix(otherExtension: URL?) {
        NSApp.dismissMenuBarExtra()
        openWindow.inFront(
            id: "unreachable",
            value: UnreachableFix(
                otherExtension: otherExtension,
                home: .userHome
            )
        )
    }
}
