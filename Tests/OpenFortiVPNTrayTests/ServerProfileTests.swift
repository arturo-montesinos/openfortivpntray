import Foundation
import Testing

@testable import OpenFortiVPNTray

// Serialized: `selectionPersistsAndReloadsFromDisk` mutates the process-global `IPVPN_PROFILE_PATH`.
@Suite(.serialized)
struct ServerProfileTests {
    @Test func profileMetadata() {
        #expect(ServerProfile.dallas.displayName == "Dallas")
        #expect(ServerProfile.denver.displayName == "Denver")
        #expect(ServerProfile.dallas.vpnHost == "dalcorpvpn.intelepeer.com")
        #expect(ServerProfile.denver.vpnHost == "dencorpvpn.intelepeer.com")
        #expect(ServerProfile.vpnPort == 10443)
        #expect(ServerProfile.dallas.vpnProtocolSummary == "Fortinet SSL VPN (TLS over TCP)")
    }

    @Test func allCasesAndDefault() {
        #expect(ServerProfile.allCases == [.dallas, .denver])
        #expect(ServerProfile.defaultProfile == .dallas)
        #expect(ServerProfile(rawValue: "denver") == .denver)
        #expect(ServerProfile(rawValue: "seattle") == nil)
    }

    @Test @MainActor func selectionPersistsAndReloadsFromDisk() throws {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("ipvpn-profile-\(UUID().uuidString)", isDirectory: false)
        setenv("IPVPN_PROFILE_PATH", tempURL.path, 1)
        defer {
            unsetenv("IPVPN_PROFILE_PATH")
            try? FileManager.default.removeItem(at: tempURL)
        }

        // Fresh store seeds the default and writes it to the configured path.
        let store = ServerProfileStore()
        #expect(store.selectedProfile == .dallas)
        #expect(store.saveErrorMessage == nil)

        store.select(.denver)
        #expect(store.selectedProfile == .denver)
        #expect(store.saveErrorMessage == nil)

        let written = try String(contentsOf: tempURL, encoding: .utf8)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        #expect(written == "denver")

        // A new store instance must observe the persisted selection.
        let reopened = ServerProfileStore()
        #expect(reopened.selectedProfile == .denver)
    }
}
