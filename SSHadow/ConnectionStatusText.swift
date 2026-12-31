import CoreKit
import SwiftUI

struct ConnectionStatusText: View {
    let status: ConnectionStatus

    var body: some View {
        switch status {
        case .offline(.disabled):
            Text("Disabled")
                .foregroundStyle(.secondary)
        case .offline(.paused):
            Text("Paused")
                .foregroundStyle(.secondary)
        case .offline(.failed(let error)):
            Text(error.localizedMessage)
                .foregroundStyle(.red)
        case .offline(.xpcUnreachable):
            Text("SSHadow can't connect to its extension")
                .foregroundStyle(.red)
        case .disconnecting:
            Text("Disconnecting…")
                .foregroundStyle(.secondary)
        case .connecting, .reconnecting(nil, _):
            Text("Connecting…")
                .foregroundStyle(.secondary)
        case .reconnecting(let error?, let nextAttempt):
            ReconnectingLabel(error: error, nextAttempt: nextAttempt)
                .foregroundStyle(.secondary)
        case .online(let agent):
            Text(agent == .unavailable ? "Connected, agent unavailable" : "Connected")
                .foregroundStyle(.connected(agent: agent))
        }
    }
}

private struct ReconnectingLabel: View {
    let error: ConnectionError
    let nextAttempt: Date?

    var body: some View {
        let reason = Text(error.localizedMessage)
        if let nextAttempt {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remaining = max(
                    0,
                    Int(
                        nextAttempt.timeIntervalSince(context.date).rounded(.up)
                    )
                )
                Text("\(reason). Reconnecting in \(remaining)s…")
            }
        } else {
            Text("\(reason). Reconnecting…")
        }
    }
}
