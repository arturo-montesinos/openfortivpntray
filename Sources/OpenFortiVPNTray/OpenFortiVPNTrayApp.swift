import AppKit
import Combine
import SwiftUI

@main
struct OpenFortiVPNTrayApp: App {
    @StateObject private var settings: TraySettings
    @StateObject private var profileStore: ServerProfileStore
    @StateObject private var tunnelState: TunnelStateModel

    init() {
        SingleInstanceGuard.exitIfAnotherCopyIsRunning()
        let traySettings = TraySettings()
        let vpnProfileStore = ServerProfileStore()
        _settings = StateObject(wrappedValue: traySettings)
        _profileStore = StateObject(wrappedValue: vpnProfileStore)
        _tunnelState = StateObject(wrappedValue: TunnelStateModel(settings: traySettings))
    }

    var body: some Scene {
        MenuBarExtra {
            TrayPopoverView(profileStore: profileStore, tunnelState: tunnelState)
        } label: {
            Image(systemName: tunnelState.iconName)
                .accessibilityLabel("VPN status")
                .accessibilityValue(
                    tunnelState
                        .presentation(
                            connectedProfileName: profileStore.selectedProfile.displayName
                        )
                        .accessibilityValue
                )
        }
        .menuBarExtraStyle(.window)
        Settings {
            SettingsView(settings: settings)
        }
        Window("Connect OpenFortiVPN", id: ConnectDialogView.windowID) {
            ConnectDialogView(profileStore: profileStore, tunnelState: tunnelState)
        }
    }
}

/// macOS does not strictly enforce one process per app bundle; Finder usually reactivates an existing copy, but `open -n`, dev runs, or races can still spawn duplicates.
private enum SingleInstanceGuard {
    static func exitIfAnotherCopyIsRunning() {
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }
        guard let existing = others.first else { return }
        existing.activate(options: [.activateAllWindows])
        exit(0)
    }
}

@MainActor
final class TunnelStateModel: ObservableObject {
    @Published private(set) var phase: TunnelPhase = .unknown
    @Published private(set) var hasPolled = false

    var isConnected: Bool {
        phase == .connected
    }

    var canConnect: Bool {
        phase == .disconnected
    }

    var canDisconnect: Bool {
        phase == .connected || phase == .connecting
    }

    /// Presentation for surfaces that do not know the connected gateway (e.g. the menu bar icon).
    var presentation: TunnelStatusPresentation {
        TunnelStatusPresentation(phase: phase)
    }

    /// Presentation including the connected gateway name for the status header.
    func presentation(connectedProfileName: String) -> TunnelStatusPresentation {
        TunnelStatusPresentation(phase: phase, connectedProfileName: connectedProfileName)
    }

    var iconName: String {
        presentation.symbolName
    }

    private let settings: TraySettings
    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    init(settings: TraySettings) {
        self.settings = settings
        refreshNow()
        restartTimer()
        settings.$pollingIntervalSeconds
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] _ in
                self?.restartTimer()
            }
            .store(in: &cancellables)
    }

    deinit {
        timer?.invalidate()
    }

    private func restartTimer() {
        timer?.invalidate()
        timer = nil
        let interval = settings.pollingIntervalSeconds
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
        if let timer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    func refreshNow() {
        phase = TunnelStateProvider.currentStatus().phase
        hasPolled = true
    }

    private func refresh() {
        refreshNow()
    }
}
