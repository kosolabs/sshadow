import Common
import Foundation
import SwiftRussh

public enum OfflineReason: Equatable, Sendable {
    case disabled
    case paused
    case failed(ConnectionError)
    case xpcUnreachable(otherExtension: URL?)

    public var text: String {
        switch self {
        case .disabled:
            "The connection is disconnecting."
        case .paused:
            "The connection is paused. Resume it from the SSHadow menu."
        case .failed(.hostKeyChanged):
            "The server's host key changed. Open SSHadow to review it."
        case .failed:
            "The server is unreachable. Check your network connection."
        case .xpcUnreachable:
            "SSHadow can't connect to its extension. Open SSHadow for help."
        }
    }
}

public enum AgentStatus: Equatable, Sendable {
    /// Off, or still starting.
    case idle
    case running
    case unavailable
}

public enum ConnectionStatus: Equatable, Sendable {
    case offline(OfflineReason)
    case disconnecting(OfflineReason)
    case connecting
    case reconnecting(ConnectionError?, nextAttempt: Date?)
    case online(agent: AgentStatus)

    public var isOnline: Bool {
        if case .online = self { true } else { false }
    }
}
