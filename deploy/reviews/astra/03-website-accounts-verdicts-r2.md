# Astra review 03-website-accounts, round 2: verdicts

Astra's answer: `03-website-accounts-r2.md` (a static review of the zip-03 export and `extra1`, extra1 winning where both
had a file; it says it changed nothing and ran nothing, and it linked nothing outside the attachments this time).
Checked against the code at HEAD on 2026-10-05 (25183a7f); since the extra1 zip (b46d6383) the website changed only in
the payments plugin, none of it in the files these findings name. Round 1's verdicts: `03-website-accounts-verdicts.md`.

## Summary

- **All four problems are real.** A-07 goes much further than Astra saw. MyAAC's character object writes a character's
  whole row back the same way as the account object, bank balance included, and accepting a guild invite on the website
  does that with a row read at the start of the request. A player who withdraws their bank and logs out while their
  invite acceptance runs gets the old bank balance back on top of the gold in the backpack: **gold duplication**.
  Reproduced on the real page (the "game" set the bank from 1,000,000 to 0 during the request; the website wrote
  1,000,000 back).
- **Our ratings:** A-07 Critical (through the character row; the account row alone Low), A-08 Medium, A-04 Low
  (correction to round 1's A-04), A-09 Low.
- **Our own find (X-02, Low):** the login lock counts parallel wrong passwords as about one (it loads the counts at the
  start and saves the whole list at the end). nginx still caps login POSTs at 20 a minute per address. Tracker.
- **Fixed and tested:** A-07, A-08, A-04, A-09 and B-10, one commit each (below); new suite `p5_astra03_r2` 22/22.
- **Part B:** B-10 a quick win, and worse than Astra saw: a cut-off cache read is a blank 500 page, not just a wrong
  value. B-09 no: MyAAC's highscores page is not the one we serve.
- **Where they cluster:** a request that reads a row and later writes it back whole, or acts on what it read after a
  slow step (A-07, A-04, X-02); the recovery-key pages (A-08).

## Problems (Part A, plus X-02)

| ID | Title | Verdict | Our severity | Evidence | Action | Commit |
|---|---|---|---|---|---|---|
| A-07 | Account saves can restore a replaced password | **Confirmed**, wider | Critical (the character row); Low (the account row alone) | Reproduced on the real pages by `deploy/tests/p5_astra03_r2.php`, with a second database connection holding the row so the page is caught between reading and writing. (1) **Account:** confirming a new e-mail address while another session sets a new password wrote the old password back. `OTS_Account::save()` (`OTS_Account.php:333-379`) writes every column it loaded: password, e-mail, web flags, name, premium columns. (2) **Wider: the character row.** `OTS_Player::save()` (`OTS_Player.php:234-328`) does the same for `players`: experience, level, skills, health, position and **`balance`**. Accepting a guild invite calls it (`InvitesDriver.php:99`, from `accept_invite.php:108`) for a character that may be online, with the row read at the start (`accept_invite.php:41`). The game writes that row at logout (`iologindata_save_player.cpp`, `balance` among them; items go to their own tables). Withdraw the bank, log out while the acceptance runs, and the website writes the old bank back: reproduced with 1,000,000. The window can be stretched: `accept_invite.php:59` loads every character the guild has invited (2 queries each; nothing limits invites) between the read and the save. `delete_guild()` (`functions.php:461-467`) saves each member's whole row too (each read just before: a small window). The account side alone: it needs two of the owner's own requests to overlap; an attacker without the password can't repeat any of them | `save()` of a row it loaded writes only the columns (and skills) it changed, in `OTS_Account` and `OTS_Player`; a new row is written whole as before | ab9ae2ed |
| A-08 | Recovery-key Back buttons expose the key in URLs | **Confirmed** | Medium | Reproduced (`p5_astra03_r2.php`): step 2's Back button posts to `account/lost/step-1?action=recovery-key&nick=…&key=<key>` (`step-2.php:48`), step 3's to `recovery-key/step-2?nick=…&key=<key>` (`step-3.php:117`). Steps 1 and 2 read the key from `$_REQUEST`, so it works from the address and stays in the address bar and history. Our nginx log hides lost-account queries (`install.sh`, `$tibiaot_log_uri`), so it lands in the browser (history, sync, extensions) and at Cloudflare. Medium: a key that never expires and resets password and e-mail, readable by whoever uses that browser next | The Back buttons carry the name and the key as hidden form fields (`account.back_button.html.twig` takes `fields`); steps 1 and 2 take the key from the form only, so no address with a key works | 35c4c158 |
| A-04 | Correction: an in-flight reset e-mail can recreate revoked access | **Confirmed** | Low | `send-code.php:22` checks the address as loaded, `:31-32` reads the current one and mails it, and only after `_mail()` returns stores the code (`:33-35`). Change E-mail's confirm ends unused codes (`change-email.php:93-95`, `tibiaot_end_reset_code`), so a confirm during a slow e-mail is followed by the code's store, and `set-new-password.php:60` checks only the code and its age. Low: whoever holds the old mailbox already has every e-mail change's two-day wait (`account_mail_change` 2: the old address stays the account's until the confirm) to ask for a code; the race adds only the moment of the confirm. Mail is off until SMTP | The code is stored before the e-mail goes out, and only while the account's address is still the one the e-mail goes to (one conditional update); no e-mail when it changed; a failed e-mail ends the code again. Not Astra's "credential state": a password change in between mails the code to the account's own current address | 4d061738 |
| A-09 | Server-data reload still accepts a forged GET | **Confirmed** | Low | `reload_data.php:36-48`: Super Admin, then `DataLoader::load()` for any method, no token; the session cookie is SameSite=Lax (`common.php:185-187`), which a top-level link sends. Effect: an unwanted reload of the website's copy of the server data (minutes of work); nothing is lost | POST with the CSRF token only; the Server Data page's button sends it (`tools/installer.js` takes an optional token; the installer is unchanged) | bd054429 |
| X-02 | The login lock counts parallel tries as one (our find) | **Confirmed** | Low | `login.php:30-32` loads the counts at the start; `increment()`/`reset()` (`RateLimit.php:43-96`) save the whole list after the password check. N wrong passwords sent at once all pass the check and mostly record one; any address's success also saves its old copy of the list. nginx caps login POSTs at 20 a minute per address (burst 10, `install.sh` `tibiaot_login`): bursts of 10 that each count as one make the lock's 5 tries about 50 per lock | Tracker row: a fix takes the count under a lock before the password check (a small redesign, Phase 5) | tracker |

## Improvements (Part B)

| ID | Title | Verdict | Why | Action | Commit |
|---|---|---|---|---|---|
| B-10 | Publish file-cache entries atomically | **Quick win**, worse than Astra saw | Production picks File: the VPS has no APCu (`install.sh` installs php-fpm, -cli, -mysql, -gd, -intl, -zip, -mbstring, -xml, -curl; `cache_engine` is `auto`). `File::set` (`File.php:31-40`) writes in place and only then sets the expiry, so a reader can get a cut-off value. The database class keeps its caches in typed arrays (`OTS_DB_MySQL.php:30-31`, read at `:117-127`), and so does `RateLimit::$data`. A cut-off read is therefore a TypeError: a blank 500 for that request. Every page builds that object, and the four database caches are rewritten after each hourly expiry | Write a temporary file in the cache folder, give it the expiry, rename it into place (atomic on Linux); if the rename fails (Windows, while a reader has the file open), try twice more, else keep the old entry | 2ea56214 |
| B-09 | Normalize highscore inputs before caching | **No** | MyAAC's `system/pages/highscores.php` is not the page we serve. `/highscores` and all its old links go to our plugin's page (checked live: `?vocation=random1&page=999999`, `/highscores/experience/knight/2`). Ours checks the list and vocation (`Highscores::listKey`, `vocationKey`), bounds the page, and reads a snapshot table rebuilt at most every 10 minutes: no cache key per request | | |

## Astra's questions (answers for the reply)

1. **File.** The VPS's PHP has no APCu or XCache, so `cache_engine` `auto` picks the File backend (locally too). B-10
   applies. B-09's disk growth doesn't: our highscores page makes no cache entry per request, and MyAAC's other cache
   keys are fixed names.

## After the fixes (2026-10-05)

- **Owner's round:** no decision was needed (no change to gameplay, money flow, wording or a D row). The owner was
  told about the Critical before the fixes.
- **Fixed, one commit each with its test** (`deploy/tests/p5_astra03_r2.php`, new, 22 checks): A-07 (ab9ae2ed),
  A-08 (35c4c158), A-04 (4d061738), A-09 (bd054429), B-10 (2ea56214). Each new check fails on the code before:
  A-07's two by the interleaving, A-08's on the old Back buttons, A-04's because the store came after the e-mail,
  A-09's because a GET ran the reload, B-10's with 103 cut-off reads of 1,460. The round-1 suite's A-04 source check
  follows the change. In the browser: the Server Data button's POST and the six "has been loaded" lines.
- **The website's suites:** the same results before and after these fixes. `p5_astra03` 85/85, `p5_security` 69/69,
  `p5_game_logins` 38/38, `p5_payments_logic` 139/139, the GM pages', the highscores' and 25 more all pass. Five older
  failures, checked on the code before these fixes and not ours: `p5_name_corpus` and `p5_rules_page` (round 1's two),
  `login-session-check` (expects the old message after the grace; the login server now answers its "copied token"
  text), `p5_trust_pages` (a source check of `Payments.php` from before payments round 3) and `p3_moon_hunts_page`
  (Bot Tester 3 is level 7 now, below list 1). Tracker row. The crawl: 150 pages, 0 problems.
- **Left for later (tracker, Phase 5):** X-02 (the login lock's count under a lock); the three stale suite checks.
- **Round 3** (the last follow-up round with Astra): `03-website-accounts-reply-r2.md` and
  `deploy/out/review-pack/LunarisOT-03-website-accounts-extra2.zip` (with a `.txt` copy).
