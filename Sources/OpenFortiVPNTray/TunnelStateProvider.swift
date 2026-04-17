import Darwin
import Foundation

enum TunnelPhase {
    case unknown
    case disconnected
    case connecting
    case connected
}

struct TunnelStatusSnapshot {
    let isConnected: Bool
    let isProcessRunning: Bool

    var phase: TunnelPhase {
        if isConnected {
            return .connected
        }
        if isProcessRunning {
            return .connecting
        }
        return .disconnected
    }
}

/// Detects whether the `ppp0` interface (openfortivpn / pppd) is up using `getifaddrs`.
enum TunnelStateProvider {
    static func currentStatus() -> TunnelStatusSnapshot {
        let connected = isPpp0TunnelUp()
        let running = isOpenFortiVPNProcessRunning()
        return TunnelStatusSnapshot(isConnected: connected, isProcessRunning: running)
    }

    /// `ppp0` exists, is up, and has at least one address assigned.
    static func isPpp0TunnelUp() -> Bool {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else {
            return false
        }
        defer { freeifaddrs(ifaddr) }

        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let current = ptr {
            let name = String(cString: current.pointee.ifa_name)
            if name == "ppp0" {
                let flags = current.pointee.ifa_flags
                let up = (flags & UInt32(IFF_UP)) != 0
                let running = (flags & UInt32(IFF_RUNNING)) != 0
                let hasAddr = current.pointee.ifa_addr != nil
                if up, running, hasAddr {
                    return true
                }
            }
            ptr = current.pointee.ifa_next
        }
        return false
    }

    static func isOpenFortiVPNProcessRunning() -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        process.arguments = ["-x", "openfortivpn"]

        let output = Pipe()
        process.standardOutput = output
        process.standardError = Pipe()

        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus == 0
        } catch {
            return false
        }
    }
}
