# Prompt: VPS Deploy Chat (Phase 6): LunarisOT on the new server

Copy everything below the line into a new chat (Opus, high effort). The owner is present: ask before anything
outward-facing (DNS, firewall, purchases, public posts) and confirm each step on the server.

*(Added 2026-10-16 by the records housekeeping chat, with the owner's OK: the header below, brought to the prompt
checklist of `deploy/QUALITY-STANDARDS.md` section 6. Written 2026-10-04 (0b8a9df8) and kept current by the chats in
its git log, last 2026-10-08 (1b5a7522) and 2026-10-16 (68aed281). The title was "# VPS Deploy Chat (Phase 6): ...".
Everything below the line is the prompt; its task is as those chats wrote it, and "What changed since 2026-10-04" below
the line says what is no longer so.)*

- **Model and effort:** Opus 5.5, **max** effort: the live server's backups, restore and installer (saves and
  accounts, the Critical class), its firewall and SSH (security), with no undo for a lost world. The line above said
  "Opus, high" on 2026-10-04, before the house rule of 2026-10-14 (memory `chat-prompt-kickoff`). Fable 5.1 only for
  one step Opus at max could not crack.
- **Order:** the VPS week starts Sun 18 Oct; live payments Fri 30 Oct, the beta Sat 14 Nov.
  - **It waits for** the Sol steward chat for T3: its three fixes to `deploy/linux/restore.sh`, `backup.sh` and
    `install.sh` (T3-01, T3-03, T3-02; not committed yet when this was written, 2026-10-16: find them with `git log -- deploy/linux/restore.sh deploy/linux/backup.sh deploy/linux/install.sh`, or ask the steward, which messages each hash). Build the bundle and run a backup or a restore on the VPS only
    from those commits.
  - **Side by side** with any chat that does not hold its files. It changes `deploy/linux/*`, `deploy/DEPLOY.md`,
    `deploy/build-bundle.ps1` and its output under `deploy\out\` (the owner's client copy `deploy\out\LunarisClient`
    included), `deploy\keys\game-key-production.txt`. The reconciliation chat (before 30 Oct) and the passwords chat
    (before 14 Nov) also change `install.sh`: agree by message who commits first. `build-bundle.ps1` takes some
    inputs from the working folder (step 4): build only when `git status` is clean there.
  - **Uses:** the VPS (its own), Cloudflare and OVH's panel with the owner; no local game server, bot or client of the
    other chats.
- **Owner:** present for the whole deploy, in sittings: the first SSH login and the ssh-agent (step 1), every
  outward-facing step (DNS, firewall, Cloudflare, Stripe, R2: a 🛑 each), the admin password and `offsite.key` into the
  password manager, the client login with a GOD or test account (step 6), what the website shows until the beta (step
  5). A few minutes at the start for the to-dos.
- **Estimated work:** about 12-18 h in several sittings (the records housekeeping chat's estimate, 2026-10-16; the
  prompt gave none): steps 1-3 about 2 h, step 4 (the bundle, the install, the game key) 2-3 h, steps 5-6 2-3 h, steps
  7-8 1-2 h, step 9 1-2 h, the T3 checks on the VPS 1-2 h, the 15 findings added on 2026-10-16 3-5 h, the records 1 h.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE VPS DEPLOY CHAT. Read deploy/VPS-DEPLOY-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, messages to the busy chats, the reading list, what changed since 2026-10-04). Then do "The work, in order", steps 1 to 10, with me present: ask before anything outward-facing (DNS, firewall, purchases, public posts), explain each server command in plain words, and never ask me for a passphrase or a password in the chat. Then the Sol T3 checks and the findings added on 2026-10-16. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are putting LunarisOT on its new server, carefully and step by step, with the owner present. Quality over speed:
nothing is done until it is tested, and every step must be easy to undo.

## Where things stand (2026-10-04)

- **The server:** OVHcloud RISE-GAME-1 (bare metal, Ryzen 5 5600X 6c/12t, 32 GB ECC, 2 x 512 GB NVMe soft RAID 1),
  Vint Hill (US East), monthly, order #9060485. Name `ns1009207.ip-135-148-136.us`, **IPv4 135.148.136.8**, IPv6
  2604:2dc0:100:4008::/64. **Ubuntu Server 24.04 LTS** installed by OVH (partitions: `/boot` 1 GB RAID 1, `/` 475 GB
  RAID 1, swap 2 x 512 MB), hostname `lunarisot`. **Login: `ssh ubuntu@135.148.136.8`** with the owner's key
  (`~/.ssh/id_ed25519` on this PC, passphrase in the owner's password manager; OVH's Ubuntu user is `ubuntu`, not
  root). OVH's Anti-DDoS shows "Automatic"; the Edge Network Firewall is off and the Game firewall "available" (not set
  up yet). TCP 22 answers from this PC.
- **The domain:** lunarisot.com at Cloudflare, **no A record yet**. Its mail is Google Workspace (MX, SPF, DKIM
  `google._domainkey`, DMARC): never touch those records.
- **Why the host:** `deploy/HOSTING-RESEARCH.md` (the morning update: OVH picked, Tempest the fallback).
- **Payments:** PayPal and Stripe accounts open and tested in their sandboxes on this PC (D64: Stripe Managed
  Payments). Stripe's "Get Stripe Verified" waits for lunarisot.com to be online. Live keys and live webhooks go on the
  VPS only, at go-live, never on this PC. **Never run the public site in sandbox mode** (`deploy/payments.example.php`:
  sandbox orders credit real Lunari): on the VPS the providers stay **off** until go-live.
- **Android paused (D66, client launch chat):** no APKs in the bundle; that chat changes `deploy/build-bundle.ps1`.
- **Our engine on the VPS (engine chat K, 2026-10-07):** `install.sh` now builds our own Canary there (its step "Our
  Canary build": all of `deploy/canary/fixes`, 84 diffs that day) when the bundle carries `canary-fixes/`
  (`build-bundle.ps1` adds it). Proven on this server the same day in a scratch folder: about 7 minutes, and the exe
  needs only Ubuntu's own libraries and starts until the missing database. The folder was removed afterwards; the 58
  build packages it installed stay (the installer installs the same: build-essential, cmake, ninja-build, patchelf and
  their dependencies). `deploy/DEPLOY.md` step 4 says what to expect; PATCHES "Engine chat K's fixes" and the
  tracker's Phase 6 row "Our own Canary build on the VPS" have the details.

## What changed since 2026-10-04 (checked 2026-10-16 by the records housekeeping chat)

Every fact above and in "Read first" and "The work" was checked against HEAD 20561f33 and the records of 2026-10-16,
by reading only (no network: the VPS and DNS were not looked at live). What is still so is not repeated here.

- **The server and the domain:** nothing in the records changed since engine chat K's build test on 2026-10-07 (the
  session log of that day; memory `vps-deploy-ops`): no firewall, no A record, nothing else installed or run there.
  For that test the owner unlocked the key in Windows' ssh-agent; whether the agent is still on is not known.
- **Android (no APKs):** done on 2026-10-04 (11635cc1): `build-bundle.ps1` prints "the Android app is paused (D66): no
  APK is built". The client launch chat has finished and holds nothing; no chat holds `build-bundle.ps1` today (the
  board, `git status`).
- **Our Canary build:** `deploy/canary/fixes/` has **118** diffs (not 56 or 84). The step "add the build-ours step
  to install.sh" (step 2 of "The work") is **already done** (635a9857, engine chat K, 2026-10-07; the tracker row "Our
  own Canary build on the VPS" is "done", `install-build-check.ps1` 32/32): step 2 is now its first real run on the
  VPS. It builds only when the bundle carries `canary-fixes/MANIFEST.sha256`; when the build fails it keeps the exe
  it had, and on a first install Canary's official release goes in.
- **The Sol T3 fixes (2026-10-16):** the Sol steward chat for T3 is bringing three fixes to main: `restore.sh` stops
  when a service fails to stop or start, waits for cron's running jobs, takes the lock
  `backups/.backup-restore.lock` (`backup.sh` takes it too) and leaves `backups/restore-unfinished` after a restore that
  did not finish (`backup.sh` then refuses to back up); `backup.sh` keeps the uploaded guild, editor and gallery
  pictures in their own archive `uploads-<time>.tar.gz`; `install.sh`'s website step checks its file lists before it
  changes anything. DEPLOY.md's Backups and Restore text changes with them. Take these scripts only from the
  steward's commits (it messages the hashes). **Its checks for this chat, on a scratch database or before go-live,
  never the live one** (the steward's message of 2026-10-16; its tracker row "Findings (Sol T3, 2026-10-16)", which it writes with its commits):
  - the restore: a normal `restore.sh --yes` once; `systemctl show -p Result --value tibiaot-canary` reads `success`
    after a normal stop; `/sys/fs/cgroup/system.slice/cron.service/cgroup.procs` exists while cron runs; a Ctrl-C
    during the game server's stop starts it again; a second restore while one runs is refused; the Monday drill waits
    for the lock;
  - the backup: one run; `uploads-*.tar.gz` and its decrypted off-site copy unpacked into a scratch folder, owners and
    modes intact; its size with real uploads (before off-site retention is on);
  - the install: a re-run's website step on the live site with the new scan (T3-02);
  - C04 (closed by the lock): a second `sudo tibiaot backup` during a run is refused; C05 (closed by the PHP-FPM
    list): `systemctl list-units --type=service --all --no-legend --plain 'php*-fpm.service'` shows
    `php8.3-fpm.service` loaded and active; C07, C08 (the health check's first run, `--status` beside a run) and C09
    (the weekly drill's log) stay open and unproven: this chat, or a later Sol round.
- **The release (step 4):** the build still stops, but for another reason. D102 (owner, 2026-10-14) scratched the
  Almanac of the Dark Orders too: D100 no longer stands and C5 will not run. D102 says the next chat that touches the
  release takes the Almanac's quest content out of `deploy/release/release-list.json`; on 2026-10-16 its line 22 still
  lists it under `launch` ("... (C5's rework)"; last changed cf34d093). The release build chat's finding (7)
  (`almanac_fight.lua`'s race 10001; the check stops the bundle) is now "the owner decides": **ask the owner before you
  build any bundle.** The `held` list still holds the Phase Regalia, Antirra and the custom creature types; the Hall of
  Phases still launches.
- **The working folder (step 4's last lines, finding (12)):** still so. `build-bundle.ps1` still takes `install.sh`,
  `config-settings.lua`, the Linux scripts, `setup/*.php`, the engine diffs, `website/` and `SERVER-INFO.md` from the
  working folder (617f2c0d fixed only `build-canary.ps1`). A bundle built while the Sol T3 changes are uncommitted
  would ship them.
- **The game login key:** `deploy\keys\game-key-production.txt` does not exist yet. Without it, `build-bundle.ps1
  -Domain` does not stop: it skips the client and builds the bundle only (build-bundle.ps1 lines 283-288).
- **One client (D104, D111, 2026-10-14/15):** the Lunaris Client is the only client we offer; the Standard Client is
  dropped from Downloads, the bundle and marketing (e2c18a19), and `check-facts.php` fails any page text that names it.
  So the Rules' "D32/D59 client names" now reads: D32's names where the Standard Client is mentioned at all, no
  "Recommended" or "Classic Experience" card (D59's), never "official" for CipSoft's client (memory `client-naming`).
  DEPLOY.md line 84 (HEAD) still says "The two clients" (stale). DEPLOY.md lines 195-196 say to remove any old
  `LunarisOT-client.zip` (none was uploaded yet).
- **Step 6:** `scripts\web-crawl-test.ps1` takes `-Base`, not `-BaseUrl`; the other commands are as written.
- **The commit rule (the Rules):** see the correction under the Rules.
- **Tracker findings that name this chat but are not in the list "Added 2026-10-16" below:** the release build chat's
  (1)-(3) (Low) and (12) (Medium), and its (10) (the gate's list, run before the install), row "Findings (the
  release build chat, 2026-10-08: ...)"; chat D's (3): the Reward Wall's client and datapack ship together, row
  "Findings (D: CipSoft's look; chat D, 2026-10-15)"; the deploy note in row "Findings (the quality backlog chat,
  2026-10-15; ...)": stop the old rent code with its save before the new file's first start; the second quality
  backlog chat's (9): old werewolf-helmet ids in the item tables before launch, row "Findings (the second quality
  backlog chat, 2026-10-15; ...)"; and the checks row "On the VPS (Phase 6)" (todo). Read each with
  `records-view.php --row=<words of the title>`.
- **Dates:** the beta Sat 14 Nov to Mon 30 Nov, the launch Sat 12 Dec 00:00 US Eastern (`deploy/LAUNCH-TIMELINE.md`;
  D8); the VPS week 18-24 Oct; live payments Fri 30 Oct. The passwords chat (D86, before 14 Nov) measures its work
  factor on the VPS once this chat says the site runs there.

## At the start

*(Added 2026-10-16 by the records housekeeping chat, the prompt checklist; "Read first" below and its "At the start"
paragraph are as written.)*

1. Title your session "LunarisOT VPS deploy". Read out the owner's open to-dos briefly
   (`tools\php\php.exe tools\improvement\records-view.php --owner-todo`, one line each; memory `owner-reminders`): the
   ones this chat touches are "The host is bought", "When the VPS exists: turn on off-site backups ...", "Website
   admin password and `--admin-ip`" and "SMTP".
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, and add your row: owns `deploy/linux/*`, `deploy/DEPLOY.md`,
   `deploy/build-bundle.ps1` while you change them, `deploy\keys\game-key-production.txt`, your rows in LAUNCH-PLAN,
   PATCHES and LESSONS; uses the VPS, Cloudflare and OVH's panel (with the owner).
3. Message the busy chats (CLAUDE.md section 2's format): the Sol steward chat for T3 (wait for its commits, above);
   any chat whose row holds `deploy/linux/*`, `build-bundle.ps1`, `deploy/release/` or the client build; the
   reconciliation and passwords chats if they run (they change `install.sh` too).
4. Read "Read first" below, and the tracker rows "Findings (Sol T3, 2026-10-16)" (the checks the steward hands to this
   chat) and the Phase 6 rows (`records-view.php --row=<words of the title>`).
5. **This prompt is a snapshot:** "Where things stand" is of 2026-10-04, "What changed since 2026-10-04" of
   2026-10-16. Check every file, step, count and command it names against today's code and records before you rely on
   it.

## Read first

`memory` (MEMORY.md, especially vps-deploy-ops, payments-providers, tibiaot-project-basics, owner-reminders),
`deploy/LAUNCH-PLAN.md` (Owner to-do, Phase 6 rows, the session log's last rows), `deploy/DEPLOY.md` (all of it),
`deploy/HOSTING-RESEARCH.md` ("First Steps", the morning update), `deploy/WHEEL-ENGINE-PLAN.md` sections 2, 5, 7, 8,
`deploy/canary/` (build-canary.ps1, `fixes/*.diff`: 56 engine diffs on 2026-10-04, after the client launch chat's
f01-f04; count them again), `deploy/linux/install.sh`,
`deploy/OVERNIGHT-REPORT-2026-10-04.md` (what install.sh, backup/restore and the health check do now),
`deploy/LAUNCH-DAY.md` (maintenance mode, the closed periods) and `deploy/LAUNCH-TIMELINE.md` (beta opens Sat 14 Nov).

At the start: list the owner's open to-dos briefly (memory: owner-reminders), then `ListAgents` and message the busy
chats (the client launch chat changes `build-bundle.ps1`; wait for its commits before building the bundle).

## The work, in order

1. **Access.** The owner logs in once (`ssh ubuntu@135.148.136.8`, "yes" to the fingerprint, the passphrase). To let
   you run commands on the server, offer the owner Windows' ssh-agent (the owner runs it: the "OpenSSH Authentication
   Agent" service on automatic, then `ssh-add`), so the key is unlocked for this Windows session only; otherwise the
   owner pastes your commands. Never ask for the passphrase or any password in the chat.
2. **Our Canary build on the VPS** (tracker row "Our own Canary build on the VPS"; WHEEL-ENGINE-PLAN section 5): add the
   "build ours" step to `install.sh`: Canary's documented Ubuntu 24.04 packages, vcpkg at Canary's baseline, the v3.6.1
   source the bundle carries, our `deploy/canary/fixes/*.diff` applied in name order (stop when one no longer
   applies), `-DTOGGLE_BIN_FOLDER=ON`, built as a normal user, the exe replaced only when its checksum changed, the
   official release kept as the fallback. Test what can be tested on this PC first (shellcheck, a harness like the
   overnight install checks), then on the VPS. Show the owner the downloads it needs (official sources only) first.
3. **DNS:** with the owner, in Cloudflare: an A record `lunarisot.com` -> 135.148.136.8, **DNS only (grey cloud)** for
   the first install (simpler, and certbot reaches the server directly); check it resolves.
4. **The bundle and the install:** `deploy\build-bundle.ps1 -Domain lunarisot.com` (it also points the clients at
   `https://lunarisot.com/login.php`: coordinate with the client launch chat), `scp` it, unpack into an empty folder,
   `sudo bash install.sh --domain lunarisot.com --email support@lunarisot.com --admin-ip <the owner's home IP>`. The
   installer prints the admin password: the owner keeps it (password manager), never in the chat or a file in git.
   **The game login key** (client launch chat, b75a3278: our own key instead of the public OTServ one; engine diff
   f04 requires it): the first install makes the VPS's own key. Its public half is copied back to
   `deploy\keys\game-key-production.txt`, and only then are the clients built for lunarisot.com (`build-bundle.ps1
   -Domain` refuses to build clients until that file exists); later bundles carry it, and install.sh refuses a
   `key.pem` that does not match. Follow DEPLOY.md step 4, "The game login key" (90f60fdf), never print the private
   key, and back up `key.pem` with the secrets archive. **On our host we log in as `ubuntu`, not root**, and install.sh
   makes `/opt/tibiaot` and its `server/` 750, so DEPLOY.md's `root@` lines change: upload the bundle to
   `/home/ubuntu/`, and fetch the key's public half through sudo (`ssh ubuntu@135.148.136.8 "sudo install -m 644
   /opt/tibiaot/server/key.pub.txt /home/ubuntu/key.pub.txt"`, then `scp ubuntu@135.148.136.8:key.pub.txt
   deploy\keys\game-key-production.txt`). Never write it with PowerShell's `>` (UTF-16), and check its `fingerprint=`
   line against the one install.sh printed.
   **The release (the release build chat, 2026-10-08; D93, D99, D100, D101; `deploy/BOSS-SPRITES.md` section 9):**
   `build-bundle.ps1` now builds everything from `deploy/release/release-list.json` as the last commit has it, and the
   server files from the last commit (never the working folder), without the held content (the Phase Regalia, Antirra,
   the Almanac's custom creatures); a check stops the build before anything is packed. **It stops today**, on purpose,
   until C5's rework of the Almanac on real creatures is committed (D101 (4): the Hall's spawns and the boss still name
   the custom creature types): build after C5. Upload `deploy\out\update-upload` (not `deploy\out\update`: DEPLOY.md
   step 5's correction). `-Domain` replaces `deploy\out\LunarisClient` (the owner's test copy) and signs a stable release
   with stable-a: only for the real release. install.sh now turns custom maps on (the Hall of Phases loads), turns
   OTServBR's own off and moves out a held file an earlier bundle shipped. Proof: `deploy\tests\release-suite.ps1`.
   Build only when `git status` shows no change under `deploy/canary/fixes`, `deploy/linux`, `deploy/config-settings.lua`,
   `setup`, `website` and `deploy/SERVER-INFO.md`: those still come from the working folder, another chat's unsaved
   work included (the release build chat's finding (12), 2026-10-08).
5. **Closed until the beta:** the game in maintenance mode (LAUNCH-DAY.md 0.1), the payment providers off, until the
   owner opens them. Decide with the owner what the website shows meanwhile (it is the launch countdown page today).
6. **Check it all:** `sudo tibiaot status`, `sudo tibiaot health`, `sudo tibiaot drill`, a login test, the client
   connecting with a GOD or test account (the owner), `scripts\page-check.ps1 -BaseUrl https://lunarisot.com` at 1280
   and 375 px, `scripts\web-crawl-test.ps1` against the live site, `deploy\marketing\check-facts.php
   --site=https://lunarisot.com`.
7. **OVH's firewall** (HOSTING-RESEARCH "First Steps" 2): the Edge Network Firewall and the Game firewall for
   135.148.136.8: allow TCP 7171, 7172, 80, 443, 22 and established TCP, deny the rest. Before turning it on, agree with
   the owner how SSH stays reachable if the home IP changes (OVH's IPMI/KVM console is the way back in). Test every
   port from this PC after each change.
8. **Cloudflare:** the proxy (orange cloud) for the website once HTTPS works, SSL/TLS **Full (strict)**, the www
   decision (DEPLOY.md step 2). Re-test the site.
9. **With the owner:** Stripe's "Get Stripe Verified" (the site must show the name, what is sold, prices, Terms,
   Refunds and contact); the SSH hardening by hand (DEPLOY.md "Security"); off-site backups to Cloudflare R2 and the copy
   of `/etc/tibiaot/offsite.key` in the password manager (DEPLOY.md "Backups"); the staff webhook later, once the
   Discord server exists.
10. **Record it:** the tracker (Phase 6 rows, Owner to-do, a session-log row), DEPLOY.md where reality differed, PATCHES.md
    for code, memory (vps-deploy-ops).

## Rules

- One commit per change (`tools\git\cmd\git.exe`, `commit --only` with a BOM-less message file; shared files
  LAUNCH-PLAN.md and PATCHES.md: re-read before editing, only your rows; if another chat left unsaved rows there, stage
  HEAD + your edits only: memory tibiaot-project-basics).
- Never print or commit secrets (`credentials.env`, `payments.local.php`, keys, the admin password).
- Ask before outward-facing steps (DNS, firewall, anything public); explain each server command in plain words.
- Player-facing text: plain words, Title Case labels, "LunarisOT" (never "Lunara"), D32/D59 client names.
- Anything not fixed on the spot goes into the tracker (memory: track-unfixed-findings).

*(Correction 2026-10-16, the records housekeeping chat: the first rule is out of date. `CLAUDE.md` section 2 says
today: right before you stage, `git diff --cached --name-only` must be empty, and right before you commit it lists only
your files; stage your own lines of `LAUNCH-PLAN.md` and `PATCHES.md` with `tools\php\php.exe tools\git-stage-rows.php
<edits.json>`; never `git add` a file that has another chat's unsaved lines; never `git commit --only` a shared file;
write the message to a file and use `git commit -F`. Before each commit, `scripts\quality-gate.ps1` (`-Suggest` names
the tests the staged files need).)*

## At the end

*(Added 2026-10-16 by the records housekeeping chat, the prompt checklist; step 10 above stays the task's list.)*

- Before each commit: `scripts\quality-gate.ps1` on the staged files (`-Suggest` names the tests they need), shellcheck
  on every changed shell script; an adversarial review of each change to `install.sh`, `backup.sh` or `restore.sh`
  (CLAUDE.md section 5: saves and accounts are the Critical class).
- The records: numbers taken right before staging, `tools\php\php.exe tools\records-check.php` before and after; the
  Sol T3 checks and the 15 findings below marked where they stand, and their chats told; a lesson for anything that
  slipped (CLAUDE.md section 6); memory `vps-deploy-ops` for what the VPS really does.
- The board row to "Finished"; every chat told what now runs on the VPS (the commit of the bundle) and what stays
  closed until the beta.
- The next chats (CLAUDE.md section 2, D103): each with its model, effort, a prompt file and a paste-ready kickoff (for
  example the go-live of payments on Fri 30 Oct), or "none needed" with the reason.

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings to address later (Phase 3 chat 1)` (4): the launch entry's hour is the server save until the real launch hour is set.
- `Findings (the release build chat, 2026-10-08: its adversarial review and its runs)` (6): the release build's scratch tree may rebuild `tools\` exes through a junction (Low).
- `Findings (B: Helper and Reward Wall)` (6): the marketing facts' Hall of Fame boss count is behind the site (`check-facts` fails) (Low).
- `Findings (Astra 03 verify chat, round 3, 2026-10-05)` (1): one e-mail address can land on two accounts (X-03): needs a UNIQUE key (Low).
- `Findings (Astra 04 verify chat, 2026-10-07)` (4): login health metrics (B-05).
- `Findings (Astra 04 verify chat, 2026-10-07)` (10): A-07's rest: refuse a foreign `Sec-Fetch-Site` in nginx's `/login.php` block (Low).
- `Findings (website polish chat)` (5): after a cache clear the first /downloads takes 3.3 s; keep that cache on the VPS.
- `Findings (website wording review chat)` (7): Server Info's "Updated" is the file's save time on the VPS (N-7).
- `Findings (website wording review chat)` (9): test characters in public lists until the launch-day wipe (N-9).
- `Findings (website wording review chat)` (14): "Stay Logged In" ends after ~24 idle minutes on the VPS (`gc_maxlifetime`).
- `Findings (website wording review chat)` (15): `accounts.email` has no unique key.
- `Findings (launch kit chat)` (1): the status port: set `maxPlayers` after the load test and the x1 rates it reports.
- `Findings (launch kit chat)` (7): the pages show "Crypto" in test mode; check the VPS shows only live providers.
- `Findings (C3 Almanac build chat, 2026-10-05/06)` (7): FACTS.md: 18 source-line warnings.
- `Findings (P0-H1 Gnome chain, quest lane 1, 2026-10-14)` (159): characters the old task code left half-recruited (Low/Medium).

## Added 2026-10-21 by the cloud steward for T4 (the website's cloud review)

From the tracker's Phase 5 row "Findings (cloud T4, 2026-10-21)" (`deploy/reviews/cloud/t4-verdicts-r1.md`). Each
proven on the VPS first, as your other steps:

- (1) **T4-12, PHP-FPM keeps Ubuntu's default pool** (Medium): `install.sh` installs and restarts `php8.3-fpm` but sets
  no `pm.*` or `request_terminate_timeout` (nothing in `deploy/`); Debian's packaging ships `pm = dynamic`,
  `pm.max_children = 5` (the cloud's memory, not read from the file). Slow requests hold a worker (`/outfit` waits up
  to 5 s for its drawing lock, a highscores rebuild, a new client's checksum, the robot check): with five held the rest
  queue, then 502/504. On the VPS: `grep -E '^(pm|pm\.max_children|pm\.start_servers|request_terminate_timeout)'
  /etc/php/8.3/fpm/pool.d/www.conf`, then a load test of 50 parallel page views before and after. The proposal: set the
  pool idempotently before the restart (about `pm.max_children = 40`, `start_servers 8`, `min_spare 4`, `max_spare 12`,
  `max_requests 1000`, `request_terminate_timeout = 120s`; MariaDB's `max_connections` above the pool plus the game's),
  with a check in the `install-*-check.sh` harnesses. The numbers are yours to measure.
- (2) **The cloud's improvement 1:** rebuild the highscores snapshots from cron, not in a visitor's request (a list's
  rebuild holds every character three times in PHP; a fatal error there can't be caught, T4-05's rest). A CLI script
  from the website stability 2 chat (`deploy/WEBSITE-STABILITY-2-CHAT-PROMPT.md`) if you want it; yours is the cron line.
- (3) **The cloud's improvement 3:** a rate limit on `/csp-report` in nginx (`Security.php` 106-113): the 1 MB log
  rotates over one `.old`, so about 130 forged 16 KB reports push the real ones out (L13).
- (4) **S-05, the account pages' limits miss other spellings of their addresses** (Low; lesson L98's sweep): nginx keys
  the login and sign-up limits on the raw `$request_uri` with case-sensitive patterns (`install.sh`
  `"~^POST:/(index\.php/)?account/(manage|login|lost)"`, `.../account/create`), while MyAAC's router answers
  `//account/manage`, `/index.php//account/manage`, `/account//manage`, `/Account/Manage`, `//account/create` and
  `/ACCOUNT/create` with the same pages (checked on the local site with GETs, 2026-10-21): a POST there escapes the 20 a
  minute and 4 a minute. MyAAC's own lockout (5 wrong passwords, 30 minutes) and the sign-up's captcha still apply.
  The proposal: `~*` and `/+` in those keys (`"~*^POST:/+(index\.php/+)?account/+(manage|login|lost)"`, the same for
  create and the `?subtopic=` forms), with a case in `install-nginx-check.sh` and a POST to each spelling on the VPS
  (a made-up account, from an address you can afford to lock for 30 minutes).
- (5) **The cloud's improvement 7** (added 2026-10-21 by the website stability 2 chat): `/outfit` waits up to 5 s for
  its drawing lock (`website/plugins/lunaris-site/lib/Outfit.php` 136-145), holding a PHP-FPM worker meanwhile. Measure
  it with the pool you size for (1): a page of new looks sends about 6 at once. Answering at once while another
  drawing runs would show a blank picture until the next view, which players see: ask the owner before changing it.
