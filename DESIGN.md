# Design

## Theme

System-driven light and dark. The app never forces an appearance; it adopts the user's macOS
setting so the menu bar surface, connect window, and settings match every other native app.
Scene: an engineer glances at the menu bar on a bright office display or a dim late-night room
and must read VPN state in well under a second, in either appearance.

## Platform

macOS 26 (Tahoe) minimum. Built with the Xcode 26 SDK so standard components adopt Liquid
Glass automatically. No backward-compatibility shims are required below macOS 26.

## Color

Strategy: Restrained. Surfaces are system neutrals; color carries meaning only for VPN state.

- Connected: `Color.green` (system green).
- Connecting / transitional: `Color.orange` (system orange).
- Disconnected / idle: `Color.secondary` (neutral, not alarming).
- Error / failure: `Color.red` (system red).

Never use a raw hex or `Color(white:)`; use semantic system colors so contrast and appearance
adaptation are handled by the OS. Color is always accompanied by an SF Symbol and a text label.

## Typography

System font (SF Pro) only, via SwiftUI text styles: `.headline` for the status headline,
`.subheadline` / `.callout` for supporting lines, `.caption` / `.caption2` for footnotes and
metadata. No custom fonts, no display faces. Weight and size contrast (not color) establish
hierarchy.

## Iconography

SF Symbols, template-rendered, mapped to state:

- Connected: `lock.fill`
- Connecting: `arrow.trianglehead.2.clockwise.rotate.90.circle`
- Disconnected: `lock.open`
- Unknown / first poll: `questionmark.circle`

Menu actions pair a `Label` with a symbol (connect, disconnect, settings, quit).

## Liquid Glass usage

- Rely on automatic adoption for the `MenuBarExtra` popover, `Form`, windows, and standard
  controls.
- Use `glassEffect(_:in:)` only for the connection status element, wrapped in a
  `GlassEffectContainer` when more than one custom glass shape is present.
- Primary actions use `.buttonStyle(.glassProminent)`; secondary actions use `.buttonStyle(.glass)`.
- Do not add `NSVisualEffectView`, `.ultraThinMaterial`, or opaque backgrounds behind system
  glass. No stacked glass.

## Layout

- Menu bar popover: compact, single column, ~300pt wide. Status block on top, primary action
  below, secondary actions and settings/quit beneath a divider.
- Connect window: fixed ~360pt width, gateway picker, live connection detail, progress/error
  region, Cancel/Connect action row (action trailing).
- Settings: grouped `Form` with Monitoring and Login item sections, plus an about footer.
- Vary spacing to create rhythm; avoid uniform padding and avoid nesting cards.

## Motion

Rely on system transitions for glass and control state. Any explicit animation is state-driven
(status changes, progress) using ease-out timing, and respects Reduce Motion.
