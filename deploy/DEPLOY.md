# Putting TibiaOT online (Linux VPS)

This moves the tested local setup onto a rented Ubuntu server. The installer sets up the same pieces
you run locally: Canary v3.6.1 with the real map, the login server, the MyAAC website and MariaDB.
On top of that it adds HTTPS, a firewall and fail2ban, automatic restarts, daily backups with a weekly restore drill
(and optional encrypted off-site copies), a health check that warns staff on Discord, and security updates. Re-running
it with a new bundle updates the server and keeps everything that lives only there ("Updating the server").

## 1. Rent a VPS

| Setting | Choose |
|---|---|
| Image / OS | **Ubuntu 24.04 LTS** (x64). Canary's Linux build targets 24.04 |
| Size | **A fast single core first** (Canary runs the game on one main thread), 6-8 cores, **32 GB RAM**, NVMe, 1 Gbps unmetered: sized for 300-700 players. Canary alone uses about 1.5 GB with the real map before players join |
| Location | US East / Miami (D4) |
| Extras | **DDoS protection for the game ports** (7171, 7172): Cloudflare covers only the website. OT servers are frequent DDoS targets |
| Login | Add an **SSH key** at creation (below), not just a password |

**Which host and plan:** `deploy/HOSTING-RESEARCH.md` (2026-10-04: Tempest's Miami VDS after four questions to its
sales chat, or OVHcloud's RISE-GAME-1 in Vint Hill; what to order and the first steps after buying).

Create the SSH key once on this PC (PowerShell). Pick a passphrase you'll remember:

```powershell
ssh-keygen -t ed25519
Get-Content $env:USERPROFILE\.ssh\id_ed25519.pub   # paste this line into the provider's "SSH key" field
```

## 2. Get a domain and point it at the VPS

**Ours is `lunarisot.com`** (bought 2026-10-03 at Cloudflare Registrar; its mail is Google Workspace, already set up).
In Cloudflare's DNS add an **A record**:

| Type | Name | Value | Proxy |
|---|---|---|---|
| A | `@` (the bare domain, `lunarisot.com`) | your VPS's public IPv4 | proxied (orange cloud) or DNS only: both work; the installer reads the real visitor address behind Cloudflare |

With the proxy on, two Cloudflare settings matter. **SSL/TLS mode:** set **Full (strict)** once the installer has the
certificate (step 4), and never **Flexible**: the server sends HTTP to HTTPS, so Flexible ends in "too many
redirects". **www:** the server answers only `lunarisot.com` over HTTPS and refuses other names, so add no `www`
record, or add a proxied one together with a Cloudflare Redirect Rule from `www.lunarisot.com` to `lunarisot.com`
(without that rule Cloudflare shows error 525 for `https://www.`).

(Added 2026-10-07 by client chat 3.) **The Lunaris Client follows no redirect** (`deploy/ltc/cxx/c12-no-redirects.diff`,
Astra 04's B-04): its login, its update check, the news and the Store's pictures come only from the addresses they are
given, never from where an answer redirects them. So build the players' client for the site's own name
(`deploy\build-bundle.ps1 -Domain lunarisot.com`, never `www.`, which is redirected), and keep the update files and the
Store pictures where nginx serves them directly (no host that redirects, such as a release page). A move to another
name or path later must keep the old one answering `/login.php` and `/files/update/` itself, not by a redirect, until
every client has updated to a build for the new one.

Leave the existing MX, SPF, DKIM (`google._domainkey`) and DMARC records alone (the support mail). DNS can take a few
minutes to an hour. Check with `nslookup lunarisot.com`. The examples below say `play.yourdomain.com`: use
`lunarisot.com`.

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
- `tibiaot-bundle.tar.gz` (well over 100 MB since the outfit pictures: it carries the client's sprite sheets for them,
  about 110 MB): installer, datapack, website, login server, the outfit drawing tool
- `LunarisClient-4.1-windows.zip` (~235 MB): the Lunaris Client (OTClient with the built-in helpers, `deploy\ltc`, and
  our own exe from `deploy\ltc\build-otc.ps1`), pointed at `https://play.yourdomain.com/login.php`, the only client we
  offer (D104, 2026-10-14: the 15.11 game client's zip, `LunarisOT-client.zip`, is no longer built or uploaded); built only when the OTClient release files
  are in `otclient\4.1\` (Phase 4). The command also signs it as a stable release (`deploy\ltc\release-update.ps1`, the
  stable-a key; it refuses a build with uncommitted changes) into `update\`, the players' update feed, and the zip
  carries that release's baseline (so a copy unpacked over a newer one is set right by its next update check)
- a `.sha256` file next to each

No Android app: it is paused (owner D66, 2026-10-04; `deploy\ltc\ANDROID.md` still builds one when it comes back).

**The two clients carry the server's game login key**, which the VPS makes at its first install (step 4, "The game
login key"). Until `deploy\keys\game-key-production.txt` exists, this command builds the bundle only and says so:
upload and install it, then run the same command again for the clients.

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

**Lock the admin panel to your own address:** add `--admin-ip <your home IP>` (several: separated by commas; a range
like `198.51.100.0/24` works too). Only those addresses can open `/admin` from then on; the list is remembered for later
runs, `--admin-ip none` removes it. Find your IP on any "what is my IP" page. If your home IP changes, re-run the
installer with the new one (over SSH, which the list does not affect).

The installer writes the nginx site itself on every run (security headers, rate limits on login and sign-up, PHP only
at the website's entry points); certbot only fetches and renews the certificate (`--webroot`) and never edits nginx.

The installer takes 5-10 minutes, and about 10 more the first time: it **builds our own Canary** on the server (the
bundle's Canary v3.6.1 source with our engine fixes, `canary-fixes/`: about 7 minutes on the OVH server, measured
2026-10-07). That build downloads only vcpkg's ports at Canary's pinned commit and the 25 files
`canary-build-downloads.txt` lists (about 230 MB from GitHub, each file checked by its SHA-512), and keeps about 5 GB
in `/var/lib/tibiaot-build` so later builds take minutes. If it fails, the installer says so in capitals
(`OUR CANARY BUILD FAILED`) and the server keeps the Canary it had; on a first install that is Canary's official
Linux release, WITHOUT our engine fixes: fix the cause and run the installer again. The summary's "Engine:" line
names what runs. The installer downloads the real map straight from GitHub, checks its checksum, and ends with a
login test. At the end it prints the **admin
password**, which is also saved in `/etc/tibiaot/credentials.env` (root only).

If DNS wasn't pointing at the server yet, it skips HTTPS and tells you. Fix DNS, then run the
same command again. Re-running is safe.

### The game login key (after the first install)

The game client encrypts each login (its session and the key for the rest of the connection) with the server's
public key. Canary ships with the public OTServ key every OT server shares, so the first install makes this server's
own: `/opt/tibiaot/server/key.pem`, the private half, which never leaves the VPS (only inside the backups), and prints
its fingerprint ("Game login key fingerprint ..."). The clients need the public half. On this PC:

```powershell
scp root@YOUR_VPS_IP:/opt/tibiaot/server/key.pub.txt deploy\keys\game-key-production.txt
powershell -ExecutionPolicy Bypass -File deploy\build-bundle.ps1 -Domain play.yourdomain.com
```

Logging in as a sudo user instead of root (OVH: `ubuntu`)? The server folder is closed to it: copy the file out first,
`ssh ubuntu@YOUR_VPS_IP "sudo install -m 644 /opt/tibiaot/server/key.pub.txt ~/key.pub.txt"`, then
`scp ubuntu@YOUR_VPS_IP:key.pub.txt deploy\keys\game-key-production.txt`. Copy it with `scp`, not PowerShell's `>`
(which writes UTF-16); `build-bundle.ps1` checks the file whole (hex, decimal, fingerprint) and refuses a broken one.

Check that the `fingerprint=` line in the copied file is the one the installer printed, then give players the clients
(step 5). The file is public (every client holds it) and stays in git. From then on every bundle carries it, and an
install whose `key.pem` does not match it stops with a message: a new key would lock out every client players have.

- **Keep `key.pem`:** it is in the daily secrets backup (Backups). On a new VPS, put it back before anything else
  (Restore, step 5).
- **A new key on purpose** (only if `key.pem` leaked): every player must download the client again. Delete
  `deploy\keys\game-key-production.txt` and build a bundle, delete `/opt/tibiaot/server/key.pem`, install (it makes a
  new key), then copy the new `key.pub.txt` back as above and build and upload the clients.
- This PC's test server has its own key too (`deploy\new-game-key.ps1`, in `server\`); the local client builds use it.

### Updating the server (a new bundle)

Build a new bundle on this PC (step 3), upload it, delete the old unpacked folder (only the upload folder: the installed
server lives in `/opt/tibiaot` and `/var/www/tibiaot`), unpack the new one and run the installer again with the same
options. Unpacking over the old folder would leave files the new bundle dropped, and the installer would keep them:

```bash
rm -rf ~/tibiaot-bundle
tar -xzf tibiaot-bundle.tar.gz
cd tibiaot-bundle
sudo bash install.sh --domain play.yourdomain.com --email you@example.com
```

What a re-run changes and what it keeps:

| Part | On a re-run |
|---|---|
| Website code (plugins, templates, pages, `system/`, `admin/`, pictures) | **New and changed files arrive.** Files the new bundle no longer has are moved out. The old copies of both go to `/opt/tibiaot/backups/website-<time>/` (`replaced/`, `removed/`), kept 30 days. The installer prints one line, e.g. "Website: 2 new, 5 changed, 1 removed" |
| `config.local.php`, client downloads (`files/`), drawn outfit pictures, logs, sessions | **Never touched** |
| Uploads (guild logos, editor and gallery pictures) | **Kept.** The bundle's own pictures in those folders are updated |
| The Discord invite and social links (`templates/tibiacom/config.ini`) | **A link set on the VPS is kept.** A link left empty there takes the bundle's. Everything else in that file comes from the bundle |
| Payment keys, Discord bridge settings (`/opt/tibiaot/*.local.php`) | **Never touched** (made once) |
| MyAAC's caches | **Cleared**, so new pages and plugins show at once |
| The database, passwords, the map | **Kept** |
| Canary's datapack overrides (`server-overrides`), `config-settings.lua` values | **Applied again**, then Canary restarts (players are saved and kicked: update at a quiet time, or right after the 06:00 server save) |
| Our Canary (the engine fixes in `canary-fixes/`) | **Built again only when a fix, the source or the compiler changed** (only what changed compiles: minutes). The new exe runs from that restart; the one before stays beside it as `canary-before-<its checksum>` (the newest three) |

To put a website file back after a bad update: copy it from the newest `/opt/tibiaot/backups/website-<time>/replaced/`
(or `removed/`) to the same place under `/var/www/tibiaot/`, then clear the cache:
`sudo TIBIAOT_WEB=/var/www/tibiaot php /opt/tibiaot/setup/myaac-clear-cache.php`.

## 5. Give players the client

```powershell
scp deploy\out\LunarisClient-4.1-windows.zip* root@YOUR_VPS_IP:/var/www/tibiaot/files/
```

An earlier upload's Standard Client zip is no longer offered (D104): the Downloads page never lists it, but its address
still serves it, so delete it once: `rm -f /var/www/tibiaot/files/LunarisOT-client.zip*`.

The Lunaris Client's update feed goes up in this order, so a client never reads a release whose files are not there
yet: `objects/`, then `lists/`, then `stable/release.json` last.

**Correction (the release build chat, 2026-10-08): upload `deploy\out\update-upload`, not `deploy\out\update`.**
`deploy\build-bundle.ps1 -Domain` writes `update-upload` with only this release's `release.json`, its lists and the
objects they name, each game file the one its release check passed. The feed folder `deploy\out\update` keeps every
channel's objects: on 2026-10-08 its test channel held the Phase Regalia's pictures, which are held (D93), so uploading
it would put them on the website. The two lines written before (the second block below) are kept as they were; do not
use them.

```powershell
scp -r deploy\out\update-upload\objects deploy\out\update-upload\lists root@YOUR_VPS_IP:/var/www/tibiaot/files/update/
scp deploy\out\update-upload\stable\release.json root@YOUR_VPS_IP:/var/www/tibiaot/files/update/stable/
```

```powershell
# (superseded 2026-10-08, see the correction above: these upload every channel's objects, held ones too)
scp -r deploy\out\update\objects deploy\out\update\lists root@YOUR_VPS_IP:/var/www/tibiaot/files/update/
scp deploy\out\update\stable\release.json root@YOUR_VPS_IP:/var/www/tibiaot/files/update/stable/
```

The website's **Downloads** page lists every client file in that folder with its size and SHA-256 checksum (worked out
once, the first visit after an upload takes a few seconds), with the steps: extract it and run `bin\client.exe` (game
client) or `LunarisClient.exe`. A client that is not uploaded shows "Coming soon".

Players create their account and character on the website, then log in to the client with their **email**.

## Day to day (on the VPS)

| Command | Does |
|---|---|
| `tibiaot status` | services + players online |
| `tibiaot logs` | live game server log (Ctrl+C to leave; the server keeps running) |
| `sudo tibiaot restart` | save and restart the game server |
| `sudo tibiaot stop` / `start` | save and stop / start |
| `sudo tibiaot backup` | database, secrets and uploaded pictures backup now |
| `sudo tibiaot drill` | restore drill now (the newest backup into a scratch database; the game keeps running) |
| `sudo tibiaot health` | every health check now (ports, login server, website, database, disk, memory, backups) |
| `sudo tibiaot test-login` | log the GOD character in to check everything works |

- The server saves and restarts itself every day at 06:00 (real Tibia style), and restarts after a crash.
- Backups every day at 06:20, a restore drill every Monday at 06:40 (sections below).
- Security updates install automatically. Reboot now and then when `sudo apt list --upgradable` shows kernel updates.

## Backups

Every day at 06:20 (right after the 06:00 server save) `/opt/tibiaot/setup/backup.sh` writes three files to
`/opt/tibiaot/backups/`, all readable by root only and kept 14 days:

| File | Holds |
|---|---|
| `canary-YYYY-MM-DD-HHMM.sql.gz` | the whole database (game, website, payments): one consistent snapshot, checked before it is kept (a damaged or cut-short dump is refused and the old ones stay) |
| `secrets-YYYY-MM-DD-HHMM.tar.gz` | what exists only on the VPS: `config.lua`, `credentials.env`, the payment and Discord settings, the login server's `.env`, `key.pem`, the website's `config.local.php`, the off-site settings and key |
| `uploads-YYYY-MM-DD-HHMM.tar.gz` | the pictures uploaded on the website, which exist only on the VPS too (the database keeps only their names): guild logos, the news editor's and the gallery's pictures. Apart from the secrets, so a copy of the pictures never carries a key |

The result of the last run is in `/opt/tibiaot/backups/last-backup.status` (`result=ok`, `partial` or `failed`); the
health check warns on staff Discord when it is not `ok` or older than 26 hours. A picture that changed while it was
read (a guild logo replaced at 06:20) is noted there and the day stays `ok` (the day before has it whole); a pictures
archive that fails makes the day `failed`, and the database and the secrets still go off-site. One backup, restore or
drill runs at a time: a backup started beside one of them refuses to start.

**Off-site copies (recommended).** A backup on the same disk won't survive losing the VPS. Recommended storage:
**Cloudflare R2** (the account the domain is already on; $0.015 per GB a month, the first 10 GB a month free, no
download fees; our backups stay far under 10 GB, so about $0; prices read 2026-10-04 on developers.cloudflare.com/r2/pricing;
the pictures, an estimate of 2026-10-16: a guild logo is at most 80 KB, so 1,000 guilds add about 80 MB a day, 2.4 GB
over the 30 days kept off-site; measure it once real uploads exist).
Runner-up: Backblaze B2 ($6.95 per TB a month, the first 10 GB free). Setup, once:

1. In Cloudflare: R2 > create a bucket (e.g. `lunarisot-backups`), then R2 > Manage API tokens > a token with
   "Object Read & Write" on that bucket only. Note the Access Key ID, the Secret Access Key and the account's S3
   endpoint (`https://<account id>.r2.cloudflarestorage.com`).
2. On the VPS: `sudo apt install rclone`, then `sudo rclone config` > `n` (new remote) > name `r2` > storage `s3` >
   provider `Cloudflare` > paste the two keys > endpoint as above > the rest as offered.
3. `sudo nano /etc/tibiaot/offsite.conf`: `OFFSITE_REMOTE="r2:lunarisot-backups/vps1"`. Then `sudo tibiaot backup`
   and check `cat /opt/tibiaot/backups/last-backup.status` says `offsite=ok`.
4. **Keep a copy of `/etc/tibiaot/offsite.key`** (`sudo cat /etc/tibiaot/offsite.key`) in your password manager. Every
   off-site copy is encrypted with it before it leaves the server; without it nobody (you included) can read them.

Old off-site copies are deleted after 30 days (`OFFSITE_KEEP_DAYS` in the same file).

## Restore

Putting a backup back replaces the whole database: everything after that backup is lost. Use it after a disaster,
not to undo one player's problem.

1. Pick the file: `sudo ls -l /opt/tibiaot/backups/` (newest last), or an off-site copy you downloaded
   (`rclone copy r2:lunarisot-backups/vps1/canary-2026-12-20-0620.sql.gz.enc /root/`).
2. Check it without changing anything: `sudo /opt/tibiaot/setup/restore.sh --dry-run <file>` (or `latest`). It must say
   `Check: OK`.
3. Tell players on Discord, then restore: `sudo /opt/tibiaot/setup/restore.sh --yes <file>`. It stops cron (and waits
   for the jobs cron had already started, up to 3 minutes), the game server (players are saved and kicked), the login
   server and the website's PHP, writes a safety dump of the database
   as they left it (`backups/pre-restore-<time>.sql.gz`), replaces the database, checks every table is there, ends the
   game login sessions and the Lunaris Client's remembered devices of the backup (so nothing a player ended since comes
   back: every remembered device logs in with its password once) and starts everything again. Players can log in as
   soon as Canary is up: to check a few characters first, turn on maintenance
   mode in `config.lua` before the restore and off after the check (`deploy/LAUNCH-DAY.md`: 0.1 closes, 0.2 opens, F3
   is a rollback in that order). Then check `sudo tibiaot status` (the game, the login server) and
   `sudo tibiaot health` (the website too). One backup, restore or drill runs at a time: a restore or a backup started
   beside another one refuses to start; the Monday drill waits.
4. Nothing is changed, and the restore ends before the database, when a service does not stop, a cron job still runs
   after 3 minutes, or a stopped service runs again (another terminal, a package update): it prints what it had
   stopped already (check the services before you try again). Stopped by Ctrl-C or a dropped session before that
   point, it starts again what it had stopped. If the safety dump fails, nothing is changed and everything is started
   again. If a later step fails (or the restore is stopped then), everything stays stopped and it prints the command
   that puts the safety dump back. A service systemd refuses to start is named (`journalctl -u <name>`), the others
   are still started, and the restore ends without "Done".
   **A restore that did not finish** leaves `backups/restore-unfinished` (its safety dump). Until a restore finishes,
   every message names that dump as the way back, and the restore never starts the game or the website on the
   half-restored database (not even when a later safety dump fails). A restore started while that file exists and the
   game server runs (started by hand, or by a reboot) refuses: the file may be stale, so you decide first. While it
   exists the backup refuses to run at all (nothing is copied or pruned, the day ends `failed`); after a restore that
   did not finish cron stays stopped too, so neither the backup nor the health check runs until cron is started.
   Delete the file only if the database is whole.
5. If the VPS itself is lost: on the new VPS (a) run `install.sh` as for a first install (it stops at "Game login
   key": the clients' key is in the backups, (c) brings it back); (b) put the key from your
   password manager into `/etc/tibiaot/offsite.key`, set up rclone (Backups, step 2) and download the newest
   `secrets-*.tar.gz.enc`, `uploads-*.tar.gz.enc` and `canary-*.sql.gz.enc`, and note their time: (d) makes a backup
   of the new, empty database at its end, which is then the newest one here and off-site, so a step repeated later
   takes the files of that time, never "the newest"; (c) decrypt the secrets
   (`sudo openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -pass stdin -in secrets-<time>.tar.gz.enc -out /root/secrets.tar.gz < /etc/tibiaot/offsite.key`)
   and unpack them over the new ones (`sudo tar -xzf /root/secrets.tar.gz -C /`): the old passwords, payment keys and
   settings come back; the same for `uploads-<time>.tar.gz.enc` (`-out /root/uploads.tar.gz`, then
   `sudo tar -xzf /root/uploads.tar.gz -C /`): the uploaded pictures come back, with their owners; (d) run
   `install.sh` once more with the same options (it applies them, and keeps the pictures); (e)
   `sudo /opt/tibiaot/setup/restore.sh --yes canary-<time>.sql.gz.enc` (it decrypts by itself).

## Restore drill

A backup is only worth something if it restores. Every Monday at 06:40 the server checks the newest one by itself:
`restore.sh --drill latest` restores it into a scratch database (`tibiaot_restore_drill`), dumps that again and
compares it with the file (it must give the same SQL), lists every table's rows beside the live database, and drops
the scratch database. The game keeps running and the live database is only read. The result:
`sudo cat /opt/tibiaot/backups/restore-drill.log` (last line `Drill: OK`). Run it by hand any time:
`sudo tibiaot drill`.

The same drill on the Windows PC (against the local database, read only):
`powershell -ExecutionPolicy Bypass -File deploy\tests\restore-drill.ps1` (writes `logs\restore-drill-<date>.txt`;
first run 2026-10-04: passed, 103 tables, the restored copy dumped again gave the same SQL).

## Monitoring

Every minute `/opt/tibiaot/setup/healthcheck.sh` checks: the game ports 7171 and 7172 accept connections, the login
server answers (it reads the players online from the database; nobody logs in), the website answers 200, MariaDB
answers, free disk (warns below 10%), Canary's memory (warns above 80% of the machine's), the last backup (ok and
younger than 26 hours) and the last restore drill. See them all now: `sudo tibiaot health`.

When a check fails twice in a row it posts **once** to your staff Discord channel, and once more when it recovers.
The game ports count only after 5 minutes closed: a restart or the 06:00 server save takes 1-3 minutes and is not
reported; a crash that doesn't come back, a crash loop or a hang is. **A crash that systemd fixes by itself** (it starts
Canary again within seconds) is posted once too, from systemd's journal: "Canary stopped by itself at 14:32
(code=killed, status=11/SEGV)" or "(killed by the out-of-memory killer)"; the server save and `systemctl stop` are never
reported. Details: `sudo journalctl -u tibiaot-canary -n 200`; give them to a chat. A stop reported at about 06:00 means
Canary crashed while closing for the server save (check that the save happened). A planned stop longer than 5 minutes
(the wipe, maintenance) is posted as well, then "Recovered" when the game is back: expected, nothing to do (a restore
stops cron, so nothing is posted during one). Every change is also written to `/var/log/tibiaot-health.log`.

Turn the posts on (once):

1. In Discord: a staff-only channel (e.g. `#staff-alerts`) > Edit Channel > Integrations > Webhooks > New Webhook >
   Copy Webhook URL. **Never** a public channel's webhook, and not Canary's `discordWebhookURL` (that one stays empty).
2. `sudo nano /etc/tibiaot/monitor.conf` and paste it: `STAFF_WEBHOOK="https://discord.com/api/webhooks/..."`. The
   same file holds the thresholds (free disk, memory, the game ports' 5 minutes). It is made once and never
   overwritten by `install.sh`.
3. Test it: `sudo systemctl stop nginx`, wait 2-3 minutes for the "Problem: the website answers ..." post, then
   `sudo systemctl start nginx` and wait for "Recovered".

## Where things are on the VPS

| Path | Contents |
|---|---|
| `/opt/tibiaot/server` | Canary (`config.lua`, datapack, map) |
| `/opt/tibiaot/login-server` | login server + `.env` |
| `/var/lib/tibiaot-build` | our Canary build (user `tibiaot-build`): its inputs, vcpkg and its libraries, the build; `work/logs/` has each build's log (about 5 GB) |
| `/var/www/tibiaot` | website |
| `/etc/tibiaot/credentials.env` | database + admin passwords |
| `/opt/tibiaot/backups` | database, secrets and uploaded pictures backups, restore safety dumps, website update copies (`website-<time>/`), `last-backup.status`, `restore-drill.log` |
| `/etc/tibiaot/offsite.conf`, `offsite.key` | the off-site backup destination (empty = off) and the key its copies are encrypted with |
| `/etc/tibiaot/monitor.conf`, `site.env` | the health check's staff webhook and thresholds (made once), the domain (written every run) |
| `/var/log/tibiaot-health.log` | every problem and recovery the health check saw |

Firewall (ufw) allows only SSH, 80, 443, 7171 and 7172. The database and login server only listen on localhost.

## Security

What `install.sh` sets up on every run:

| Part | Setting |
|---|---|
| Firewall (ufw) | Everything coming in is dropped except SSH, 80, 443, 7171 (login and status) and 7172 (game) |
| fail2ban | Bans addresses that guess SSH passwords, and addresses that keep hitting nginx's rate limits (login, sign-up, robot check, admin) |
| Updates | Security updates install every day; no automatic reboots. needrestart never restarts the game server mid-day (it picks updates up at the 06:00 restart) |
| MariaDB | Listens on 127.0.0.1 only; LOAD DATA LOCAL off; no anonymous logins, no test database |
| Services | Canary and the login server run as the `tibiaot` user (not root), with no way to gain privileges, their own /tmp and no access to /home |
| Files | Root owns everything root's cron runs (`/opt/tibiaot/setup`), the backups, the payment keys (readable by PHP only) and `/opt/tibiaot` itself; the game user owns only `server/` and `login-server/`; Canary's `key.pem` is the game's alone |
| nginx | Security headers, PHP only at the website's entry points, rate limits, `--admin-ip`; any other host name (www., the bare IP) is sent to the domain; behind Cloudflare the visitor's real address is read from Cloudflare's header (only from Cloudflare's own addresses); the access log never keeps a password-reset or e-mail confirmation code or a payment return's token (those addresses, and every referrer, are logged without their code) |

**Cloudflare:** the website and `login.php` can go through Cloudflare's proxy (orange cloud) safely. The game ports
can't: the game client connects to the VPS's address directly, so the host's own DDoS protection covers 7171/7172
(`deploy/HOSTING-RESEARCH.md`). Optional, once the proxy works: allow 80/443 only from Cloudflare's addresses in the
host's firewall panel (certificate renewals then also have to go through Cloudflare, which they do while the DNS record
is proxied).

**SSH (recommended, by hand).** `install.sh` never changes SSH: one wrong line locks you out of the VPS. Do these once,
in this order, with a second terminal open as a safety line:

1. Check you can log in with your SSH key (step 1) and find the host's web console (KVM, VNC or "rescue mode"): the
   way back in if SSH ever refuses you.
2. A user of your own with sudo: `adduser lunaris`, `usermod -aG sudo lunaris`,
   `rsync --archive --chown=lunaris:lunaris ~/.ssh /home/lunaris`. In a NEW terminal: `ssh lunaris@YOUR_VPS_IP`, then
   `sudo -v`. Only continue when both work.
3. `sudo nano /etc/ssh/sshd_config.d/10-lunaris.conf` (the `10-` matters: SSH takes the first value it reads, and a
   cloud image's `50-cloud-init.conf` may turn passwords back on):
   ```
   PasswordAuthentication no
   KbdInteractiveAuthentication no
   PermitRootLogin no
   MaxAuthTries 3
   ```
4. `sudo sshd -t` (must print nothing), then `sudo systemctl restart ssh`. Keep the old session open, log in again in
   a new terminal as `lunaris`. If it fails, undo the file from the old session.
5. From then on run the installer with `sudo` as `lunaris`. Changing the SSH port is not needed with keys and
   fail2ban.

## Payments (Lunari coins)

The website sells Lunari with Stripe (cards), PayPal and NOWPayments (crypto). All three are **off** until you add
keys. The keys live in `/opt/tibiaot/payments.local.php` (made by `install.sh`, never overwritten, only PHP can read
it). Never paste them anywhere else.

1. Open accounts with the providers yourself and get their **test/sandbox** keys first:
   Stripe (Developers > API keys, test mode), PayPal (developer.paypal.com > Apps, Sandbox),
   NOWPayments (account-sandbox.nowpayments.io: API key and IPN secret).
2. Add the webhooks in the dashboards:
   - Stripe: `https://YOUR_DOMAIN/payments/webhook/stripe`, events `checkout.session.completed`,
     `checkout.session.async_payment_succeeded`, `checkout.session.async_payment_failed`, `checkout.session.expired`,
     `charge.refunded`, `charge.dispute.created`, `charge.dispute.closed`. Copy its signing secret (`whsec_...`).
   - PayPal: `https://YOUR_DOMAIN/payments/webhook/paypal`, events `CHECKOUT.ORDER.APPROVED`, `PAYMENT.CAPTURE.COMPLETED`,
     `PAYMENT.CAPTURE.DENIED`, `PAYMENT.CAPTURE.REFUNDED`, `PAYMENT.CAPTURE.REVERSED`, `CUSTOMER.DISPUTE.CREATED`,
     `CUSTOMER.DISPUTE.RESOLVED`. Copy the webhook id.
   - NOWPayments: nothing to add (every invoice carries its webhook URL).
3. `sudo nano /opt/tibiaot/payments.local.php`: keep `'mode' => 'sandbox'`, paste the keys, set `'enabled' => true`
   for each provider. No restart needed.
4. Buy a pack on the website with each provider's test payment, check the coins in the game store and in
   admin panel > **Payments** (it shows the mode, the webhook URLs and any webhook problems).
5. Going live (after the rules/refund pages are up): put in the **live** keys and live webhook secrets, set
   `'mode' => 'live'`, make one small real purchase and refund it from Admin > Payments.

**Stripe Managed Payments** (owner's choice, 2026-10-04; `'managed_payments' => true` in the Stripe block, the
default in the template): Stripe is the merchant of record and calculates, collects and pays sales tax and VAT in
80+ countries, answers disputes and payment questions (buyers see "Sold through Link", card statements
`LINK.COM* LUNARISOT`); 3.5% per sale on top of Stripe's fee. Prices stay tax-included (players pay what the pages
show). Live use needs Stripe's approval in its review: if Stripe says no, set it to `false` (plain Stripe; the tax is
then ours, e.g. Stripe Tax and an accountant). PayPal and crypto sales are not covered by it. The return page asks
Stripe about the session, so coins arrive at once; the webhook stays the backup.

Refunds (from the provider dashboard or Admin > Payments) take the coins back. A chargeback takes back what is left;
if the coins were already spent, the account is locked (a ban "Payment reversed ...") until the dispute is won or
you press **Unlock** in Admin > Payments. Every coin change is in the payment's ledger, for answering disputes.

## Game settings (rates, PvP type, names)

Never edit the VPS's `config.lua` by hand: the values in `deploy/config-settings.lua` (rates on, D3's stages in
`data/stages.lua`, Optional PvP, the server name and owner, the support e-mail...) are applied by `install.sh` on every
run, and the VPS gets only what is in that file. Change it on this PC, test, build a new bundle, re-run the installer.
Two exceptions stay on the VPS only (install.sh keeps them): Canary's maintenance mode for the beta and the closed days
(`toggleMaintainMode`, `maintainModeMessage`: `deploy/LAUNCH-DAY.md`).

## The website's look and texts on the VPS

- **The background** is the AI painting (D61: `website/images/lunaris/scene/painted.webp`, `painted-phone.webp`, with
  our moon over it) and **the share picture** (what Discord and social sites show for a link,
  `templates/tibiacom/images/lunaris/share.png`): both ship with the bundle, nothing to do. To bring back the drawn
  scene: `$config['lunaris_scene'] = 'drawn';` in `/var/www/tibiaot/config.local.php` (a VPS-only file: re-runs keep it).
- **The share picture's address** uses the site's own name (`site_url`, set by `install.sh --domain`): open the site only
  under `lunarisot.com` (every other name is redirected there by nginx).
- **Contact inputs** (the Discord invite, social links, reply time, team languages): `deploy/OWNER-INPUTS.md`.

## Not set up yet (later steps)

- **The website's own e-mail** (SMTP: password recovery and e-mail confirmation, D-W4): off until a sender is chosen;
  Lost Account tells players to write to support meanwhile. The domain's mail is already Google Workspace
  (support@lunarisot.com works, with DKIM, SPF and DMARC), so one option is **Workspace's SMTP relay**
  (Admin console > Apps > Google Workspace > Gmail > Routing > SMTP relay service, allowing the VPS's IP) instead of
  Amazon SES or Brevo: the owner decides (D-W4 is still open). Whichever: keep **one** SPF record and add the sender's
  `include:` to it; then Admin > Settings > Mail on the VPS, and the tracker row "Mail" lists what to check first.
- ~~**Our own Canary build** on the VPS (the wheel and forge engine fixes, D54/D55/D60): the tracker's Phase 6 row;
  until then `install.sh` installs Canary's official v3.6.1 Linux release.~~ Done by engine chat K, 2026-10-07: the
  installer builds it (step 4).
- **World 2**: `deploy/MULTIWORLD.md` (a design).
