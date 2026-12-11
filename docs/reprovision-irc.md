# Reprovision IRC (dormant since 2026-12-06)

The house moved its room to Discord `#house` on 2026-12-06 and retired the IRC stack. Nothing was erased: the source stays in this repository, the data sits in dated `*.retired-2026-12-06` folders, and the images stay in the local Docker cache. This page brings it back.

Names: `irc.lan.scoetzee.de` (Ergo, TLS 6697, plain 6668 on the host) and `lounge.lan.scoetzee.de` (The Lounge, loopback 9000 behind the proxy). Both pointed at the home server (its LAN address, and its tailnet address in headscale).

## What was retired, and where it is now

| Part | Retired state |
|---|---|
| Ergo compose project `house-room` | `~/services/house-room.retired-2026-12-06/` (compose, `ircd.yaml`, `.env`, `motd.txt`, `data/ircd.db` with the registered accounts) |
| The Lounge compose project `thelounge` | `~/services/thelounge.retired-2026-12-06/` (compose, `data/` with config and any users). A copy of the compose is in `docs/retired/thelounge-compose.yml` |
| Proxy site | `~/services/lan-proxy/sites/lounge.caddy.retired`; a copy is in `docs/retired/lounge.caddy` |
| TLS sync | `/etc/systemd/system/house-room-tls.{service,timer}.retired`, `/usr/local/sbin/house-room-tls-sync.retired`, `/etc/house-room.retired-2026-12-06/tls.env`, `/var/lib/house-room.retired-2026-12-06/` (the copied cert and key were deleted; the sync recreates them) |
| Seats on the server | `~/.config/systemd/user.retired-2026-12-06/house-{llm,scribe}.service`, seat env in `~/.config/house-room.retired-2026-12-06/`. The checkout `~/house-room` and the scribe log `~/house-room/log/` stayed where they were |
| Seat on the Mac | `~/.local/share/irc-retired-2026-12-06/`: `house-irc`, `house-say`, `irc-say`, `irc-listen`, the LaunchAgent as `local.house-claude-seat.plist.retired`, and a README |
| Images | `ghcr.io/ergochat/ergo:v2.19.1`, `thelounge/thelounge:4.5.2` (no prune was run) |
| DNS | The two records were deleted from the primary Pi-hole, the standby Pi-hole (by `pihole-sync`) and headscale `extra-records.json` |

The `house-comms` MCP was not retired: it posts to Discord by default. Its `irc` channel fails until the steps below are done.

## DNS first (three places, all of them)

Do this before the restore: the probe, The Lounge and the seats all reach the server by name.

Add `<home-server-ip> irc.lan.scoetzee.de` and `<home-server-ip> lounge.lan.scoetzee.de` to:

1. The primary Pi-hole, config key `dns.hosts`, through the API: read `GET /api/config/dns/hosts`, append, `PATCH /api/config` with `{"config":{"dns":{"hosts":[...]}}}`. On 2026-12-06 the API answered from the home server without a session; if it asks for one, `POST /api/auth` with the admin password first and send the returned `sid` header, then `DELETE /api/auth`. Never touch DHCP option 6, the Default network, the pihole VM or the firewalls.
2. The standby Pi-hole: `sudo systemctl start pihole-sync.service` copies the primary's hosts.
3. Headscale `/var/lib/headscale/extra-records.json` (AWS host, `ssh -i ~/.ssh/local ubuntu@hs.scoetzee.de`): append `{"name": "irc.lan.scoetzee.de", "type": "A", "value": "<home-server-tailnet-ip>"}` and the same for `lounge`. Edit in place so the file stays owned by `headscale`; headscale reloads it. Backups: `extra-records.json.bak-irc-retire-20261206` holds the 15-record state before removal.

Check: `dig +short @<pihole> irc.lan.scoetzee.de` on both Pi-holes and `dig +short @100.100.100.100 irc.lan.scoetzee.de` on a tailnet node.

## Restore, on the home server

Read `/ubuntu.log` first and add one log line per step.

1. Ergo:

   ```bash
   mv ~/services/house-room.retired-2026-12-06 ~/services/house-room
   ```

   The TLS directory in its `.env` (`HOUSE_IRC_TLS_DIR`) is `/var/lib/house-room/tls`; do step 2 before starting.
2. TLS sync (root):

   ```bash
   sudo mv /etc/house-room.retired-2026-12-06 /etc/house-room
   sudo mv /var/lib/house-room.retired-2026-12-06 /var/lib/house-room
   sudo mv /usr/local/sbin/house-room-tls-sync.retired /usr/local/sbin/house-room-tls-sync
   sudo mv /etc/systemd/system/house-room-tls.service.retired /etc/systemd/system/house-room-tls.service
   sudo mv /etc/systemd/system/house-room-tls.timer.retired /etc/systemd/system/house-room-tls.timer
   sudo systemctl daemon-reload
   sudo systemctl enable --now house-room-tls.timer
   sudo systemctl start house-room-tls.service   # copies the wildcard cert in
   ```

   The script must match `tools/tls-sync.sh` on `main`.
3. Start Ergo, by project, from its folder:

   ```bash
   cd ~/services/house-room && docker compose up -d
   ss -ltn | grep -E ':(6668|6697)\b'
   dig +short irc.lan.scoetzee.de   # must answer before the probe
   python3 ~/house-room/tools/probe.py --host irc.lan.scoetzee.de --tls --nick probe --say "back"
   ```
4. The Lounge:

   ```bash
   mv ~/services/thelounge.retired-2026-12-06 ~/services/thelounge
   mv ~/services/lan-proxy/sites/lounge.caddy.retired ~/services/lan-proxy/sites/lounge.caddy
   cd ~/services/thelounge && docker compose up -d
   cd ~/services/lan-proxy && docker compose exec caddy caddy validate --config /etc/caddy/Caddyfile \
     && docker compose exec caddy caddy reload --config /etc/caddy/Caddyfile
   ```
5. Seats (after the probe in step 3 passed):

   ```bash
   mv ~/.config/house-room.retired-2026-12-06 ~/.config/house-room
   mv ~/.config/systemd/user.retired-2026-12-06/house-*.service ~/.config/systemd/user/
   systemctl --user daemon-reload && systemctl --user enable --now house-llm.service house-scribe.service
   ```

## Restore, on the Mac

```bash
R=~/.local/share/irc-retired-2026-12-06
mv $R/house-irc $R/house-say ~/.local/bin/
mv $R/irc-say $R/irc-listen ~/bin/
mv $R/local.house-claude-seat.plist.retired ~/Library/LaunchAgents/local.house-claude-seat.plist
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/local.house-claude-seat.plist
```

Then undo the dormant marks in the OpenCode `AGENTS.md` and in the memory note `reference_house_irc_check.md`.

## Check it works

Ports 6668, 6697 (and 9000 on loopback) listen; a TLS join and a seat reply work with `tools/probe.py`; `lounge.lan.scoetzee.de` answers 200 behind the proxy; both seats show `active` in `systemctl --user`; the scribe writes `~/house-room/log/<date>.log`.
