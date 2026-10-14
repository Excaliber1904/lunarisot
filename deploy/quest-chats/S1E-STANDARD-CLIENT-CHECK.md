# Prompt S1e: the Standard Client check (D-S1.3), then S1's finish after S1d

**Do not start (S1c, 2026-10-14, with the owner's yes).** The owner's later decisions leave this prompt without a
task. D104: the Lunaris Client is our one client; CipSoft's client is a reference only, its download leaves the
website, its login is not broken on purpose, and no effort goes into problems only it has. Part A's check would stop an
outdated Standard Client package we no longer offer. D102 (our custom bosses scratched) and the owner's "No antirra
release planned" (2026-10-08): part B presents Antirra. The prompt stays as written in case the owner revives either;
the decision D-S1.3 stays in the tracker's D-S1 row for the owner to close.
Written 2026-10-07 by the S1c chat at the owner's request ("give me the next detailed prompt for the next chat to
continue making progress"). S1c did the owner's review of Antirra Grayhound and both clients' offline checks; the
owner then chose to wait for S1d's better-drawn frames before her install (D-S1.14), and left before S1c's step 5,
the Standard Client login capture. This chat takes what is left of S1: the login check now, and S1's finish once S1d
has installed her. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. Part A is login code (the Critical class: every player logs in
  through it). Part B is plan-driven: switching to extra for it is fine (the model picker keeps the context; a chat
  cannot change its own effort, so the owner switches it).
- **Owner:** needed **at the start for about one minute** (the capture: the owner types a made-up login into a scratch
  Standard Client; only the owner types into CipSoft's client), at a 🛑 if no login field tracks the asset set, and at
  the end of part A for one real Standard Client login through the new login server. Part B needs the owner only to
  approve the staged boss shot.
- **Shared things:** the login server on 8088 (every bot and client logs in through it: a restart is announced to
  every busy chat first and done between their tests); client chat 3 (its parts B and C are the client's side of the
  login, with tests on 8088); the passwords chat (D86, `deploy/PASSWORDS-ARGON2-CHAT-PROMPT.md`) if it runs: it
  changes `deploy/login-server-overrides/` too; S1d (her install changes `client\assets.json.sha256`, the value this
  check compares); server 1 and bots only in part B.
- **Estimated work:** part A 3-5 h; part B 1-2 h, after S1d's install (S1d estimated 8-14 h from 2026-10-07 morning).

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/S1E-STANDARD-CLIENT-CHECK.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and messages), then do the one-minute login capture with me right away while I'm at the PC, then the reading list and part A. Part B waits until S1d has installed Antirra's new frames. Prove each step with a test that fails first; quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), a Tibia 15.11 server (Canary v3.6.1 with our engine
diffs) with two clients: the **Lunaris Client** (our official client, OTClient 4.1 based, updates itself) and CipSoft's
**Standard Client** (players download our package of it). Our Go login server (`deploy/login-server-overrides/`,
built over `login-server-src\` by `deploy/build-login-server.ps1`, running on 8088 here and on the VPS) answers both
clients' logins. Rules for every chat: `CLAUDE.md` (D85); read it first and follow it. At every 🛑 ask the owner with
AskUserQuestion: the recommended option first, plain words, pictures where a picture decides.

**Why this chat exists.** LunarisOT now adds its own looks to the 15.11 assets (the boss pipeline,
`deploy/BOSS-SPRITES.md`): Antirra Grayhound, the Almanac's finale boss, is outfit 4000 with race 10001 and her Moon's
Mark effect 1000; S2 will add the Phase Regalia's items. A Standard Client without our new files would meet looks it
does not know: Canary refuses unknown looks on its side ("blocked to prevent client crash") because CipSoft's client
crashes on one. **The owner's decision D-S1.3 (2026-10-07):** the Standard Client gets a new asset package, plus a login
check that stops an outdated Standard Client with a clear message: "Your client is out of date. Download the new
Standard Client at lunarisot.com/downloads." The Lunaris Client is never refused by it (it updates itself).

**Where things stand (2026-10-07, S1c; the tracker's D-S1 row, the session log, `deploy/quest-chats/S1B-STEP3.md`'s
section "Added 2026-10-07 by S1c"):**

- D-S1.9 to D-S1.13 confirmed by the owner. **D-S1.14:** her install waits for S1d's frames
  (`deploy/quest-chats/S1D-ANTIRRA-QUALITY.md`, running since 2026-10-07 morning); S1d's phase 3 installs them into
  `client\` and both server copies of `appearances.dat`, by S1B-STEP3.md's order and diff. Her card and the staged boss
  shot go to W1 after S1d's frames. **Nothing is installed today:** `client\assets.json.sha256` is still CipSoft's
  (`05bb1095...`).
  **Correction (S2, 2026-10-07):** S2's step 1 installed the Phase Regalia's 26 placeholder objects at 10:32 (69a11015), so
  `client\assets.json.sha256` is now `b46cfa81...` and changes again with S1d's install: the check follows the
  installed package's value, never a typed constant. The regalia make the check matter earlier too: once a piece has
  a Market price, a client without these objects fails at every login (tracker row "Findings (S2 Phase Regalia
  art)" (4)).
- **Client chat 3's part A is in** (e2da636e): both packages ship only what the catalog names
  (`deploy/ltc/client-assets.ps1`, used by `deploy/ltc/build-ltc.ps1` and `deploy/build-bundle.ps1`), and a build
  refuses a half-done install. No Standard Client package carrying her may ship before this chat's check is live.
- **What S1c learned without the capture:**
  - CipSoft's `client.exe` keeps `assetversion`, `clienttype` and `clientversion` beside `email`, `password`, `login`
    and `stayloggedin` in its login strings: its login request very likely carries them (our login server already
    parses all three: `src/api/models/payloads.go`). Their values are unknown.
  - The game connection's first packet carries an "assets hash identifier" (Canary reads and ignores it:
    `protocolgame.cpp`, `onRecvFirstMessage`, source in `deploy\out\canary-fixbase\canary\src\`). OTClient fills it
    with its `assets.json.sha256` (`C:\ltcb\src\src\client\thingtypemanager.cpp`, about line 171), and
    `build-ltc.ps1` copies `client\assets.json.sha256` into every Lunaris Client build. So both clients send the same
    hash for the same `client\` folder: a check on it must leave the Lunaris Client alone. In the web login the
    Lunaris Client sends `"client": "lunaris"`; the Standard Client never does (`payloads.go`).
  - The capture kit (S1c, scratch in `deploy\out\s1-test\tools\`, git-ignored; tested without a login 2026-10-07
    08:56): `capture-login.ps1` starts `fakeweb\router-capture.php` (a stand-in web service on 127.0.0.1:7392: every
    request's fields and headers, passwords, e-mails, tokens and cookies masked; a login gets one test character
    "Capture Test" on a world at 127.0.0.1:7399) and `fakeweb\capture-game.php` (a stand-in game world on 7399: it
    sends Canary's 14-byte login challenge and logs only the first packet's plain part, never the RSA block), then
    S1's scratch Standard Client copy `deploy\out\s1-test\StandardClient` (pointed at 7392 by its own `conf\config.ini`;
    it holds S1b's final build, so its `assets.json.sha256` is `ee776ed8...`, unlike `client\`'s). It prints both logs
    and the hashes to compare, and stops only what it started.

## At the start

1. Briefly list the owner's open to-dos (memory: owner-reminders; the tracker's "Owner to-do").
2. Title your session "LunarisOT S1e Standard Client check". `ListAgents`; read `deploy/TEAM-BOARD.md`; add your row
   (files: `deploy/login-server-overrides/` (only if no active chat holds it: check the board and `git status`; the
   chat that claimed it first keeps it, the other agrees an order), the capture kit you move into git, your tests, the
   bundle and install lines part A needs, your rows in PATCHES, LAUNCH-PLAN, LESSONS; uses: the stand-in ports 7392 and
   7399, the screen for the capture, the login server on 8088 for the install, server 1 and bots in part B). Message:
   - **client chat 3** before the capture (its real-input tests take the screen and focus) and before any 8088 restart;
   - **S1d:** the check compares `assets.json.sha256`, which its install changes; ask when it expects to install;
   - **the passwords chat** (if it runs) about `deploy/login-server-overrides/` (who holds it, the order of commits);
   - every busy chat before the login server restart (bots and clients log in through 8088).
3. **The capture, first, while the owner is at the PC** (about one minute):
   - read `capture-login.ps1`, `fakeweb\router-capture.php` and `fakeweb\capture-game.php` first (never a real login;
     check what is masked);
   - run `& deploy\out\s1-test\tools\capture-login.ps1` (from the repo root; never pipe it into `Select-Object`);
   - the owner types a made-up login (e.g. `capture@test.local` / `Capture1234`, never a real one), presses Login,
     picks "Capture Test" and presses Login again (the connection then fails: expected);
   - keep the output. If the owner can't stay, record it in the Owner to-do and go on with the reading; part A's
     decision waits for it.
4. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md`, then L03 (check-then-act), L31 (tests that pass for the wrong
     reason), L33-L36 (the login server's; L36: a filter built from a client's code, not its traffic, refused every
     Lunaris Client login for 9 minutes);
   - `deploy/quest-chats/S1B-STEP3.md` (all, with S1c's section), `deploy/quest-chats/S1C-ANTIRRA-INTO-GAME.md` step 5;
   - the tracker `deploy/LAUNCH-PLAN.md`: the D-S1 row (D-S1.3, D-S1.14), "Findings (S1 boss sprites chat)" item (5)
     with S1c's added line, Phase 5 "Findings (Astra 04 verify chat)", the Owner to-do item "Antirra Grayhound's look";
   - `deploy/reviews/astra/04-login-verdicts.md` (how the last login-server change was built, reviewed, installed on
     8088 and rolled back once);
   - the code: `deploy/login-server-overrides/src/api/login.go` (`login`, `loginAccount`, the error payloads, the
     limiter), `src/api/models/payloads.go`, the Go tests beside them, `deploy/build-login-server.ps1`,
     `deploy/tests/login-suite.ps1` (and the PHP checks it runs), `deploy/build-bundle.ps1` with
     `deploy/ltc/client-assets.ps1`, `deploy/linux/install.sh` (the login server's install and its `.env`),
     `deploy/DEPLOY.md`;
   - memory: MEMORY.md, then otclient-ltc (what the Lunaris Client really sends over HTTP), boss-sprites-pipeline,
     tibiaot-project-basics, vps-deploy-ops, outside-ai-review (race tests with a second connection),
     security-enables-features, quest-bot-testing (part B).

## Part A: the check (D-S1.3)

**A1. What the capture shows, and what the check keys on.**

- If a web login field (expected: `assetversion`) equals the scratch copy's `assets.json.sha256`, or otherwise changes
  with the asset set: the check goes into the login server (A2). Prove that it tracks the set, not one copy: a second
  capture from a second scratch copy holding CipSoft's original assets must give a different value (copy `client\`,
  which still holds CipSoft's set, into a new scratch folder of yours, without the personal folders `build-bundle.ps1`
  leaves out, and point that copy's own `conf\config.ini` at
  7392, as S1's copy is; **never change `client\`** or S1's copy). One more minute of the owner's time.
- If no web field tracks it, but the game packet's assets hash does: 🛑 the owner chooses, with your recommendation.
  For example: (a) a check in Canary's `onRecvFirstMessage` (one small engine diff, D65; it must still let the Lunaris
  Client in: find what tells them apart there, e.g. the operating system id OTClient sends, and prove it with both
  clients); (b) a changed version string in our package's `package.json`, if the Standard Client still starts with it
  and sends it (test it on a scratch copy first), then checked by the login server; (c) only a note on the Downloads
  page.
- If nothing tracks it: 🛑 the same, with what was tried.

**A2. The check in the login server** (if A1 found the field):

- **The expected value follows the package by itself**, never a value typed in by hand: S1d's frames, S2's items and
  every later boss change it. For example, `build-bundle.ps1` writes the package's `assets.json.sha256` into the
  bundle, `install.sh` puts it where the login server reads it (its `.env` or a file beside it), and locally the same
  comes from `client\assets.json.sha256` at start-up. Design it, and say in the PATCHES row how a new package updates
  it (a restart? a reload?).
- **Who is checked:** a `"type": "login"` request without `"client": "lunaris"` (the Standard Client, any other
  client). Not the login screen's own requests (`cacheinfo`, `eventschedule`, `boostedcreature`, news): an outdated
  client must still reach its login and read the message. Decide what an empty or missing field means (an older or
  other client) and test it.
- **Before anything is counted:** the check runs before the password check and the failed-login limiter, so an
  outdated client never locks an account or an address, and tells nothing about the account.
- **The answer:** the owner's text exactly, as a login error the Standard Client shows in its message box. Find the
  error code and how it displays with the stand-in service first (a picture of the box), before the real server.
- **When the expected value is missing or unreadable at start-up:** decide with the adversarial review (refusing every
  Standard Client vs letting every one through with one clear log line and the health check reporting it); write the
  reason in PATCHES.
- **Tests** (CLAUDE.md section 4):
  - Go tests: the old value is refused with the message; the right value passes; `"client": "lunaris"` passes with any
    value; empty or missing as decided; nothing is counted by the limiter on a refusal; the expected value is read as
    designed (a new package's value replaces the old one);
  - the capture as a fixture: the Standard Client's real login fields (from the capture, masked; put a test account's
    values in at run time, never in git) replayed against a test copy of the new build: refused with the old hash,
    passed with the right one (the scratch kit moves into git, e.g. `deploy/tests/std-client/`, without secrets);
  - fail first: the same tests against the current build (it accepts the outdated value);
  - break the check on purpose once (compare the wrong field, skip the "lunaris" exception): its test must fail (L31);
  - `deploy/tests/login-suite.ps1` green against a test copy (`-LoginUrl http://127.0.0.1:8288/login`, its own `.env`),
    then against 8088 after the install.
- **The Critical class:** an adversarial review subagent before the commit (`CLAUDE.md` section 3 and the diff; ask it
  to break the check: a Standard Client that skips the field, the Lunaris Client wrongly refused, a refusal that
  counts as a failed login, the expected value stale after a new package, a crash or a restart between steps). Fix or
  record what it finds.
- **The install on 8088:** build with `deploy/build-login-server.ps1` (it runs the Go tests); keep the exe before
  (`login-server\login-server-before-s1e.exe`) for a one-step rollback; announce to every busy chat, then swap and
  restart between their tests. Right after: a real Lunaris Client login (`deploy\ltc\feasibility\deep-run.ps1 -Part
  login`, agreed with client chat 3; L36), the login suite, and the Canary log clean. Then **🛑 the owner logs in once
  with the real Standard Client** (`client\`, whose assets match now: it must pass), and once with the outdated
  scratch copy pointed at 8088 by its own `conf\config.ini` (it must show the message); put that config back after.
- **The VPS:** the bundle and `install.sh` carry the expected value; a line in `deploy/DEPLOY.md`; the bundle checked
  as built (`build-bundle.ps1`).
- **Tell S1d** with the commit: after its install, the local login server must expect the new `client\` hash (a
  restart or a reload, as designed), and the owner's Standard Client is `client\` itself, so it matches. Tell client
  chat 3 and the passwords chat too.

## Part B: S1's finish, after S1d's install

Start part B only when S1d says its phase 3 install is done and the owner approved her frames. If this chat has ended
by then, the owner starts S1e again with "do part B".

- **The staged boss shot (D80, `deploy/marketing/PRESENTING-NEW-AREAS.md`):** C3's `deploy/tests/al_staged.lua` with
  `deploy\maps\hall-of-phases\tour\run-tour.ps1 -Test al_staged -Bots 3` (memory quest-bot-testing, "Staged marketing
  pictures"): the binding circle, the party, her name and her Moon's Mark (effect 1000) mid-animation, never how she
  is beaten; the game's own light, no GM traces, no "Bot Tester" names, 1x (480 x 352) and 2x (960 x 704). Server 1
  and the bots at an agreed time (quest lanes first); bots back as they started (`bot_snapshot.php compare`); the
  Canary log clean. 🛑 the owner approves the shot.
- **W1's handover:** the card (S1d remakes it from its frames: `deploy/marketing/cards/antirra-grayhound/`) and the
  shot, as exact files, in the tracker and `deploy/quest-chats/README.md`.
  (The release build chat, 2026-10-08; the owner: "No antirra release planned so fix it"; D-S1.17, D100, D101: no
  Antirra card or shot goes to W1 or the website; nothing of her is presented.)
- **S1's closing records:** the pipeline row "Custom boss sprites pipeline" done (with its commits); the findings of
  S1, S1b and S1c marked done where fixed (struck through, "fixed by <chat> in <commit>, test <name>, <date>"); the
  Owner to-do item "Antirra Grayhound's look" (a dated line with what is left, or done with the owner's word);
  `deploy/quest-chats/README.md` "S1 done"; C3's handover if S1d did not write it (what changed in her files, what to
  retest: `deploy/ALMANAC-PLAYTEST.md` says she wears the lich).

## Rules

- `CLAUDE.md` (all of it). Login code is the Critical class: the definition of done in its section 5, all of it.
- **Never a real password, e-mail or token** in a field, a log, a fixture or a commit. Only the owner types into
  CipSoft's client. Test accounts your tests make, and remove.
- **Nothing in `client\`** (S1d's install only) and nothing in the server's `appearances.dat`. Scratch client copies
  only, each pointed at its own service by its own config.
- **The shared login server:** never restarted without the busy chats' OK; the exe before kept; a real Lunaris Client
  login after every install.
- No downloads (memory no-implicit-downloads): the Go build uses the module cache only.
- D numbers: the next free D-S1 number, taken right before staging; `tools\php\php.exe tools\records-check.php`
  before and after.

## At the end

- The tracker: the D-S1 row (an added line: how D-S1.3 was built, and any new D number); S1's finding (5) marked fixed;
  a PATCHES row for the login server change; the session log; the Owner to-do (a dated line); new findings with owners.
- A lesson in `deploy/LESSONS.md` if something nearly broke (the template there).
- `deploy/quest-chats/README.md` (S1e's status; "S1 done" after part B); memory boss-sprites-pipeline (the check: how a
  new asset package updates it), vps-deploy-ops if `install.sh` changed.
- Move your board row to "Finished"; a short summary in plain words for the owner.
