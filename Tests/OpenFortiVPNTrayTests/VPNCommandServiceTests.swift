import Foundation
import Testing

@testable import OpenFortiVPNTray

// Serialized: `helperURLsRespectBinDirOverride` mutates the process-global `IPVPN_BIN_DIR`.
@Suite(.serialized)
struct VPNCommandServiceTests {
    @Test func sanitizeRemovesBlankLinesAndPasswordPrompt() {
        let raw = "Password:\n\nStarting Dallas\n   \nConnected\n"
        #expect(VPNCommandService.sanitize(raw) == "Starting Dallas\nConnected")
    }

    @Test func sanitizeTrimsSurroundingWhitespace() {
        #expect(VPNCommandService.sanitize("  \n  hello  \n  ") == "hello")
    }

    @Test func sanitizeEmptyOutput() {
        #expect(VPNCommandService.sanitize("\n\nPassword:\n") == "")
    }

    @Test func helperURLsRespectBinDirOverride() {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ipvpn-bin-\(UUID().uuidString)", isDirectory: true)
        setenv("IPVPN_BIN_DIR", dir.path, 1)
        defer { unsetenv("IPVPN_BIN_DIR") }

        #expect(
            VPNCommandService.connectHelperURL.path
                == dir.appendingPathComponent("ipvpn-connect").path
        )
        #expect(
            VPNCommandService.disconnectHelperURL.path
                == dir.appendingPathComponent("ipvpn-disconnect").path
        )
    }

    @Test func validatedHelperURLThrowsWhenMissing() {
        let missing = FileManager.default.temporaryDirectory
            .appendingPathComponent("does-not-exist-\(UUID().uuidString)", isDirectory: false)
        #expect(throws: VPNCommandError.self) {
            try VPNCommandService.validatedHelperURL(missing)
        }
    }

    @Test func validatedHelperURLThrowsForNonExecutableFile() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("plain-\(UUID().uuidString)", isDirectory: false)
        try "not executable".write(to: fileURL, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: fileURL) }

        #expect(throws: VPNCommandError.self) {
            try VPNCommandService.validatedHelperURL(fileURL)
        }
    }

    @Test func validatedHelperURLReturnsExecutable() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("exec-\(UUID().uuidString)", isDirectory: false)
        let created = FileManager.default.createFile(
            atPath: fileURL.path,
            contents: Data("#!/bin/sh\n".utf8),
            attributes: [.posixPermissions: 0o755]
        )
        #expect(created)
        defer { try? FileManager.default.removeItem(at: fileURL) }

        #expect(try VPNCommandService.validatedHelperURL(fileURL).path == fileURL.path)
    }
}
