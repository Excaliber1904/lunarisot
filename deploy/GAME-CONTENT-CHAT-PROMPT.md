# Prompt for the game content chat (the Inigo fix and the five quest designs)

Written 2026-10-04 in the overnight chat (morning, owner present) for the owner to paste into a new chat (Opus 5.5,
extra-high effort). It runs beside the client launch chat (`deploy/CLIENT-LAUNCH-CHAT-PROMPT.md`) without getting in its
way: this chat changes only the datapack, its tests and the records. It also takes over `deploy/NARAI-CHAT-PROMPT.md`
(Narai's lines, step 3). Everything below the line is the prompt.

**To start the chat, paste this** (Opus 5.5, extra effort; switch to max for the Isle of Destiny step if you like). Stay
a few minutes for its first round of questions:

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/GAME-CONTENT-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section: my open to-dos, ListAgents and the message to the client launch chat, the reading list, then one round of decisions for me. After that, work through "The work, in order", following its rules on sharing the server, commits and records. Quality over speed: each step tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). The server is not deployed yet and the new host
waits untouched. Until the deploy (planned for the week of 18-24 Oct) we keep refining the server on this PC. This chat
fixes the one HIGH bug left in the game, then builds the five quests the overnight chat designed. Each design has its
sources, map checks, storages, tests and a build plan, all in `deploy/quests/`.

My words: "keep refining and perfecting our server". As always: stability, real Tibia behaviour, quality over speed. One
commit per change, every change tested with bots, nothing called done until its tests pass. At every 🛑 ask me with
AskUserQuestion: recommended option first, plain words.

Another chat is working at the same time: the **client launch chat** (the Lunaris Client's updater, options, installer,
logins and the game key; it may also build engine C++, D65). Stay out of its files, and share the one local Canary with
it fairly ("Sharing the server" below).

## At the start

1. Briefly list my open to-dos (memory: owner-reminders; the tracker's "Owner to-do").
2. `ListAgents`. Message the client launch chat:
   - who you are and which files you will touch (the datapack, `deploy/n3/`, `deploy/tests/`, the tracker and PATCHES
     rows);
   - ask whether it is in its login or game-key step, and when Canary restarts and `run.ps1` runs suit it.
   If it is in that step, do everything that needs no server (code, `storage-check`, `mapaudit`, `luacheck`) and run no
   server tests until it says the step is done.
3. Read (keep it lean: each design in full only when you build it):
   - memory: MEMORY.md, especially tibiaot-project-basics, quest-bot-testing, n3-dialogue-workflow,
     canary-engine-pitfalls, npc-audit-sources, ingame-text-style, say-lunarisot, delegated-decisions,
     track-unfixed-findings and owner-reminders;
   - `deploy/LAUNCH-PLAN.md`: the Owner to-do, D30, D37, D38, the rows "N4 Missing NPCs = missing content", "Findings
     (overnight chat, quest designs, 2026-10-04)" and "Owner playtest: Hector the Mentor missing", and the session log's
     last rows;
   - `deploy/LION-SANCTUM-DESIGN.md` and `deploy/tests/af_lib.lua`: the last quest we built, the model for these;
   - in every design: "Decisions made for the owner", "Lines written by us" and "Build plan" (for the round below).
4. 🛑 **One round of decisions** before building (two AskUserQuestion calls at most). For each design, ask only its
   biggest choice, with the recommendation first:
   - **Ravenous Madness** (`ravenous-madness.md`, D-RM): Hector's mission lines are ours (no source has them), and the
     20 wolves are required.
   - **Isle of Destiny** (`isle-of-destiny.md`, D-IoD): the Oracle sends level 8-9 players to the Isle instead of
     picking a town and vocation; Monk comes only through Dawnport, as in 15.11.
   - **Goblin Merchant** (`goblin-merchant.md`, D-GM): each task can be taken again 20 hours after payment; the
     guardcatcher hits one time in two.
   - **Venore Daily Tasks** (`norman-the-foreman.md`, D-VD): repeatable 20 hours after payment, not at the server save.
   - **The Curse Spreads** (`the-curse-spreads.md`, D-CS): the Last Sanctum's flame and the death portals open only
     through the quest, as in real Tibia. The Werecreatures Moon Hunt stays doable in Edron's cave and Grimvale.
   - **Narai's four quiz lines** (her replies to the right answers; no source has them): draft them in her tone first
     (the brief is in `deploy/NARAI-CHAT-PROMPT.md`). Show them beside her real neighbouring lines, with two or three
     versions of the last one, and let me pick or edit.
   Every other choice in the designs: take the recommendation, keep it "to confirm" (memory: delegated-decisions), and
   list it in the end summary. If I answer "go with your recommendations", that covers this round.

## The work, in order

Finish each step before starting the next: its tests pass, it is committed, and the tracker says so. If the chat has
to stop, stop between steps, never with a half-built quest left in `server/`.

1. **Inigo (HIGH, about 30 minutes).** `npc/inigo.lua:573` (both copies) sends anyone who says "sure" or "leave" to
   Rookgaard. It does that at any level, with no question asked: it sets the town, removes the vocation, teleports the
   player and deletes their equipment and most of their backpack.
   - **The fix:** `npcHandler:getTopic(playerId) == 2 and (MsgContains(message, "yes") or MsgContains(message, "sure")
     or MsgContains(message, "leave"))`.
   - **While there:** check line 569's "loso" against CipSoft's transcript (memory: npc-audit-sources) and fix it if
     the typo is ours.
   - **A bot test:**
     - "I'm not sure" and "I'll leave later" with no question asked: nothing happens (town, vocation, items and money
       unchanged).
     - The real path ("rookgaard", "yes", then "yes"/"sure"/"leave") still works.
     - Never let that real path run unguarded on Bot Tester 1. Wrap the engine calls it makes (memory:
       quest-bot-testing, `rawset`), or snapshot the bot first and restore it, and compare the database afterwards.
   - **Upstream:** check upstream Canary's `inigo.lua` for the same line. If it has it, write the report text for me
     to post (`deploy/upstream/`); never post it yourself.
   - The tracker's finding (1) becomes done.
2. **Ravenous Madness** (Hector the Mentor's quest, the Thais Wolf Den; about 5-6 h): its build plan. This build makes
   the first override copy of `world/otservbr-monster.xml`.
   - Its three new creatures need website pictures: the design's finding 8 (`tools/fetch-creature-images.php`). Check
     `git status` first: the website is shared.
3. **Isle of Destiny** (Child of Destiny; about 7-9 h, plus about 1 h for Narai): its build plan.
   - Narai's lines first, as `deploy/NARAI-CHAT-PROMPT.md` describes (`n3-apply.php`, her right-answer test path).
     Then mark that prompt done in the tracker.
   - It adds spawns to the `otservbr-monster.xml` copy from step 2.
   - It changes what every Rookgaard player meets at level 8, so test both ways in: Rookgaard -> the Oracle, and
     Dawnport -> Inigo.
4. **Goblin Merchant**, then **Venore Daily Tasks** (about 5-6 h, then 4-5 h): their build plans. Build them one after
   the other, never interleaved: they share files (`storages.lua` `U9_80`, `deploy/n3/venore.json`, `n3_venore`).
5. **The Curse Spreads** (about 6-7 h): its build plan. It also closes the Lion Sanctum finding (1) (Daniel's missions).
6. **The playtest guide:** `deploy/QUESTS-PLAYTEST.md`, in the shape of `deploy/LION-SANCTUM-PLAYTEST.md`. For each
   quest built:
   - how I try it with my own GOD and a test character (who to talk to, where, which level, what to say);
   - what I should see at each step;
   - how to reset it for another try.
   Add it to the Owner to-do.

After each quest:
- Re-read the finished dialogue and code with fresh eyes (the Lion Sanctum lesson). An independent read-only review
  agent against the design is welcome.
- Run the regression set its plan lists, then a clean restart: the startup log must show 0 warnings or errors.

## Sharing the server (the one local Canary)

- **Restarts:**
  - Before every Canary restart, run `ListAgents` and message any busy chat that may be testing. The client launch chat
    runs suites and the feasibility harness against the same server.
  - Before the first restart, ask me once whether I'm playing on the local server.
  - Pick our canary.exe by path (`server\canary.exe`). The other canary.exe on this PC is my own side project: leave it
    alone.
  - Avoid 06:00-06:10 (the server save restart).
- **Test runs:**
  - Only one `run.ps1` at a time on this PC. Before each one, check that no other test is running: count the php.exe
    processes whose command line contains `setup\bot.php`. Print the count only, never the command lines, because they
    hold passwords.
  - One test per `run.ps1` call. Never pipe or redirect `run.ps1`; use Start-Process with output files.
  - If another chat's suite is running, do work that needs no server, and try again later.
- **Bot Tester 1:**
  - Record its state before the first test (players row, storages, items, money, skills and tries, kv, bestiary).
  - Never leave it in a hunting area, and never let it die (memory: quest-bot-testing: one-tick visits, kills from Lua).
  - Put everything back at the end and compare with the database.
  - Use the test accounts in `setup/`. Never use my own characters.

## Rules

- **Datapack only:**
  - Every change goes in `server/` and in `deploy/server-overrides/` (same path; `tools\copy-to-overrides.ps1`), with
    a `deploy/PATCHES.md` row.
  - LF line endings: check `git diff --stat` after each edit, because the Edit tool flattens mixed endings.
  - `tools/storage-check.php` must report 0.
- **Not this chat's files:**
  - Canary's C++ (`deploy/canary`), the login server, `deploy/config-settings.lua`, `key.pem`, `setup/`,
    `deploy/tests/run.ps1`, the client (`deploy/ltc`), `deploy/build-bundle.ps1`, `deploy/out`, `website/files`, and
    the website's plugins.
  - If a quest truly needs one of them (an engine change, a config value), don't do it here. Record it as a finding,
    tell me, and message the chat that owns it.
  - No .otbm edits (fix map problems with Lua, like `tibiaot_map_fixes.lua`), and no 15.13+ packets.
- **The new server (135.148.136.8):** never connect to it or change anything on it. The deploy chat comes later.
- **Secrets:** never print or commit passwords, keys or tokens (`*.local.*`, `.env`, `key.pem`, `credentials.env`).
- **Texts:**
  - CipSoft's lines are copied from the sources by script, never retyped.
  - Lines we write are marked as ours (in the design's note, the N3 JSON's `source` and the tracker) and listed for me
    to confirm.
  - NPC lines are in Tibia's usual NPC style. Our own server texts (Quest Log, messages) follow the in-game text style.
  - "LunarisOT", never "Lunara".
- **Commits:**
  - One per change or build-plan part (`tools\git\cmd\git.exe`; `commit --only -F` with a BOM-less UTF-8 message file).
  - Check `git diff --cached --name-only` before every commit: only your files.
  - `deploy/LAUNCH-PLAN.md` and `deploy/PATCHES.md` are shared. Re-read them before editing, and change only your rows.
    If another chat has unsaved rows there, stage HEAD plus your edits only (memory: tibiaot-project-basics).
- **Findings:** anything not fixed on the spot goes into the tracker (memory: track-unfixed-findings). The designs'
  "Findings" sections say which ones each build closes.
- **Downloads:** 🛑 before downloading anything: say the source, the files and their size.

## At the end

- **The tracker:**
  - the N4 row and each design's findings;
  - the D-RM, D-IoD, D-GM, D-VD and D-CS rows: my answers, and the rest "to confirm";
  - the Owner to-do: the playtest guide, the decisions and our own lines to confirm. Take the quest designs out of the
    overnight report's to-do item once I've answered;
  - one session-log row with every commit.
- **Memory:** new lessons in quest-bot-testing or n3-dialogue-workflow, and the MEMORY.md index line.
- **A short summary in plain words:**
  - what is done and tested;
  - what is left, and in what order;
  - the decisions still waiting for me;
  - how to try each quest (the playtest guide).
