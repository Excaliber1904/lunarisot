# Putting TibiaOT online (Linux VPS)

This moves the tested local setup onto a rented Ubuntu server. The installer sets up the same pieces
you run locally: Canary v3.6.1 with the real map, the login server, the MyAAC website and MariaDB.
On top of that it adds HTTPS, a firewall, automatic restarts, daily backups and security updates.

## 1. Rent a VPS

| Setting | Choose |
|---|---|
| Image / OS | **Ubuntu 24.04 LTS** (x64). Canary's Linux build targets 24.04 |
| Size | **4 vCPU, 8 GB RAM, 40 GB+ SSD**. Canary alone uses ~1.4 GB with the real map before any players join |
| Location | Close to most of your players (lower ping) |
| Extras | **DDoS protection** matters: OT servers are frequent DDoS targets. Prefer a provider that includes it for game traffic |
| Login | Add an **SSH key** at creation (below), not just a password |

Create the SSH key once on this PC (PowerShell). Pick a passphrase you'll remember:

```powershell
ssh-keygen -t ed25519
Get-Content $env:USERPROFILE\.ssh\id_ed25519.pub   # paste this line into the provider's "SSH key" field
```

## 2. Get a domain and point it at the VPS

Buy a domain from any registrar. In its DNS settings, add an **A record**:

| Type | Name | Value |
|---|---|---|
| A | `play` (or `@` for the bare domain) | your VPS's public IPv4 |

That gives you e.g. `play.yourdomain.com`. DNS can take a few minutes to an hour. Check with
`nslookup play.yourdomain.com`.

## 3. Build the upload bundle and the player client (on this PC)

The bundle ships the Linux login server from `deploy\bundle\login-server\login-server`. After any change to
`deploy\login-server-overrides\` (our changes to opentibiabr/login-server), rebuild it first (stop the local login
server before, it rebuilds `login-server\login-server.exe` too):

```powershell
powershell -ExecutionPolicy Bypass -File deploy\build-login-server.ps1
```

```powershell
cd C:\Users\svega\TibiaOT
powershell -ExecutionPolicy Bypass -File deploy\build-bundle.ps1 -Domain play.yourdomain.com
```

Creates in `deploy\out\`:
- `tibiaot-bundle.tar.gz` (~33 MB): installer, datapack, website, login server
- `LunarisOT-client.zip` (~360 MB): the 15.11 client, pointed at `https://play.yourdomain.com/login.php`

## 4. Upload and install

```powershell
scp deploy\out\tibiaot-bundle.tar.gz root@YOUR_VPS_IP:/root/
ssh root@YOUR_VPS_IP
```

On the VPS:

```bash
tar -xzf tibiaot-bundle.tar.gz
cd tibiaot-bundle
sudo bash install.sh --domain play.yourdomain.com --email you@example.com
```

`--email` is for the free Let's Encrypt HTTPS certificate; passing it means you accept the
[Let's Encrypt Subscriber Agreement](https://letsencrypt.org/repository/). Other options: `--name "My OT"`,
`--timezone America/New_York` (the daily server save runs at 06:00 in this zone), `--location USA`,
and `--ip` if the installer says it can't detect your public IP.

The installer takes 5-10 minutes. It downloads Canary's Linux build and the real map straight from
GitHub, checks their checksums, and ends with a login test. At the end it prints the **admin
password**, which is also saved in `/etc/tibiaot/credentials.env` (root only).

If DNS wasn't pointing at the server yet, it skips HTTPS and tells you. Fix DNS, then run the
same command again. Re-running is safe.

## 5. Give players the client

```powershell
scp deploy\out\LunarisOT-client.zip root@YOUR_VPS_IP:/var/www/tibiaot/files/
```

The website's **Downloads** page already links it (`https://play.yourdomain.com/files/LunarisOT-client.zip`)
with instructions: extract it and run `bin\client.exe`.

Players create their account and character on the website, then log in to the client with their **email**.

## Day to day (on the VPS)

| Command | Does |
|---|---|
| `tibiaot status` | services + players online |
| `tibiaot logs` | live game server log (Ctrl+C to leave; the server keeps running) |
| `sudo tibiaot restart` | save and restart the game server |
| `sudo tibiaot stop` / `start` | save and stop / start |
| `sudo tibiaot backup` | database backup now |
| `sudo tibiaot test-login` | log the GOD character in to check everything works |

- The server saves and restarts itself every day at 06:00 (real Tibia style), and restarts after a crash.
- Backups: every day at 06:20 in `/opt/tibiaot/backups`, kept 14 days. **Copy them off the server now and then**:
  `scp root@YOUR_VPS_IP:/opt/tibiaot/backups/*.sql.gz C:\Users\svega\TibiaOT\backups\`
- Security updates install automatically. Reboot now and then when `sudo apt list --upgradable` shows kernel updates.

## Where things are on the VPS

| Path | Contents |
|---|---|
| `/opt/tibiaot/server` | Canary (`config.lua`, datapack, map) |
| `/opt/tibiaot/login-server` | login server + `.env` |
| `/var/www/tibiaot` | website |
| `/etc/tibiaot/credentials.env` | database + admin passwords |
| `/opt/tibiaot/backups` | database backups |

Firewall (ufw) allows only SSH, 80, 443, 7171 and 7172. The database and login server only listen on localhost.

## Not set up yet (later steps)

- **E-mail** (SMTP) for password recovery and verification: admin panel → Settings → Mail
- **Rates / stages**, PvP type: `config.lua` (`rateExp`, `rateSkill`, `rateLoot`, `rateMagic`, `worldType`; currently all 1x like real Tibia) and `data/stages.lua` with `rateUseStages = true`
- **Hardening SSH**: once key login works, set `PasswordAuthentication no` in `/etc/ssh/sshd_config`
- **Off-site backups** on a schedule
