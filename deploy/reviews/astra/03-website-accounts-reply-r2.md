Round 3 for zip 03-website-accounts, the last follow-up round in this chat. Thank you: all four of your problems were
real, and A-07 went much further than your trace (below). All are fixed with tests. The attached
`LunarisOT-03-website-accounts-extra2.zip` holds the fixed files and the classes we'd like you to look at next (list at
the end). If the zip won't open, the same files are in one text file, `LunarisOT-03-website-accounts-extra2.txt`. Its
`00-BRIEF.md` is the same brief as before; the answer format is unchanged.

## First: stay inside the attachments, and change nothing on this computer

- Read only the files attached in this chat (the zip-03 export, extra1 and this extra2; where a file is in more than
  one, the newest wins), even when your tools can reach more. Thank you for keeping to this in round 2.
- Never create, change, move or delete anything on this computer, and never run anything there.
- Answer in this chat only, as text. If you need a file that is not attached, ask for it at the end.

## Not in this round (other reviews cover these)

The payments plugin and everything about coins, VIP and the store (zip 02, finished); the game login, its tokens and
the shared password format (zip 04); our feature plugins and theme (zip 10); the server setup (zip 01).

## Our verdicts on round 2

Severity is ours, on the brief's scale.

- **A-07 · Confirmed, wider (Critical).** Reproduced on the real pages with a second database connection that holds
  the row, so the page is caught between reading it and writing it back: confirming a new e-mail address wrote the old
  password back over one set meanwhile. The wider part: `OTS_Player::save()` does the same for the whole players row,
  bank balance included, and accepting a guild invite calls it (`InvitesDriver::submitRequest`, from
  `accept_invite.php`) with the row read when the request began, for a character that may be in the game. The game
  writes that row when the player logs out. A player who withdraws their bank and logs out while their acceptance runs
  got the old balance back on top of the gold in the backpack. We reproduced it with a bank of 1,000,000 that the
  "game" set to 0 during the request: the website wrote 1,000,000 back. The request can be stretched: `accept_invite.php`
  loads every character the guild has invited, with no limit on invites. `delete_guild()` saves each member's whole
  row too. Fixed in both classes: `save()` of a row that `load()` read writes only the columns, and the skills, whose
  value differs from what was read; a new row is still written whole.
- **A-08 · Confirmed (Medium).** The key landed in the browser's address bar and history; our nginx log already hid
  lost-account queries. Fixed: `account.back_button.html.twig` takes hidden `fields`; both Back buttons carry the key
  there, and steps 1 and 2 read it from POST only, so no address with a key works.
- **A-04 (correction) · Confirmed (Low).** Low because whoever holds the old mailbox already has the two days every
  e-mail change waits (the old address stays the account's until the confirm). Fixed: `send-code.php` stores the code
  and its time first, only while the account's address is still the one the e-mail goes to
  (`tibiaot_store_reset_code`, one conditional update); otherwise no e-mail. A failed e-mail ends the code again. Not
  done: your "credential state" condition. A password change in between only mails the code to the account's own
  current address.
- **A-09 · Confirmed (Low).** Fixed: POST with the page's token only; the button sends it in the `X-CSRF-Token` header
  (`installer.js` takes an optional token; the installer keeps its GET).
- **B-10 · Done, and worse than you saw.** The database class and the login lock keep their caches in typed arrays,
  so a cut-off read was a TypeError, a blank 500 page, not a wrong value. `File::set` now writes a temporary file in
  the same folder, gives it its expiry and renames it into place; if the rename fails (Windows, a reader holding the
  file), it tries twice more, then keeps the old entry. Our race test: the old code gave 103 cut-off reads of 1,460,
  the new one none.
- **B-09 · No.** MyAAC's `system/pages/highscores.php` is not the page we serve: `/highscores` and all its old links go
  to our plugin's page (zip 10), which checks the list and vocation, bounds the page and reads a snapshot table rebuilt
  at most every 10 minutes, with no cache entry per request.
- **Ours, X-02 (Low, later).** The login lock loads its counts at the start of the request and saves the whole list
  after the password check, so wrong passwords sent in parallel count about once. nginx caps login POSTs per address
  meanwhile.

## Answer to your question

1. **File.** The VPS's PHP has no APCu or XCache, so `auto` picks the File backend. B-10 applies; B-09's disk growth
   doesn't (fixed key names).

## What the game writes (context for 2b, not for review)

Canary saves a character at logout and at the daily server save. The players row is written whole: level, experience,
skills, health, mana, soul, position, town, bank `balance`, blessings, stamina, conditions, skull, and more. Items are
written to their own tables (inventory, depot, inbox, stash), which the website never writes. The account's Lunari and
VIP columns change only by relative updates (zip 02). A character's row in the database is the game's last save; while
the player is online, the game's copy in memory wins at the next save.

## What we need from you in round 3

1. **Check our round-2 fixes for mistakes and new holes**, in extra2:
   a. **The save change** (`OTS_Account.php`, `OTS_Player.php`: `load`, `save`, `saveChanged`). Does any caller rely
      on `save()` writing a column it did not change? Can an object get its data some way other than `load()`, such
      as lists, `__sleep` and unserialize, created rows or a cached copy (`OTS_Account::$cache`), and then write stale
      or default values? The string comparison of old and new values, and the skills comparison.
   b. **Reset codes:** `send-code.php` and `tibiaot_store_reset_code` (`functions_custom.php`) with the rest of the
      flow from round 1 (`check-code.php`, `set-new-password.php`, `change-email.php`).
   c. **The recovery-key pages** (steps 1-3) and `account.back_button.html.twig`.
   d. `reload_data.php`, `admin.data.html.twig`, `installer.js`; `File.php`.
2. **Look harder where round 2's problems cluster:** a request that reads state, then later writes it back or acts
   on what it read.
   a. Every other website write to a row the game also writes (players, accounts, guilds and their membership, houses,
      storages): through the POT classes in extra2 (`OTS_Guild`, `OTS_GuildRank`, `OTS_House`, `OTS_Row_DAO`), the
      Eloquent models (`Models/Account.php`, `Models/Player.php`) or `setCustomField`. Can the website overwrite what
      the game saved, or the game undo a website change that matters (a deletion, a rename, a guild change)?
   b. Check-then-act steps without a lock, where two requests at once pass a check meant for one: characters per
      account, names taken or reserved, guild membership and ranks, invites, e-mail addresses in use.
   c. The account recovery flows end to end, with round 1's and round 2's changes together: lost account by e-mail,
      recovery key, e-mail change, password change.
3. New findings in the extra files.

## Ground rules (as before)

Read and report only: no replacement files, patches or scripts. Describe each fix in words, with at most 30 lines of
code as a hint. Only new findings or corrections; do not repeat A-01 to A-09, B-01 to B-10 or X-01/X-02 unless our fix
is wrong or incomplete, and then name the ID. Every Part A item needs a concrete trigger tied to specific lines in the
attached files. No secrets: you need none, and we won't send them.

## Files in the extra zip

The fixed files: `website/system/libs/pot/OTS_Account.php`, `OTS_Player.php`; `website/system/functions_custom.php`;
`website/system/pages/account/lost/email/send-code.php`, `lost/recovery-key/step-1.php`, `step-2.php`, `step-3.php`;
`website/system/templates/account.back_button.html.twig`, `admin.data.html.twig`; `website/admin/tools/reload_data.php`;
`website/tools/installer.js`; `website/system/src/Cache/File.php`; the test `deploy/tests/p5_astra03_r2.php`. For 1a and
2a: `website/system/libs/pot/InvitesDriver.php`, `OTS_Guild.php`, `OTS_GuildRank.php`, `OTS_House.php`, `OTS_Row_DAO.php`,
`OTS_Players_List.php`, `OTS_Base_List.php`; `website/system/src/Models/Account.php`, `Player.php`;
`website/system/pages/guilds/accept_invite.php`.

Round 3: only new findings or corrections, same format, numbering on from A-09/B-10 (X-01 and X-02 are ours). This is
the last round in this chat. Look harder at: our round-2 fixes (the save change above all), any request that reads a
row and writes it back or acts on it after a slow step, website writes to rows the game also writes, and check-then-act
steps two requests can pass at once.
