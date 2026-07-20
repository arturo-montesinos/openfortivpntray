import AppKit
import Foundation

/// Stops openfortivpn by invoking `ipvpn-disconnect` (see README).
enum DisconnectService {
    private static let postDisconnectPollDelayNanoseconds: UInt64 = 1_000_000_000

    static func disconnectVPN() {
        Task.detached(priority: .userInitiated) {
            let runResult: Result<Void, Error>
            do {
                try VPNCommandService.stopConnection()
                runResult = .success(())
            } catch {
                runResult = .failure(error)
            }

            try? await Task.sleep(nanoseconds: Self.postDisconnectPollDelayNanoseconds)
            let tunnelStillUp = TunnelStateProvider.isPpp0TunnelUp()

            if !tunnelStillUp {
                return
            }

            switch runResult {
            case let .failure(error):
                await MainActor.run {
                    showAlert(
                        title: "Could not disconnect VPN", message: error.localizedDescription)
                }
            case .success:
                await MainActor.run {
                    showAlert(
                        title: "Could not disconnect VPN",
                        message: "ppp0 is still up after the disconnect helper finished."
                    )
                }
            }
        }
    }

    private static func showAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}
