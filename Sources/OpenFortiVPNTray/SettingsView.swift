import AppKit
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: TraySettings
    @State private var launchAtLogin = false
    @State private var launchError: String?
    @State private var isBusy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Form {
                Section("Monitoring") {
                    Stepper(
                        value: $settings.pollingIntervalSeconds,
                        in: TraySettings.pollingIntervalRange, step: 1
                    ) {
                        Text("Poll every \(Int(settings.pollingIntervalSeconds)) seconds")
                    }
                    Text("How often the menu bar icon checks whether the ppp0 interface is up.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("Login item") {
                    Toggle("Open at login", isOn: launchAtLoginBinding)
                        .disabled(isBusy)
                    launchStatusFooter
                }
            }
            .formStyle(.grouped)

            Divider()

            aboutFooter
                .padding(.horizontal, 4)
                .padding(.top, 10)
                .padding(.bottom, 4)
        }
        .frame(width: 420, alignment: .leading)
        .padding()
        .task { @MainActor in
            launchAtLogin = LoginItemService.isLaunchAtLoginEnabled()
        }
        .onAppear {
            SettingsPreferencesPresenter.bringSettingsWindowToFront()
        }
        .onDisappear {
            SettingsPreferencesPresenter.resetSettingsWindowLevel()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) {
            notification in
            guard let window = notification.object as? NSWindow else { return }
            guard window.title.contains("Settings") else { return }
            SettingsPreferencesPresenter.orderFront(window)
        }
        .onReceive(
            NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
        ) { _ in
            Task { @MainActor in
                launchAtLogin = LoginItemService.isLaunchAtLoginEnabled()
            }
        }
    }

    private var aboutFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Self.versionLine)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(
                "OpenFortiVPNTray watches the ppp0 interface for openfortivpn. Not affiliated with or endorsed by Fortinet®."
            )
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private static var versionLine: String {
        let bundle = Bundle.main
        let name =
            (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String) ?? "OpenFortiVPNTray"
        let version =
            (bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "?"
        let build = (bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "?"
        return "\(name) \(version) (\(build))"
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { launchAtLogin },
            set: { newValue in
                launchAtLogin = newValue
                applyLaunchAtLogin(newValue)
            }
        )
    }

    @ViewBuilder
    private var launchStatusFooter: some View {
        if let launchError {
            Text(launchError)
                .font(.caption)
                .foregroundStyle(.red)
        }
        if LoginItemService.currentStatus() == .requiresApproval {
            Text(
                "Approve this app under System Settings → General → Login Items before it can open at login."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private func applyLaunchAtLogin(_ enabled: Bool) {
        Task { @MainActor in
            isBusy = true
            launchError = nil
            defer {
                isBusy = false
                launchAtLogin = LoginItemService.isLaunchAtLoginEnabled()
            }
            do {
                try LoginItemService.setLaunchAtLogin(enabled)
            } catch {
                launchError = error.localizedDescription
            }
        }
    }
}

// MARK: - Settings window presentation (LSUIElement / menu bar apps)

private enum SettingsPreferencesPresenter {
    private static let titleSubstring = "Settings"

    @MainActor
    static func bringSettingsWindowToFront() {
        NSApp.activate(ignoringOtherApps: true)
        applyToSettingsWindows { window in
            WindowPlacement.centerOnMainScreen(window)
            window.level = .floating
            window.collectionBehavior.insert(.moveToActiveSpace)
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
        }
        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            applyToSettingsWindows { window in
                window.level = .floating
                window.makeKeyAndOrderFront(nil)
                window.orderFrontRegardless()
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            NSApp.activate(ignoringOtherApps: true)
            applyToSettingsWindows { window in
                window.level = .floating
                window.makeKeyAndOrderFront(nil)
                window.orderFrontRegardless()
            }
        }
    }

    @MainActor
    static func orderFront(_ window: NSWindow) {
        guard window.title.contains(titleSubstring) else { return }
        NSApp.activate(ignoringOtherApps: true)
        window.level = .floating
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    @MainActor
    static func resetSettingsWindowLevel() {
        applyToSettingsWindows { window in
            window.level = .normal
        }
    }

    @MainActor
    private static func applyToSettingsWindows(_ body: (NSWindow) -> Void) {
        NSApp.windows
            .filter { $0.title.contains(titleSubstring) }
            .forEach(body)
    }
}
