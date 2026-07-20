# Product

## Register

product

## Users

Engineers and technical staff at IntelePeer who connect to the corporate Fortinet SSL VPN
from macOS, usually many times a day and often in a hurry (before a `git push`, a call, or
reaching an internal service). They live in the menu bar and expect the tray to answer one
question instantly: "Am I on the VPN right now, and can I change that?"

## Product Purpose

OpenFortiVPNTray is a lightweight macOS menu bar app that reports whether the `openfortivpn`
tunnel is up (by watching the `ppp0` interface) and lets the user connect or disconnect
without opening a terminal. It drives the `ipvpn-connect` / `ipvpn-disconnect` helper scripts
and persists the selected gateway (Dallas / Denver). Success is: the current VPN state is
unambiguous at a glance, and connect/disconnect is reachable in one or two clicks with clear
progress and failure feedback.

## Brand Personality

Native, quiet, trustworthy. The app should feel like a first-party macOS utility (Passwords,
System Settings), not a branded third-party product. Three words: precise, calm, dependable.

## Anti-references

- Decorative web-style glassmorphism (blurred cards stacked for looks).
- Heavy custom chrome or branded gradients that fight the system appearance.
- Dashboards, hero metrics, or marketing surfaces. This is a task utility, not a showcase.

## Design Principles

- Native first: use standard SwiftUI/AppKit controls so the app inherits system behavior,
  accessibility, and the current macOS look automatically.
- State before decoration: the connection state is the primary content; visual effects only
  reinforce it.
- One glance, one action: the most important state and the most likely next action are always
  the most prominent elements.
- Glass with restraint: Liquid Glass belongs on controls and status/navigation layers, never
  as ambient decoration or stacked "glass on glass".
- Never leak secrets: no credential values in UI, logs, or process output.

## Accessibility & Inclusion

Target WCAG AA. Full keyboard operability, VoiceOver labels and values on status and actions,
and correct behavior under Increase Contrast, Reduce Transparency, and Reduce Motion. Color is
never the sole indicator of VPN state; always pair it with an SF Symbol and text.
