import Testing

@testable import OpenFortiVPNTray

struct TunnelStatusPresentationTests {
    @Test func snapshotPhaseMapping() {
        #expect(TunnelStatusSnapshot(isConnected: true, isProcessRunning: true).phase == .connected)
        #expect(
            TunnelStatusSnapshot(isConnected: true, isProcessRunning: false).phase == .connected)
        #expect(
            TunnelStatusSnapshot(isConnected: false, isProcessRunning: true).phase == .connecting
        )
        #expect(
            TunnelStatusSnapshot(isConnected: false, isProcessRunning: false).phase == .disconnected
        )
    }

    @Test func symbolNamePerPhase() {
        #expect(presentation(.unknown).symbolName == "questionmark.circle")
        #expect(presentation(.disconnected).symbolName == "lock.open")
        #expect(
            presentation(.connecting).symbolName
                == "arrow.trianglehead.2.clockwise.rotate.90.circle"
        )
        #expect(presentation(.connected).symbolName == "lock.fill")
    }

    @Test func tonePerPhase() {
        #expect(presentation(.unknown).tone == .unknown)
        #expect(presentation(.disconnected).tone == .idle)
        #expect(presentation(.connecting).tone == .connecting)
        #expect(presentation(.connected).tone == .connected)
    }

    @Test func headlinePerPhase() {
        #expect(presentation(.unknown).headline == "Checking VPN…")
        #expect(presentation(.disconnected).headline == "Disconnected")
        #expect(presentation(.connecting).headline == "Connecting…")
        #expect(presentation(.connected).headline == "Connected")
    }

    @Test func detailOnlyWhenConnectedWithProfile() {
        #expect(presentation(.disconnected, profile: "Dallas").detail == nil)
        #expect(presentation(.connecting, profile: "Dallas").detail == nil)
        #expect(presentation(.connected, profile: nil).detail == nil)
        #expect(presentation(.connected, profile: "").detail == nil)
        #expect(presentation(.connected, profile: "Denver").detail == "Denver")
    }

    @Test func accessibilityValueCombinesHeadlineAndDetail() {
        #expect(presentation(.disconnected).accessibilityValue == "Disconnected")
        #expect(
            presentation(.connected, profile: "Dallas").accessibilityValue == "Connected, Dallas"
        )
    }

    @Test func actionAvailabilityPerPhase() {
        #expect(presentation(.unknown).canConnect == false)
        #expect(presentation(.unknown).canDisconnect == false)

        #expect(presentation(.disconnected).canConnect == true)
        #expect(presentation(.disconnected).canDisconnect == false)

        #expect(presentation(.connecting).canConnect == false)
        #expect(presentation(.connecting).canDisconnect == true)

        #expect(presentation(.connected).canConnect == false)
        #expect(presentation(.connected).canDisconnect == true)
    }

    private func presentation(
        _ phase: TunnelPhase,
        profile: String? = nil
    ) -> TunnelStatusPresentation {
        TunnelStatusPresentation(phase: phase, connectedProfileName: profile)
    }
}
