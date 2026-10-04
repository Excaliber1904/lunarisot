# Overnight Report, 2026-10-04

Written by the overnight chat (`deploy/OVERNIGHT-CHAT-PROMPT.md`), about 00:20 to 02:45, while you slept. The Forge
chat worked beside it all night; its commits (the engine fixes E1-E15, D62 and its forge tests: 0a176096 to b99b9963,
02ac4e66 and later) and the launch kit chat's 6caefc2e are not in this report. Every decision made for you is marked
"decided for the owner (delegated 2026-10-04), to confirm" here and in `deploy/LAUNCH-PLAN.md`.

## 1. First: What Needs You

**Nothing broke.** Canary and the login server were never started, stopped or reloaded, no character logged in, nothing
was built, and none of the Forge chat's files were touched. Every test passes; the skipped ones are listed in part 4.

1. **A HIGH game bug was found (not fixed: game files were off limits tonight).** Inigo on Dawnport sends anyone who
   says "sure" or "leave" to him to Rookgaard: the vocation is reset and most items are deleted, with no question
   asked (missing brackets in `npc/inigo.lua` line 573). Nobody can hit it yet (no players), but give it to the next game
   chat: the fix is one pair of brackets plus a bot test. Tracker: Phase 3, "Findings (overnight chat, quest designs)" (1).
   A scan of every other NPC and quest script found the same mistake nowhere else.
2. **Buy the host by Fri 16 Oct** (`deploy/HOSTING-RESEARCH.md`): Tempest VDS Budget 32 GB in Miami, $99.99 a month,
   after asking its sales chat the four questions in the file; if any answer is no, OVHcloud RISE-GAME-1 in Vint Hill
   ($90 a month + $90 setup). Nothing was ordered.
3. **The status port's player record must not reach otservlist unfiltered (before the listing on Sat 14 Nov).**
   Canary counts players online the way otservlist asks (at most 4 per address, only active ones), but the record
   ("peak") counts everyone. After the load test (hundreds of bots from one address) it would show a false record,
   which otservlist bans for. Either the engine chat fixes it in our build (one line), or the record is reset after the
   load test (the wipe already resets it: LAUNCH-DAY.md W9). Tracker: Phase 7, "Findings (launch kit chat)" (1).
4. **Confirm or change the decisions in part 3** when you have a minute.
5. **A slip of mine, already settled:** commit 7e278a18 also took four of the Forge chat's unsaved rows in
   `deploy/PATCHES.md` (their own text, unchanged). The Forge chat said that is fine. No history was rewritten.

### Your Open To-Dos (Brief)

From the tracker's "Owner to-do":

- Confirm the Forge chat's night decisions (D62, in its own report and the tracker).
- Playtest An Ancient Feud (`deploy/LION-SANCTUM-PLAYTEST.md`).
- Confirm D41 and the Discord choices; build the Discord server.
- The website admin password and `--admin-ip`; SMTP for the website (D-W4).
- Card network marks; PayPal approval for virtual currency; open the Stripe and PayPal business accounts (live payments
  by Fri 30 Oct); ask Stripe about stablecoins.
- Back up the Android signing key; a real phone test later.
- The launch dates: the host by Fri 16 Oct (above), the Discord server and the YouTube and TikTok accounts by Sat 24 Oct,
  the teaser by Sat 31 Oct, the ads to book from Tue 3 Nov.
- Fill in `deploy/OWNER-INPUTS.md`; have the legal pages read before taking real money.
- New tonight: when the VPS exists, turn on off-site backups and keep `offsite.key` safe, add the staff webhook, do the
  SSH steps (part 6).

## 2. What Was Done

To undo a change: `tools\git\cmd\git.exe revert <hash>` (newest first if you undo several; each code commit's docs
commit can be reverted with it or left).

### Package A: Quick Website Fixes

| What | Commit | Undo |
|---|---|---|
| A1: settled the payments test's wording. `/founder` says "The Cerberus Champion Mount" (labels in Title Case since 754948c8), so the test now looks for that | de9fb54e | `git revert de9fb54e` |
| A2: the theme switch (`?template=`) checked the wrong name, so with switching on any value was taken (a test took `../../system`). Now only 1-64 letters, digits, `_` or `-`. Switching stays off on our site | dda4b3dc | `git revert dda4b3dc` |
| A3: the payment tables were changed on a page view. Now only the installer does it. While they are behind, shop pages say "Payments are being updated" (buying paused, Lunari and VIP safe) and webhooks answer "retry later" | b3d7c470 | `git revert b3d7c470` |
| A4: the admin panel on a phone: the admin bar fits, wide tables scroll inside their boxes (CSS only) | 0d446cc3 | `git revert 0d446cc3` |
| Docs and tracker for A1-A4 | fecbff19, 99236ea3 | `git revert 99236ea3 fecbff19` |

### Package B: Ready for the VPS (Phase 6)

| What | Commit | Undo |
|---|---|---|
| B1: re-running `install.sh` now delivers website updates. New and changed files arrive; files the bundle dropped are moved (never deleted) to `/opt/tibiaot/backups/website-<time>/` for 30 days; the VPS's own files (settings, client downloads, drawn outfits, caches, uploads) are never touched; your Discord and social links set on the VPS are kept; caches are cleared | d4f55d12 | `git revert d4f55d12` |
| B2: backups you can trust. Each dump is checked before it is kept; a separate locked archive of the VPS's settings and keys; optional off-site copies, encrypted; `restore.sh` to check, drill or restore; a weekly restore drill on the VPS | 665bc998 | `git revert 665bc998` |
| B2 fix: a real restore now stops the game first (it saves every player) and only then takes its safety copy, so going back loses nothing; a failed safety copy starts everything again | a2c1a64d | `git revert a2c1a64d` |
| B3: a health check every minute: game ports, login server, website, database, disk, Canary's memory, backups and the drill. It posts once per problem and once when fixed to a staff-only Discord webhook (empty until you add one) | de61bc97 | `git revert de61bc97` |
| B3 addition: a Canary crash is reported even when systemd starts it again within seconds (before, only a crash that kept the game down 5 minutes was); the server save and normal stops are never reported | bb0fe89a | `git revert bb0fe89a` |
| B4: hardening. The game's user owns only the game folders (root owns what root's timers run); nginx reads the visitor's real address behind Cloudflare, only from Cloudflare's own addresses; other host names (www., the bare IP) are sent to lunarisot.com; firewall default deny; fail2ban for SSH and nginx's limits; daily security updates; the game is never restarted by the updater mid-day; MariaDB tightened. SSH left alone (steps for you in DEPLOY.md "Security") | 9a2c0873 | `git revert 9a2c0873` |
| B5: the status port checked against otservlist's rules (nothing changed; three fixes listed for their chats, see part 1) | b89eb7dc | `git revert b89eb7dc` |
| B6: the host recommendation, `deploy/HOSTING-RESEARCH.md` (nothing ordered) | 971138cb | `git revert 971138cb` |
| Docs for B1-B4 | 1e44448a, 2e1422cf, 2ade7101, 8a4f10d2 | `git revert 8a4f10d2 2ade7101 2e1422cf 1e44448a` |

### Package C: Quest Designs (Nothing Built)

Each design in `deploy/quests/` has every step, NPC lines with sources, free storage numbers, the Quest Log, rewards,
tests, decisions to confirm, findings and a "Build plan" for one game chat. The tracker's N4 points at each.

| Design | Time to build | Commit |
|---|---|---|
| `isle-of-destiny.md`: the Oracle, the festival, the four masters' vocation, the cellars, Captain Kurt (D-IoD1-25) | 7-9 h | 7407209d |
| `the-curse-spreads.md`: Milos, the cure, Yoem, the Moonshadow Temple, the Last Sanctum, the five alpha leaders (D-CS1-18) | 6-7 h | 7407209d |
| `norman-the-foreman.md`: Venore's daily jobs (D-VD1-16) | 4-5 h | 7407209d |
| `peter-yalahar-gate.md`: Peter was already fixed in chat 5 (eb5e7c33); the other six gate guards checked | - | 7407209d |
| Tracker: N4 pointers and the findings | - | 0ccf54c7 |
| `goblin-merchant.md` (extra, part 4): Rafzan's six daily tasks east of Venore, missing in our datapack (his "task" leads nowhere, the tools he sells do nothing); 5,200 exp and 1,100 gold a day, Task Manager after 500 (D-GM1-23) | 5-6 h | c5d5dbb3 |
| `ravenous-madness.md` (extra, part 4): Hector the Mentor's quest. The Thais Wolf Den is on our map with every door and chest, but its three creatures, spawns and quest are missing. No source has Hector's mission lines, so they are ours, listed for you (D-RM1-20) | 5-6 h | 9ff9e8cf |

Undo: `git revert <hash>` for the design's commit (documents only; the tracker pointers are in 0ccf54c7 and the
tracker commit at the end).

### Package D: Documents

| What | Commit | Undo |
|---|---|---|
| D1: `deploy/MULTIWORLD.md`: how world 2 runs beside world 1 without C++ (its own database, accounts shared through database views, the login server listing both, a world-aware website) | e474672d | `git revert e474672d` |
| D2: `deploy/DEPLOY.md` brought up to date (sizing, lunarisot.com, the painted background, game settings, what is not set up yet) | f65c748f | `git revert f65c748f` |
| DEPLOY.md: Cloudflare's SSL mode (Full (strict), never Flexible) and what to do about www | fee69ddd | `git revert fee69ddd` |
| The launch runbook (`deploy/LAUNCH-DAY.md`, the launch kit chat was told): A10 (undo the wipe) uses `restore.sh`; B2's www check matches the new HTTPS rule; DEPLOY.md: a planned stop over 5 minutes is posted too | 514aa029 | `git revert 514aa029` |
| DEPLOY.md "Restore": the game reopens by itself after a restore; how to check characters first (maintenance mode) | 05b8f209 | `git revert 05b8f209` |

D2 also covers the late additions to DEPLOY.md that came with a2c1a64d (restore order) and bb0fe89a (crash posts).

### Extras (Prompt Part 4)

| What | Commit | Undo |
|---|---|---|
| The character privacy table was changed on a page view (same problem as A3); now only the installer does it | bba5142c (+ docs 7e278a18) | `git revert 7e278a18 bba5142c` |
| `deploy/PAYPAL-WEBHOOKS.md`: how to check PayPal's webhooks properly. A design only: it touches the code that credits money and needs your PayPal sandbox account first | 4be6bca2 | `git revert 4be6bca2` |
| A recommendation for the public "bans this week" line (tracker, Phase 3 chat 2 finding (5)) | b71e0f2b | `git revert b71e0f2b` |
| An index on `player_deaths.time` (the Discord bridge reads the last hour's deaths every minute), added by the installer | f200ed58 (+ tracker c7468257) | `git revert c7468257 f200ed58` |
| A stale-text check of 250 website pages (prices, client names, rates, "LunarisOT"): nothing wrong, nothing changed | - | - |

### The Tracker and This Report

| What | Commit | Undo |
|---|---|---|
| Tracker rows through the night (findings done, the Phase 6 row, N4, your to-dos) | fecbff19, 99236ea3, 1e44448a, 2e1422cf, 2ade7101, 8a4f10d2, b89eb7dc, 0ccf54c7, 7e278a18, b71e0f2b, c7468257 | with their packages above |
| The last tracker update: the session log row, your to-dos, the two extra designs, the decisions tagged "to confirm" | 5e10a77a | `git revert 5e10a77a` |
| This report | the last commit of the night | - |

## 3. Decisions Made for You (to Confirm)

| # | Decided | The alternative you can pick |
|---|---|---|
| A1 | The payments test follows the page ("The Cerberus Champion Mount", Title Case labels) | Change the page back to "the Cerberus Champion mount" |
| A3 | While the payment tables are behind after an update, payment webhooks answer "retry later" (Stripe and PayPal resend for 3 days) and the shop shows "Payments are being updated" | Let the webhook update the tables itself (what the pages used to do) |
| B1 | Files the new bundle no longer has are moved to a dated backup folder for 30 days, not deleted | Delete them outright |
| B1 | Discord and social links set on the VPS win over the bundle's | The bundle always wins (change links only in the repo) |
| B2 | The restore drill runs weekly (Monday 06:40), not monthly: the database is small and a broken backup is found within a week | Monthly |
| B2 | Off-site copies are encrypted with a key made on the VPS (you keep a copy); `rclone` is not installed by the installer (you install it when turning off-site on); Cloudflare R2 recommended (about $0 at our size) | Backblaze B2 or Wasabi (prices in DEPLOY.md); no encryption |
| B3 | The game ports count as down after 5 minutes closed (restarts and the server save are not reported); warnings at 10% free disk, 80% memory, a backup older than 26 hours | Other limits in `/etc/tibiaot/monitor.conf` on the VPS |
| B4 | Other host names (www., the bare IP) are redirected to lunarisot.com; unknown names over HTTPS are refused | Serve the site under any name (pictures and the security policy break under other names) |
| C | The quest designs' own decision lists: D-IoD1-25, D-CS1-18, D-VD1-16, D-GM1-23, D-RM1-20 (each design's "Decisions" section; the biggest are in the tracker's N4) | Each design names its alternative |

Everything else was not a decision: the host, the bans line, the PayPal design and MULTIWORLD.md are recommendations
for you to accept or not.

## 4. Tests

| Tests | Before | After |
|---|---|---|
| Website tests (p3_*_page, p4_downloads_page, p5_*, pp5_creature_pages) | 22 files, 882 checks, all passed | 25 files, 937 checks, all passed, none skipped (run at 02:25, between the Forge chat's suites) |
| `p5_security` (part of the above) | 64 | 69 (the theme switch) |
| New: `p5_payments_schema` (A3) | - | 34 |
| New: `p5_privacy_schema` (privacy table) | - | 12 |
| New: `p5_bootstrap_indexes` (deaths index) | - | 4 |
| New: `install-website-check` (B1) | - | 37 |
| New: `backup-restore-check` (B2) | - | 52 |
| `p5_trust_pages` (failed once at 01:57 because of the Forge chat's temporary tables, see part 5) | 34 | 34 |
| New: `healthcheck-check` (B3; also run once against this PC's real stack: all ok) | - | 47 |
| New: `install-hardening-check` (B4) | - | 33 |
| `install-nginx-check` (B4 added the Cloudflare and default-server cases) | passed | 70 checks, passed |
| `install-settings-check` | passed | passed |
| shellcheck on all 11 install scripts and tests | - | 0 problems |
| The real restore drill on this PC (`deploy/tests/restore-drill.ps1`; the live database only read) | - | passed: 103 tables, the restored copy dumped again gave the same SQL, 10 key tables' checksums equal |
| page-check at 1280 and 375 px (pages touched: theme switch, shop pages, 7 admin pages, character pages) | admin pages: 8 problems | 0 problems (MyAAC's own small Reset buttons noted) |
| Website crawl, 250 pages (`scripts\web-crawl-test.ps1`) | 250 pages, 0 problems (01:55) | 250 pages, 0 problems, 0 slow (02:27) |
| `deploy\marketing\check-facts.php` (and `--site`) | PASS, 2 warnings (line numbers) | PASS, 136 OK, 0 warnings (`--site`: 139 OK, 0 warnings) |

**Skipped, and why:**

- `p2_payments`, `p2_store_balance`, `p3_client_*`, `p3_login_screen`: the prompt says so (they need Canary, logins or
  the bots the Forge chat uses). The A1 test change was checked against the live `/founder` page instead.
- `nginx -t` and the systemd units: only possible on the VPS (Ubuntu); the nginx file's text is checked by
  `install-nginx-check`. Run `sudo bash install.sh ...` on the VPS once and it runs `nginx -t` itself.
- The PayPal webhook change: designed, not built (part 2).
- The bot-seeding tests (`p3_highscores_page`, `p3_moon_hunts_page`, `p5_bans_page`) only ran while no Bot Tester was
  online.

## 5. What Is Left, and New Findings

**Left (in the tracker):**

- Phase 6: staging, the load test, our own Canary build for the VPS, the real `maxPlayers` and the status port fixes.
- PayPal webhooks: build the design once your PayPal sandbox account exists.
- The quest designs: each waits for a game chat.

**New findings (all in the tracker):**

- HIGH: Inigo (part 1).
- The status port: the record, `maxPlayers = 0`, rates shown as 1 (part 1; Phase 7, "Findings (launch kit chat)" (1)).
- From the quest designs: the Goblin Merchant Quest is missing in our datapack; the Oracle's level-10 line; Seymour's
  placeholder line; several NPCs wear the Noblewoman look; map gaps for The Curse Spreads; and more (tracker, Phase 3,
  "Findings (overnight chat, quest designs)").
- `deploy/marketing/FACTS.md` pointed at two line numbers that moved tonight; the launch kit chat fixed them after my
  message (6caefc2e, its own commit), and also made its rollback step F3 come back closed, because `restore.sh` starts
  the game again by itself.
- One Forge test left temporary tables for a while (`forge_suite_*`), which made `p5_trust_pages` fail once; they were
  gone later and the test passes 34/34. The Forge chat drops them at the end of each run.
- From the two extra designs: Rafzan (Venore) was never given his CipSoft lines; two items.xml slips (the perfume
  gatherers' texts, a sign that never decays); a loose task tool on the map that may come back after every restart;
  the Ravenous Madness creatures will need website pictures once they exist.

## 6. Your To-Dos From the Night

1. Buy the host by Fri 16 Oct (`deploy/HOSTING-RESEARCH.md`, its four questions first).
2. Read part 3 and confirm or change the decisions.
3. When the VPS exists:
   - turn on off-site backups (`deploy/DEPLOY.md` "Backups", steps 1-3);
   - keep a copy of `/etc/tibiaot/offsite.key` in your password manager;
   - when the Discord server exists, add a staff-only channel's webhook to `/etc/tibiaot/monitor.conf` ("Monitoring");
   - do the SSH steps by hand ("Security");
   - in Cloudflare, set SSL/TLS to Full (strict) once the site has its certificate (step 2).
4. Later, with your PayPal sandbox account: a chat builds `deploy/PAYPAL-WEBHOOKS.md`.
