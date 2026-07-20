import Foundation

enum ServerProfile: String, CaseIterable, Identifiable {
    case dallas
    case denver

    static let defaultProfile: ServerProfile = .dallas

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dallas:
            return "Dallas"
        case .denver:
            return "Denver"
        }
    }

    /// FortiGate SSL VPN gateway hostname (matches FortiClient / `openfortivpn` config).
    var vpnHost: String {
        switch self {
        case .dallas:
            return "dalcorpvpn.intelepeer.com"
        case .denver:
            return "dencorpvpn.intelepeer.com"
        }
    }

    /// Gateway listen port (HTTPS / SSL VPN).
    static let vpnPort: Int = 10443

    /// Human-readable VPN stack; gateway is reached over TLS on `vpnPort`.
    var vpnProtocolSummary: String {
        "Fortinet SSL VPN (TLS over TCP)"
    }
}

@MainActor
final class ServerProfileStore: ObservableObject {
    @Published private(set) var selectedProfile: ServerProfile
    @Published private(set) var saveErrorMessage: String?

    static var selectionFileURL: URL {
        if let path = ProcessInfo.processInfo.environment["IPVPN_PROFILE_PATH"], !path.isEmpty {
            URL(fileURLWithPath: (path as NSString).expandingTildeInPath, isDirectory: false)
        } else {
            FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".config/intelepeer-vpn/profile", isDirectory: false)
        }
    }

    init() {
        let loadedProfile = Self.loadStoredProfile() ?? .defaultProfile
        selectedProfile = loadedProfile
        if Self.loadStoredProfile() == nil {
            try? persistSelection(loadedProfile)
        }
    }

    func select(_ profile: ServerProfile) {
        selectedProfile = profile
        do {
            try persistSelection(profile)
            saveErrorMessage = nil
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }

    func persistCurrentSelection() throws {
        try persistSelection(selectedProfile)
    }

    /// Re-read the stored profile file so the menu matches CLI/helper connections.
    func refreshFromDisk() {
        guard let profile = Self.loadStoredProfile() else { return }
        if profile != selectedProfile {
            selectedProfile = profile
        }
    }

    private func persistSelection(_ profile: ServerProfile) throws {
        let directoryURL = Self.selectionFileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        try "\(profile.rawValue)\n".write(
            to: Self.selectionFileURL, atomically: true, encoding: .utf8)
    }

    private static func loadStoredProfile() -> ServerProfile? {
        guard let contents = try? String(contentsOf: selectionFileURL, encoding: .utf8) else {
            return nil
        }
        let trimmed = contents.trimmingCharacters(in: .whitespacesAndNewlines)
        return ServerProfile(rawValue: trimmed)
    }
}
