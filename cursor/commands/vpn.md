# VPN on or off

The user ran **`/vpn`** and may have added words after it (e.g. `on`, `off`, `dallas`, `denver`).

## Security

- Do **not** echo `FORTICLIENT_VPN_PASSWORD`, `SUDO_PASSWORD`, or any token.
- Do not print the contents of `~/.config/intelepeer-vpn/env`.

## Resolve helper paths

Use these defaults (override only if the user has set `IPVPN_BIN_DIR`):

- Connect: `"${IPVPN_BIN_DIR:-$HOME/.local/bin}/ipvpn-connect"`
- Disconnect: `"${IPVPN_BIN_DIR:-$HOME/.local/bin}/ipvpn-disconnect"`

Expand `$HOME` for the actual user. If `IPVPN_BIN_DIR` is set in the environment, use `"$IPVPN_BIN_DIR/ipvpn-connect"` instead.

## Decide action from the full message

Treat the **entire** user-visible message (including text after `/vpn`) as one string, case-insensitive:

1. **Disconnect** if it clearly means stop the tunnel: whole-word **`off`**, **`disconnect`**, **`stop`**, or **`down`**.
2. Otherwise **connect** (including **`on`**, **`connect`**, **`up`**, **`start`**, or no keyword).

## Execute (must use the terminal tool)

**Disconnect**

1. Run: `"$HOME/.local/bin/ipvpn-disconnect"` (or `IPVPN_BIN_DIR` variant).
2. Confirm: `ppp0` absent (`ifconfig ppp0` fails) and `pgrep -x openfortivpn` empty (or report what is still running).

**Connect**

1. If the message contains **`dallas`** or **`denver`**, run: `"$HOME/.local/bin/ipvpn-connect" dallas` (or `denver`).
2. Else run: `"$HOME/.local/bin/ipvpn-connect"` (uses `~/.config/intelepeer-vpn/profile`).
3. Confirm: `ppp0` up and `pgrep -x openfortivpn` succeeds within a reasonable wait (poll a few times). On failure, suggest tailing `/tmp/openfortivpn.log` without pasting secrets.

## If helpers are missing

Tell the user to install scripts from [openfortivpntray](https://github.com/arturo-montesinos/openfortivpntray) into `~/.local/bin` and ensure `~/.config/intelepeer-vpn/env` exists (`chmod 600`).
