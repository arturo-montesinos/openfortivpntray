import Foundation
import Testing

@testable import OpenFortiVPNTray

// Serialized: these tests mutate the shared `UserDefaults.standard` polling-interval key.
@Suite(.serialized)
@MainActor
struct TraySettingsTests {
    private let key = "pollingIntervalSeconds"

    @Test func defaultIntervalWhenUnset() {
        UserDefaults.standard.removeObject(forKey: key)
        defer { UserDefaults.standard.removeObject(forKey: key) }
        let settings = TraySettings()
        #expect(settings.pollingIntervalSeconds == 3)
    }

    @Test func clampsAboveUpperBound() {
        defer { UserDefaults.standard.removeObject(forKey: key) }
        let settings = TraySettings()
        settings.pollingIntervalSeconds = 500
        #expect(settings.pollingIntervalSeconds == TraySettings.pollingIntervalRange.upperBound)
    }

    @Test func clampsBelowLowerBound() {
        defer { UserDefaults.standard.removeObject(forKey: key) }
        let settings = TraySettings()
        settings.pollingIntervalSeconds = -10
        #expect(settings.pollingIntervalSeconds == TraySettings.pollingIntervalRange.lowerBound)
    }

    @Test func acceptsInRangeValueAndPersists() {
        defer { UserDefaults.standard.removeObject(forKey: key) }
        let settings = TraySettings()
        settings.pollingIntervalSeconds = 12
        #expect(settings.pollingIntervalSeconds == 12)
        #expect(UserDefaults.standard.double(forKey: key) == 12)
    }
}
