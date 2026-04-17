#!/usr/bin/env bash
# Remove ipvpn helpers and Cursor assets installed by scripts/install.sh (macOS).
set -euo pipefail

echo "This will remove:"
echo "  - ~/.local/bin/ipvpn-connect ipvpn-disconnect ipvpn-set-profile"
echo "  - ~/.cursor/rules/intelepeer-vpn-gitlab.mdc"
echo "  - ~/.cursor/skills/intelepeer-fortivpn-auth/SKILL.md"
echo "  - ~/.cursor/commands/vpn.md vpn-on.md vpn-off.md"
echo "It will NOT remove ~/.config/intelepeer-vpn/env or /Applications/OpenFortiVPNTray.app"
read -r -p "Continue? [y/N] " ans
if [[ ! "${ans:-}" =~ ^[yY] ]]; then
  echo "Aborted."
  exit 0
fi

for f in ipvpn-connect ipvpn-disconnect ipvpn-set-profile; do
  rm -f "$HOME/.local/bin/$f"
done

rm -f "$HOME/.cursor/rules/intelepeer-vpn-gitlab.mdc"
rm -f "$HOME/.cursor/skills/intelepeer-fortivpn-auth/SKILL.md"
rmdir "$HOME/.cursor/skills/intelepeer-fortivpn-auth" 2>/dev/null || true

for cmd in vpn.md vpn-on.md vpn-off.md; do
  rm -f "$HOME/.cursor/commands/$cmd"
done

echo "Removed helpers and Cursor assets."
