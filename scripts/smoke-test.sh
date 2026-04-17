#!/usr/bin/env bash
# Sequential Dallas / Denver connect test. Requires ~/.config/intelepeer-vpn/env with
# FORTICLIENT_VPN_USER, FORTICLIENT_VPN_PASSWORD, SUDO_PASSWORD.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HELPER_DIR="${IPVPN_HELPERS_DIR:-$SCRIPT_DIR}"

ENV_FILE="${IPVPN_ENV_PATH:-$HOME/.config/intelepeer-vpn/env}"
if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing $ENV_FILE — create it with VPN credentials (see README)." >&2
  exit 1
fi

wait_ppp_up() {
  local max="${1:-90}"
  local i=0
  while (( i < max )); do
    if ifconfig ppp0 >/dev/null 2>&1 && pgrep -x openfortivpn >/dev/null 2>&1; then
      echo "OK: tunnel up after ${i}s"
      return 0
    fi
    sleep 1
    i=$((i + 1))
  done
  echo "FAIL: tunnel not up after ${max}s" >&2
  [[ -f /tmp/openfortivpn.log ]] && tail -30 /tmp/openfortivpn.log >&2
  return 1
}

wait_clean() {
  local max="${1:-45}"
  local i=0
  while (( i < max )); do
    if ! ifconfig ppp0 >/dev/null 2>&1 && ! pgrep -x openfortivpn >/dev/null 2>&1; then
      echo "OK: fully clean after ${i}s"
      return 0
    fi
    sleep 1
    i=$((i + 1))
  done
  echo "FAIL: still dirty after ${max}s" >&2
  return 1
}

set +e
"$HELPER_DIR/ipvpn-disconnect" >/dev/null 2>&1
set -e
sleep 2

for profile in dallas denver; do
  echo ""
  echo "========== TEST: $profile =========="
  "$HELPER_DIR/ipvpn-connect" "$profile"
  wait_ppp_up 90
  echo "Profile file: $(tr -d '\r\n' < "${IPVPN_PROFILE_PATH:-$HOME/.config/intelepeer-vpn/profile}")"
  "$HELPER_DIR/ipvpn-disconnect"
  wait_clean 45
  echo "========== PASS: $profile =========="
done

echo ""
echo "All sequential tests completed successfully."
