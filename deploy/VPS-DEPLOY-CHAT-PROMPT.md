# VPS Deploy Chat (Phase 6): LunarisOT on the new server

Copy everything below the line into a new chat (Opus, high effort). The owner is present: ask before anything
outward-facing (DNS, firewall, purchases, public posts) and confirm each step on the server.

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
