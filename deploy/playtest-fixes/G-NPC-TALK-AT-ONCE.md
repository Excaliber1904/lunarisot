# Prompt G: NPC answers at once, as in 15.11, and a reading aid in the Lunaris Client

Written 2026-10-15 by playtest chat A, after the owner's decision D113. The owner still felt NPC answers came "too fast
... everything is delivered at once" with A1's 2 s pause (D107). Research then found what A1's research missed: since
update 10.36 (2014-03-06) real Tibia sends every part of an NPC answer at once (TibiaWiki "Updates/10.36": "NPCs will now
say all their dialog regarding a keyword at once"; CipSoft's news id 2694). Before 2014 the parts were paced (the 7.7
rebuild Nostalrius: the first part about 1 s after the player's line, then about 10 s apart, and a new matched line cut
the rest). CipSoft later added an NPC dialogue window with a scrollable history and clickable keywords (dated to 15.12,
2025-10-21, by our research; Canary and OTClient tie its packet to 15.13: check which, G3). The owner chose the
recommendation (D113, "lets go with your recommendation"):

1. the server sends all parts of an answer at once, as 15.11 does, the first about 1 s after the player's line;
2. a reading aid in the Lunaris Client, so the server stays true to 15.11: CipSoft's dialogue window with its history
   and/or an optional line-by-line reveal (the owner picks at the start);
3. OTServBR's lines that put several of CipSoft's parts into one message are split as CipSoft sends them.

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort. Every cause is mapped below with file:line, and the changes are
  small. The NPC library is a shared hot path, so the regressions, a fail-first test and an adversarial review carry
  the quality. Ask the owner to switch to **max** for one step only, if it comes up: an engine change for the talk type
  (G1 step 5), or the redesigned trade window (G3 step 2), which moves gold and items.
- **Order:** it can start now. **Before chat N2** (`deploy/quest-chats/N2-NPC-TALK-CLASS.md`), or agree the order with
  N2 by message: both change `data/npclib/npc_system/npc_handler.lua`. G1 is the smaller change, so it commits first
  and N2 builds on it. G2 changes about 40 NPC files; agree any file N2 also holds.
- **Side by side:** it can run beside prompts E and F (client chats: `game_prey`, `game_store`, `10-buttons.otui`)
  and the quest verification chats V1 and V2. G3 changes `game_npctrade`, `game_features`, `game_console` and the
  options through new fix diffs. The owner's client copy and the Downloads zip are rebuilt by one chat at a time:
  agree it by message. G1 changes every NPC's timing: tell V1, V2, N2 and the quest lanes before you load it on a
  server.
- **Servers and bots:** server 1 or 2 for G1's and G2's tests and the regressions (the NPC regression about 4 h, the
  quest regression about 6.5 h, or split across both servers), Bot Tester 1 (`pa1_talk` uses it with GOD), a server for
  G3's client runs. Book every window by message.
- **Owner:** about 10 minutes at the start (two questions), about 10 minutes at G3 (try the window and the reveal in
  the Lunaris Client, as in A1's try-out), and at the end (talk to Daniel Steelsoul and Milos again).
- **Estimated work:** about 14-20 h, plus the regressions' wall-clock time. G1 3-4 h, G2 3-5 h, G3 6-9 h, G4 1-2 h.

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/G-NPC-TALK-AT-ONCE.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, messages to the chats it names, the reading list, then my two questions while I'm here), then do parts G1 to G4 in order. I'm needed again at G3 to try the reading aid, and at the end. Check every mapped fact against the code and the sources before you build on it, prove each change with a test that fails on the old code, commit each part with its tests before the next, and agree every server window and shared file with the chats that hold them. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, the OTServBR
datapack, client 15.11. The **Lunaris Client** (OTClient Redemption 4.1, built by `deploy/ltc/build-ltc.ps1`) is the
one client we ship and fix (owner D104). CipSoft's **Standard Client** is the reference for looks and behaviour: never
break it on purpose, and spend no effort on its own problems. The rules for every chat are in `CLAUDE.md`: read it
first and follow it. At every 🛑, ask the owner with AskUserQuestion, the recommended option first.

**This chat:**

- **G1:** NPC answers come at once, as in 15.11 (D113 replaces D107's 2 s pause).
- **G2:** OTServBR's lines that put several of CipSoft's parts into one message are split.
- **G3:** a reading aid in the Lunaris Client: CipSoft's dialogue window and/or an optional reveal.
- **G4:** the records, lesson L82's sweep, and the next chats.

## At the start

1. Title your session "LunarisOT G: NPC talk at once". Briefly list the owner's open to-dos (`deploy/LAUNCH-PLAN.md`
   "Owner to-do", with their sources).
2. Run `ListAgents` and read `deploy/TEAM-BOARD.md`. Add your row:
   - owns: `data/npclib/npc_system/npc_handler.lua`, `data/modules/scripts/npc/npc_dialog.lua`, the NPC files G2
     splits, the pacing tests, the new client fix diffs;
   - uses: the servers and Bot Tester 1 in windows agreed by message.
   Message N2, V1, V2, E and F, if they run, and the quest lanes that hold a server.
3. Read:
   - `CLAUDE.md`, `deploy/quest-chats/BATCH-RULES.md` ("Test like a player");
   - the index of `deploy/LESSONS.md`, then **L82** (this task's lesson), L80, L64, L09, L76, L81, L68;
   - memories `tibia-quest-mechanics` (the correction of 2026-10-15), `canary-engine-pitfalls` (the NPC library
     entries, the livestream), `otclient-ltc` (the fix diffs, the HTML engine's traps, the test runners),
     `n3-dialogue-workflow`, `quest-bot-testing`, `npc-audit-sources` (TibiaWiki through its API: free; no Firecrawl or
     any paid tool without the owner's OK on a quote);
   - `deploy/LAUNCH-PLAN.md` D107, D108, D113, and the row "Findings (A: NPC talk, Quest Log, Curse Spreads)";
   - `deploy/PATCHES.md`'s playtest chat A rows (A1's pace, A3's message after the answer).
4. 🛑 **The owner's two questions, in one round:**
   - **Which reading aid?**
     - "CipSoft's window and the reveal" (Recommended): CipSoft's dialogue window, already in OTClient 4.1 (G3), opened
       for the Lunaris Client, plus a setting that shows an answer's parts one by one.
     - "The window only."
     - "The reveal only."
     - "Neither": only the server change.
   - **The reveal's default** (if the reveal is chosen):
     - "Off, as in real Tibia" (Recommended): players who want it turn it on.
     - "On for everyone."
   Record the answers under D113 (a dated line).

## G1. All parts at once (the server)

**What the code does now** (2026-10-15, at 54293390; check it again):

- `server/data/npclib/npc_system/npc_handler.lua`:
  - lines 3-18: `NpcTalkPace` (mode "fixed", gap 2000 ms; mode "length"). Its comment says "No source gives CipSoft's
    pause". That is wrong: TibiaWiki "Updates/10.36" gives it.
  - `paceGap` (793-813) and `NpcHandler:talkGap(previousText, delay)` (815-828) give the pause. talkGap takes a longer
    one of the NPC's own (`setMessage`'s delay, `self.partGap`, 451-460) or of the caller's.
  - `doNPCTalkALot` (831-870): the first part at `talkDelayTimeForOutgoingMessages * 1000` (1 s), each next part
    talkGap later, each its own `npc:sayWithDelay(..., TALKTYPE_PRIVATE_NP, at, ...)`. It cancels the earlier answer's
    unsaid parts first. `NpcTalk.answered(playerId, at)` (A3) sends "Your questlog has been updated." 100 ms after
    the last part.
  - `NpcHandler:say` (875-892) sends a string after 1 s.
- **Timers that fire at the same moment have no promised order.**
  - Canary's dispatcher keeps its timers in a `phmap::btree_multiset` (`server/src/game/scheduling/dispatcher.hpp:234`).
  - It sorts them by time only (`task.hpp:98-102`).
  - So "all at once" must not rely on equal times: either one timer says every part in order, or the parts go 1 ms
    apart. Read every user of `eventDelayedSay` before you choose (`cancelNPCTalk`, `getEventDelayedSay`, the farewell,
    walk-away and `removeInteraction`, Carlos' `releaseAfter`).
- **Callers that pass their own pause:**
  - On 2026-10-15, `}, npc, (creature|player), <ms>` gives 61 lines in 19 NPC files under
    `server/data-otservbr-global/npc/`, plus `the_orc_king.lua`'s one-line form.
  - Most pass 10 ms or 100 ms: OTServBR's way of saying "at once". Inigo alone has 26.
  - The long ones look like scenes:
    - Lynda's wedding, 10000 ms (`lynda.lua:234`);
    - Flickering Soul, 2000-5000 ms, 13 lines;
    - Jack, 1000 ms (`jack.lua:102`).
  - Find the `setMessage(..., delay)` callers too: `pa1_npc_pacing.php` names "the bankers' 3 s".
- **Carlos** (`carlos.lua:138-230`) ends the talk after his last part through `talkGap`. The end must still come after
  the parts.
- **The talk type** (research it, G1 step 5):
  - Canary sends every part as `TALKTYPE_PRIVATE_NP` = 10 (`server/src/utils/utils_definitions.hpp:356`; 11 is
    `TALKTYPE_NPC_UNKOWN`, "no effect (?)").
  - The client reads 10 as `NpcFromStartBlock`, with a position, drawn over the NPC's head. It reads 11 as `NpcFrom`,
    with no position, the console only (`C:\ltcb\src\src\client\protocolcodes.cpp:48-49`, `protocolgameparse.cpp:2896`).
  - With every part at once as type 10, every part also stacks over the NPC's head.

**Do:**

1. **A test that fails on today's code.** Change `pa1_npc_pacing.php` (tools-suite) to D113's rule:
   - every part of a five-part answer is said 1 s after the player's line, in order;
   - "Your questlog has been updated." follows the last part (`pa3_questlog_logic.php`);
   - a new answer, a farewell or walking away still cancels what is not said;
   - a second player's answer is untouched.
   Run it on HEAD first: it must fail there.
2. **Build it in `NpcTalkPace`:**
   - a mode for D113 ("together"), as the default;
   - the first part at the time it has now;
   - the order guaranteed (step 1 proves it);
   - the "fixed" and "length" modes kept, so the owner can go back with one line;
   - the comment corrected with the sources (10.36, the 7.7 rebuild, D107 to D113).
3. **The callers' pauses.** Decide each one with its source (TibiaWiki's transcript of that NPC or scene):
   - a pause CipSoft's NPC really makes (a ceremony, a scene) stays, and the source goes in a comment;
   - OTServBR's 10 ms and 100 ms become "at once".
   Write the rule into the library's comment. Test one scene (Lynda's wedding, or Flickering Soul) and one 10 ms caller
   (Inigo) in `pa1_npc_pacing.php`.
4. **The bot tests at the client:** `pa1_talk.lua` with `pa1_talk_check.php`, `pa1_carlos.lua`, `pa3_questlog.lua`
   with its check (`deploy/tests/npc-regression.ps1`). They assert D107's 2 s. Change them to D113:
   - all parts in one moment, in order;
   - the questlog line after the last part;
   - Carlos' talk ends after his third part.
   Run them on the old code too.
5. **The talk type.** Research how CipSoft's 15.11 server sends the parts after the first: type 10 for each, or 10
   then 11. Sources: TibiaWiki, OTClient's and Canary's protocol code and their issues, captures others published.
   Then read `ProtocolGame::sendCreatureSay` and the private-message senders in `server/src/server/network/protocol/`:
   find what they write for each type. If CipSoft uses 11 and Canary can send it correctly from Lua, do the same: the
   first part over the head, every part in the console. Prove it at the client. If it needs an engine diff, 🛑 ask the
   owner first, with the evidence and a quote of the work, and ask for max effort for that step (D65: C++ only where
   Lua can't).
6. **Regressions** (L09: the NPC library is a shared hot path): the NPC regression and the quest regression on the
   new code. Read the Canary log from each run's start (L06). A test that waited for D107's pauses may now see the
   parts sooner. Fix the test only when the game is right, and say so in the commit.
7. **An adversarial review** before the commit: a reviewer subagent with CLAUDE.md section 3 and the diff, asked to
   break it:
   - parts lost or out of order;
   - a cancel that misses a part;
   - two players at one NPC;
   - a relog;
   - an NPC removed mid-answer;
   - the questlog message before the line.
   Both datapack copies (L12), a PATCHES row, one commit.

## G2. The lines that join CipSoft's parts

**What:**

- OTServBR wrote some long answers as one message with " ... " inside. CipSoft's NPC sends those as separate messages,
  each but the last ending " ...".
  - Rotem Valos' "adventuring" (`rotem_valos.lua:64`) is eleven of CipSoft's parts in one message.
  - So are Albinius' "messengers", "tibiasula", "created" and "know" (`albinius.lua:285-308`).
- **Two counts, 2026-10-15:**
  - A plain search inside strings, `[.!?)] \.\.\. +[A-Z{']` under `server/data-otservbr-global`, finds 88 lines in 40
    files. Among them: Bozo's 12 jokes (one message each in CipSoft's too?), The Abomination's 3 boss voices (a
    monster, not a talk: leave them out) and Sharon's 6.
  - Playtest chat A's stricter count (strings of 30 letters or more) listed 42 lines in 24 files:
    - `a_confused_frog:51` (likely one message in CipSoft's too), `albinius:285,308`, `captain_tiberius:63`,
      `cerdras:95`, `charos:127,133`, `cledwyn:228,235`, `dorian:254`, `flora:62`, `jorge:153`, `lothar:142`,
      `lunch:54`, `mr_brandon:35`, `muriel:364,372`, `norf:104`, `robson:113,118`;
    - `rotem_valos:64,68,73,77,81,87,93,100,104,108,114`, `ruprecht:171,176,182`, `scott:72`, `sharon:64,73`,
      `trimegis:59`, `yana:254`;
    - the libraries `lib/quests/almanac.lua:179`, `roshamuul_lines.lua:14`, `venore_daily_tasks.lua:41`.
  - It missed some (Albinius' one-line keywords). Build the full list yourself.
- Lines in an N3 block are generated: edit `deploy/n3/<city>.json` and run `n3-apply.php` (memory
  `n3-dialogue-workflow`).

**Do:**

1. A scanner over every string in the NPC files and quest libraries (not comments, not monster voices). It lists each
   string that holds " ... " followed by a new sentence. Keep it as a quest-audit check, `pitfall-joined-parts`, with a
   baseline for the lines CipSoft really sends as one message.
2. **For each line, the source:** TibiaWiki's `<NPC>/Transcripts` (API), s2ward's transcript (one CipSoft message a
   line), `deploy/n3/src`.
   - CipSoft's parts are separate messages: split the line into a table answer (check that `StdModule.say` and the
     code around each line pass a table to `npcHandler:say`).
   - CipSoft's one message has " ... " inside (a joke's pause, the frog): keep it, and put its source in the baseline.
3. Keep D108's marks (`pitfall-npc-no-highlight` stays at "0 new problems"), both copies (L12), the N3 specs for N3
   lines.
4. **Tests:**
   - a standalone test in `pa5_npc_files.php`'s way (the real NPC files in LuaJIT): a split keyword answers in its
     parts, in order;
   - the N3 tests of every N3 NPC you touched;
   - the NPC regression.
   - The check fails on the old files and passes on the new.

## G3. The reading aid in the Lunaris Client

**What exists (2026-10-15; check it):**

- **The window is already built on both sides; only the gates keep it shut.**
  - **The server:** `server/data/modules/scripts/npc/npc_dialog.lua` sends CipSoft's dialogue-window packet 0x1C: the
    NPC ids, then buttons (Trade, Sail, Deposit all, Withdraw, Balance, Yes, No, Bye, by the NPC's trade or
    profession).
    - It is called at greeting, farewell, walk-away and reset: `npc_handler.lua:716, 727, 762, 781`,
      `custom_modules.lua:76, 84, 98`.
    - It goes only to clients from 15.13 on (`NPC_DIALOG_MIN_CLIENT = 1513`, lines 151-160). Its comment says an older
      client "would be disconnected by it". Check that for CipSoft's 15.11 client: it must never get the packet.
  - **The client:**
    - `parseNpcChatWindow` reads 0x1C at every version (`C:\ltcb\src\src\client\protocolgameparse.cpp:114, 786-811`).
    - The module `game_npctrade` has CipSoft's redesigned window: `controllers/npc_dialog.lua`,
      `templates/game_npctrader.html`.
    - `onNpcTalk` adds every NPC line and the player's lines to the window's history. A click on a word sends it, and
      the keywords show in #1f9ffe.
    - `onNpcChatWindow` shows the last NPC in the list.
    - The module runs in "legacy mode" unless `GameNpcWindowRedesign` is on (`game_npctrader.lua:19`), and that is
      enabled only from 1513 (`game_features/features.lua:278-280`). Read the built copy in
      `deploy\out\LunarisClient\modules`; change it through a fix diff (memory `otclient-ltc`).
  - **Which client is ours:** the Lunaris Client reports OTClient's operating system: `CLIENTOS_OTCLIENT_WINDOWS` = 11
    (`C:\ltcb\src\src\client\game.cpp:1781-1792`, `protocolgamesend.cpp:55`). The server can tell it apart with
    `Player.isUsingOtClient` (`server/data/libs/functions/player.lua:51-53`: OS 10 or more).
  - **The livestream:** viewers get the streamer's packets as they are (L68, f05; `livestream_system.lua:156-162`
    records the streamer's client). A viewer on CipSoft's client watching a Lunaris Client streamer would get 0x1C.
    Find out whether such a viewer can join at all, and test it.
- **The trade window:** turning `GameNpcWindowRedesign` on also switches the NPC trade window to the redesigned one
  (`game_npctrader.lua:28-60`, `onOpenNpcTrade`). Grep every other reader of the feature, in Lua and C++.
- **CipSoft's window:** research it in free sources: TibiaWiki's update pages (15.12, 15.13) and their pictures,
  tibia.com news. Find what it shows, when it opens and closes, its buttons, and whether its history lasts the whole
  talk.

**Do:**

1. **The investigation, written down:**
   - CipSoft's window: the version, the look, the behaviour;
   - what OTClient's copy does at 1511, and what turning the feature on changes, the trade above all;
   - the livestream case;
   - for the reveal: where NPC lines reach Lua (`game_console/console.lua:1805, 1836`, `game_npctrade`'s `onNpcTalk`),
     whether the text over the NPC's head can wait from Lua (it is made in C++: `statictext.cpp`), and how the questlog
     line would wait for its answer.
2. 🛑 **If the window is chosen:** ask about the trade, with the evidence:
   - the redesigned trade with the window (CipSoft's 15.13 look);
   - or today's trade window beside the new dialogue window (a split in our diff).
   Trading moves gold and items: whichever is chosen, the trade runs at the client before the commit (buy, sell, sell
   all, not enough gold, a full backpack, no capacity), and the owner tries it.
3. **Build it in small diffs:**
   - **The window:**
     - the server's gate also lets OTClient clients (OS 10-12) have 0x1C, and CipSoft's client never;
     - the client turns on what the owner chose for our 15.11;
     - CipSoft's look from the sources, measured with chat D's tools (`deploy/ltc/lookcheck`, L81: the real window
       with real NPC lines, in two states).
   - **The reveal:**
     - an Options setting (`deploy/ltc/fixes/options-lunaris.diff`'s way), saved per client, with the default from the
       owner's answer;
     - an answer's parts (one NPC's lines that arrive in one moment) shown one after another;
     - the player's next line, "bye" or the talk's end shows what is left at once: no text is ever lost;
     - the questlog line after the answer;
     - the console, the window and the text over the head agree.
4. 🛑 **The try-out:** the owner talks to Daniel Steelsoul ("curse") and Milos in the Lunaris Client:
   - the window;
   - the reveal at two or three paces (as A1's 2 s, 3 s and by length; or a key to show the next part);
   - the owner picks.
5. **Tests in a client runner** (as `deploy/ltc/feasibility/npc_keywords_test`):
   - a greeting opens the window, and it shows the lines and their keywords;
   - a click sends the word;
   - "bye" and walking away close it;
   - two NPCs nearby;
   - trading from the window;
   - the reveal on and off, and cut by the player's line.
   Plus a server test that CipSoft's client never gets 0x1C. Each test fails on the old build (built into a scratch
   `-Out`, never `deploy\out\LunarisClient`: L58), and the build's guards pass (`check-styles.ps1`, `check-lua.ps1`).
   Commit with a PATCHES row and the differences from CipSoft's window that are left.

## G4. Records and the hand-over

- **D113:** a dated "built" line with the commits.
- **PATCHES rows.**
- **The tracker:**
  - your row in Quests, Phase 4 for the client part;
  - the A findings this touches, marked where they are;
  - an Owner to-do with what to try.
- **Lesson L82's sweep** (the lesson names this chat for it):
  - On 2026-10-15, "no source gives/says/records/shows/names" occurs 206 times in 134 files of `deploy/`,
    `server/data*` and `tools/` (about half are the datapack's two copies). Most are about quest lines nobody recorded.
  - Pick out the ones that state how the game behaves (a timing, a rule, a mechanic). Search TibiaWiki's `Updates/`
    pages and tibia.com news for each (TibiaWiki's API search, e.g. `srsearch=<words>` within the Updates pages).
  - Write the result into L82's sweep line, and fix or record each case.
- **Memory:**
  - `tibia-quest-mechanics`: the talk as built, the window;
  - `canary-engine-pitfalls`: the talk types 10 and 11, timers at the same moment;
  - `otclient-ltc`: the window's gates, the reveal.
- `tools\php\php.exe tools\records-check.php` before and after; the session log; your board row to "Finished".
- **The next chats** (CLAUDE.md section 2): model, effort, prompt file and kickoff.

## Testing and the definition of done

- Every change has a test that fails on the old code and passes on the new, in a runner in the same commit (CLAUDE.md
  section 4).
- The NPC and quest regressions are green on the final server code, and the Canary log is clean from each start mark.
- The bot ends as it started (`bot_snapshot.php compare`).
- Static checks:
  - `luajit -bl` on every changed Lua file;
  - `php -l` on every changed PHP file;
  - `storage-check.php` reports 0;
  - `quest-audit.php` reports "0 new problems".
- Your own diff read line by line (L11: no whole-file line-ending diffs).
- At the end:
  - rebuild the owner's client copy and the Downloads zip (agreed with E or F if they run);
  - rebuild the test builds the suites use (memory `otclient-ltc`);
  - the owner's replay of Daniel Steelsoul and Milos.

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings (P0-C2 Rashid, Postman, Paw and Fur, quest lane 2, 2026-10-07)` (97): `pp1_royal_guards` fails inside the full NPC regression (Low).
- `Findings (P0-G2 Upper Roshamuul, quest lane 1, 2026-10-08 to 2026-10-14)` (128): `NpcHandler:say` with a plain string is not cancelled; `[error]` (Low).
