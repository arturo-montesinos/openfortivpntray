import Foundation

enum VPNCommandError: LocalizedError {
    case helperMissing(String)
    case commandFailed(String)

    var errorDescription: String? {
        switch self {
        case let .helperMissing(message), let .commandFailed(message):
            return message
        }
    }
}

enum VPNCommandService {
    /// Resolves `~/.local/bin` unless overridden by `IPVPN_BIN_DIR`. Internal for testing.
    static var helperBinDirectoryURL: URL {
        if let dir = ProcessInfo.processInfo.environment["IPVPN_BIN_DIR"], !dir.isEmpty {
            URL(fileURLWithPath: (dir as NSString).expandingTildeInPath, isDirectory: true)
        } else {
            FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".local/bin", isDirectory: true)
        }
    }

    static var connectHelperURL: URL {
        helperBinDirectoryURL.appendingPathComponent("ipvpn-connect", isDirectory: false)
    }

    static var disconnectHelperURL: URL {
        helperBinDirectoryURL.appendingPathComponent("ipvpn-disconnect", isDirectory: false)
    }

    static func startConnection(profile: ServerProfile) throws {
        _ = try runHelper(at: connectHelperURL, arguments: [profile.rawValue])
    }

    static func stopConnection() throws {
        _ = try runHelper(at: disconnectHelperURL, arguments: [])
    }

    /// Validates that a helper exists and is executable, returning it or throwing a helpful error.
    /// Internal so tests can exercise the trust check without spawning a process.
    static func validatedHelperURL(_ url: URL) throws -> URL {
        guard FileManager.default.isExecutableFile(atPath: url.path) else {
            throw VPNCommandError.helperMissing(
                "Missing helper script: \(url.path). Install scripts from this repo to ~/.local/bin (see README)."
            )
        }
        return url
    }

    private static func runHelper(at url: URL, arguments: [String]) throws -> String {
        _ = try validatedHelperURL(url)

        let process = Process()
        process.executableURL = url
        process.arguments = arguments

        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr

        try process.run()
        process.waitUntilExit()

        let output = [stdout, stderr]
            .map { $0.fileHandleForReading.readDataToEndOfFile() }
            .compactMap { String(data: $0, encoding: .utf8) }
            .joined()
        let sanitized = sanitize(output)

        guard process.terminationStatus == 0 else {
            let detail =
                sanitized.isEmpty
                ? "Helper exited with code \(process.terminationStatus)." : sanitized
            throw VPNCommandError.commandFailed(detail)
        }

        return sanitized
    }

    /// Strips blank lines and interactive `Password:` prompts from helper output so no secret
    /// material or noise reaches the UI. Internal for testing.
    static func sanitize(_ output: String) -> String {
        output
            .split(separator: "\n")
            .map(String.init)
            .filter { line in
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                return !trimmed.isEmpty && trimmed != "Password:"
            }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
