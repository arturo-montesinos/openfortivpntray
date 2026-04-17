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
            TrayMenuContents(profileStore: profileStore, tunnelState: tunnelState)
        } label: {
            Image(systemName: tunnelState.iconName)
        }
        Settings {
            SettingsView(settings: settings)
        }
        Window("Connect OpenFortiVPN", id: ConnectDialogView.windowID) {
            ConnectDialogView(profileStore: profileStore, tunnelState: tunnelState)
        }
    }
}

private struct TrayMenuContents: View {
    @ObservedObject var profileStore: ServerProfileStore
    @ObservedObject var tunnelState: TunnelStateModel

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Group {
            Text(trayStatusHeader)
                .textSelection(.disabled)
            Divider()
            Button("Connect VPN…") {
                NSApp.activate(ignoringOtherApps: true)
                openWindow(id: ConnectDialogView.windowID)
            }
            .disabled(!tunnelState.canConnect)
            Button("Disconnect VPN") {
                DisconnectService.disconnectVPN()
            }
            .disabled(!tunnelState.canDisconnect)
            Divider()
            if #available(macOS 14.0, *) {
                SettingsLink {
                    Text("Settings…")
                }
            } else {
                Button("Settings…") {
                    SettingsWindowOpener.showLegacy()
                }
            }
            Divider()
            Button("Quit OpenFortiVPN Tray") {
                NSApplication.shared.terminate(nil)
            }
        }
        .onAppear {
            profileStore.refreshFromDisk()
        }
    }

    private var trayStatusHeader: String {
        switch tunnelState.phase {
        case .unknown:
            return "Checking VPN…"
        case .disconnected:
            return "Disconnected"
        case .connecting:
            return "Connecting…"
        case .connected:
            return "Connected (\(profileStore.selectedProfile.displayName))"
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

/// `sendAction(showSettingsWindow:)` is unreliable for `LSUIElement` menu bar apps; SwiftUI's `SettingsLink` / `openSettings` handle it on macOS 14+.
private enum SettingsWindowOpener {
    @MainActor
    static func showLegacy() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        app.activate(ignoringOtherApps: true)
        _ = app.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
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

    var iconName: String {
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
