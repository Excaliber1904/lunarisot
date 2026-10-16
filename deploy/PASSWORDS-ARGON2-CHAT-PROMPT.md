# Prompt: account passwords off SHA-1 (D86)

Written 2026-10-07 by the Astra 04 verify chat (c70d3f54), from the owner's D86 and the plan in
`deploy/reviews/astra/04-login-verdicts.md`. Everything below the line is the prompt.

*(Added 2026-10-16 by the records housekeeping chat: this header brought to the prompt checklist of
`deploy/QUALITY-STANDARDS.md` section 6, with the owner's OK. The header of 2026-10-07, word for word: its model line
"Model and effort: the strongest model in the picker, effort **max** (accounts and logins, the Critical class). Plan
first, then build; the owner's decisions are already made (D86), so ask only if the plan meets something new.", and its
kickoff "Repo: C:\Users\svega\TibiaOT. Read deploy/PASSWORDS-ARGON2-CHAT-PROMPT.md in full and follow it (everything
below its --- line is your prompt). Start with my to-dos, ListAgents and the team board, then the reading list; quality
over speed.")*

- **Model and effort:** Opus 5.5, **max** effort: accounts and logins are the Critical class, in PHP and Go at once.
  Fable 5.1 only for one step Opus at max could not crack (memory `chat-prompt-kickoff`). Plan first, then build; the
  owner's decisions are already made (D86), so ask only if the plan meets something new.
- **Order:** before the beta (Sat 14 Nov), finished well before it (D86). It starts when the owner says so (the Owner
  to-do "Astra zip 04 ...: send Astra the reply, then start the passwords chat").
  - **The VPS:** the plan's step 5 (the cost measured on the VPS) and the check that the VPS's PHP has
    `PASSWORD_ARGON2ID` need the VPS deploy chat's install (the week of Sun 18 Oct). Build and test here first;
    measure there once that chat says the site runs.
  - **Side by side** with any chat that does not hold its files. Shared: `deploy/linux/install.sh` (the admin
    account's hash; on 2026-10-16 the Sol steward chat for T3 holds it, and the VPS deploy chat uses it from Sun 18
    Oct: agree by message who commits first); the website's `system/` (a shared hot path: the website suites); the
    reconciliation chat works in the payments plugin, not here.
  - **Uses:** the login server on 8088, shared by every bot and client test: restart it only between the other chats'
    test windows, after a message; the local website, MariaDB (scratch databases for the race tests); one real Lunaris
    Client login, agreed with any chat that drives the client.
- **Owner:** a few minutes at the start (the to-dos); a 🛑 only where the plan meets something new; an OK before any
  download (none is expected: PHP's Argon2 is built in, Go's `golang.org/x/crypto` is in `go.mod`); at the end, a
  Standard Client login (the owner, or recorded requests: the Rules below; D104 keeps that client's login working).
- **Estimated work:** about 10-14 h (the records housekeeping chat's estimate, 2026-10-16; the prompt of 2026-10-07
  gave none): the readers with the PHP and Go test vectors 3-4 h, the writers 2-3 h, the rehash with its race tests
  2-3 h, the costs and the cap 1-2 h, the installs, client logins and records about 2 h.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE PASSWORDS CHAT. Read deploy/PASSWORDS-ARGON2-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, messages to the chats that use the login server on 8088, the reading list). Then do the plan's six steps in order: readers first, then writers, then the rehash. Prove each step with a test that fails on the old code, get an adversarial review before every commit (accounts are the Critical class), and agree every login server restart with the other chats. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You move LunarisOT's account passwords from unsalted SHA-1 to Argon2id, without a single login breaking on the way
(the website, the login server, both game clients). The owner decided it on 2026-10-07 (D86, in the Astra 04 verify
chat): "Yes, before the beta". The beta opens on 14 Nov 2026; finish well before it.

## At the start

*(This heading was "Start" until 2026-10-16; items 1-3 are as written, items 4-5 added by the records housekeeping
chat.)*

1. Remind the owner briefly of their open to-dos (`deploy/LAUNCH-PLAN.md`, "Owner to-do").
2. Follow `CLAUDE.md` (the rules for every chat): your session title "LunarisOT passwords off SHA-1", `ListAgents`, your
   row in `deploy/TEAM-BOARD.md`, messages to the chats whose areas touch yours. The login server on 8088 is shared:
   every bot and client test logs in through it, so restart it only between the other chats' test windows, after a
   message.
3. Read: the plan in `deploy/reviews/astra/04-login-verdicts.md` ("B-01: the recommended way off SHA-1"), Astra's B-01
   in `deploy/reviews/astra/04-login-r1.md`, `deploy/LESSONS.md` (the index, then L01-L04 and the lessons of 2026-10-07),
   memory `canary-engine-pitfalls` and `tibiaot-project-basics`.
4. **The tools of today:** read the to-dos with `tools\php\php.exe tools\improvement\records-view.php --owner-todo`
   (one line each). Your board row: owns the files of "What exists today" while you change them, your tests and their
   runner rows, your rows in PATCHES, LAUNCH-PLAN and LESSONS; uses: the header's "Order". Stage shared records with
   `tools\php\php.exe tools\git-stage-rows.php <edits.json>` (CLAUDE.md section 2).
5. **This prompt is a snapshot of 2026-10-07:** check every file, line and function it names against today's code
   before you rely on it. Checked 2026-10-16: the login server's files are under `deploy/login-server-overrides/src/`
   (`src/database/account.go`: `PasswordHash` line 40, `Authenticate` line 54 with `password = ?` at line 65,
   `insertSession`'s `EqualFold` line 181; `src/database/remember_tokens.go`; `src/api/login.go` line 210); the website's
   login compares at `system/pages/account/login.php:47` and stores the session's hash at line 57; `encrypt()` is
   `system/functions.php:356`; `install.sh` hashes the admin password with `sha1` (lines 91 and 396 in HEAD on
   2026-10-16); `iologindata.cpp:33` reads `authType` "session"; the Lunaris Client's `utf8FromLatin1` is in
   `deploy/ltc/fixes/login-tokens.diff`. The tracker row "Passwords off SHA-1 (D86 ...)" is still "todo".

## What exists today

- `accounts.password` is `varchar(255)` (`utf8mb3_general_ci`: case-insensitive, so compare new hashes in code, never
  in SQL) holding lower-case hex SHA-1 of the UTF-8 password.
- **The website** (MyAAC, `database_encryption` 'sha1' via `encrypt()` in `website/system/functions.php`): the login
  (`system/pages/account/login.php:47`), Change Password, both lost-account resets (`lost/email/set-new-password.php`,
  `lost/recovery-key/step-3.php`), the admin account editor (`admin/pages/accounts.php`), account creation, the
  session's stored password (`setSession('password', ...)`, compared on every page). Every password change ends the
  game logins (`tibiaot_end_game_logins`).
- **The login server** (`deploy/login-server-overrides/`): `database/account.go` (`PasswordHash`, `Authenticate`'s
  `password = ?`, `insertSession`'s `EqualFold`), `database/remember_tokens.go` (`password_check` = SHA-256(salt +
  the stored hash); `EqualFold` in `CreateRememberToken`), `api/login.go` (`database.PasswordHash(payload.Password)`
  for the token's check).
- **The engine** reads no password in session mode (`authType = "session"`, `iologindata.cpp:33-36`): leave it alone.
  Its own Argon2 format is not PHP's.
- **Writers outside the site:** `deploy/linux/install.sh` (the admin account), the bot accounts' setup
  (`setup/bot-accounts*`), and tests that insert `sha1(...)` (they keep working while both formats are read).
- **The clients** send the password as UTF-8 (the Lunaris Client converts Latin-1, `utf8FromLatin1`): no client change.

## The plan (owner-approved order)

1. **Readers first, everywhere, while every writer still writes SHA-1:** 40 hex digits are SHA-1 (constant-time
   compare), `$argon2id$...` is Argon2id (PHP `password_verify`; Go `golang.org/x/crypto/argon2`, already in `go.mod`,
   no new download). In Go, `Authenticate` reads the account by e-mail or name, then verifies by scheme, with a dummy
   Argon2 check for unknown accounts (no timing difference). Agree on the exact encoding first, with test vectors made
   by PHP and checked by Go and the other way round, non-ASCII passwords included.
2. **Then every writer writes Argon2id** (the list above; any leftover SHA-1 writer undoes the move).
3. **Rehash at the next password login** (website or login server): one conditional UPDATE (`... WHERE id = ? AND
   password = <the old hash>`, then the row count), and in the same transaction the remembered devices'
   `password_check` moves to the new hash, so they stay remembered. Before the session or token is made.
4. **Exact comparisons** for the new hashes (no `EqualFold`, no SQL equality).
5. **Costs** measured on the VPS (about 50-100 ms a check), and a cap on parallel checks in the login server, so a login
   flood can't use up the CPU.
6. **Dormant accounts** keep SHA-1 until they log in. Record in the tracker: six months after the launch, ask those
   still on SHA-1 to reset by e-mail.

## Tests (CLAUDE.md section 4)

Each fails on the old code first. At least: both formats log in on the website and through the login server (both
clients' request shapes), a rehash happens once and only for the password checked, a password changed during a rehash
wins (a second connection holds the row), remembered devices survive a rehash but not a password change, the vectors
across PHP and Go, a wrong password stays a wrong password in both formats, the admin editor and both resets write
Argon2id, an unknown account costs the same time as a known one. The login suite (`deploy/tests/login-suite.ps1`) and
the website's account suites stay green.

## Rules

- Accounts are the Critical class: an adversarial review before each commit (`CLAUDE.md` section 5).
- No new download without the owner's OK (PHP's Argon2 is built in; check the VPS's PHP has `PASSWORD_ARGON2ID`).
- **Installing on 8088** (lesson L36): keep the exe before beside the new one for a rollback, run
  `deploy/tests/login-suite.ps1`, then a real Lunaris Client login (`deploy\ltc\feasibility\deep-run.ps1 -Part login`,
  agreed with the client chat: it drives real input) and a Standard Client login (the owner, or recorded requests)
  before you tell the other chats it's done. PHP clients alone don't prove a client logs in.
- Also yours if they fit (each its own commit and test): items (6) to (9) of the tracker row "Findings (Astra 04 verify
  chat)", the login server's Low follow-ups.
- Records: `deploy/PATCHES.md` rows, the tracker row "Passwords off SHA-1 (D86)", a session-log row, lessons if
  anything went wrong.

## At the end

*(Added 2026-10-16 by the records housekeeping chat, the prompt checklist; the Rules' "Records" line above stays the
task's list.)*

- Before each commit: `scripts\quality-gate.ps1` on the staged files (`-Suggest` names the server-tier tests they
  need); the login suite and the website's account suites green; the Canary and login server logs read for new errors.
- The records: numbers taken right before staging, `tools\php\php.exe tools\records-check.php` before and after; the
  findings below marked where they stand, and their chats told; the plan's step 6 recorded in the tracker (the dormant
  accounts).
- The board row to "Finished"; the other chats told that the login server runs the new code (the commit and the exe).
- The next chats (CLAUDE.md section 2, D103): each with its model, effort, a prompt file and a paste-ready kickoff, or
  "none needed" with the reason.

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings (the reward wall chat, 2026-10-07/08)` (4): Go and Lua read odd `globalServerSaveTime` strings differently (Low).
- `Findings (the reward wall chat, 2026-10-07/08)` (21): the login server logs `[ERRO]` when a client leaves after the gRPC answer (Low).
- `Findings (Astra 03 verify chat, round 2, 2026-10-05)` (1): the website's login lock counts parallel tries as one (X-02) (Low).
- `Findings (Astra 04 verify chat, 2026-10-07)` (2): the login screen's public data per request; a data race on two numbers (B-02) (Low).
- `Findings (Astra 04 verify chat, 2026-10-07)` (5): a countdown after failed logins: a seconds field, then the client (B-06) (low); the client findings chat takes a part (the tracker says which).
- `Findings (Astra 04 verify chat, 2026-10-07)` (13): a late token login loses its Lunaris block with an error line (Low).
- `Findings (Astra 04 verify chat, round 2, 2026-10-07)` (5): a login server just started answers 3001 for about a second (Low).
- `Findings (Astra 04 verify chat, round 2, 2026-10-07)` (8): the recovery-key reset's message is checked by its source only (Low).
- `Findings (Astra 04 verify chat, round 3, 2026-10-08)` (2): a clock that steps back reopens A-12 for a moment (Low).
- `Findings (Astra 04 verify chat, round 3, 2026-10-08)` (10): a missing `previous_session` column fails token logins for up to a minute (Low).
- `Findings (Astra 04 verify chat, round 3, 2026-10-08)` (12): a login stall under 10 s leaves no trace (Low).
