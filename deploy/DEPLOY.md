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
- `LunarisOT-client.zip` (~360 MB): the 15.11 game client, pointed at `https://play.yourdomain.com/login.php`
- `LunarisClient-4.1-windows.zip` (~235 MB): the Lunaris Client (OTClient with the built-in helpers, `deploy\ltc`),
  pointed at the same address; built only when the OTClient release files are in `otclient\4.1\` (Phase 4)
- `LunarisClient-4.1-android.apk` (~150 MB): the Lunaris Client for Android phones, same address; built only when the
  signing key is on this PC (`%USERPROFILE%\LunarisOT-signing`, never in git: `deploy\ltc\ANDROID.md`)
- a `.sha256` file next to each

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

The installer takes 5-10 minutes. It downloads Canary's Linux build and the real map straight from
GitHub, checks their checksums, and ends with a login test. At the end it prints the **admin
password**, which is also saved in `/etc/tibiaot/credentials.env` (root only).

If DNS wasn't pointing at the server yet, it skips HTTPS and tells you. Fix DNS, then run the
same command again. Re-running is safe.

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

To put a website file back after a bad update: copy it from the newest `/opt/tibiaot/backups/website-<time>/replaced/`
(or `removed/`) to the same place under `/var/www/tibiaot/`, then clear the cache:
`sudo TIBIAOT_WEB=/var/www/tibiaot php /opt/tibiaot/setup/myaac-clear-cache.php`.

## 5. Give players the client

```powershell
scp deploy\out\LunarisOT-client.zip* deploy\out\LunarisClient-4.1-windows.zip* deploy\out\LunarisClient-4.1-android.apk* root@YOUR_VPS_IP:/var/www/tibiaot/files/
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

Refunds (from the provider dashboard or Admin > Payments) take the coins back. A chargeback takes back what is left;
if the coins were already spent, the account is locked (a ban "Payment reversed ...") until the dispute is won or
you press **Unlock** in Admin > Payments. Every coin change is in the payment's ledger, for answering disputes.

## Not set up yet (later steps)

- **E-mail** (SMTP) for password recovery and verification: admin panel → Settings → Mail
- **Rates / stages**, PvP type: `config.lua` (`rateExp`, `rateSkill`, `rateLoot`, `rateMagic`, `worldType`; currently all 1x like real Tibia) and `data/stages.lua` with `rateUseStages = true`
- **Hardening SSH**: once key login works, set `PasswordAuthentication no` in `/etc/ssh/sshd_config`
- **Off-site backups** on a schedule
