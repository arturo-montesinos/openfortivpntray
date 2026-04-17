import Combine
import Foundation

@MainActor
final class TraySettings: ObservableObject {
    @Published var pollingIntervalSeconds: Double {
        didSet {
            let clamped = Self.clamp(pollingIntervalSeconds)
            if clamped != pollingIntervalSeconds {
                pollingIntervalSeconds = clamped
                return
            }
            UserDefaults.standard.set(clamped, forKey: Keys.pollingInterval)
        }
    }

    static let pollingIntervalRange: ClosedRange<Double> = 1...120

    private enum Keys {
        static let pollingInterval = "pollingIntervalSeconds"
    }

    init() {
        let raw = UserDefaults.standard.double(forKey: Keys.pollingInterval)
        let v = raw == 0 ? 3 : raw
        _pollingIntervalSeconds = Published(initialValue: Self.clamp(v))
    }

    private static func clamp(_ value: Double) -> Double {
        min(max(value, pollingIntervalRange.lowerBound), pollingIntervalRange.upperBound)
    }
}
