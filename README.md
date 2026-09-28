# TibiaOT — local Canary server (real map) + website

Canary **v3.6.1** (latest stable, protocol **15.11**) with the full OTServBR global map, plus a **MyAAC** website, running natively on Windows. Nothing is installed system-wide: delete this folder and it's gone.

## Start / stop

| Action | How |
|---|---|
| Start everything, open the website and the client | double-click `START-SERVER.bat` |
| Watch the game server's live log | double-click `VIEW-SERVER-LOG.bat` (closing it doesn't stop the server) |
| Stop everything (saves players and houses first) | double-click `STOP-SERVER.bat` |

Always stop with `STOP-SERVER.bat` (or `/closeserver shutdown` in game as GOD) so the world is saved.

Note: `config.lua` keeps the real-Tibia daily server save at **06:00**, which shuts the server down (`globalServerSaveShutdown = true`). Just start it again, or set that to `false` while testing.

## Accounts

All accounts, passwords and characters are listed in **`setup/accounts.local.sql`**.

- **In the game client**, type the account's **email** (e.g. `@admin`). The game server looks accounts up by email.
- **On the website**, the email or the account name both work.

| Account | What it is |
|---|---|
| `@admin` | God account (type 6). Play **GOD** for every command. Also the website **super admin**. |
| `@player1` | Normal account, 365 days premium, level 8 Knight/Sorcerer/Druid/Paladin + a level 1 rookie |
| `webtest@tibiaot.test` | Made through the website's sign-up page during testing (character "Web Tester") |

Leave the **Rook/Sorcerer/Druid/Paladin/Knight/Monk Sample** characters on the admin account alone: the website copies them (items, stats) when players create new characters.

## Website (MyAAC 2.x)

- Site: http://localhost:8080 — news, account creation, character pages, highscores, who's online, server status
- Admin panel: http://localhost:8080/admin/ — log in with `admin`
- New characters from the website start in Thais, Carlin or Venore (player's choice); all five vocations incl. Monk
- Who is online is live (updated on every login/logout); Monsters and Spells pages show this server's real data
- Item icons come from the 15.11 client (`tools\itemicons\itemicons.exe client\assets website\images\items` to regenerate)
- Downloads page serves the ready-to-play client from `website\files\LunarisOT-client.zip`
- Client logins always go through the login server, never the website (Canary's recommendation)
- Local only: it runs on PHP's built-in server. When hosting publicly it moves to nginx + PHP-FPM.

## Going online

Step-by-step VPS guide: **`deploy/DEPLOY.md`**. In short: rent an Ubuntu 24.04 VPS, point a domain at it, run
`deploy\build-bundle.ps1 -Domain your.domain`, upload `deploy\out\tibiaot-bundle.tar.gz`, run `install.sh` on the VPS,
and share `deploy\out\LunarisOT-client.zip` with players.

## Useful god / GM commands (type in Local Chat as GOD)

| Command | What it does |
|---|---|
| `/i crystal coin, 100` | create an item (name or id), with count |
| `/m demon` · `/s demon` · `/n Rashid` | spawn monster · summon · spawn NPC |
| `/r` | remove the thing in front of you |
| `/goto Name` · `/c Name` | teleport to a player/creature · pull them to you |
| `/town Thais` · `/t` | go to a town temple · push a player to their temple |
| `/a 5` · `/up` · `/down` | walk forward N tiles · change floor |
| `/pos` | show your position |
| `/ghost` · `/looktype 75` | invisibility · change outfit |
| `/addskill Name, level, 10` | add levels/skills to a player |
| `/addmoney Name, 100000` · `/addmount` · `/addaddon` | money, mounts, addons |
| `/b message` | broadcast to all players |
| `/kick` · `/ban` · `/unban` · `/namelock` · `/ipban` | moderation |
| `/raid Name` · `/listraid` | start / list raids |
| `/save` · `/closeserver` · `/openserver` | save / close / reopen the world |
| `/info Name` · `/mc` · `/listplayers` | player info, multi-client check, online list |

Full list: `server/data/scripts/talkactions/god` and `.../gm`.

`/reload` is disabled (`allowReload = false`, Canary's default): hot-reloading scripts on a running server
is unsafe. To apply script or `config.lua` changes, restart: `STOP-SERVER.bat` then `START-SERVER.bat`.

## Tests

| Command | What it checks |
|---|---|
| `tools\php\php.exe setup\test-game-login.php <email> <password> "<character>"` | logs a character in exactly like the 15.11 client, confirms it entered the world, logs out |
| `powershell -ExecutionPolicy Bypass -File scripts\soak-test.ps1 -Minutes 10 -Bots 10` | load/stability: bots walk, talk and answer pings while GOD runs commands; samples memory, CPU, the website's online list and the log. Report in `logs\soak-*.txt` |
| `powershell -ExecutionPolicy Bypass -File scripts\web-crawl-test.ps1` | crawls the website for HTTP errors, PHP errors and slow pages |
| `powershell -ExecutionPolicy Bypass -File deploy\tests\p2_payments.ps1` | coin payments end to end in sandbox mode, with a local mock of Stripe/PayPal/NOWPayments (`deploy\tests\payments-mock`): payment, coins in the game store, duplicate/forged webhooks, refunds, chargebacks, VIP, admin page |
| `tools\php\php.exe setup\bot.php <email> <password> "<character>" <seconds> "/cmd;/cmd"` | one bot, optionally running chat commands |

The load tests use local-only bot accounts `@bot1`..`@bot10` (`setup\bot-accounts.local.sql`).

All changes made to Canary and MyAAC are listed in `deploy\PATCHES.md`.

## Layout

| Folder | Contents |
|---|---|
| `server/` | Canary v3.6.1 (`canary.exe`, `config.lua`, datapacks, map in `data-otservbr-global/world/`) |
| `mariadb/`, `mariadb-data/` | portable MariaDB 11.4.13, localhost only, database `canary` |
| `login-server/` | opentibiabr/login-server (built from `main`), 127.0.0.1:8088 |
| `website/` | MyAAC 2.x (commit `ed90791`), settings in `config.local.php` |
| `client/` | Tibia client 15.11 (`client/bin/client.exe`), pointed at the login server in `conf/config.ini` |
| `setup/` | account list, MyAAC setup script, PHP router, login test, cache-clear script |
| `scripts/` | start/stop scripts |
| `backups/` | database backups |
| `logs/` | Canary, MariaDB, login-server and website logs |
| `secrets.local.txt` | database passwords — keep private |
| `tools/` | portable PHP 8.3, Composer, Go |
| `login-server-src/`, `_downloads/`, `_x/` | source and original downloads (safe to delete later) |

## Ports

7171 login + status · 7172 game · 8088 login webservice · 9090 login gRPC · 8080 website · 3306 database (localhost only)
