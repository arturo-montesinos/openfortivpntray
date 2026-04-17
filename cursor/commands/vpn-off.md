# VPN off (disconnect)

The user ran **`/vpn-off`** to tear down the `openfortivpn` tunnel.

## Security

Do **not** echo `SUDO_PASSWORD` or VPN password values.

## Run

Execute in the terminal:

```bash
"${IPVPN_BIN_DIR:-$HOME/.local/bin}/ipvpn-disconnect"
```

## Verify

Confirm `ppp0` is gone and `pgrep -x openfortivpn` returns nothing. If something remains, report status without repeating sudo prompts or secrets.

## Missing binary

If the script is not found, direct the user to install helpers from [openfortivpntray](https://github.com/arturo-montesinos/openfortivpntray) into `~/.local/bin`.
