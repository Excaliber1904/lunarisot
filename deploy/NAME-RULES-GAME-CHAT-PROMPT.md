# Prompt for the in-game name rules chat (Store Name Change, namelock renames, hireling names)

**Done 2026-10-04** in the website wording review chat itself (owner: "Port website name rules to in-game rename"):
commit e3d9f6d3, decision D77 (the five answers; old names reserved 90 days, not 180), tracker Phase 5 row "In-game name
rules". Kept as the record of the brief.

Written 2026-10-04 in the website wording review chat (owner present) after the owner's words: "make sure it's
properly tracked as it's an important change that needs to happen". It is the tracker's Phase 5 row "**In-game name
rules**" (the wording review chat's finding (16)). **Due before the beta opens (Sat 14 Nov)**; best before the VPS
deploy (week of 18-24 Oct), so the first server on the VPS already has it. A careful port of rules the website already
has (made stricter and true to Tibia the same day, at the owner's request), with tests: about 4-6 hours. Everything
below the line is the prompt.

**To start the chat, paste this** (Opus 5.5, extra effort: the rules exist, so this is plan-driven work, not research).
Stay a few minutes for its five questions:

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/NAME-RULES-GAME-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section: my open to-dos, ListAgents, git status, the reading list, then my five questions. After that, do "The work, in order", following its rules on sharing the server, commits and records. Quality over speed: the game must refuse exactly what the website refuses, true to Tibia, proven by tests.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). The server is not deployed yet (the VPS deploy is
planned for the week of 18-24 Oct); until then we refine it on this PC. At every 🛑 ask me with AskUserQuestion:
recommended option first, plain words.

## Why this chat

Since 2026-10-04 the website refuses two kinds of names players pick (website wording review chat, commit ad9065ff).
My words:
- staff names: "no public player can make a name that starts with GM, CM, GOD or any variation of that or other staff
  names. Those are things only I and you should be able to do. Not regular players";
- vulgar names: "a properly functioning system to detect names that are vulgar and filtering them out ... many
  variations as players can be creative ... not too restrictive ... mainly the most offensive or perceived offensive
  words".

The rules live in `website/plugins/lunaris-site/lib/NameFilter.php` (its header explains them); what they must refuse
and what they must let through is proven by `deploy/tests/p5_name_rules.php`. The website uses them for new characters,
guild names, ranks and nicknames, and the real name and location shown on character pages. After my "check thoroughly
... so players cant just immitate staff or create offenssive names" (same day) they were hardened: look-alike letters
(l, I and i; rn for m), staff words inside longer words, Portuguese and Spanish titles, and more offensive words. Then
my "true to tibia" (same day, "What Tibia does" below): names are 3-29 characters and at most 3 words, a letter may
repeat (as in Tibia), the clear cases of Tibia's other name rules are refused too (drugs, dictators and killers, body
fluids, names that support breaking the rules), and the Server Rules v3 list the rest for staff. A stress test refused
every one of 89 staff look-alikes, 144 offensive tricks and 52 names Tibia forbids, and
`deploy/tests/p5_name_corpus.php` lets 3,961 of 3,972 real, NPC, creature and idea names through (the 11 refused on
purpose are listed there).

**In the game, players can still pick a name in three places, and none of them uses these rules:**
1. The Store's **Character Name Change**: `data/libs/gamestore/purchases.lua` `processNameChangePurchase` (line 238)
   calls `GameStore.canChangeToName` (`data/libs/gamestore/store.lua:292`).
2. The **rename after a namelock**: a GM's `/namelock` (`data/scripts/talkactions/gm/namelock.lua`) sets the kv
   "namelock"; at the next login `data/scripts/creaturescripts/player/name_lock.lua` makes the player pick a new name,
   free, through the same Store path.
3. **Hireling names**: at purchase (`purchases.lua:321` `processHirelingPurchase`) and on a rename (`purchases.lua:395`
   `processHirelingChangeNamePurchase`), both through `GameStore.canUseHirelingName` (`store.lua:236`).

Both checks use Canary's 21-word list "just copied from znote aac", matched as whole words and anywhere in the name with
the spaces removed. That list is:
- **too strict:** it refuses fine names the website allows: anything with "ass", "sex", "god", "adm", "rape" or
  "tibia" inside (Bassett, Glassford, Essex, Sextant, Godric, Admiral, Grape, Tibiana);
- **too weak:** it misses the tricks (Fvck, Phuck, Fuuck, Shlt all pass), has no slurs, nothing in the other
  languages, and no "support", "moderator" or "LunarisOT".

So today a name the website refuses can be bought in the Store, and a namelocked player can pick another bad name for
free. Two smaller gaps: the taken-name message ("This name is already used, please try again!") is not the website's,
and a rename skips Create Character's other rules (below).

## The goal

The game refuses exactly what the website refuses, with the same words, in all three places:
- the same lists, the same reading of names (lower case, digits as letters, sound-alike letters, doubled letters, l
  for i, split words) and the same exceptions;
- the website's messages (question 4 below);
- the game's own shape rules stay: letters and spaces only (our rule, PATCHES row for `store.lua`), length, spaces,
  not a creature's or an NPC's name, and the hireling's own shape;
- **one source for the lists**, so a later change on the website reaches the game, or a test fails;
- **true to Tibia** where the game's name handling differs from it (below).

## What Tibia does (researched 2026-10-04)

Official sources first; "secondary" marks fansite or wiki facts.
- **The Tibia Rules** (https://www.tibia.com/support/?subtopic=tibiarules): 1a Offensive Name (insults, racism, sexual
  references, drugs or alcohol abuse, harassment, threats; also body fluids, diseases or handicaps, organized crime,
  serial killers, dictators); 1b Name Containing Forbidden Advertising (brands, products, companies, other online
  games, real-money trading); 1c Unsuitable Name (religions and religious figures, political views, well-known
  politicians); 1d Name Supporting Rule Violation (botting, hacking, account selling, spam, and names that fake an
  official position, such as a "God" prefix). 4a: never pretend to be CipSoft. Guild names, ranks and titles follow the
  same rules (tibia.com news 716). Our Server Rules v3 "2. Names" says the same in plain words.
- **Shape:** at most 29 characters (tibia.com's name field), letters and spaces only, at most 3 words (news 716), no
  capitals inside a word (news 198); one-letter words and words without a vowel are refused (secondary); a letter may
  repeat ("Guiii Tanker", a 2026 rename). Our website and the game's Name Change match this now.
- **A name change** (tibia.com Store FAQ): a taken name cancels the purchase and no coins are charged. The old name keeps
  finding the character for 6 months, and others can take it only after about 180 days (secondary): question 5.
- **A namelock:** players report a name by right-clicking it, "Report Character Name" (or "Report Name" on its website
  page). The player then gets a random name and may propose a new one, which CipSoft checks; no fee. Ours stays simpler
  (Server Rules v3): staff lock with `/namelock`, the character waits in its temple until its player picks a new name in
  the Store, free. Step 4 checks the report window.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders; the tracker's "Owner to-do").
2. `ListAgents` and `git status`:
   - `server/data/libs/gamestore/`, `deploy/server-overrides/data/libs/gamestore/` and `NameFilter.php` must not hold
     another chat's unsaved changes. If they do, ask that chat (or me) before touching them.
   - Message every chat that tests on the local server: who you are, which files you will touch, and that you will
     restart Canary (ask when it suits them).
3. Read (lean: the parts named):
   - memory: MEMORY.md, especially tibiaot-project-basics, canary-engine-pitfalls, quest-bot-testing,
     ingame-text-style, say-lunarisot, delegated-decisions, track-unfixed-findings, owner-reminders and
     website-wording-glossary;
   - `website/plugins/lunaris-site/lib/NameFilter.php` (all of it, about 240 lines), `deploy/tests/p5_name_rules.php`,
     `tibiaot_name_filter()` in `website/system/functions_custom.php`, and `Validator::characterName` and
     `newCharacterName` in `website/system/src/Validator.php` (with the settings they read: `core.create_character_name_*`,
     stored in `myaac_settings`, defaults in `website/system/settings.php`);
   - `server/data/libs/gamestore/store.lua` (`canUseHirelingName`, `canChangeToName`), `purchases.lua` (the three
     functions above), `namelock.lua`, `name_lock.lua`, `data/libs/libs.lua` (how the core libs load);
   - `deploy/PATCHES.md`: the rows for `data/libs/gamestore/store.lua` and `purchases.lua`; `deploy/tests/p2_store.lua`
     (it already buys a Name Change and hirelings, with their name windows);
   - `deploy/LAUNCH-PLAN.md`: Phase 5 rows "Names: Suggest a Name, ..." and "In-game name rules" (this chat), and the
     findings (16) and (22) in "Findings (website wording review chat)".
4. 🛑 **My five questions** (two AskUserQuestion calls, four and then one; recommended option first). If I answer "go
   with your recommendations", that covers all five.
   - **Who may take a staff name in the game?** Recommended: only characters on staff accounts (match how the website's
     `admin()` decides); vulgar names are refused for everyone, staff included. Other: exactly as on the website, where
     admin accounts skip both checks.
   - **Does a rename follow Create Character's other rules too?** The shape already matches (3-29 characters, at most
     3 words, letters and spaces). The website's other rules: capitals only at the start of a word, no one-letter word,
     a vowel in every word, not a monster's or a spell's name, no NPC's name inside as a whole word, and not the
     server's name (list them from the Validator, with the values in `myaac_settings`). Recommended: yes, so the Store
     is not a way around them.
   - **Hireling names: the same staff and vulgar rules?** They stand in houses where everyone sees them. Recommended:
     yes, keeping their own shape (3-18 characters, letters and at most one space).
   - **The messages:** the website's words, "This name looks like a staff name (GM, CM, God, Admin, Support ...).
     Please pick another one." and "This name isn't allowed. Please pick another one."; a taken name: "A character
     with this name already exists. Please pick another one.". Recommended: yes. Look at how the Store's error window
     shows a line that long.
   - **Keep a changed name reserved, like Tibia?** Otherwise anyone can take a known player's old name right after a
     Name Change and pose as them. Recommended: yes, 180 days. A small table of old names with their date, checked by
     the Store rename and by the website's Create Character. That one website change is allowed in this chat:
     `Validator::newCharacterName`, beside MyAAC's namelock check, with a test. Other: no reservation (as now).

## The work, in order

Finish each step before the next: its tests pass, it is committed, and the tracker says so.

1. **One source for the lists.**
   - Recommended: a script (for example `tools/name-rules-lua.php`) writes the lists from `NameFilter.php`'s constants
     into a Lua module (a new file under `data/libs/`, loaded the way `libs.lua` loads the others), with a header
     saying it is made by that script and must not be edited by hand. With `--check`, the script fails when the module
     is out of date. Add that check to `deploy/tests/p5_name_rules.php`, which runs in the website test set, so a
     change on the website can't leave the game behind.
   - The reading of names (`plain`, `fold`, `merge`, `words`, then `staff` and `vulgar`) is written in Lua by hand,
     step by step like `NameFilter.php`. Pure Lua for LuaJIT (Lua 5.1 rules), no engine calls, so it also runs outside
     the server.
   - **Lua pitfalls** (each one changes answers if missed):
     - Lua patterns have no alternation (`|`) and no lookahead: loop over the roots with
       `string.find(text, root, start, true)`.
     - A regex tries every position: `fuk(?!u)` must still match "fukufuk" at its second place. Keep searching from
       each found position + 1; one `find` is not enough.
     - `merge` (`/([a-z])\1+/`): Lua can't repeat a back-reference (`%1+`); write a loop.
     - PHP's `strtr` with an array replaces in one pass, longest match first. A chain of `gsub` calls must give the
       same result (`x` becomes `ks`, and nothing after may change that `k` again).
     - The order inside a reading matters: lower case and digits, then the sound-alike letters (vulgar checks only),
       then doubled letters merged, and only then l read as i, **on the name and on the lists alike** (so "Hltler"
       and "Lunarls" are caught while "Dido" stays fine). Staff words are also read with rn as m, on the name only.
     - `WORD` also takes the endings s, es, er, ers, ed, ing (`ENDINGS`). `START` and `END` look at the start and end
       of each word, and of the joined name when it has more than one word; `EDGE` roots count at either end (they
       join both lists). q is read as k and as g. `NOT_BEFORE` ("fuck" is fine before "u": Fukuda). `RAW_WORD` and
       `RAW_ANY` are compared before the sound-alike letters.
     - Staff: `STAFF` whole words, `STAFF_START` / `STAFF_END` / `STAFF_INSIDE` within one word, `STAFF_JOINED` also
       across the spaces, and a staff word written apart ("Ad Min").
     - `ALLOWED` and `STAFF_ALLOWED` compare the words as written (lower case, digits as letters), never folded: that
       is what lets "Cook" through while "Cock" is refused.
2. **The checks.** In `canChangeToName` and `canUseHirelingName`:
   - remove the znote list (both the whole-word and the no-spaces checks);
   - keep the shape rules (length, spaces, letters only, not a creature's or an NPC's name), plus Create Character's
     other rules if I said yes;
   - add the staff check (with the exception I picked: the check needs the player or its account, so pass it in or
     check in the callers) and the vulgar check, with the website's messages;
   - run them in the website's order where it decides which message shows: the shape first, then staff and vulgar,
     then the rest;
   - put the website's taken-name message in `processNameChangePurchase`;
   - if I said yes to question 5: every Name Change writes the old name and the date to the new table, and both the
     Store rename and the website's `Validator::newCharacterName` refuse a name reserved there.
3. **Tests.**
   - **The same answers as the website, offline.** A PHP script writes every sample in `p5_name_rules.php`, every
     name in `p5_name_corpus.php` (real names, every NPC and creature name, the name ideas' words), the name ideas'
     first-and-family pairs and a few thousand random names, each with `NameFilter::check()`'s answer. A Lua script
     runs the module over the same list with the standalone LuaJIT
     (`tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe`, the LuaJIT Canary is built
     with) and must give the same answer for every name. Print the count and every difference.
   - **In the game** (a bot test; memory: quest-bot-testing):
     - a Store Name Change in a protection zone: a staff name, a vulgar name and a taken name are refused with the
       right message, with the coins and the name unchanged; a fine name works (then rename back and restore the
       coins); Bassett, Essex and Godric now pass;
     - the namelock rename: a refused name is refused, a fine name is taken, free;
     - a hireling purchase and a hireling rename with a refused name: refused, nothing charged;
     - if I said yes to question 5: a renamed character's old name is refused by the Store and by the website's
       live check, and taken again only after the 180 days (set the date back in the test, then restore it).
   - **Regression:** `p2_store` and `p2_store_coins`; `luacheck` (`tools\luacheck\luacheck.exe`) on the changed
     files; a clean restart with 0 warnings or errors in the startup log; the website's `p5_name_rules.php`,
     `p5_name_corpus.php` and `p5_name_ideas.php`.
4. **The report window.** Check what the 15.11 client's right-click "Report Character Name" does on our server (the
   client's rule-violation report, Canary's handler). If it reaches staff, say where they see it. If it goes nowhere,
   say so in the end summary and record a finding: the Server Rules point players to `!report`.
5. **Ship it.**
   - `server/` and `deploy/server-overrides/` (same paths; `tools\copy-to-overrides.ps1`), LF line endings (check
     `git diff --stat`: the Edit tool flattens mixed endings), `deploy/PATCHES.md` rows (update the `store.lua` row:
     the znote list is gone).
   - Make sure the new file reaches the VPS: the server bundle (`deploy/build-bundle.ps1`) and `install.sh` carry the
     overrides. If the VPS already runs by then, tell me it goes with the next update (`deploy/DEPLOY.md`, "Updating
     the server").
   - A player changelog line like the website's `name-rules` one (`setup/changelog-entries.php`, `'where' =>
     'server'`; `setup/` is shared, so check `git status` first).
   - In the end summary, tell me how staff namelock a name in the game during the beta: the command, and what the
     player sees.

## Sharing the server (the one local Canary)

- Before every Canary restart, `ListAgents` and message any chat that may be testing. Before the first one, ask me
  once whether I'm playing on the local server. Pick our canary.exe by path (`server\canary.exe`): the other one on
  this PC is my side project; leave it alone. Avoid 06:00-06:10 (the server save restart).
- Only one `run.ps1` at a time on this PC. Before each one, count the php.exe processes whose command line holds
  `setup\bot.php` (print the count only, never the command lines: they hold passwords). One test per `run.ps1` call;
  never pipe or redirect it (Start-Process with output files).
- Bot Tester 1: record its state first, never leave it in a hunting area, put everything back at the end and compare
  with the database (memory: quest-bot-testing). Use the test accounts in `setup/`, never my own characters.

## Rules

- **Files:** the datapack (the gamestore libs, the new module, the tests), the generator in `tools/`, the check in
  `deploy/tests/p5_name_rules.php`, the changelog line, the records, and (only if I said yes to question 5) the one
  `Validator::newCharacterName` change with its test and the new table's schema. Not this chat's: Canary's C++, the login
  server, the client (`deploy/ltc`), `deploy/config-settings.lua`, `key.pem`, `deploy/tests/run.ps1`,
  `deploy/build-bundle.ps1`, `deploy/out`, and the rest of the website. If one of them truly needs a change, record a
  finding, tell me, and message the chat that owns it.
- **`NameFilter.php` stays the source.** Don't change its lists or how it reads names without my OK. If the port
  finds a bug in it, tell me; with my OK fix it on both sides and keep `p5_name_rules.php` green.
- **The VPS (135.148.136.8):** never connect to it or change anything on it.
- **Secrets:** never print or commit passwords, keys or tokens (`*.local.*`, `.env`, `key.pem`, `credentials.env`).
- **Texts:** the website's exact messages; anything new in the in-game text style; "LunarisOT", never "Lunara".
- **Commits:** one per step (`tools\git\cmd\git.exe`; `commit --only -F` with a BOM-less UTF-8 message file ending
  with the Co-Authored-By line). Check `git diff --cached --name-only` before each commit: only your files.
  `deploy/LAUNCH-PLAN.md` and `deploy/PATCHES.md` are shared: re-read them before editing and change only your rows.
- **Findings:** anything not fixed on the spot goes into the tracker (memory: track-unfixed-findings).

## Records

- `deploy/LAUNCH-PLAN.md`: Phase 5 row "In-game name rules" done (commits, tests); finding (16) of "Findings (website
  wording review chat)" done; remove the Owner to-do row that starts this chat; a session log row.
- `deploy/WEBSITE-WORDING-REVIEW.md`: N-16 done (the commit).
- `deploy/PATCHES.md`: the rows above.
- The end summary for me: what changed, the tests and their counts, the decisions to confirm, how to namelock.
