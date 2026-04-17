#!/usr/bin/env bash
# IntelePeer VPN + Cursor assets installer (macOS). Run from a clone of this repo.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TRAY_SRC="$(cd "$SCRIPT_DIR/.." && pwd)"

INSTALL_TRAY=1
SKIP_BREW=0

init_brew_path() {
  for p in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x "$p" ]]; then
      eval "$("$p" shellenv)" 2>/dev/null || true
      return 0
    fi
  done
  return 0
}

usage() {
  echo "Usage: $0 [--no-tray] [--skip-brew-check]"
  echo "Run from the openfortivpntray repository (scripts/ipvpn-connect must exist)."
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-tray) INSTALL_TRAY=0 ;;
    --skip-brew-check) SKIP_BREW=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
  esac
  shift
done

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "This installer supports macOS only." >&2
  exit 1
fi

if [[ ! -f "$TRAY_SRC/scripts/ipvpn-connect" ]]; then
  echo "Cannot find scripts/ipvpn-connect under $TRAY_SRC — run install.sh from a full clone of openfortivpntray." >&2
  exit 1
fi

echo "Using repo root: $TRAY_SRC"

ensure_brew() {
  init_brew_path
  if command -v brew >/dev/null 2>&1; then
    return 0
  fi
  if [[ "$SKIP_BREW" -eq 1 ]]; then
    echo "Homebrew not found. Install from https://brew.sh and re-run." >&2
    exit 1
  fi
  read -r -p "Homebrew not found. Install Homebrew now? [y/N] " ans
  if [[ "${ans:-}" =~ ^[yY] ]]; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    init_brew_path
  else
    echo "Homebrew is required for openfortivpn. Exiting." >&2
    exit 1
  fi
}

ensure_openfortivpn() {
  if command -v openfortivpn >/dev/null 2>&1; then
    return 0
  fi
  echo "Installing openfortivpn via Homebrew…"
  brew install openfortivpn
}

install_helpers() {
  mkdir -p "$HOME/.local/bin"
  for name in ipvpn-connect ipvpn-disconnect ipvpn-set-profile; do
    install -m 0755 "$TRAY_SRC/scripts/$name" "$HOME/.local/bin/$name"
  done
  echo "Installed ipvpn-* scripts to ~/.local/bin"
  case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *)
      echo ""
      echo "Add to ~/.zshrc: export PATH=\"\$HOME/.local/bin:\$PATH\""
      ;;
  esac
}

prompt_env_file() {
  local env_file="$HOME/.config/intelepeer-vpn/env"
  mkdir -p "$(dirname "$env_file")"
  if [[ -f "$env_file" ]]; then
    echo "Credentials file already exists: $env_file"
    return 0
  fi
  echo ""
  echo "Create $env_file (chmod 600). Values are not echoed."
  read -r -p "FortiVPN username: " vpn_user
  read -r -s -p "FortiVPN password: " vpn_pw
  echo ""
  read -r -s -p "macOS login password (for sudo / pppd): " sudo_pw
  echo ""
  umask 077
  {
    echo "FORTICLIENT_VPN_USER=$vpn_user"
    echo "FORTICLIENT_VPN_PASSWORD=$vpn_pw"
    echo "SUDO_PASSWORD=$sudo_pw"
  } > "$env_file"
  chmod 600 "$env_file"
  echo "Wrote $env_file"
}

prompt_profile() {
  read -r -p "Default VPN site [dallas/denver] (default dallas): " site
  site="${site:-dallas}"
  case "$site" in
    dallas|denver) ;;
    *) echo "Invalid site; using dallas." >&2; site=dallas ;;
  esac
  "$HOME/.local/bin/ipvpn-set-profile" "$site"
}

install_cursor_assets() {
  mkdir -p "$HOME/.cursor/rules" "$HOME/.cursor/skills/intelepeer-fortivpn-auth" "$HOME/.cursor/commands"
  install -m 0644 "$TRAY_SRC/cursor/rules/intelepeer-vpn-gitlab.mdc" "$HOME/.cursor/rules/"
  install -m 0644 "$TRAY_SRC/cursor/skills/intelepeer-fortivpn-auth/SKILL.md" "$HOME/.cursor/skills/intelepeer-fortivpn-auth/"
  for cmd in vpn.md vpn-on.md vpn-off.md; do
    install -m 0644 "$TRAY_SRC/cursor/commands/$cmd" "$HOME/.cursor/commands/"
  done
  echo "Installed Cursor rule, skill, and /vpn* slash commands under ~/.cursor/"
}

install_tray_app() {
  if [[ "$INSTALL_TRAY" -ne 1 ]]; then
    echo "Skipping menu bar app (--no-tray)."
    return 0
  fi
  read -r -p "Build and install OpenFortiVPNTray.app to /Applications? [Y/n] " ans
  if [[ -n "${ans:-}" && ! "${ans}" =~ ^[yY] ]]; then
    echo "Skipping tray app."
    return 0
  fi
  if ! xcode-select -p >/dev/null 2>&1; then
    echo "Xcode Command Line Tools not found. Run: xcode-select --install" >&2
    echo "Then re-run this installer or build manually: cd \"$TRAY_SRC\" && ./scripts/build-app.sh" >&2
    exit 1
  fi
  if ! command -v swift >/dev/null 2>&1; then
    echo "'swift' not on PATH after CLT install. Open Xcode once or fix xcode-select path." >&2
    exit 1
  fi
  (cd "$TRAY_SRC" && chmod +x scripts/build-app.sh && ./scripts/build-app.sh)
  rm -rf "/Applications/OpenFortiVPNTray.app"
  cp -R "$TRAY_SRC/OpenFortiVPNTray.app" /Applications/
  echo "Installed /Applications/OpenFortiVPNTray.app"
}

main() {
  init_brew_path
  ensure_brew
  ensure_openfortivpn
  install_helpers
  prompt_env_file
  prompt_profile
  install_cursor_assets
  install_tray_app
  echo ""
  echo "Done. Try: ipvpn-connect"
  echo "Smoke test: \"$TRAY_SRC/scripts/smoke-test.sh\""
}

main
