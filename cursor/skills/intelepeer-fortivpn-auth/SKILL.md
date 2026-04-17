---
name: intelepeer-fortivpn-auth
description: >-
  IntelePeer Fortinet SSL VPN (FortiClient / openfortivpn) workflow for macOS.
  Assumes VPN is required for work under ~/Dev/intelepeer.ai/ unless the user
  says otherwise. Use when touching GitLab, internal APIs, glab, or any
  IntelePeer network resources; when auth or connectivity fails; or when the
  user mentions FortiVPN, FortiClient, openfortivpn, or corporate VPN.
---

# IntelePeer FortiVPN (global assumption)

## Default assumption (read first)

For **any** work under `~/Dev/intelepeer.ai/`, **assume Fortinet SSL VPN authentication is required** for GitLab, internal services, and most corporate reachability unless the user explicitly states they are off-VPN or on a different network path.

Before spending time on GitLab token issues, `glab` failures, or "cannot reach internal host," **verify the VPN tunnel is actually up** (see Quick checks).

## When to use

- Workspace or task involves `~/Dev/intelepeer.ai/` and GitLab or internal resources.
- GitLab or internal auth failures may be VPN outages, not bad credentials.
- FortiClient.app is installed but GUI/CLI automation is unreliable; prefer `openfortivpn` for a repeatable CLI flow.
- User needs headless/command-line VPN instead of the FortiClient GUI.

## Key findings

- `epctrl` is for EMS/endpoint-control registration, **not** for connecting the SSL VPN tunnel.
- FortiClient's network extension can show **disconnected** while a separate `openfortivpn` tunnel is **up** — trust `ppp0` / routes / processes, not only the GUI or `scutil`.
- Prefer **`glab`** for GitLab once VPN is connected.
- FortiClient profiles on this machine (inspect as needed):

  `plutil -p '/Library/Application Support/Fortinet/FortiClient/conf/vpn.plist'`

- Known profiles:

  - **Dallas** → `dalcorpvpn.intelepeer.com:10443`
  - **Denver** → `dencorpvpn.intelepeer.com:10443`

## Prerequisites

1. macOS.
2. `openfortivpn` installed — `which openfortivpn && openfortivpn --version`
3. Credentials in **`~/.config/intelepeer-vpn/env`** (mode `600`):

   - `FORTICLIENT_VPN_USER`
   - `FORTICLIENT_VPN_PASSWORD`
   - `SUDO_PASSWORD`

4. **sudo** required (`openfortivpn` uses `pppd`, routes, DNS).

## Quick checks

```bash
which openfortivpn
openfortivpn --version
ifconfig ppp0
pgrep -fl openfortivpn
pgrep -fl pppd
```

`scutil --nc status "VPN"` reflects FortiClient's extension, **not** `openfortivpn`.

## Connect workflow

**Do not print secrets** in chat or logs.

1. Preferred: `~/.local/bin/ipvpn-set-profile dallas` (or `denver`), then `~/.local/bin/ipvpn-connect`.
2. Helper behavior (see **openfortivpntray** `scripts/ipvpn-connect`):
   - reads the selected profile from `~/.config/intelepeer-vpn/profile` when no profile arg is passed
   - `ipvpn-set-profile` updates that file explicitly
   - writes `/tmp/intelepeer-vpn-sudo-pw` and `/tmp/openfortivpn.conf`
   - removes `/tmp/intelepeer-vpn-sudo-pw` right after launch (background mode)
   - keeps `/tmp/openfortivpn.conf` for the lifetime of the tunnel
   - logs to `/tmp/openfortivpn.log`
   - includes `trusted-cert` pin for IntelePeer gateways (required for some sites, e.g. Denver)
3. Verify `ppp0`, routes, and DNS after connect.
4. Disconnect with `~/.local/bin/ipvpn-disconnect`.
5. Environment overrides: `IPVPN_PROFILE_PATH`, `IPVPN_ENV_PATH`, `IPVPN_BIN_DIR`, `IPVPN_OPENFORTIVPN_BIN`.

### Preferred helper scripts

```bash
~/.local/bin/ipvpn-set-profile dallas
~/.local/bin/ipvpn-connect
~/.local/bin/ipvpn-disconnect
```

Use `denver` instead of `dallas` when needed. `ipvpn-connect denver` works as a one-off override and also updates the stored profile.

### Dallas — manual connect command

```bash
python3 - <<'PY'
from pathlib import Path
p = Path.home() / ".config/intelepeer-vpn/env"
vals = {}
for line in p.read_text().splitlines():
    if "=" in line and not line.lstrip().startswith("#"):
        k, v = line.split("=", 1)
        vals[k] = v
Path("/tmp/intelepeer-vpn-sudo-pw").write_text(vals["SUDO_PASSWORD"])
Path("/tmp/openfortivpn.conf").write_text("\n".join([
    "host = dalcorpvpn.intelepeer.com",
    "port = 10443",
    f"username = {vals['FORTICLIENT_VPN_USER']}",
    f"password = {vals['FORTICLIENT_VPN_PASSWORD']}",
    "trusted-cert = 35a882b4c50ad6dd89fccfa6a945d64a338b01c54c01f2b432ff2021ce970579",
    "set-routes = 1",
    "set-dns = 0",
    "pppd-use-peerdns = 1",
]))
PY
/usr/bin/sudo -S -k "$(command -v openfortivpn)" -c /tmp/openfortivpn.conf < /tmp/intelepeer-vpn-sudo-pw
```

### Denver — same pattern

Use `host = dencorpvpn.intelepeer.com` and `port = 10443` in the config block above.

### DNS on macOS (preferred: `pppd` peer DNS)

Use **`set-dns = 0`** and **`pppd-use-peerdns = 1`** so `pppd` publishes VPN DNS into macOS instead of `openfortivpn` only editing `/etc/resolv.conf`. Most apps use the resolver shown by **`scutil --dns`**, not `/etc/resolv.conf`.

### Sudo note

Prefer the temp-file pipe for sudo password; `printf "$SUDO_PASSWORD" | sudo -S ...` was unreliable in some environments.

## Success indicators

Examples: `Connected to gateway.`, `Authenticated.`, `Remote gateway has allocated a VPN.`, `Negotiation complete.`, `Interface ppp0 is UP.`, `Tunnel is up and running.`

## Verification after connect

```bash
ifconfig ppp0
netstat -rn | grep ppp0
pgrep -fl openfortivpn
pgrep -fl pppd
```

Prefer verifying DNS with **`scutil --dns`** (VPN resolvers), not only `/etc/resolv.conf`.

## Operational caveat

FortiClient GUI / `scutil` may still show disconnected when using `openfortivpn` — trust interface, process, and route checks.

## Disconnect

```bash
~/.local/bin/ipvpn-disconnect
```

## Troubleshooting

- GitLab/internal failures → confirm VPN first.
- Browser issues may still be Cloudflare or auth — try `glab` before blaming VPN.
- `epctrl` ≠ VPN connect.
- Wrong routing → `netstat -rn` for `ppp0`.
- Keep `/tmp/openfortivpn.conf` until disconnect; removing it immediately after launch can break the session.
- Certificate errors → `ipvpn-connect` already pins the gateway cert; if a gateway rotates certs, update the fingerprint in `scripts/ipvpn-connect`.
- Sudo fails → use temp-file pipe, not brittle shell env interpolation.
- Other office → match host/port from `vpn.plist`.

## Recommended agent behavior

1. For repos under `~/Dev/intelepeer.ai/`, **default to VPN + `glab`** unless the user opts out.
2. Before deep-diving GitLab auth errors, **check tunnel state** (`ppp0`, processes, routes).

## Cursor slash commands (optional)

If installed from this repo into `~/.cursor/commands/`, the user can run **`/vpn`** (with `on` / `off` in the message), **`/vpn-on`**, or **`/vpn-off`** in Cursor chat so the agent runs `ipvpn-connect` / `ipvpn-disconnect`. See `cursor/commands/*.md`.

## Source of truth

Canonical scripts and menu bar app: **https://github.com/arturo-montesinos/openfortivpntray**
