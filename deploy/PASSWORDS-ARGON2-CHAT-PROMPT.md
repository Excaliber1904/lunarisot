# Prompt: account passwords off SHA-1 (D86)

Kickoff message for the owner to paste into a new Claude Code chat:

```text
Repo: C:\Users\svega\TibiaOT. Read deploy/PASSWORDS-ARGON2-CHAT-PROMPT.md in full and follow it (everything below its --- line is your prompt). Start with my to-dos, ListAgents and the team board, then the reading list; quality over speed.
```

Model and effort: the strongest model in the picker, effort **max** (accounts and logins, the Critical class). Plan
first, then build; the owner's decisions are already made (D86), so ask only if the plan meets something new.

---

You move LunarisOT's account passwords from unsalted SHA-1 to Argon2id, without a single login breaking on the way
(the website, the login server, both game clients). The owner decided it on 2026-10-07 (D86, in the Astra 04 verify
chat): "Yes, before the beta". The beta opens on 14 Nov 2026; finish well before it.

## Start

1. Remind the owner briefly of their open to-dos (`deploy/LAUNCH-PLAN.md`, "Owner to-do").
2. Follow `CLAUDE.md` (the rules for every chat): your session title "LunarisOT passwords off SHA-1", `ListAgents`, your
   row in `deploy/TEAM-BOARD.md`, messages to the chats whose areas touch yours. The login server on 8088 is shared:
   every bot and client test logs in through it, so restart it only between the other chats' test windows, after a
   message.
3. Read: the plan in `deploy/reviews/astra/04-login-verdicts.md` ("B-01: the recommended way off SHA-1"), Astra's B-01
   in `deploy/reviews/astra/04-login-r1.md`, `deploy/LESSONS.md` (the index, then L01-L04 and the lessons of 2026-10-07),
   memory `canary-engine-pitfalls` and `tibiaot-project-basics`.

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
