import Foundation

/// Semantic status color role. Kept free of SwiftUI so it can be unit-tested and mapped to
/// a concrete `Color` only at the view layer.
enum StatusTone: Equatable {
    case connected
    case connecting
    case idle
    case unknown
    case error
}

/// Pure mapping from a `TunnelPhase` to user-facing status text, symbols, tone, and available
/// actions. Contains no UI or process logic so it can be exercised directly in tests.
struct TunnelStatusPresentation: Equatable {
    let phase: TunnelPhase
    let connectedProfileName: String?

    init(phase: TunnelPhase, connectedProfileName: String? = nil) {
        self.phase = phase
        self.connectedProfileName = connectedProfileName
    }

    /// SF Symbol used for the menu bar icon and the status header.
    var symbolName: String {
        switch phase {
        case .unknown:
            return "questionmark.circle"
        case .disconnected:
            return "lock.open"
        case .connecting:
            return "arrow.trianglehead.2.clockwise.rotate.90.circle"
        case .connected:
            return "lock.fill"
        }
    }

    var tone: StatusTone {
        switch phase {
        case .unknown:
            return .unknown
        case .disconnected:
            return .idle
        case .connecting:
            return .connecting
        case .connected:
            return .connected
        }
    }

    var headline: String {
        switch phase {
        case .unknown:
            return "Checking VPN…"
        case .disconnected:
            return "Disconnected"
        case .connecting:
            return "Connecting…"
        case .connected:
            return "Connected"
        }
    }

    /// Secondary line shown under the headline (the connected gateway when known).
    var detail: String? {
        guard phase == .connected, let name = connectedProfileName, !name.isEmpty else {
            return nil
        }
        return name
    }

    /// Combined string for VoiceOver so state is never conveyed by color alone.
    var accessibilityValue: String {
        guard let detail else { return headline }
        return "\(headline), \(detail)"
    }

    var canConnect: Bool { phase == .disconnected }

    var canDisconnect: Bool { phase == .connected || phase == .connecting }
}
