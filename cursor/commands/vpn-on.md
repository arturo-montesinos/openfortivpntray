# VPN on (connect)

The user ran **`/vpn-on`** to bring up the IntelePeer Fortinet SSL VPN via `openfortivpn`.

## Security

Do **not** echo passwords or the contents of `~/.config/intelepeer-vpn/env`.

## Run

Execute in the terminal:

```bash
"${IPVPN_BIN_DIR:-$HOME/.local/bin}/ipvpn-connect"
```

If the user message includes **`dallas`** or **`denver`**, pass that as the first argument instead of relying on the stored profile.

## Verify

Poll briefly until `ifconfig ppp0` succeeds and `pgrep -x openfortivpn` finds the process, or report failure and point to `/tmp/openfortivpn.log` (do not dump secrets).

## Missing binary

If the script is not found, direct the user to install helpers from [openfortivpntray](https://github.com/arturo-montesinos/openfortivpntray) into `~/.local/bin`.
