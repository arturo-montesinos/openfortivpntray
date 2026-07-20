import AppKit

/// Positions auxiliary windows for this `LSUIElement` app. Menu bar apps have no default window
/// placement, so connect/settings windows would otherwise open wherever AppKit last left them.
enum WindowPlacement {
    /// Centers a window on the main screen's visible area (below the menu bar, above the Dock).
    @MainActor
    static func centerOnMainScreen(_ window: NSWindow) {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let visible = screen.visibleFrame
        let size = window.frame.size
        let origin = NSPoint(
            x: visible.midX - size.width / 2,
            y: visible.midY - size.height / 2
        )
        window.setFrameOrigin(origin)
    }
}
