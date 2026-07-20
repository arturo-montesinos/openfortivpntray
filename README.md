# OpenFortiVPN Tray

A lightweight macOS menu bar app that shows whether the **openfortivpn** tunnel is up by checking the **`ppp0`** interface (`getifaddrs`). It offers **Connect VPN…** with a Dallas/Denver picker and **Disconnect VPN**, driven by helper scripts **`ipvpn-connect`** and **`ipvpn-disconnect`**.

The menu bar surface is a compact **Liquid Glass** popover (macOS 26 "Tahoe" design): a status header with a semantic state icon, a single primary action, and Settings / Quit beneath. It adopts the system light/dark appearance and supports keyboard, VoiceOver, Increase Contrast, and Reduce Transparency.

FortiClient / System Settings VPN status is **not** used (it can disagree with `openfortivpn`).

## Requirements

- macOS 26 (Tahoe) or later
- Xcode 26+ or a Swift 6.x toolchain (`swift build`) if you build from source
- [openfortivpn](https://github.com/adrienverge/openfortivpn) — `brew install openfortivpn`
- VPN credentials file (see below)

## One-command setup (macOS)

From a fresh clone:

```bash
git clone https://github.com/arturo-montesinos/openfortivpntray.git
cd openfortivpntray
chmod +x scripts/install.sh scripts/uninstall.sh
./scripts/install.sh
```

Installs **`openfortivpn`** (Homebrew), copies **`ipvpn-*`** to **`~/.local/bin`**, prompts for **`~/.config/intelepeer-vpn/env`**, default site, Cursor rule/skill/slash commands, and optionally builds **OpenFortiVPNTray.app** to **`/Applications`**. Use **`./scripts/uninstall.sh`** to remove the installed helpers and Cursor files (not your env file).

**Offline bundle:** from the repo root, run **`make pack`** → **`dist/openfortivpntray-0.1.0.tar.gz`** (adjust `VERSION=` as needed).

## VPN credentials and profile (no secrets in this repo)

Create the config directory and an `env` file (mode `600`) with:

- `FORTICLIENT_VPN_USER`
- `FORTICLIENT_VPN_PASSWORD`
- `SUDO_PASSWORD`

Default path: **`~/.config/intelepeer-vpn/env`**

See [`.env.example`](.env.example) for key names only (no real values).

The selected Dallas/Denver profile is stored at **`~/.config/intelepeer-vpn/profile`** (contents: `dallas` or `denver`).

### Install helpers on your Mac

From this repository:

```bash
mkdir -p ~/.local/bin
install -m 0755 scripts/ipvpn-connect scripts/ipvpn-disconnect scripts/ipvpn-set-profile ~/.local/bin/
```

Ensure `~/.local/bin` is on your `PATH` (e.g. in `~/.zshrc`):

```bash
export PATH="$HOME/.local/bin:$PATH"
```

The menu bar app looks for **`~/.local/bin/ipvpn-connect`** and **`~/.local/bin/ipvpn-disconnect`** by default. Override with environment variable **`IPVPN_BIN_DIR`** if you install elsewhere.

Override paths when needed:

| Variable | Purpose |
|----------|---------|
| `IPVPN_BIN_DIR` | Directory containing `ipvpn-connect` / `ipvpn-disconnect` |
| `IPVPN_PROFILE_PATH` | Profile file (default `~/.config/intelepeer-vpn/profile`) |
| `IPVPN_ENV_PATH` | Credentials file (default `~/.config/intelepeer-vpn/env`) |
| `IPVPN_OPENFORTIVPN_BIN` | Full path to `openfortivpn` if not on `PATH` |

## Cursor rule, skill, and slash commands (optional)

This repo ships agent guidance under **`cursor/`**:

- `cursor/rules/intelepeer-vpn-gitlab.mdc` — VPN-before-GitLab triage
- `cursor/skills/intelepeer-fortivpn-auth/SKILL.md` — operational detail
- `cursor/commands/` — reusable chat slash commands:
  - **`/vpn`** — connect or disconnect from the text you add after the command (`on` / `off`, optional `dallas` / `denver`)
  - **`/vpn-on`** — run `ipvpn-connect` (optional `dallas` / `denver` in the message)
  - **`/vpn-off`** — run `ipvpn-disconnect`

Copy `cursor/rules/`, `cursor/skills/`, and `cursor/commands/` into `~/.cursor/` (same relative layout), or run **`./scripts/install.sh`** to install them automatically.

**Note:** Cursor maps `commands/foo.md` to **`/foo`**. There is no literal `/vpn on` file name; use **`/vpn`** and type **`on`** or **`off`** after it, or use **`/vpn-on`** / **`/vpn-off`** for one-click intents.

## Build from the command line

```bash
cd /path/to/openfortivpntray
chmod +x scripts/build-app.sh
./scripts/build-app.sh
```

This runs `swift build -c release`, assembles `OpenFortiVPNTray.app` with [`Support/Info.plist`](Support/Info.plist) (`LSUIElement` = menu bar only, no Dock icon), and ad-hoc signs the bundle (`codesign -` if available).

Run the app:

```bash
open OpenFortiVPNTray.app
```

Or build without the bundle:

```bash
swift build -c release
.build/release/OpenFortiVPNTray
```

## Build with Xcode

1. **File → Open…** and select [`Package.swift`](Package.swift).
2. Choose the **OpenFortiVPNTray** executable scheme, then **Product → Run** (⌘R).

Use **Product → Build** (⌘B) for a standard debug build. For a distributable `.app`, prefer `./scripts/build-app.sh` so `Info.plist` (including `LSUIElement`) is applied.

## Development

Common tasks are exposed via `make` and `scripts/`:

| Command | Purpose |
|---------|---------|
| `make test` | Run the unit test suite (`scripts/swift-test.sh`) |
| `make lint` | Fail if Swift sources are not formatted (`swift-format`) |
| `make format` | Format Swift sources in place |
| `make build` | Release build |
| `make check` | Full local gate: format lint, `bash -n`, `plutil`, tests, release build |

`make check` never touches the live VPN (it does not run `ipvpn-connect` / `ipvpn-disconnect`).

Tests use Apple's [swift-testing](https://developer.apple.com/documentation/testing) framework. When only the **Command Line Tools** are installed (no full Xcode), `scripts/swift-test.sh` automatically adds the `Testing.framework` search/runtime paths so `swift test` works; with full Xcode it runs plain `swift test`.

### Project context

- [`PRODUCT.md`](PRODUCT.md) — users, purpose, brand, design principles, accessibility
- [`DESIGN.md`](DESIGN.md) — theme, color, typography, iconography, and Liquid Glass usage rules

### Adversarial reviewers

Two project-local, read-only Cursor reviewers live under `.cursor/agents/`:

- **`macos-ui-reviewer`** — Apple HIG alignment, Liquid Glass restraint, SwiftUI/AppKit behavior, and accessibility
- **`vpn-security-reviewer`** — subprocess/helper trust boundaries, credential and output handling, privilege and networking risks

## Settings

Choose **Settings…** from the menu bar menu (or **OpenFortiVPN Tray → Settings** when the app is focused, or **⌘,**).

- **Poll every _N_ seconds** — how often the app checks whether `ppp0` is up (1–120 seconds, default 3). Stored in `UserDefaults` under `pollingIntervalSeconds`.
- **Open at login** — registers or unregisters the app using `SMAppService` (Service Management). You must run a proper **`OpenFortiVPNTray.app`** bundle; if macOS shows **requires approval**, open **System Settings → General → Login Items** and approve the app.

## Connect behavior

Choose **Connect VPN…** from the tray menu:

- **Server picker** — Dallas or Denver
- **Connect** — saves the selected profile to `~/.config/intelepeer-vpn/profile`, then runs **`ipvpn-connect`** with the profile argument
- **Cancel** — closes the dialog before connect, or stops an in-flight connection attempt

The connect dialog stays visible while the app waits for `ppp0` to come up. It closes automatically on success and shows a failure/timeout message if the tunnel never appears.

## Disconnect behavior

**Disconnect VPN** runs **`ipvpn-disconnect`**, which:

1. Recreates a temporary sudo password file from `~/.config/intelepeer-vpn/env`
2. Sends **SIGINT** to `openfortivpn`, then **SIGTERM** if needed
3. Stops leftover `pppd` for `ppp0`
4. Removes `/tmp/openfortivpn.conf` and `/tmp/openfortivpn.log`
5. Waits until both `ppp0` is down and the `openfortivpn` process has exited

## Smoke test (optional)

Requires a valid `~/.config/intelepeer-vpn/env` and `openfortivpn` working:

```bash
./scripts/smoke-test.sh
```

Runs Dallas → disconnect → Denver → disconnect and verifies `ppp0` each time.

## Migrating from an older Hermes-based layout

If you automate VPN via **Hermes**, use the paste-ready prompt in **[docs/HERMES-AGENT-MIGRATION.md](docs/HERMES-AGENT-MIGRATION.md)**.

If you previously used `~/.hermes/.env` and `~/.hermes/bin/openfortivpn-*`:

1. `mkdir -p ~/.config/intelepeer-vpn`
2. `mv ~/.hermes/.env ~/.config/intelepeer-vpn/env` (or copy and `chmod 600`)
3. `mv ~/.hermes/openfortivpn-profile ~/.config/intelepeer-vpn/profile` if you want to keep the last site
4. Install the new **`ipvpn-*`** scripts into `~/.local/bin` as described above

## Icon meaning

| Icon              | Meaning                                      |
|-------------------|----------------------------------------------|
| Question mark     | First poll not finished yet                  |
| Open lock         | `ppp0` not up (disconnected)                 |
| Spinning arrows   | `openfortivpn` process is running, waiting for `ppp0` |
| Closed lock       | `ppp0` up with address (connected)           |

## Optional: passwordless sudo for `openfortivpn`

If your org allows it, you can add a `sudoers` rule so `SUDO_PASSWORD` is not required. This is **not** configured by this project; consult your IT policy.

## License

See [LICENSE](LICENSE) (MIT).
