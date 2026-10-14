# Prompt A: how NPCs talk, the Quest Log message, and The Curse Spreads (the owner's playtest, 2026-10-14)

Written 2026-10-14 by the playtest planning chat at the owner's request ("text shows up to fast on mission npcs like
Daniel steelsoul or milos for the curse quest. should be just like real tibia not show up every dialogue at once ...
highlight in blue the key words that will advance a mission or continue a conversation. for example for milos, once
notes are collected, notes should be highlighted in darker blue ... make sure it says quest log updated after
accepting a quest or completing, when appropriate ... for curse quest, miles recognizes you have notes and moves on
quest but doesn't take the notes from inventory ... shadow bite plant not in elemental cave as its supposed to like the
real quest to the north of edron"), and the owner's wider ask: "review knowledge of current quest functions in depth
... so we can be more efficient ... without creating half baked products or quests that are not functioning properly."
The planning chat mapped the code and researched real Tibia first (file:line and sources below, 2026-10-14): check
each fact again before you build on it. The overview of all three playtest chats is `deploy/playtest-fixes/README.md`.
Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. This is the widest of the three: the shared NPC library every NPC
  runs through (lesson L09), about 4,000 NPC lines to restore, the Quest Log message for every quest, a quest to verify
  again, and new checks that stop the whole class. The causes are mapped and every step has its fail-first tests,
  regressions and adversarial reviews, so Fable 5.1 is not needed (the planning chat's revised advice, 2026-10-14,
  when the owner weighed the weekly usage: Fable costs about 2.5 times as much per token, and this is the longest
  chat). If one step stalls on a cause the chat cannot find after a real try, the owner may switch the model picker to
  Fable 5.1 for that step and back.
- **Order:** side by side with chats B and C (`README.md`). It needs long server windows (the full N3 regression,
  about 105 minutes, and the quest regression), agreed with the quest lanes.
- **Owner:** needed at the start for about 15 minutes (three decisions, and trying the NPC pacing in the client), and
  at the end to play The Curse Spreads again.
- **Estimated work:** about 16-24 h. If the chat grows long, stop after part A4 is committed and recorded, and hand
  parts A5-A6 to a new chat with its own prompt file (CLAUDE.md "The next chats").

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/A-QUESTS-NPC-TALK.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, messages to the quest lanes, the reading list, then my three decisions and the pacing try-out while I'm here), then do parts A1 to A6 in order. Check every mapped fact against the code and the sources before you build on it, prove each bug with a test that fails on the old code, commit each part with its tests before the next, and agree every server window and shared file with the chats that hold them. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, the OTServBR
datapack with our overrides (`deploy/server-overrides/`, mirrored in `server/`), client 15.11: the Lunaris Client, the
one client we ship and fix (owner D104, 2026-10-14), with CipSoft's Standard Client kept only as a reference. Beta Sat 14 Nov, launch Sat 12 Dec 2026. The owner's words: stability, accuracy, quality,
player immersion, Tibia identity, "just like real tibia". The rules for every chat are in `CLAUDE.md`: read it first and
follow it. At every 🛑 ask the owner with AskUserQuestion: recommended option first, plain words.

This chat fixes how NPCs talk and how quests report progress, for every quest, and stops the same mistakes coming
back:

- **A1.** NPC answers in several parts arrive 0.3 s apart ("all at once"): pace them as real Tibia does.
- **A2.** The `{keyword}` highlights are missing from almost every line we wrote or copied: put them back, from
  CipSoft's own marks, and make the tools keep them.
- **A3.** "Your questlog has been updated.": make sure every quest sends it when its log changes, at the right
  moment.
- **A4.** The Curse Spreads (Grimvale Quest): the owner's two findings, then the whole quest verified the lane way.
- **A5.** Chat N1's two traps in the NPC library (`deploy/quest-chats/N1-NPC-TALK-FIXES.md`), done here because they
  change the same library and need the same regression.
- **A6.** The sweep and the checks that block the class: every quest of ours, the quest audit, BATCH-RULES, a lesson.

## At the start

1. Title your session "LunarisOT A: NPC talk, Quest Log, Curse Spreads". Read out the owner's open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, and add your row:
   - **files:** the NPC library (`data/npclib/npc_system/npc_handler.lua`, `keyword_handler.lua`, `modules.lua`, both
     copies), `data/libs/functions/quests.lua` (`Player.updateStorage`), the N3 tools (`tools/npc-audit/n3-*.php`) and
     specs (`deploy/n3/*.json`), the NPC files N3 regenerates (only those no other chat holds), the Grimvale files
     (`lib/quests/curse_spreads.lua`, `scripts/quests/grimvale/curse_spreads_*.lua`, `npc/milos.lua`,
     `npc/daniel_steelsoul.lua`, `npc/yoem.lua`), the quest audit's new checks (`tools/quest-audit/*`), your tests and
     runner rows, `deploy/quest-chats/BATCH-RULES.md` and `deploy/content-research/D-quest-design.md` (additions),
     your rows in LAUNCH-PLAN, PATCHES, LESSONS and the register;
   - **uses:** a server window for each regression (the full N3 regression is about 105 minutes), a bot only under
     `deploy/quest-chats/BATCH-RULES.md`.
3. **Messages first** (CLAUDE.md section 2, one topic each):
   - quest lane 1 (server 1; on 2026-10-14 its uncommitted work is Upper Roshamuul: `lib/quests/roshamuul*.lua`,
     `npc/dream_butterfly.lua`, `storages.lua`, `lib/quests/quest.lua`, `quest-regression.ps1`,
     `tools/quest-audit/baseline.tsv`, `setup/bot.php`) and quest lane 2 (server 2; Kilmaresh and Grave Danger; it
     added quest-audit checks in K9): the library change you plan, that it changes how every NPC paces its answers
     (their tests that wait for NPC lines may need a longer wait), the N3 regeneration (you skip their NPCs and send
     them the highlights to apply, or agree an order), the quest-audit files (agree who commits first; never commit
     a file with their unsaved lines, L08), and the server windows you need.
   - chats B and C (`README.md`): your row, and B's check of the keyword colours (B4) that you rely on.
   `git status` and `git log --since="6 hours ago"` on every file before you edit it.
4. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md`, then L09, L39, L40, L41, L47, L64 (NPC library and N3), L06, L10,
     L19, L25, L32, L48, L54, L59, L66, L67;
   - memory `tibia-quest-mechanics` (the research behind this prompt), `n3-dialogue-workflow`,
     `canary-engine-pitfalls` (its NPC entries), `quest-bot-testing`, `npc-audit-sources`, `quests-and-content-plan`,
     `ingame-text-style`, `delegated-decisions`, `chat-prompt-kickoff`, `tibiaot-project-basics`;
   - `deploy/quest-chats/BATCH-RULES.md` (you follow it for bot tests and records), `deploy/quest-chats/N1-NPC-TALK-FIXES.md`
     (part A5), `deploy/content-research/D-quest-design.md` sections 3-5;
   - `deploy/quests/the-curse-spreads.md` (the 2026-10-04 design, with D-CS1-D-CS18), its tests `deploy/tests/cs_lib.lua`,
     `cs1_start` to `cs7_startup`, `n3_curse_spreads.lua`, and the register's Grimvale row.
5. **🛑 Three decisions, then a try-out (about 15 minutes with the owner):**
   - **Pacing (A1):** no source gives CipSoft's delay between the parts of a long answer (research 2026-10-14:
     TibiaWiki, CipSoft and OTLand are silent). Recommended: let the owner try two or three settings on Daniel
     Steelsoul in the Lunaris Client (our only client, D104; CipSoft's is a reference only) (for example a fixed 2.0 s, a fixed 3.0 s, and one that grows with the part's length),
     then pick. Make the delay one setting in the library so the try-out needs no restart (`/reload npcs` or a GM
     command; check what reloads without a restart).
   - **Milos and the notes (A4):** the research found **no source saying Milos takes the notes; his later line points
     the player back to them** ("Just have a look at my notes. The required components are listed there.", TibiaWiki
     "Grimvale Quest/Spoiler"), and TibiaWiki BR gives "the curse spreads" (not "notes") as the word that brings that
     line. Verify this first (a video of the step, TibiaWiki BR, a second transcript). Then ask: keep the notes as
     real Tibia does (recommended if the sources hold), or take them as the owner expected.
   - **Which words to highlight (A2):** CipSoft's own marks where TibiaWiki records them (see A2), **plus** the owner's
     rule of 2026-10-14: every word that advances a mission or continues the talk is highlighted, even where TibiaWiki
     shows no mark (Milos' trigger word after the notes), marked as ours. Recommended: yes to both.

## A1. Paced answers

What the planning chat found (`deploy/server-overrides/data/npclib/npc_system/npc_handler.lua`, the same in `server/`):

- `:76` `talkDelay = 300` (ms), `:77` `talkDelayTimeForOutgoingMessages = 1` (s).
- `NpcHandler:say` (`:662-677`): a table goes to `doNPCTalkALot` (`:667-668`); a single string is sent after 1000 ms
  (`:676`). In `doNPCTalkALot` (`:624-657`) part i goes at `(i-1) * talkDelay + 1000` ms (`:653`,
  `TALKTYPE_PRIVATE_NP`): a five-part answer arrives at 1.0, 1.3, 1.6, 1.9 and 2.2 s.
- **A bug on the way:** a `delay` argument above 1 overwrites `self.talkDelay` for the whole handler, so every later
  player gets it (`:648-650`); `setMessage(..., delay)` does the same (`:348-349`).
- A new say cancels the queued parts (`:626-628`, `:671-675`); `StdModule.say` (`modules.lua:86-92`) passes no delay;
  N3 output (`tools/npc-audit/n3-apply.php` `parts()`/`luaText()` `:49-58`, emitted at `:157`, `:168-169`) and every
  quest library of ours (`npcHandler:say(TABLE, npc, creature)`) go through the same path. Only
  `npc/the_orc_king.lua:60` passes a delay.

Do: one library change (the owner's pacing, the per-call delay no longer leaking into the handler), both copies.
Tests: a library test that records when each part of a five-part answer is sent (the times, not the calls: memory
`canary-engine-pitfalls`, L64's note that tests see calls, not what the player gets); the farewell/walk-away cases
(L64); a second player talking to the same NPC meanwhile keeps his own pacing. Many tests wait a fixed time for an NPC
line (`qw_lib`, `n3_lib`, the quest libs' tests): find them (search `deploy/tests` for their waits) and make them wait
for the last part, or the regressions turn red for the wrong reason. A shared hot path (L09): the full N3 regression
(`quest-regression.ps1 -Only n3` or `npc-regression.ps1`), the NPC regression and the quest regression pass, the log
clean.

## A2. The highlights

What the planning chat found:

- **Our lines lack braces almost everywhere:** of 4,189 lines between `-- N3 BEGIN` and `END` in our NPC files, 35 have
  braces; `deploy/n3/*.json`: curse_spreads 0 of 9 texts, venore 0 of 250, isle_of_destiny 0 of 396; our quest
  libraries near 0 (`curse_spreads.lua` 0 of about 66 long strings, `milos.lua` 0). OTServBR's own NPC files have
  5,488 lines with braces, so the NPCs we never replaced are mostly fine.
- **The cause:** the N3 draft prefers s2ward's CipSoft transcripts (`n3-draft.php:14`, `:40`), which are client logs
  with the braces removed. CipSoft's own highlights survive on TibiaWiki: the research found them marked on
  `<NPC>/Transcripts` and spoiler pages, as `{{KW|word}}` by one reading and as bold `'''word'''` by another
  (`Template:Infobox_Transcript/Documentation`): check which (both may occur) and parse what is really there.
  TibiaWiki "Transcripts": a saved log shows them in braces, the NPCs channel in deep blue.
- **The clients already draw them:** colours (TibiaWiki "NPCs Channel") NPC text #5FF7F7, keywords #1F9FFE, clickable;
  the Lunaris Client's console does this, and chat B checks it against the Standard Client (B4).
- Braces are display only: the client strips them; the server's keyword matching never sees them (check
  `npc_handler.lua`'s message parsing once to be sure).

Do:
1. Teach the N3 tools to carry the highlights: the draft takes CipSoft's text from s2ward and the marked words from
   TibiaWiki for the same line (matched by text), and `n3-apply.php` writes `{word}`. A spec line whose TibiaWiki
   source marks words but whose text has none fails the build.
2. Add the owner's own highlights (decision 5, as confirmed): a word the same NPC answers that advances a mission or
   continues the talk, where TibiaWiki shows no mark, marked "ours" in the spec's source field.
3. Regenerate every N3 NPC (skip the ones another chat holds: send them the result), and put the highlights into our
   quest libraries' own lines the same way (TibiaWiki first, then the owner's rule).
4. Tests: the N3 tests compare whole texts, so they change with the highlights: regenerate them from the specs, and
   add a test that the client gets the braces (a recorded NPC packet through `setup/bot.php`, or GOD's real client).

## A3. "Your questlog has been updated."

What the planning chat found:

- Canary sends it from `Player.updateStorage` (`server/data/libs/functions/quests.lua:1282-1297`, through
  `playerOnStorageUpdate`, `player_storage.cpp:75-87`): at most once per dispatcher frame, only when the value
  changes, and only for a storage `Game.isQuestStorage` knows (`:919-940`: the quest's start key with exactly its
  `startStorageValue`, or a mission key inside its start..end).
- **Quest progress kept in KV never sends it:** `in_service_of_yalahar.lua:19`, `soul_war.lua:1489`,
  `the_ancient_tombs.lua:218`, `the_way_of_the_monk.lua:130` (the Almanac too, but D102 scratched our custom quest:
  leave it). `kilmaresh_fafnar.lua:54-60` sends it by hand.
- The Curse Spreads IS in the catalog (`catalog/054_grimvale_quest.lua:6-7`, `:30-39`; mission 54003, key 45164
  values 1-12) and `CS.setStage` changes send it. Yet the owner did not see it after accepting or finishing: find
  out why in a real client before you change anything (L10). One likely reason: the message goes out at once while
  the NPC's line comes a second or more later, so it lands BEFORE the answer and scrolls by; real Tibia shows it right
  after the NPC line that moved the mission (TibiaWiki spoilers, e.g. Bigfoot's Burden).
- No test or tool checks that a quest sends it (9 tests assert it: km2/3/4/7, rm1/2/5, gm5, vdt4; no cs test).

Do: reproduce with a real client (GOD's, or a bot with a packet watcher in `setup/bot.php`) on The Curse Spreads'
start, a middle step and its end. Then one fix in the library: the message goes after the NPC line that caused it
(when a quest storage changes during a talk, it waits for that answer's last part), and every quest that keeps its
progress in KV sends it too (a helper they call, or a mirror storage). Tests: the order (NPC line, then the message),
exactly one message per change, none for a rewrite of the same value, a KV quest's step.

## A4. The Curse Spreads, verified

The quest was built on 2026-10-04 by the game content chat, before the lane process (truth sheet, quest audit,
walkthrough test) existed; its bot tests check our design, not real Tibia.

- **The notes:** `curse_spreads.lua:303-312` checks `hasAllNotes` (`:229-236`), gives 27465 and 27464 and sets the
  brew stage; nothing is removed, by design (`the-curse-spreads.md:108`, D-CS8 `:361-363`), and `cs2_notes.lua:76-78`
  asserts the notes stay; the stage-2 Quest Log lists the notes by `getItemCount` (`:691-702`). Build what the owner
  decided (decision 5). If the notes are taken: remove them with the count and the return value checked BEFORE the
  stage moves (L45, L67), change the test, D-CS8 (a dated correction: the owner's words), and the log text. Check the
  trigger word too (TibiaWiki BR: "the curse spreads", not "notes") and match real Tibia.
- **The shadow bite plant:** TibiaWiki "Shadow_Bite_Plant" (27459): the Edron lycanthrope cave 33071,31925,9 and
  33068,31984,9, and the Edron Earth Elemental cave 33156,31715,9. Ours: 33070,31924,9, 33069,31986,9, 33122,31955,9
  (the design's note at `:66`; it called the fourth "not needed", `:405`). The plant's Action is by item id
  (`curse_spreads_items.lua:51-58`), so a placed plant works; `CS.startup()` (`curse_spreads.lua:649-678`, the
  `ensure(pos, id)` helper, run by `curse_spreads_places.lua:50-57`) is the place to add it. Check every position
  against the map (`tools/mapaudit` NEAR/DUMPBOX) and TibiaWiki (their coordinates can be a square off), and whether
  the third one (33122,31955,9) is CipSoft's. `cs3_brew.lua` tests only 33070,31924,9: test each plant.
- **The whole quest, the lane way** (BATCH-RULES "How to work on one quest"): a truth sheet
  `deploy/quests/truth/grimvale-quest.md` (TibiaWiki "Grimvale Quest" and "/Spoiler", the NPCs' transcripts, s2ward,
  TibiaWiki BR); compare every step, line, object, message and the Quest Log with it; Daniel's, Milos' and Yoem's lines
  paced and highlighted (A1, A2); the questlog message at every step (A3); the walkthrough test `cs8_full.lua` that
  was never written; the `cs` row of `quest-regression.ps1`; the register row VERIFIED only when it passes.

## A5. N1's two traps

Do chat N1's prompt (`deploy/quest-chats/N1-NPC-TALK-FIXES.md`) here, in full, after A1-A4: a refused greeting that
still starts the talk (19 upstream NPCs), a keyword's yes/no question that stays open past the quest's own question
(30 NPCs), the stray Yaman. Its own tests and rules apply. One adversarial review can cover the whole library diff
(A1, A3, A5) before its commit if you commit them together; otherwise one per commit.

## A6. The sweep and the checks that block the class

The owner's playtest found what our bot tests passed. Make the class impossible, not just these cases:

1. **The quest audit** (`tools/quest-audit`, agree the files with the lanes first): new checks, each with a test in
   `tools-suite.ps1`:
   - `pitfall-npc-no-highlight`: an NPC answer of ours with no `{}` that names a word the same NPC answers;
   - `pitfall-handin-kept`: quest code that checks the player's items (`getItemCount`, a has-all helper) and moves a
     stage or gives a reward with no `removeItem` of them in that path (an allow-list with the truth sheet's reason,
     such as Milos' notes if they stay);
   - `pitfall-kv-progress-no-log`: Quest Log progress kept in KV with no questlog message;
   - any other class you met on the way.
   Run them over every quest; fix what they flag in files no chat holds, send the rest to the holder as findings.
2. **Our quests built before the lane process** (2026-10-04 and earlier: Ravenous Madness, the Goblin Merchant, the
   Venore Daily Tasks, the Isle of Destiny, An Ancient Feud): run the new checks and the A1-A3 fixes over them; record
   what is left per quest in the register and the tracker, and name the follow-up chats that should verify each the
   lane way (model, effort, prompt: CLAUDE.md "The next chats").
3. **The rules:** the "before calling a quest done" checks (memory `tibia-quest-mechanics`) into
   `deploy/quest-chats/BATCH-RULES.md` and `deploy/QUALITY-STANDARDS.md`, with the facts you verified added to
   `deploy/content-research/D-quest-design.md` (the pacing chosen, where the highlights come from).
4. **The lesson** (`deploy/LESSONS.md`, CLAUDE.md section 6): quests passed bot tests that checked our design rather
   than real Tibia (the notes, the fourth plant judged "not needed"), and our dialogue source dropped the highlights;
   what blocks each now; the sweep. Update memory `tibia-quest-mechanics` with what turned out different.

## Testing and the definition of done

- Every fix has a test that fails on the old code and passes on the new (CLAUDE.md 4: copy aside, `git checkout HEAD
  -- <file>`, run, put back, `git diff --stat`), in a runner in the same commit.
- The NPC library is a shared hot path: the full N3 regression, the NPC regression and the quest regression pass, and
  the Canary log from your start mark has no new `[error]` (L06, L09). Measure the library's cost once (a long answer
  makes no queries; count the events).
- Critical class (quest progress, items): an adversarial review subagent with CLAUDE.md section 3 and the diff, asked
  to break it (a player who says bye mid-answer, two players at one NPC, a relog mid-answer, a full backpack at the
  hand-in, a crash between the item and the stage), before each commit of A1, A3, A4 and A5.
- Static checks: `luajit -bl` on every changed Lua file, `php -l` on the tools, `tools\php\php.exe
  tools\storage-check.php` = 0, `tools\quest-audit\quest-audit.php` "0 new problems" (after your new checks, the
  baseline updated only with your own lines).
- Both datapack copies in each commit; PATCHES rows.
- Only free sources: TibiaWiki through its API (memory `npc-audit-sources`), the browser pane, raw GitHub. No
  Firecrawl or other paid tool without the owner's OK on a quote (CLAUDE.md "Paid tools").
- Records: the register (Grimvale), the tracker (your chat's row and "Findings (A: NPC talk, Quest Log, Curse
  Spreads)", N1's findings marked fixed where they stand with your commit and test, an Owner to-do to play The Curse
  Spreads again and confirm "ours" lines), `deploy/QUESTS-PLAYTEST.md` (how to try it), `tools\php\php.exe
  tools\records-check.php` before and after, the session log, your board row to "Finished", and the chats whose files
  you touched told.
- **The next chats** (CLAUDE.md section 2, owner 2026-10-14): end by telling the owner which chats should follow (the
  verification of the older quests, anything left), each with its model (Opus 5.5 or Fable 5.1), effort, a prompt file
  and a kickoff, and what can run side by side.
