# Astra review 03-website-accounts, round 3: verdicts

Astra's answer: `03-website-accounts-r3.md` (a static review of the three attachments; it says it changed and ran
nothing). Checked against the code at HEAD on 2026-10-05 (bbb0d04f, round 2's fixes in). Round 3 is the last follow-up
round in this Astra chat, so there is no reply: Astra's questions are answered here for the record. Earlier verdicts:
`03-website-accounts-verdicts.md` (round 1), `-verdicts-r2.md` (round 2).

## Summary

- **All six problems are real; none is Critical or High on the brief's scale.** Astra rated two Critical: the A-04
  correction (one shot per expired code inside a window of microseconds: Low) and the A-07 correction, which reaches
  further than it says. The admin account editor also writes Lunari and transferable coins straight from its form. A
  form left open while the player bought or spent Lunari puts the old amount back. Only the owner's own edits do this
  (Medium).
- **Our ratings:** A-07 (correction) Medium, A-12 Medium, A-10 Medium, A-13 Medium, A-11 Low, A-04 (correction) Low.
- **One of them corrects our own round-2 change:** A-13's second half. A failed reset e-mail ended whatever code the
  account held, including one another request had just mailed.
- **Our own find (X-03, Low):** `accounts.email` has no unique key, so two sign-ups with one address at the same
  moment both pass the check. Tracker.
- **Part B:** B-10 (follow-up), B-11 and B-12 are quick wins.
- **All fixed and tested**, one commit each (below); new suite `p5_astra03_r3`. Zip 03 is finished with Astra.
- **Where they cluster:** a check and the write it guards made in separate steps (limits, cooldowns, pending
  requests, keys), and forms that write back every value they once showed.

## Problems (Part A, plus X-03)

| ID | Title | Verdict | Our severity | Evidence | Action | Commit |
|---|---|---|---|---|---|---|
| A-07 | Stale player-editor forms still restore game values (correction) | **Confirmed**, wider | Medium | `admin/pages/players.php:79-81` loads the current row on a save, `:240-322` sets every field from the form (bank, experience, level, skills, position) and saves, and `:324-339` writes the rest directly. A form shown before the player logged in, played and logged out writes the old values back: the save path compares with the fresh row, so every value the game changed counts as "edited". Wider: `admin/pages/accounts.php:151-159, 241-247` write `coins` and the transferable coins from the form with `setCustomField`, unconditionally. A form left open while the player buys Lunari (a payment) or spends them (the Store) puts the old amount back: Lunari lost, or spent ones returned. Only the owner (Super Admin, D-A03) can edit there, so it is the owner's own tool working against him, not an attack | Both editors put a fingerprint of the whole row, taken when the form is shown, into the form, and refuse a save when the row has changed since ("reload and make the change again"). The account editor writes the coins only when the field was edited | c369ae3f |
| A-12 | Concurrent creation exceeds the character limit | **Confirmed** | Medium | `CreateCharacter.php:119-123` counts and `:220` inserts, with nothing between them. Two creations at once both count 9 of 10. nginx limits only account creation (`install.sh` `tibiaot_create`), not character creation, so a burst at 9 can add many characters at once: names held without limit. `players.name` is unique, so the same name twice fails in the database | One creation at a time per account: a MariaDB named lock (`GET_LOCK`, per account) around the count and the insert | dc68b0d1 |
| A-10 | Any logged-in user can run cleanup during guild creation | **Confirmed** | Medium | `cleanup_guilds.php:15-23, 29-64`: any logged-in player, by a plain link on the guild list (our theme's `guilds.list.html.twig:36`), deletes every guild on the site whose leader is not in it at that moment. That includes one being founded between `create.php:118` (the guild row) and `:146` (the leader's membership). Each view also scans every guild (several queries each), with no rate limit. `cleanup_players.php` already limits non-admins to their own characters | Non-owners clean up only guilds one of their own characters founded (the owner, Super Admin, still the whole list). The link stays a GET: scoped like this it can only remove the visitor's own guild, and only one that is already broken | 09fa989f |
| A-13 | Recovery-mail cooldowns are claimed only after sending | **Confirmed** | Medium | `send-code.php:21` checks `email_next`; the cooldown is set only after `_mail()` (`:39`, `:57`). Requests sent at once all pass and each mails a new code; nginx allows 10 POSTs at once per address (`tibiaot_login`, burst 10), more from several. Once SMTP is on, that floods a player's mailbox and our sender's reputation. Round 2's failure path (`:56`, `tibiaot_end_reset_code`) also ends any code, including one another request has just mailed | The cooldown is reserved in the same conditional update that stores the code (`AND email_next < now`); others get the wait message and no e-mail. A failed e-mail ends only its own code (`AND email_code = ?`) | 79db3e1a |
| A-11 | A replacement email request can inherit the previous request's completed wait | **Confirmed** | Low | `change-email.php:22, 25` read the wait and the address in two queries, `:53-54` schedule and `:180-181` cancel in two updates, `:91-94` confirm whatever address it read. Shown on the real page in its other order too: a confirm caught while another session cancels and asks for a new address still confirms the cancelled one. It needs the password and a matured request, and gains only the 2-day wait | The pair is read in one query, scheduled and cancelled in one update each, and confirmed only if it is still exactly the pair read (`WHERE email_new = ? AND email_new_time = ?`, one update); otherwise the page says it changed meanwhile | b1e23dc2 |
| A-04 | An expired code can borrow another code's timestamp (correction) | **Confirmed** | Low | `check-code.php:27` and `set-new-password.php:60` read the code and its time in two queries (`getCustomField` each, `OTS_Account.php:719`). The only writer of a new time is a new code, which replaces the old one, so an expired code gets one chance, inside a window of microseconds between two reads | Both pages read the pair in one query. A reset uses the code up in one conditional update (`WHERE email_code = ? AND email_code_time >= the limit`) before the new password is saved: a second request with the same code gets nothing, which also closes round 1's "concurrent consumption" note | 7e695144 |
| X-03 | Two accounts can get one e-mail address (our find, from Astra's question 2) | **Confirmed** | Low | `accounts.email` has a plain index only (`accounts_email`); the sign-up and Change E-mail check `tibiaot_email_taken()` and insert or update afterwards, so two at once both pass. The login by e-mail then reaches only one of them. No duplicates on this PC | Tracker row: a UNIQUE key from the bootstrap before the VPS deploy (the database there starts empty), with the sign-up's duplicate-key error answered in plain words | tracker |

## Improvements (Part B)

| ID | Title | Verdict | Why | Action | Commit |
|---|---|---|---|---|---|
| B-12 | Generate the initial recovery key atomically | **Quick win** | `register.php:24-32`: two requests at once both find no key; the second's key replaces the first, and the first page still shows its own: a player can write down a key that does not work | The key is stored only while there is none (`WHERE key = ''`), and shown and mailed only then; otherwise "Your account already has a recovery key." | 1d4204a3 |
| B-11 | Preserve dirty tracking across object lifecycles | **Quick win** | No live path serializes and then saves a character, and `setData()` is used only by a one-time migration; completeness work on the round-2 change | `__sleep` keeps the read row (character and account); a row just inserted or written whole becomes the new baseline; `setData()` of an existing row sets it | 4431f753 |
| B-10 | Follow-up: treat failed cache reads as misses | **Quick win** | `File.php:66-74` returns success when `file_get_contents()` fails after the existence check (a cache cleared between the two), handing `false` to a typed reader (`Settings.php:28`) | A failed read is a miss | 4411dd47 |

## After the fixes (2026-10-05)

- **Owner's round:** no decision was needed (no change to gameplay, money flow, player wording or a D row). The owner
  was told before the fixes. The only visible change is in the admin panel: an editor refuses a save from a page older
  than the row and asks for a reload.
- **Fixed, one commit each with its test** (`deploy/tests/p5_astra03_r3.php`, new): A-07 (c369ae3f), A-12 (dc68b0d1),
  A-10 (09fa989f), A-13 (79db3e1a), A-11 (b1e23dc2), A-04 (7e695144), B-11 (4431f753), B-12 (1d4204a3), B-10
  (4411dd47). Each new check was run on the code before its fix and failed there:
  - A-07: a stale player form wrote a bank of 1,000,000 back, and a stale account form wiped a 500-Lunari payment;
  - A-12: an 11th character;
  - A-10: the other account's guild deleted;
  - A-13: the other request's code replaced, then ended;
  - A-11: the canceled address confirmed;
  - A-04: a password set with a code already used up;
  - B-11: the old level written back three ways;
  - B-12: the key replaced;
  - B-10: a hit with `false`.

  Most use a second database connection that holds the row while the real page runs. The waits look for the page's
  own statement, since the game server updates `accounts` and `players` too. Round 1's and round 2's source checks
  follow the changed lines; `p5_security`'s exact-comparison check accepts the new helper.
- **Test steadiness (a18a0bd5):** round 2's waits look for the page's own statements, and round 1's B-04 query count
  takes ±1 (a cache refresh between its two views).
- **The website's suites after all of it:** `p5_astra03_r3` 27/27, `p5_astra03` 85/85, `p5_astra03_r2` 23/23,
  `p5_security` 70/70, `p5_payments_logic` 139/139, and the other 26 pass. The same older failures as before these
  fixes, all tracked: `login-session-check`, `p5_name_corpus`, `p5_rules_page`, `p5_trust_pages`. `p3_moon_hunts_page`
  now stops at its first check: the game's catalog holds 64 hunts since server 1's restart at 23:30 (another chat's
  content; that chat was told), and the test expects 63. The crawl: 150 pages, 0 problems.
- **Left for later (tracker, Phase 5):** X-03 (a unique key on `accounts.email`, before the VPS deploy).
- **Zip 03 is finished with Astra** (two follow-up rounds is the most per chat).

## Astra's questions (answered here; no further round)

1. `OTS_Base_DAO.php`: `__sleep()` returns `['data']` (`OTS_Player` overrides it with `data` and `skills`),
   `__wakeup()` takes the database handle again from `POT::getInstance()`, and `__clone()` drops the id, so a clone is
   saved as a new row (the insert path, which writes every column as before).
2. Indexes and triggers: `accounts`: primary `id`, unique `name`, plain `email`, plain `password`. `players`: primary
   `id`, unique `name`, plain `account_id`, `vocation`. `guilds`: unique `name`, unique `ownerid`. `guild_membership`:
   primary `player_id`. Triggers: `oncreate_accounts` (after insert on accounts), `oncreate_guilds` (after insert on
   guilds: the three ranks), `ondelete_players` (before delete on players: the house goes free). So a name is unique
   in the database, an e-mail address is not (X-03).
