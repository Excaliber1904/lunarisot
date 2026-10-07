# Prompt: the website and boosts chat (loyalty wording, hide skills, no harmless boosted creatures)

Written 2026-10-07 at the owner's request: "adjust wording in where your money goes section in the webpage that say
'Loyalty comes with the account's age, never from buying.' this is not accurate anymore as we sell additional loyalty
points with higher tiers of vip purchase, and option to hide skills in my account management on website, exclude
things like horses, chickens, deer, things that wont attack the player from the boosted creature list."
Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort. Three known, bounded changes (website text, one account option, one
  Lua rule). Part B changes account data (a schema column and an account-management form): it gets the adversarial
  review of `CLAUDE.md` section 5. Switch to **max** only if the owner picks the engine route in part C (a C++ diff).
- **Order:** any time before the website goes public (the VPS deploy, week of 18 Oct). It can run beside the quest
  lanes; agree a slot before restarting server 1 (part C).
- **Owner:** needed at the start (one round of questions: the wording, the hide-skills scope, where the harmless
  creatures were seen) and at the end (look at the pages).
- **Estimated work:** about 6-9 h (A 1-2 h, B 3-4 h with its review, C 2-3 h).

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/WEBSITE-LOYALTY-SKILLS-BOOSTS-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board, the reading list, then my questions in one round), then do parts A, B and C in order. Check every fact in the code before you write it, prove each bug with a test that fails on the old code, commit each part with its tests before the next, and message the other chats before you restart server 1. Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1, client 15.11, the OTServBR map, a
MyAAC website (`website/`). Launch Sat 12 Dec 2026, beta Sat 14 Nov. My words for this project: stability, accuracy,
quality, player immersion and Tibia identity. The rules for every chat are in `CLAUDE.md` (D85): read it first and
follow it. At every 🛑 ask me with AskUserQuestion: recommended option first, plain words.

This chat does three things I asked for on 2026-10-07:

- **A.** Make the "Where Your Money Goes" page true about loyalty (and VIP) again.
- **B.** Let a player hide a character's skills from the website, in account management.
- **C.** Keep creatures that never attack the player (horses, chickens, deer and the like) out of the daily boosted
  creature.

## At the start

1. Title your session "LunarisOT website: loyalty wording, hide skills, boosts". Read out my open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, and add your row:
   - **files:** `setup/trust-pages.php` and the matching text in `setup/myaac-bootstrap.php`, the other website files
     part A's sweep finds, the character page and the account pages part B changes, `data/libs/systems/daily_boosts.lua`
     (both datapack copies), the tests you add, your rows in LAUNCH-PLAN, PATCHES and LESSONS;
   - **uses:** the website on localhost:8080, server 1 only for part C's in-game check (agreed slot), no bot unless a
     test needs one (then `deploy/quest-chats/BATCH-RULES.md`).

   Run `git status` and `git log --since="6 hours ago"` on those files: a file with another chat's uncommitted lines or
   recent commit is theirs; message them before you touch it.
3. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md` and the lessons for the website (L02, L03, L14 at least);
   - memory `website-page-design`, `website-capitalization`, `website-wording-glossary`, `vip-loyalty-v2`,
     `data-pages-must-add-up`, `canary-engine-pitfalls` (the boosted creature and the day at the save);
   - `deploy/VIP-LOYALTY-PLAN.md` (how loyalty is earned: around line 41, "1 point for every 30 days of account age,
     plus 1 point for every 30 days of VIP bought"; line 295, ServerInfo's note) and
     `website/plugins/lunaris-payments/lib/Loyalty.php` (what the code really does);
   - the two owner to-do rows that already name these lines: "Website wording: the legal read of W-42" and "VIP and
     Loyalty v2 (D78): OK two new lines" (their recommended texts), and `deploy/WEBSITE-WORDING-REVIEW.md`.
4. **🛑 One round of questions** (after you have checked the facts below in the code):
   - **A, the loyalty line:** offer two or three exact texts, recommended first. Recommended, from the D78 row: "Every
     loyalty title comes with time; VIP only gets you there faster." I said "we sell additional loyalty points with
     higher tiers of VIP purchase": check in `Loyalty.php` whether loyalty grows with the VIP days bought (bigger packs =
     more days = more points) or with a separate tier bonus, and word it as the code does. If my words and the code
     differ, show me both.
   - **A, the VIP line next to it:** "VIP adds comfort and +10% experience ... never gear or damage" and "No gear, damage
     or power you can't earn" are no longer true since D78 (VIP gives +2.5% critical hit chance, a stronger familiar and
     Full Protection). Offer the text already on the VIP & Loyalty page (the D78 row's recommendation) first.
   - **B, the scope:** (1) per character (recommended: like real Tibia's per-character options, next to MyAAC's "hide
     this character" if `account/characters/change-comment.php` has it) or per account; (2) what it hides: the skills
     on the character page (recommended), and whether the highscores' skill lists still show the character
     (recommended: yes, as in real Tibia, where highscores are public; say so on the option); (3) whether staff pages
     still see the skills (recommended: yes, admin pages only).
   - **C, what I saw:** where I saw a harmless creature boosted (the website's Events/Today box, the client's Cyclopedia,
     the in-game message), and which one if I remember. Then the fix route (below).

## Part A: the loyalty and VIP wording

- **Where it is:** `setup/trust-pages.php` around line 229, section "What Money Can't Buy" (the three lines). The same
  text sits in `setup/myaac-bootstrap.php` and is checked by `deploy/tests/p5_trust_pages.php`. Find how a changed
  page reaches the database (the setup script, a page version) and do it the way the last trust-page change did
  (`git log -S "What Money Can't Buy"`).
- **Sweep the whole site and the marketing texts** for the same claims: `Grep` for "never from buying", "never sold",
  "loyalty", "comfort", "nothing you can't earn" in `website/` (the landing pillar `lunaris-site/lib/Landing.php`,
  `ServerInfo.php`, the login template `account.login.html.twig`, the FAQ, `lunaris-client/lib/Hints.php`), `setup/`
  and `deploy/marketing/`. Change only the claims that are now false; list each place in your report.
- Run the website suites that cover these pages, clear the cache (`tools\php\php.exe setup\myaac-clear-cache.php`), and
  check each changed page at 1280 and 375 px in the browser.
- **Records:** mark the two owner to-do rows' items done where they stand (strike through, "fixed by <chat> in
  <commit>, <date>"); the legal read of these pages stays open for me (say so in the row).

## Part B: hide a character's skills

- **How it is now:** `website/system/pages/characters.php` line ~193 shows the skills when
  `$config['characters']['skills']` is on, for every character. No per-character or per-account option exists (no
  "hide skill" anywhere in `website/`).
- **Build:**
  - The setting: a new column or table, idempotent (`IF NOT EXISTS`), in the bootstrap, the code and the VPS install.
    Never on a table Canary writes back as a whole row unless you prove Canary leaves the column alone (check
    `IOLoginData` / the player save before you add a column to `players`; a separate small table is safer).
  - The form: in account management, on the page I picked. The likely home is
    `website/system/pages/account/characters/change-comment.php` ("Character Page"): it already saves the "hide this
    character" choice (`accountvisible` -> `players.hide`) through the Eloquent `Player` model's `save()`. Check that
    `save()` writes only the changed columns before you rely on it (L02; the A-07 gold dupe came from MyAAC's other
    model, `OTS_Player`, writing back the whole row). CSRF on the POST, the character must belong to the logged-in
    account (a conditional UPDATE: `WHERE id = ? AND account_id = ?`, check the row count), write only that setting,
    input read with `??` and type checks, Title Case labels, a plain sentence under the option saying what it hides and
    what stays (the highscores).
  - The character page: skip the skills block when hidden, with no empty frame left; keep the query count the same or
    lower (MyAAC's `Queries done`).
  - **Sweep:** every other place that shows one character's skills (the Lunaris Client's website calls, any JSON or API
    page, guild or compare pages, `Highscores.php` only as I decided). Hide them consistently.
- **Tests (the six paths of `CLAUDE.md` section 4):** on and off; another account's character refused; a missing or
  wrong CSRF token refused; a deleted or unknown character; twice in a row; a race with a second database connection
  holding the row; the text shown. A test that fails on the old code first (the skills still show when the option is
  set). Into a runner in the same commit.
- **Adversarial review** before the commit (`CLAUDE.md` section 5): a reviewer subagent with section 3 and the diff,
  asked to break it (another account's character, two tabs, a GET that changes state, a cached page still showing
  skills).
- **Records:** a PATCHES row for every upstream MyAAC file you change (`LunarisOT:` marks), the schema in the bootstrap
  and the VPS install, a D number for my scope answers (the next free one right before you stage; `records-check.php`
  before and after).

## Part C: no harmless boosted creatures

- **How it is now:** `data/libs/systems/daily_boosts.lua` (`deploy/server-overrides/...` and `server/...`) picks the
  next day's creature at the server save: `DailyBoosts.isCreatureCandidate` already refuses creatures with no
  experience, no loot, 4+ bestiary stars or no spawn on the map. A deer gives 0 experience
  (`monster/mammals/deer.lua`), so **find first how a harmless creature still got boosted**:
  - Canary picks its own creature at a start-up that missed the server save (crash, a manual start on a new day): the
    file's header, lines 9-14, says that pick "stands until the next save", and Canary draws from any bestiary
    creature. Look for "[DailyBoosts] today's boosts (...) were picked by Canary" in the Canary logs and read the KV
    history (`daily-boosts` scope, `creature-history`). Locally the servers restart often, so this is the likely route.
  - or a creature with experience and loot that never attacks (check the candidate list: print
    `DailyBoosts.creatureCandidates()` in a standalone LuaJIT run with stubs, or once on the server).
- **The rule I want:** never boost a creature that does not attack the player. Check the Lua API Canary really has
  (`MonsterType:isHostile()`, the attack list, `isPassive` or the like; read `luascripts` / `monster_type_functions.cpp`)
  and add it to `isCreatureCandidate`. Look at what real Tibia does (TibiaWiki "Boosted Creature") and tell me if it
  differs; my rule stands either way, recorded as a D number.
- **Close the start-up gap**, so Canary's own pick can never put a harmless creature up. 🛑 Offer the routes with your
  recommendation after you have read when Canary loads the boost (`Game::loadBoostedCreature`) against when our Lua
  start-up runs:
  1. our start-up writes a valid row before Canary reads it, or re-picks and reloads, if the order allows it (Lua,
     preferred by D65);
  2. the start scripts (`run.ps1` locally, the systemd unit's `ExecStartPre` on the VPS) write a valid pick for the
     day before Canary starts;
  3. a small engine diff that applies the same rule in `loadBoostedCreature` (C++: only if 1 and 2 cannot do it
     properly; then a PATCHES row, a test, the rollback kept, and switch to max effort).
- **Tests:** extend `deploy/tests/p3_daily_boosts.lua` (standalone LuaJIT with stubs): a passive creature with
  experience and loot is refused, a hostile one passes, the full candidate list has no creature without attacks. The
  test fails on the old code first. If you change the start-up, test a start on a new day without a save. The website
  box (`lunaris-events/lib/Today.php`, `deploy/tests/p3_events_page.php`) still shows the day's pair.
- **Both datapack copies in one commit** (L12). After a server test, read the Canary log from the test's start: no new
  `[error]`.

## At the end

- `git diff` read line by line against `CLAUDE.md` section 3; the static checks (`php -l`, `luajit -bl`,
  `storage-check`, `quest-audit` "0 new problems").
- The records: the D rows, the PATCHES rows, the session-log row, anything found and not fixed in
  `deploy/LAUNCH-PLAN.md` with its owner and severity, a lesson if something got through (section 6).
- Move your board row to "Finished". Tell me what changed, with the commits, and what I should look at (the pages at
  1280 and 375 px, the account option).
