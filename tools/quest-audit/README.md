# Quest Audit (`tools/quest-audit`)

A static checker for quests: it reads the maps and every Lua file the server loads, without starting the server, and
lists what is wrong. It is the static step of every quest batch (`deploy/quest-chats/BATCH-RULES.md`, "How to work on
one quest", step 2) and runs before every beta build (R1). Built by the Q0 quest foundation chat on 2026-10-05, from
the quest research chat's scripts (`deploy/content-research/tools/coverage-harness/`, `mapaudit-ext/`).

```powershell
tools\php\php.exe tools\quest-audit\quest-audit.php
```

About 5 seconds. It prints a summary and **"0 new problems"** when nothing new is wrong: the problems already known
are listed in `baseline.tsv` (in git), each pointing to the register row or tracker finding that owns it. Exit code
0 = no new problems, 1 = new problems (listed), 2 = the tool itself failed.

Options:

| Option | What it does |
|---|---|
| `--out=<dir>` | Where this run's files go (default `logs\quest-audit-YYYYMMDD\`, not in git) |
| `--write-baseline` | Rewrite `baseline.tsv` from this run; known problems keep their pointer and note |
| `--reuse` | Reuse the map and Lua dumps already in `--out` (only re-run the checks) |
| `--log=<file>` | Check this Canary startup log (default: the newest `logs\canary-*.log` that has a startup) |
| `--no-log` | Skip the startup-log check |
| `--baseline=<file>` | Compare with another baseline file (tests) |

## What a run writes

`<out>\report.md` (counts per check: now, new, gone; then the new problems, the gone ones and the known ones),
`<out>\problems.tsv` (every problem with its pointer; `NEW` in the last column when it is not in the baseline),
`<out>\map\` (the map dumps from `tools/mapaudit`) and `<out>\lua\` (the Lua dumps from `harness.lua`).

## The checks

| Check | What it finds | How it decides (and what keeps it quiet) |
|---|---|---|
| `ql-error`, `ql-nil-storage` | A Quest Log module that does not load; a quest or mission whose storage key is nil or not a number (a namespace table instead of its key) | The catalog as the server builds it (`Quests`, loaded through `lib/core/quests`) |
| `ql-never-written` | A quest's or mission's storage no script ever writes: it never shows | Not when the path or a table above it is used anywhere else, the number appears in any other Lua file, or a script writes a computed key around it (`KILLSSTORAGE_BASE + id`) |
| `ql-placeholder` | Empty or placeholder text ("ASD", "TODO", "INTERNAL MESSAGE", "...") in a state or description | Text only; function descriptions are not judged |
| `ql-entity` | An XML entity (`&quot;`, `&amp;`) left from OTServBR's old quests.xml in a mission name, state or description: the client shows it as typed | Text only (P0-E, 2026-10-05) |
| `ql-no-text`, `ql-nil-state`, `ql-state-gap` | A mission with no text at all; a value a script sets (`setStorageValue(<storage>, 3)`) with no state: the client shows "nil"; values between start and end with no state (only "nil" if a script sets one) | Missions with a `description` (text or function) cover every value |
| `ql-camel-ignore` | `ignoreEndValue` spelt in camelCase (`quests.lua` reads `ignoreendvalue`) | |
| `ql-coverage`, `ql-register-mismatch`, `ql-register-stale` | Real Tibia has a Quest Log entry (H3 research: `real_quest_log`), ours has none; the register's "Our log" names an entry the catalog lacks; the register says "no" but the catalog has it (the row is out of date) | The live register `deploy/quests/QUEST-REGISTER.md`; OUT-OF-SCOPE rows skipped |
| `dead-aid`, `dead-uid` | An action/unique id a script registers that no item on a map has | Not when a startup table puts it on the map, a runtime map has it, or a script sets it (`setActionId(N)`, or id fields like `aid = N`, `COD.AID = 44017`, `RM.AID = { BONES = 47978 }` in a file that sets ids from variables). Registrations of more than 50 ids (generic ranges) are not checked one by one |
| `unhandled-map-id` | A map item with an action/unique id nothing handles | Handled = registered by id, a script for its square or item id (doors, levers), or a script that compares the id (`target.actionid == 4200`, `table.contains({...}, x.actionid)`, a range, `aid = N` fields, a table indexed by the id). Items far from any quest script are grouped by id block (e.g. the old Rookgaard tutorial's aids 500xx) |
| `unhandled-startup-id` | An id a startup table (`startup/tables/*.lua`) puts on the map that nothing handles | Same as above; also handled when the table's item has its own script or its square holds an item whose unique id a script handles (chests) |
| `zero-teleport` | A teleport to 0,0,0 nothing handles (Canary does nothing when someone steps in) | Only items typed `teleport` in items.xml, on squares someone can step on; a script for its id, square or item id handles it, and so does a quest's startup script that sets its destination when its library lists the square in the global `StartupTeleports` (`{ itemId = false, itemPos = Position(...) }`, read like the startup tables; P0-G: `lib/quests/roshamuul.lua`). Not on a square that a blocking item a quest's startup script puts there closes, when its library lists it in the global `StartupItems` (a ground counts; P0-F K14: `lib/quests/kilmaresh_shortcuts.lua`, water again under the Ruins of Nuur's boat). Far from any quest script: grouped by item |
| `teleport-bad-dest` | A teleport whose destination is on no map, only on a custom map the server does not load, or has no ground | |
| `missing-creature` | A creature name that is no monster type: `createMonster("...")`, BossLever bosses and monsters, monster summons, spawn files the server loads, raids (XML and `addSpawnMonsters`) | Monster types come from running the monster files (`Game.createMonsterType`), not from a regex |
| `npc-spawn-no-type`, `npc-unspawned` | A spawn of an NPC no file defines; an NPC file nothing places (no spawn on a loaded map, no script creates it) | Spawn files of the main map and active custom maps only |
| `storage-only-read`, `storage-only-written` | A storage scripts only read (the check is always "not set") or only write | Only direct `getStorageValue(<path>)` / `setStorageValue(<path>, ...)`; any other use of the path or a table above it, or its number, keeps it quiet |
| `dup-*` | A creature or global event name registered twice (the first wins), talkaction words twice, the same action/move event id, item or square registered by two files, a monster or NPC type defined twice (types are keyed by lower-case name) | |
| `event-unknown` | A creature event named by a monster (`monster.events`) or `registerEvent("X")` that nothing registers (names are case-sensitive) | Events created while the server runs (`CreatureEvent("X")` inside a handler) count as known |
| `pitfall-and-or` | `a and MsgContains(..) or MsgContains(..)`: the `or` part fires on its own (Inigo, 2026-10-04) | |
| `pitfall-transform` | `item:transform(N)` in an action/move event of an item with an action/unique id, to an item of another type: Canary makes a new item without the id (`Game::transformItem`, `Item::transform`) | Same on-top order or the same type keeps the item; scripts that check the item's id themselves, or set the action id again, are skipped |
| `pitfall-damage-sign` | An `onHealthChange` handler that reads damage as positive, as TFS passed it: `damage > 0`, `health - damage`, `total + damage`, `x < damage`, `addHealth(damage)`. Canary hands the events the damage negative and healing positive (lesson L32; added 2026-10-07 by the onHealthChange chat) | Lines with `math.abs`, lines that test `damage < 0`, the lines of an `if <type> == COMBAT_HEALING then` branch, primary + secondary read as one damage, and scaling (`d - d * k`, `d + 100 / 100. * d`) are fine |
| `pitfall-position-action` | An Action registered by square (`action:position(...)`) on a square players can stand on: Canary's `Actions::getAction` looks the used item's square up first, and for an item a player carries (it stands on its carrier's square) it answers "no Action", so the potions, runes and food of a player standing there do nothing ("You cannot use this object."; lesson L63, added 2026-10-08 by quest lane 2, P0-F) | The squares as the server has them (`squares.tsv`: an active custom map's tile, else the main map's, else a runtime map's). Fine: a square blocked or without ground; a teleport or a floor change there (whoever steps there moves on); a blocking item that a quest's startup script puts there, when its library lists it in the global `StartupItems` (`{ itemId = N, itemPos = Position(...) }`, read like the startup tables; P0-F: `lib/quests/kilmaresh.lua`). Register the Action by the item's unique or action id instead |
| `pitfall-npc-table-end` | An NPC's farewell or walk-away line set as a table of lines (`npcHandler:setMessage(MESSAGE_FAREWELL, { ... })`): the player never sees it. `NpcHandler:unGreet` says the farewell and then ends the talk, which cancels a table's delayed lines (a single line, as text, is said), and `onWalkAway` hands its line to `npc:say` as it is (lesson L64, added 2026-10-08 by quest lane 2, P0-F; `deploy/tests/tools_npc_end_lines.php` shows it with Canary's own npclib) | The harness wraps `NpcHandler.setMessage` once the npclib is loaded and records each farewell or walk-away line (`MESSAGE_FAREWELL`, `MESSAGE_WALKAWAY`, `_MALE`, `_FEMALE`) given as a table, with the file that sets it (`npc-table-ends.tsv`). A greeting given as a table is fine (the talk goes on) |
| `pitfall-use-target` | An Action on item ids (`action:id(...)`) whose use handler reads its target while none of the ids has the client's "use with" (the appearance's multiuse flag): the client offers no "use with" for them and Canary's `Game::playerUseItemEx` refuses one, so a use hands the handler the engine's stand-in for no target and the code that waits for a target never runs in the game (lesson L66, added 2026-10-08 by quest lane 2, P0-F: the Aspiring Oracle's wine) | The harness reads each Action's `onUse` source (`debug.getinfo`) and looks for its fourth parameter's name (whatever it is called; with fewer parameters it cannot read the target) after the parameter list, string literals and comments taken out (`registrations.tsv`'s `usetarget`); the flags are mapaudit's (`appearances.tsv`'s `multiuse`). A handler that hands its target on to a library counts as reading it. Go by the player's position or the item itself instead |
| `pitfall-npc-no-highlight` | An NPC line without the `{highlights}` the clients draw (added 2026-10-15 by playtest chat A, part A6; owner D108: CipSoft's marks where TibiaWiki records the line, the words the same NPC answers elsewhere): a line in an NPC file or a quest library that TibiaWiki records with marks; an NPC's own line outside its N3 block that copies one of that NPC's spec lines without the spec's marks (an own keyword registered before the block answers first: the N3 regression of 2026-10-15 heard ten such lines); or an N3 spec line whose marks are not right | The strings of `npc/*.lua` (outside the N3 block: specs are checked as specs) and `lib/quests/*.lua` against TibiaWiki's saved pages (`deploy/n3/src/tibiawiki/`, `n3m_mark_lua` in `tools/npc-audit/n3-marks-lib.php`); each NPC file's strings against its own spec entries' marked lines (by `internalNpcName`, any spec); every `deploy/n3/*.json` through `n3m_check_spec`, the gate `n3-apply` uses. A copy that answers the very word it would mark keeps it plain (D108's rule): accepted in the baseline with that note. Other words of ours in our own lines are a person's work. A quest library's copies of spec lines (the Child of Destiny's table) are not matched to an NPC: check them by hand. Fix: `tools\php\php.exe tools\npc-audit\n3-marks.php lua <repo> <file>`, the spec's marks by hand, or `n3-marks.php apply` (a built spec: its build script) |
| `pitfall-handin-kept` | Quest code that checks the player's items and then moves the quest on or rewards in that branch, taking none of them: real Tibia's NPCs take a hand-in (added 2026-10-15 by playtest chat A, part A6) | Each `if` branch (strings and comments skipped) of an NPC file, or of a library where an NPC speaks in it: the condition tests that items are there (`getItemCount(..) >= n`, `> n`, `== n`, `~= 0`, or a `has...All` / `has...Items` helper, with no `not`), the body sets a storage or a stage or gives an item, experience, an achievement, an outfit or a mount, and neither holds a `removeItem`, `:remove` or a take/remove helper. An item the next step uses stays (a ring to hand on, an item used elsewhere): accept it in the baseline, the truth sheet's reason in the note |
| `pitfall-kv-progress-no-log` | Quest Log progress kept in KV that changes with no "Your questlog has been updated." (added 2026-10-15 by playtest chat A, part A6): the engine sends the message only when a quest storage changes | The KV scopes (`:kv():scoped("...")`) that the Quest Log's descriptions (`lib/core/quests/`) and the functions they return read; a file that writes such a scope (`set`, `remove`) and never calls `player:sendQuestLogUpdate()` (`data/libs/functions/quests.lua`: after the NPC's answer in a talk, at once otherwise) is listed, and so is a description whose scope is not written as text |
| `pitfall-npc-no-talk-check` | An NPC's own message callback (`CALLBACK_MESSAGE_DEFAULT`) or keyword handler that never checks the talk (added 2026-10-15 by playtest chat A, part A6): `NpcHandler:onSay` runs the keywords, and then the message callback, for a player who never greeted the NPC or whom it refused (Captain Dreadnought took 4500 gold from such a player until A5) | The callbacks and handlers an NPC file defines itself (named or inline); fine when the function's body calls `npcHandler:checkInteraction` or `npc:isInteractingWithPlayer`. A library's functions are not read. Today's cases are in the baseline (a library guard for all of them is chat N2's) |
| `pitfall-alias-before-answers` | A root keyword's alias (`keywordHandler:addAliasKeyword`) made before the keyword gets its answers (added 2026-10-15 by playtest chat A, part A6): the alias copies the answers its node has at that moment, so it asks the question and the player's "yes" goes to the root (Tom's "mission" until A5) | A `local x = keywordHandler:addKeyword(...)`, the alias made next, and `x:addChildKeyword(...)` after the alias; fine when the alias is kept in a variable that gets the answers too |
| `pitfall-login-unguarded` | A login or logout event that uses its library straight (added 2026-10-15 by the quality backlog chat; finding (121), lesson L70; widened the same day by the second quality backlog chat, finding (7)): a Lua error in any login event refuses the login (`CreatureEvents::playerLogin`), and in any logout event the logout (`CreatureEvents::playerLogout`), so a library that failed to load, a nil or a throw keeps every player out, or in | The `onLogin` and `onLogout` functions of every script folder (`data/scripts/`, `data-otservbr-global/scripts/`): each call or field read on a global table of ours (not one of Canary's classes, not a local of the file) that is not right after `Lib and`. Fine: `local f = Lib and Lib.onLogin; if f then pcall(f, player) end`, or the work in a local function called under pcall. Finding (121)'s three: two fixed, Child of Destiny's (V2's file) in the baseline; finding (7)'s thirteen files fixed |
| `pitfall-joined-parts` | An NPC line that joins several of CipSoft's messages into one string: " ... " and then a new sentence (added 2026-10-16 by chat G, part G2; the owner's D113): since 10.36 CipSoft's NPC sends each part as its own message, every one but the last ending " ..." (s2ward's transcripts, one CipSoft message a line), and OTServBR joined some (Rotem Valos' "adventuring" was eleven) | The string literals of `npc/*.lua` and `lib/quests/*.lua` as Lua reads them (`qaLuaLiterals`: escapes, `\z` lines, long strings; comments left out), N3 blocks too (fix those in their spec); a literal with `[.!?)\]] ... ` and a capital, a `{`, or a quote. Monster voices are not read. Fix: a table of parts (`StdModule.say` and `npcHandler:say` take one: every part at once). Kept in the baseline with its source: a line CipSoft sends as one message with the pause inside (Bozo's jokes), or one no transcript shows yet |
| `lua-load-error` | A Lua file that fails while it loads (syntax or a load-time error) | |
| `startup-log` | Warnings and errors between "Canary - Version" and "server online!" in a startup log, and anything in its `.err.log` | |

## The baseline (`baseline.tsv`)

One line per known problem: `check`, `key` (stable: no line numbers), `pointer` (`register: <Quest> (<batch>)` or
`LAUNCH-PLAN Quests finding (<n>)`) and `note`. The tool fills the pointer itself when it can (the quest folder of the
file, the nearest quest script within 25 squares, the register row naming a Quest Log entry); the rest point to the
tracker's findings in "Quests and custom content" ((2) creatures, (3) Quest Log, (4) ids and teleports, (11) NPCs,
(18) the audit's other checks). Pointers and notes can be edited by hand: `--write-baseline` keeps them.

- **A batch fixes a problem:** the run lists it under "gone". Run `--write-baseline` and commit `baseline.tsv` with
  the fix.
- **A change adds a problem:** fix it. If it is really meant to stay (a known difference, a later batch), run
  `--write-baseline`, check the new line's pointer and commit it with a word in the note. Never accept a new problem
  silently.
- Before a beta build (R1): the run must say "0 new problems".

## How it works

1. **The Lua side:** `harness.lua` (LuaJIT, `tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit`)
   loads the datapack in Canary's order (`data/core.lua` with the datapack lib and startup tables, `data/scripts/lib`,
   `data/scripts`, the npclib, the datapack's `scripts/lib`, `scripts`, `monster`, `npc`; `#` files and `lib`/`events`
   folders skipped as Canary does) with stand-ins for the engine, and records every registration (actions, move,
   creature and global events, talkactions, spells, BossLevers), the startup tables, the storages, the Quest Log
   catalog, the monster types (with summons and events) and the NPC types. The engine's own constants
   (`ITEM_GOLD_COIN = 3031` ...) are read from its C++ headers first, so registrations made with them record real
   numbers. The harness can only read files; it writes nothing but its dumps.
2. **The maps:** `tools/mapaudit` (Go) reads the main map, the custom maps (with Canary's rules: `toggleMapCustom`,
   names starting with `#` disabled, at most 50) and the maps scripts load at runtime, and writes every action/unique
   id, every teleport (with its square's status), the client's object flags and what stands on the squares the
   scripts register Actions on (`all-map-ids.tsv`, `teleports.tsv`, `appearances.tsv`, `custom-maps.tsv`,
   `squares.tsv`: the run lists those squares from the harness's registrations in `squares-in.txt` and passes them in
   `SQUARES`). The run builds `mapaudit.exe` from source with `tools\go` when it is missing or older than `main.go`
   (no downloads: `GOPROXY=off`).
3. **The checks:** `checks.php` joins the dumps with items.xml, the spawn files, the raids, the register and the
   research's quest folder map (`deploy/content-research/H2-coverage.json`, `H3-register.json`), and scans the text of
   every loaded Lua file.

**Limits.** It is static: a script that builds an id or a storage key at runtime can be missed (a false "dead" or
"never written") or a broken one can look fine. The guards above remove the false alarms found while building it
(every category was checked against the code). A clean audit is not a walkthrough: a quest is VERIFIED only by its
bot test (`deploy/tests/quest-regression.ps1`). NPC files load against a stand-in `NpcHandler`: `npc_handler.lua`
defines the real one only when the global is nil, and the harness answers an unknown capitalised global with a
stand-in (`pitfall-npc-table-end` records on the stand-in's instances, with the `MESSAGE_*` ids read from that file).
`pitfall-use-target` reads source text: a handler that reaches its target some other way (`...`), a parameter list over
several lines, a string with a quote inside or a long `[[ ]]` string can be judged wrongly, and Actions by action or
unique id are not checked (the used item is a map item there).
