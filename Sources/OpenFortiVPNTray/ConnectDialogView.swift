import AppKit
import SwiftUI

struct ConnectDialogView: View {
    static let windowID = "connect-vpn"
    private static let connectionTimeoutSeconds = 30

    @ObservedObject var profileStore: ServerProfileStore
    @ObservedObject var tunnelState: TunnelStateModel

    @State private var isConnecting = false
    @State private var statusMessage = ""
    @State private var errorMessage: String?
    @State private var connectTask: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Connect OpenFortiVPN")
                .font(.headline)

            Text(
                "Choose the FortiVPN server. Your selection is saved to ~/.config/intelepeer-vpn/profile for the ipvpn-* helpers."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)

            Picker("Server", selection: profileBinding) {
                ForEach(ServerProfile.allCases) { profile in
                    Text(profile.displayName).tag(profile)
                }
            }
            .pickerStyle(.segmented)
            .disabled(isConnecting)

            if isConnecting {
                HStack(spacing: 10) {
                    ProgressView()
                        .controlSize(.small)
                    Text(statusMessage)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .glassEffect(.regular, in: .capsule)
                .accessibilityElement(children: .combine)
            } else if let errorMessage {
                Text(errorMessage)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                connectionDetailView(for: profileStore.selectedProfile)
            }

            Text("Stored profile: `\(ServerProfileStore.selectionFileURL.path)`")
                .font(.caption)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)

            HStack {
                Spacer()
                Button("Cancel") {
                    cancelOrClose()
                }
                .keyboardShortcut(.cancelAction)
                .buttonStyle(.glass)

                Button("Connect") {
                    beginConnection()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.glassProminent)
                .disabled(isConnecting || tunnelState.phase == .connected)
            }
            .controlSize(.large)
        }
        .padding(18)
        .frame(width: 360)
        .onAppear {
            ConnectDialogPresenter.bringWindowToFront()
        }
        .onDisappear {
            connectTask?.cancel()
            ConnectDialogPresenter.resetWindowLevel()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) {
            notification in
            guard let window = notification.object as? NSWindow else { return }
            guard window.title.contains(ConnectDialogPresenter.titleSubstring) else { return }
            ConnectDialogPresenter.orderFront(window)
        }
    }

    private func connectionDetailView(for profile: ServerProfile) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Connection for \(profile.displayName)")
                .font(.subheadline.weight(.semibold))

            LabeledContent("Host") {
                Text(profile.vpnHost)
                    .textSelection(.enabled)
            }
            LabeledContent("Port") {
                Text("\(ServerProfile.vpnPort) (TCP)")
                    .textSelection(.enabled)
            }
            LabeledContent("Protocol") {
                Text(profile.vpnProtocolSummary)
                    .textSelection(.enabled)
            }
        }
        .font(.callout)
        .foregroundStyle(.primary)
    }

    private var profileBinding: Binding<ServerProfile> {
        Binding(
            get: { profileStore.selectedProfile },
            set: { newValue in
                profileStore.select(newValue)
                if let saveErrorMessage = profileStore.saveErrorMessage {
                    errorMessage = saveErrorMessage
                } else if !isConnecting {
                    errorMessage = nil
                }
            }
        )
    }

    private func beginConnection() {
        guard !isConnecting else { return }

        do {
            try profileStore.persistCurrentSelection()
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        isConnecting = true
        errorMessage = nil
        statusMessage = "Starting \(profileStore.selectedProfile.displayName)…"

        connectTask?.cancel()
        connectTask = Task {
            do {
                try VPNCommandService.startConnection(profile: profileStore.selectedProfile)
                try await waitForConnection()
            } catch is CancellationError {
                return
            } catch {
                try? VPNCommandService.stopConnection()
                await MainActor.run {
                    isConnecting = false
                    tunnelState.refreshNow()
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func cancelOrClose() {
        connectTask?.cancel()
        connectTask = nil

        guard isConnecting else {
            ConnectDialogPresenter.closeWindow()
            return
        }

        Task {
            try? VPNCommandService.stopConnection()
            await MainActor.run {
                isConnecting = false
                tunnelState.refreshNow()
                ConnectDialogPresenter.closeWindow()
            }
        }
    }

    private func waitForConnection() async throws {
        let deadline = Date().addingTimeInterval(TimeInterval(Self.connectionTimeoutSeconds))

        while Date() < deadline {
            try Task.checkCancellation()
            try await Task.sleep(nanoseconds: 1_000_000_000)

            let phase = await MainActor.run {
                tunnelState.refreshNow()
                let secondsRemaining = max(
                    0, Int(deadline.timeIntervalSinceNow.rounded(.towardZero)))
                statusMessage = "Waiting for ppp0… \(secondsRemaining)s remaining."
                return tunnelState.phase
            }

            switch phase {
            case .connected:
                await MainActor.run {
                    isConnecting = false
                    statusMessage = "Connected."
                    ConnectDialogPresenter.closeWindow()
                }
                return
            case .disconnected:
                throw VPNCommandError.commandFailed(
                    "The VPN process exited before the tunnel came up.")
            case .unknown, .connecting:
                continue
            }
        }

        throw VPNCommandError.commandFailed("Timed out waiting for the VPN tunnel to come up.")
    }
}

private enum ConnectDialogPresenter {
    static let titleSubstring = "Connect OpenFortiVPN"

    @MainActor
    static func bringWindowToFront() {
        NSApp.activate(ignoringOtherApps: true)
        applyToConnectWindows { window in
            WindowPlacement.centerOnMainScreen(window)
            window.level = .floating
            window.collectionBehavior.insert(.moveToActiveSpace)
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
        }
        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            applyToConnectWindows { window in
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
    static func closeWindow() {
        applyToConnectWindows { window in
            window.close()
        }
    }

    @MainActor
    static func resetWindowLevel() {
        applyToConnectWindows { window in
            window.level = .normal
        }
    }

    @MainActor
    private static func applyToConnectWindows(_ body: (NSWindow) -> Void) {
        NSApp.windows
            .filter { $0.title.contains(titleSubstring) }
            .forEach(body)
    }
}
