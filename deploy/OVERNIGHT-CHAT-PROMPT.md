# Prompt for the overnight chat (Phase 6 readiness, website findings, quest designs)

Written 2026-10-04 in the website background chat for the owner to paste into a new chat before going to sleep (Opus
5.5, extra-high effort; permission mode that does not stop for approvals). Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). I am **asleep** while you work, for several hours.
**Do not ask me anything** (no AskUserQuestion, nobody will answer): when a choice comes up, take the option you would
recommend, as long as it is safe and reversible, write it down as **"decided for the owner (delegated 2026-10-04), to
confirm"** in the tracker, and list it in the morning report. I will review everything when I wake up and revert what I
don't want, so: **one commit per change**, each with a clear message, and the report lists every commit.

My words: "create a prompt i can work on ... throughout the night as i sleep for whatever we have to do that wont
interfere with the function of forge chat prompt chat and its tasks ... the prompt should not need my approval as ill
be asleep, ill take your recommendations as long as we report it at the end and i can revert if i need to."

Quality over speed, still: nothing is called done until it is tested. If something can't be finished well, leave it
cleanly unfinished (no half-applied change), write why in the tracker, and move to the next task.

## 1. The one rule above all: stay out of the Forge chat's way

Another chat (prompt `deploy/FORGE-CHAT-PROMPT.md`) is fixing the Exaltation Forge and building our own Canary engine.
It may be working tonight, or it may continue tomorrow from where it is. It owns the game side. **You must never:**

- start, stop, restart or `/reload` **Canary** (`server\canary.exe`) or the **login server**, or send them in-game
  commands;
- run `deploy/tests/run.ps1`, any bot test, the soak test, the load test, the feasibility run, or the wheel, Helper or
  forge suites; log any character into the game;
- build anything: no `build-ltc.ps1`, no `deploy/canary/build-canary.ps1`, no APKs;
- edit, add or delete anything in: `server/`, `deploy/server-overrides/`, `deploy/canary/`, `deploy/ltc/`,
  `deploy/out/`, `website/files/`, `otclient/`, `deploy/FORGE-ENGINE-AUDIT.md`, `deploy/WHEEL-ENGINE-PLAN.md`,
  `website/plugins/lunaris-client/` (the Downloads page: the launch kit's `check-facts.php` reads its card texts);
- change `deploy/config-settings.lua` or run `deploy/apply-config.ps1` (the next server restart would pick up an
  untested change);
- change the **live database's** structure, or write to game tables (`players`, `accounts`, items, storages...). The
  website tests below may seed and restore their own rows as they always do, with the exceptions in section 6.
- touch the other `canary.exe` on this PC (my own side project) or its folders.

**At the start**, send the Forge chat a short message (`ListAgents`, then `SendMessage` to the session named like
"Forge" or "Exaltation Forge"; if none is listed, skip this): say you are the overnight chat, list the folders you will
work in (section 3), and ask which test accounts and characters it is using so you avoid them. If it answers, follow
it. If you ever need something it owns, don't do it: write it as a finding for a later chat.

Other chats may be idle but open (the website chats, the launch kit chat, the website background chat): before you
change a file one of them owns (`lunaris.css`, `index.php`, `deploy/marketing/*`, `deploy/LAUNCH-TIMELINE.md`), message
it, then re-read the file right before editing it.

## 2. Read first

- Memory notes (always): tibiaot-project-basics, delegated-decisions, track-unfixed-findings, owner-reminders,
  website-page-design, website-capitalization, data-pages-must-add-up, use-existing-resources, offer-ways-not-limits,
  npc-audit-sources, canary-engine-pitfalls.
- The tracker `deploy/LAUNCH-PLAN.md`: the Owner to-do, the Phase 5 and Phase 6 tables and every "Findings" row, D8
  (budget), D-L2/D-L3 (dates), the session log's latest rows.
- `deploy/DEPLOY.md`, `deploy/linux/install.sh`, `deploy/linux/backup.sh`, `deploy/build-bundle.ps1`,
  `deploy/tests/install-nginx-check.ps1` and `install-settings-check.ps1` (how install.sh is tested on this PC with the
  portable Git bash), `deploy/LAUNCH-TIMELINE.md` (what is "At Risk": the host and the VPS).
- `deploy/WEBSITE-PLAN.md` sections 5, 11, 15 and 16; `deploy/OWNER-INPUTS.md`.

## 3. The work, in this order

Work through the packages in order; inside a package, in the order given. Rough times are guides, not limits. If you
finish everything, do section 4.

### Package A: quick website fixes (about 45 minutes)

Each one a commit, tested with the website test files (section 6) and `scripts\page-check.ps1 -BaseUrl
http://localhost:8080` at 1280 and 375 for any page you touched.

1. **The p2_payments wording check** (tracker, "Findings (website background chat)" (1)): `deploy/tests/p2_payments.php`
   expects "the Cerberus Champion mount" on /founder; the page says "Cerberus Champion". Settle it against D17 and the
   page's Title Case rules: most likely the test follows the page. Update the finding.
2. **`template.php` checks the wrong variable for `?template=`** ("Findings (Phase 5 chat 1)" (5)): fix it, keep
   template switching off.
3. **Payments migrate on page views** ("Findings (Phase 5 chat 1)" (8)): every view of /founder, /vip and /coins runs
   `Payments::ensureSchema()` (`website/plugins/lunaris-payments/lib/Payments.php` and its callers). Move the migration
   to the installer path (`setup/myaac-bootstrap.php`, which `install.sh` runs on every install), and leave the pages a
   cheap read of the schema version that logs and shows a friendly "payments are being updated" note if it is behind,
   never migrating on a GET. The local database is already at the newest schema, so nothing changes in it. Tests:
   `p5_payments_logic.php` (scratch database), `p5_shop_pages.php`, `p5_security.php`, plus a test of your own for the
   "behind" path (on the scratch database, never the live one).
4. **Admin pages on a phone** ("Findings (Phase 5 chat 1)" (10), low): only if it is a small, safe CSS change in our
   admin theme files; otherwise leave it.

### Package B: Phase 6 readiness without a VPS (about 2-3 hours; the most valuable part)

The timeline marks the host and the VPS "At Risk". Everything here is code and documents tested on this PC, so the day
the VPS exists the install is boring.

1. **Website updates on re-runs** ("Findings (Phase 3 chat 1)" (1), Phase 5 "On the VPS"): read install.sh's website
   step carefully. Make re-runs deliver new and changed website code (plugins, templates, pages, `system/`, images
   shipped in the bundle) while **never** overwriting what lives only on the VPS: `config.local.php`, the payments and
   Discord settings files, generated pictures (`images/outfits/`), uploads, logs, `system/cache` contents. Then clear
   MyAAC's caches (`system/cache/route.cache` and the `myaac_*` data caches) the way `setup/myaac-clear-cache.php`
   does. Test it like `install-nginx-check.ps1` does: run install.sh's own function in the portable Git bash on temp
   folders (a fake "old install" with VPS-only files and a fake new bundle) and check every file's result; then
   `tools\shellcheck` on install.sh (0 new warnings).
2. **Backups you can trust** (Phase 6 row "Network hardening, staging, backups + tested restore, monitoring"):
   `deploy/linux/backup.sh` dumps the database daily and keeps 14 days on the same disk; there is no restore procedure.
   - Add `deploy/linux/restore.sh`: restore a chosen dump into the database, refusing without `--yes`, stopping the
     game service first and starting it after, with a dry-run that only checks the file (gzip test and the dump's
     "Dump completed" line).
   - Back up the VPS-only secrets and settings too (config.lua, the payments and Discord settings, the login server's
     `.env`, `key.pem`) into a separate `chmod 600` archive, kept like the dumps.
   - An **off-site copy hook**: an optional destination in a settings file made once and never overwritten (empty =
     off). Recommend a provider in the report (cheap object storage; compare two or three, prices from their own pages
     with the date); I choose and pay later (Owner to-do).
   - **A tested restore drill on this PC:** find the local MariaDB/MySQL tools (the service's install folder; nothing
     to download), dump the local database with `--single-transaction`, restore it into a scratch database named
     `tibiaot_restore_drill`, compare every table's row count (and a checksum of a few key tables) with the live one,
     write the result to `logs/restore-drill-<date>.txt`, then drop the scratch database. If no dump tool exists
     locally, do the drill in PHP and say so. Only read from the live database.
   - Wire the new scripts into install.sh (installed beside `backup.sh`, scheduled in its cron file
     `/etc/cron.d/tibiaot`, where backup.sh runs at 06:20) and DEPLOY.md (a "Restore" and
     a "Restore drill" section, in plain steps).
3. **Monitoring** (same row): a health check run every minute from install.sh's cron file (`/etc/cron.d/tibiaot`, as
   MyAAC's cronjob and backup.sh are): the game ports 7171 and 7172 accept
   connections, the login server answers, the website answers 200, MariaDB answers, disk space above a threshold,
   Canary's memory. When something fails twice in a row it posts once to a **staff** Discord webhook (a settings file
   made once, empty until I add the webhook: Owner to-do; never Canary's public `discordWebhookURL`), and once more when
   it recovers. Bash, tested in the portable Git bash with stubs and fake endpoints; shellcheck clean; DEPLOY.md section.
4. **A hardening review of install.sh** (same row): ufw (which ports are open), fail2ban jails (SSH, nginx's rate-limit
   log), unattended upgrades, MariaDB listening only on localhost, file permissions, the services' users. Fix what is
   safe and testable; **don't change SSH login settings** (a mistake locks me out of the VPS): write those as
   recommendations in DEPLOY.md and the report.
5. **What the status port reports** ("Findings (launch kit chat)" (1), before the listing on Sat 14 Nov): read Canary's
   status protocol in `server/src` (read only) and what our config sets; you may send the status port the standard
   read-only "info" request on this PC (no login). Find what it counts as "players online" (staff? the same IP more
   than 4 times? idle or exercise-training players?) against otservlist's rules (at most 4 characters per IP counted,
   no idle or training players). Write the result and the fix you recommend (a config value, a Lua change, or C++) in
   the tracker as a finding for the right chat. **Don't change anything** (config and datapack are off limits tonight).
6. **The host recommendation** (Phase 6 row "Host recommendation; owner buys"): research current hosting for a game
   server near Miami / US East with real DDoS protection for game ports (Cloudflare's free proxy covers only the website
   and login.php; 7171/7172 need the host's own protection), within D8's budget (about EUR 100-150 a month), sized for
   300-700 players on Canary (CPU, RAM, disk, bandwidth; use Canary's and OTLand's guidance). Prices and terms from the
   providers' own pages, each with the date you read it. Write `deploy/HOSTING-RESEARCH.md`: a table, a recommended
   pick with a runner-up, what to order exactly, and the first steps after buying (they connect to install.sh and the
   tracker's step list (a)-(d)). Research subagents may do the reading in parallel (read only). **Never sign up, order
   or pay.**

### Package C: quest designs, ready to build (about 1-2 hours; read only)

Missing content we know about (tracker N2 follow-up (1), N4, "Findings (Lion Sanctum chat)" (1), "Findings to address
later (Phase 3 chat 1)" (3)). Write one design per quest in `deploy/quests/<name>.md`, in the shape of
`deploy/LION-SANCTUM-DESIGN.md`: every NPC line from CipSoft's transcripts, every step, the storages to use (check
they are free with the storage map; `tools/storage-check.php` only reads), the items and creatures that exist in our
15.11 data (`server/` read only), the map spots (`tools/mapaudit` reads the map; never edit it), the rewards, what real
Tibia does, and the tests a game chat should write. Sources: TibiaWiki through its API first (memory npc-audit-sources:
the firecrawl account is low on credits), s2ward transcripts, Crystal Server's scripts as a reference only (never
copied wholesale). In priority order:

1. **The Isle of Destiny route** (N2 follow-up (1)): the Oracle's offer for players who mastered Rookgaard, the
   vocation choice itself, Captain Kurt's passage, the festival's later steps (D37 is done: the talk and the masters'
   quiz exist).
2. **The Curse Spreads** missions for Daniel Steelsoul (the five alpha leaders, the Foxtail Amulet).
3. **Norman the Foreman's daily jobs** in the Venore swamp (corym rats, maintenance, the pathfinder; Scott the Scout's
   grind stone and Frank the Plank's kit).
4. **Peter, the Yalahar gate guard**, who teleports on "factory"/"trade" without "pass": what real Tibia does and the
   exact fix.

Each design ends with "Build plan" (files, steps, tests) so a game chat can build it in one sitting. Add a line to N4 in
the tracker pointing at each design.

### Package D: documents (about 1 hour)

1. **`deploy/MULTIWORLD.md`** (Phase 6 row: todo): how world 2 (Open PvP, D2) would run beside world 1: Canary's
   support (one Canary per world, accounts shared through our login server's world list), the database layout, MyAAC's
   multi-world support, what our own scripts and plugins assume about one world (search them), the costs and the
   steps. A design only.
2. **`deploy/DEPLOY.md`**: bring it up to date with tonight's work (re-run sync, restore, drill, monitoring,
   hardening), the painted background and the share picture (D61), the support mail on Google Workspace (the website's
   SMTP may use Workspace's relay: note it as an option for D-W4, not a decision).

## 4. If you finish early

In this order, each only if it is safe under section 1:
- Phase 5 chat 1 finding (6), the PayPal webhook: write how to verify the certificate chain properly (a design, plus
  the change if it is website-only and the payments tests cover it).
- Phase 3 chat 2 finding (5), a public "bans this week" line: write a recommendation only (my call).
- A read-only audit of the website for stale texts that now differ from the code (prices, rates, dates, client names:
  D32/D59): findings, and fixes for website-owned texts with their tests.
- More quest designs from N4's list (small packs whose area is on our map first).

## 5. How to decide when I'm not there

- Take the option you would mark "(Recommended)". Never anything risky or irreversible: **no installs, downloads,
  purchases, sign-ups, public posts (Discord, social, e-mail), paid AI runs, deletions of data or files that aren't
  yours, history rewrites or force pushes.**
- Each delegated choice goes into the tracker as "decided for the owner (delegated 2026-10-04), to confirm" (the
  Decisions table for real decisions, the task's row for small ones) and into the report.
- If a command is refused by the permission or safety check, don't look for a way around it: write what you wanted to
  do and why in the report, and move on.
- If something breaks that you didn't touch (the website down, the database not answering), stop working in that area,
  write it in the report at the top, and continue with read-only tasks.

## 6. Tests and checks

- **Website tests:** `tools\php\php.exe deploy\tests\<file>.php` for the p3_*_page, p4_downloads_page, p5_* and
  pp5_creature_pages files, before you start (a baseline) and after each change that could touch them. **Skip**
  `p2_payments.php` and `p2_store_balance.php` (they use the bot accounts @bot9 and @bot10, which the game-side suites
  may be using), `p3_client_*` and `p3_login_screen.php` (they log into the game) unless the Forge chat tells you the
  accounts are free and the server is not in use; then run p2_payments with its mock as `deploy\tests\p2_payments.ps1`
  describes, without the game rounds.
- **Page check:** `scripts\page-check.ps1 -BaseUrl http://localhost:8080` (always that host name: 127.0.0.1 trips the
  security policy and gives false flags), 1280 and 375, for every page you touch; run `setup\myaac-clear-cache.php`
  after any template change.
- **The crawl:** `scripts\web-crawl-test.ps1 -MaxPages 250` at the end (don't cut its output with `Select-Object
  -First`: the exit code goes wrong).
- **install.sh:** the two install checks, your new ones, `tools\shellcheck`.
- **The launch kit's facts:** `tools\php\php.exe deploy\marketing\check-facts.php` at the end (read only; it must still
  pass).

## 7. Hard rules (as always)

- **Commits:** `git commit --only -F <message file>` (BOM-less UTF-8), staging only your own files; before committing,
  `git diff --cached --name-only` must list nothing but yours (other chats stage files). One commit per change. Never
  amend another chat's commit. Git is at `tools\git\cmd\git.exe`.
- **Shared files** (`deploy/LAUNCH-PLAN.md`, `deploy/PATCHES.md`): re-read right before each edit and change only your
  rows; commit them separately from code.
- **Findings:** anything not fixed on the spot goes into the tracker as a finding, in the right phase's Findings row.
- **Accounts and secrets:** never print passwords, keys or tokens; never commit secrets (`*.local.*`, `.env`,
  `key.pem`); test with scratch databases and temp folders.
- **Player text:** plain words, Title Case labels, "LunarisOT" (never "Lunara"), the client names of D32/D59; no
  "Tibia" in our names; never CipSoft's or RubinOT's art or text copied.
- **PowerShell 5.1:** no `&&`; `-File x.ps1 -List a,b` passes one string; `>` writes UTF-16 (use `Out-File -Encoding
  utf8` or .NET writes); avoid `Remove-Item` on paths built from variables that might be empty.

## 8. In the morning (the end of your run)

1. **The report**, `deploy/OVERNIGHT-REPORT-2026-10-04.md`, and the same summary as your last message, in plain words:
   - at the top: anything that broke or needs me first;
   - what was done, package by package, each with its commit hash and how to undo it (`git revert <hash>`);
   - every delegated decision ("decided for the owner, to confirm") with the alternative I can pick instead;
   - what was tested and the results (numbers, before and after), what was skipped and why;
   - what's left, and new findings (all also in the tracker);
   - my to-dos that came out of the night (also in the tracker's Owner to-do, with where they came from).
2. **The tracker:** a session-log row, the rows you moved, the Owner to-do current (memory owner-reminders: start the
   report with my open to-dos, briefly).
3. **Memory:** update the notes for anything a later chat must know (install.sh's re-run behaviour, the restore drill,
   monitoring, the host pick).
4. Leave the working tree clean of your own changes (everything committed or deliberately left out and reported).
