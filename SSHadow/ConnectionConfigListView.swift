import AppKit
import Common
import CoreKit
import Foundation
import SwiftData
import SwiftUI

struct ConnectionConfigListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(Connections.self) private var connections
    @Environment(ConnectionsNavigation.self) private var navigation
    @Query(sort: \ConnectionConfigModel.host) private var configs: [ConnectionConfigModel]

    @Binding var selection: ConnectionConfigModel?
    @State private var isConfirmingRemoval = false

    var body: some View {
        List(selection: $selection) {
            ForEach(configs) { config in
                HStack {
                    ConnectionStatusButton(
                        config: config,
                        status: connections.status(for: config.id)
                    )
                    .font(.system(size: 18))
                    .padding(.horizontal, 4)

                    ConnectionLabel(config: config)
                }
                .padding(.horizontal, 4)
                .tag(config)
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    navigation.addConnection(to: modelContext)
                } label: {
                    Label("Add Connection", systemImage: "plus")
                }
                .help("Add Connection")
            }

            if selection != nil {
                ToolbarItem(placement: .destructiveAction) {
                    Button(role: .destructive) {
                        isConfirmingRemoval = true
                    } label: {
                        Label("Remove Connection", systemImage: "trash")
                    }
                    .help("Remove Connection")
                }
            }
        }
        .alert(
            "Remove Connection?",
            isPresented: $isConfirmingRemoval,
            presenting: selection
        ) { config in
            Button("Remove", role: .destructive) { remove(config) }
            Button("Cancel", role: .cancel) {}
        } message: { config in
            Text(
                "“\(config.localizedDisplayName)” and its downloaded files will be removed from this Mac. Files that are only on this Mac, such as ignored files, will be moved to a folder and shown in Finder. Files on the server aren't affected."
            )
        }
    }

    private func remove(_ config: ConnectionConfigModel) {
        selection = nil
        Task {
            let keptFiles = await modelContext.delete(connectionConfig: config)
            NSWorkspace.shared.showKeptFiles(keptFiles)
        }
    }
}
