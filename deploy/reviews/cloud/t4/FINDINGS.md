# Cloud T4 findings: the website's other pages and our plugins

Base 1ce50bcf. Branch `claude/cool-ptolemy-r528x9`. Severity on `deploy/QUALITY-STANDARDS.md` section 1's scale.
Offline tests use `deploy/tests/cloud_t4_lib.php` (a SQLite stand-in built from the game's and the website's own DDL;
needs PHP's `pdo_sqlite`, see SUMMARY's questions). Each test takes the path of the file it checks as its first argument.

## Findings

### T4-01 · Low · An Anti-Bot review clears a flag level the GM never saw
- Status: fixed on the branch (commit b3e2420)
- File: `website/plugins/lunaris-gm/admin-pages/antibot.php`:50 (action `review`) and :117 (`$reviewForm`)
- Class: `CLAUDE.md` section 3, check-then-act in one step / a write based on what a form showed earlier (the A-07
  correction's class in `deploy/reviews/astra/03-website-accounts-verdicts-r3.md`: "forms that write back every value
  they once showed"); a row the game also writes (`lunaris_bot_flags`, `AntiBot.raise`)
- Problem: the review form did not carry the level it showed. The save wrote `reviewed_level = level` (the level at
  the moment of the save), and the game reopens a false alarm only above its reviewed level (or after `reopenDays`, 7):
  `anti_bot.lua` 227 `if status == "cleared" and (level > reviewedLevel or now - reviewedAt >= cfg.reopenDays * 86400)`.
- Trigger: a GM opens a character with a "watch" flag (level 1). The game raises it to "review" (level 2; the staff
  online get the alert). The GM, still on the old page, saves "False alarm". The flag is now cleared at level 2: the
  review-level evidence (e.g. 13 hours without a break) is closed for 7 days without a GM having seen it; other GMs
  see it under False Alarms.
- Impact: the anti-bot tool silently drops an escalation; no player, money or item harm. Low (hardening of a GM tool).
- Proof: `deploy/tests/cloud_t4_antibot_stale_review.php` runs the real page with the PHP CLI (SQLite stand-in made
  from `anti_bot.lua`'s and `Gm.php`'s own CREATE TABLEs), submits the form as the page rendered it. Base
  (`git show 1ce50bcf:website/plugins/lunaris-gm/admin-pages/antibot.php`): "FAIL a review from a page shown before
  the flag was raised is not saved (status cleared, reviewed at level 2)" ... "6 passed, 4 failed"; with the fix:
  "10 passed, 0 failed".
- Fix: the form sends `level`; the UPDATE adds `AND level = ?` (the level shown, or the one just read when a request
  has none, which keeps `deploy/tests/p3_antibot_page.php`'s POST working); on no row changed and a different level now,
  the page says "This flag was raised again since the page was shown: look at it again, then save your review." and
  shows the flag again. A row count of 0 with the same level (an identical re-save in the same second) still counts
  as saved.
- Held by: -
- For the records: PATCHES row (MyAAC website): "`plugins/lunaris-gm/admin-pages/antibot.php` | **An Anti-Bot review
  counts for the level the GM saw** (cloud T4-01): the review form sends the flag's level, and the save waits for it;
  when the game raised the flag meanwhile the GM is asked to look again (a false alarm reopens only above its reviewed
  level). Test `cloud_t4_antibot_stale_review.php`." Runner: `deploy/tests/tools-suite.ps1` (offline). The steward may
  also want `p3_antibot_page.php` to post the form's `level` (it still passes without it).
- Confidence: High (the reopen rule read in `anti_bot.lua` 199-240; the page's update and form read whole).

## Candidates

## Rejected

## Improvements
