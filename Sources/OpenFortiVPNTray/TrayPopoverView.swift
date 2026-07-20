import AppKit
import SwiftUI

/// Compact Liquid Glass popover shown from the menu bar. Presents the current VPN state and the
/// single most likely next action, then secondary Settings / Quit controls.
struct TrayPopoverView: View {
    @ObservedObject var profileStore: ServerProfileStore
    @ObservedObject var tunnelState: TunnelStateModel

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let presentation = tunnelState.presentation(
            connectedProfileName: profileStore.selectedProfile.displayName
        )

        VStack(alignment: .leading, spacing: 16) {
            statusHeader(presentation)
            primaryAction(presentation)
            Divider()
            footer
        }
        .padding(16)
        .frame(width: 300)
        .onAppear {
            profileStore.refreshFromDisk()
        }
    }

    private func statusHeader(_ presentation: TunnelStatusPresentation) -> some View {
        HStack(spacing: 12) {
            Image(systemName: presentation.symbolName)
                .font(.system(size: 20, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(color(for: presentation.tone))
                .frame(width: 44, height: 44)
                .glassEffect(.regular, in: .circle)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(presentation.headline)
                    .font(.headline)
                Text(
                    presentation.detail ?? "FortiVPN • \(profileStore.selectedProfile.displayName)"
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("VPN status")
        .accessibilityValue(presentation.accessibilityValue)
    }

    @ViewBuilder
    private func primaryAction(_ presentation: TunnelStatusPresentation) -> some View {
        let isConnecting = presentation.phase == .connecting
        VStack(spacing: 0) {
            if presentation.canDisconnect {
                Button {
                    DisconnectService.disconnectVPN()
                } label: {
                    Label(
                        isConnecting ? "Cancel" : "Disconnect",
                        systemImage: isConnecting ? "xmark.circle.fill" : "bolt.slash.fill"
                    )
                    .frame(maxWidth: .infinity)
                }
                .accessibilityHint(
                    isConnecting
                        ? "Stops the in-progress connection attempt"
                        : "Stops the openfortivpn tunnel"
                )
            } else {
                Button {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: ConnectDialogView.windowID)
                } label: {
                    Label("Connect VPN…", systemImage: "bolt.fill")
                        .frame(maxWidth: .infinity)
                }
                .disabled(!presentation.canConnect)
                .accessibilityHint("Opens the gateway picker and connects")
            }
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
    }

    private var footer: some View {
        HStack {
            SettingsLink {
                Label("Settings…", systemImage: "gearshape")
            }
            Spacer()
            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Label("Quit", systemImage: "power")
            }
            .accessibilityLabel("Quit OpenFortiVPN Tray")
        }
        .buttonStyle(.glass)
        .controlSize(.regular)
    }

    private func color(for tone: StatusTone) -> Color {
        switch tone {
        case .connected:
            return .green
        case .connecting:
            return .orange
        case .idle, .unknown:
            return .secondary
        }
    }
}
