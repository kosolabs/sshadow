import CoreKit
import SwiftUI

struct UnreachableView: View {
    @Environment(WindowActivationTracker.self) private var activation

    let fix: UnreachableFix

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("SSHadow Can't Connect to Its Extension")
                .font(.title3)
                .fontWeight(.semibold)

            switch fix.otherCopy {
            case .installed(_, let location):
                Text(
                    "The copy at \(location) is syncing your folders instead of this one, so SSHadow can't sync them."
                )
            case .translocated:
                Text(
                    "A copy opened from Downloads or a disk image is syncing your folders instead of this one, so SSHadow can't sync them."
                )
            case nil:
                Text("macOS didn't let SSHadow reach the part of it that syncs your files.")
            }

            FixStep(number: 1, text: "Run this command in Terminal:") {
                FixCommand(
                    command: fix.command,
                    note:
                        "This restarts the part of macOS that syncs files, which briefly interrupts apps like iCloud Drive."
                )
            }

            if let otherCopy = fix.otherCopy {
                FixStep(
                    number: 2,
                    text: "If you don't need the other copy, move it to the Trash."
                ) {
                    if case .installed(let app, _) = otherCopy {
                        Button("Show in Finder") {
                            NSWorkspace.shared.activateFileViewerSelecting([app])
                        }
                    }
                }
            }

            FixStep(
                number: fix.otherCopy == nil ? 2 : 3,
                text: "Resume the connection from the SSHadow menu."
            ) {}
        }
        .padding(24)
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { activation.retain() }
        .onDisappear { activation.release() }
    }
}

private struct FixStep<Content: View>: View {
    let number: Int
    let text: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(number).")
                .monospacedDigit()
            VStack(alignment: .leading, spacing: 8) {
                Text(text)
                content
            }
        }
    }
}

private struct FixCommand: View {
    let command: String
    let note: LocalizedStringKey

    @State private var isCopied = false

    var body: some View {
        Text(command)
            .font(.system(.callout, design: .monospaced))
            .textSelection(.enabled)
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 6))
        Text(note)
            .font(.caption)
            .foregroundStyle(.secondary)
        Button {
            NSPasteboard.general.copy(command)
            isCopied = true
        } label: {
            Label {
                Text("Copy Command")
            } icon: {
                ZStack {
                    Image(systemName: "doc.on.doc").opacity(isCopied ? 0 : 1)
                    Image(systemName: "checkmark").opacity(isCopied ? 1 : 0)
                }
            }
        }
        .task(id: isCopied) {
            guard isCopied else { return }
            try? await Task.sleep(for: .seconds(2))
            isCopied = false
        }
    }
}
