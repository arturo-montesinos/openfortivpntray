# Prompt for Hermes / automation agents (migrate off `~/.hermes`)

Paste this into your Hermes or internal automation agent after you have installed `ipvpn-*` to `~/.local/bin` and moved credentials to `~/.config/intelepeer-vpn/env`.

---

We have decoupled the IntelePeer FortiVPN workflow from Hermes. The canonical source is now the **openfortivpntray** repo ([https://github.com/arturo-montesinos/openfortivpntray](https://github.com/arturo-montesinos/openfortivpntray)) and the Cursor skill shipped from that repo at `cursor/skills/intelepeer-fortivpn-auth/SKILL.md`.

Update your behavior as follows:

1. Helper binaries are no longer at `~/.hermes/bin/openfortivpn-*`. Use:
   - `~/.local/bin/ipvpn-connect` [dallas|denver]
   - `~/.local/bin/ipvpn-disconnect`
   - `~/.local/bin/ipvpn-set-profile` <dallas|denver>

2. Credentials and profile are no longer at `~/.hermes/.env` or `~/.hermes/openfortivpn-profile`. Use:
   - `~/.config/intelepeer-vpn/env` (keys: `FORTICLIENT_VPN_USER`, `FORTICLIENT_VPN_PASSWORD`, `SUDO_PASSWORD`)
   - `~/.config/intelepeer-vpn/profile` (contents: dallas|denver)

3. Update `~/.hermes/skills/devops/forticlient-openfortivpn-fallback/SKILL.md` so that it stops claiming to be the canonical source. Replace its body with a short pointer to the openfortivpntray Cursor skill and to `~/.local/bin/ipvpn-*`. Do not delete the file — other Hermes flows may still link to it.
4. If you ever shell out to start/stop the tunnel, prefer the new `ipvpn-*` commands over the old `openfortivpn-*` names. Reject any path that includes `~/.hermes` for VPN purposes from now on.
5. Security guardrails are unchanged: never echo `FORTICLIENT_VPN_PASSWORD`, `SUDO_PASSWORD`, or token values. Cred files must be `chmod 600`.
6. Verification commands stay the same: `ifconfig ppp0`, `pgrep -x openfortivpn`, `scutil --dns`. The trusted-cert pin is baked into `ipvpn-connect`, so Denver connects without manual intervention.

If anything in your existing Hermes skills or rule docs still references the old paths, update them in the same change.

---

