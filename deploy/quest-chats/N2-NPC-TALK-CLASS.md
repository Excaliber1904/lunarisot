# Prompt N2: NPC code that answers players who never greeted, and the other talk traps A5's reviews found

Written 2026-10-15 by playtest chat A (`deploy/playtest-fixes/A-QUESTS-NPC-TALK.md`, part A5: chat N1's two traps,
fixed in the NPC library in e31e9e1b). A5's two adversarial reviews and the quest audit's new checks found the next
layer: NPC code of its own that answers anyone near the NPC, questions that survive the words that should close them,
and aliases without their answers. The cases are in `deploy/LAUNCH-PLAN.md`, the row "Findings (A: NPC talk, Quest Log,
Curse Spreads)", findings (1)-(13) and (15), and in the quest audit's baseline (checks
`pitfall-npc-no-talk-check`, `pitfall-alias-before-answers`). Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. It moves money and quest progress in many NPCs (Critical class:
  King Tibianus' 500,000,000-gold donation is reachable after a keyword; Lynda's wedding takes rings and outfits) and
  may change the shared NPC library again (a hot path: every NPC).
- **Order:** after playtest chat A's A5 commit (e31e9e1b: the library's greeting and question changes). Before the
  beta.
- **Side by side:** it changes `data/npclib/npc_system/` and up to ~50 NPC files. Book server 1 or 2 for the NPC and
  quest regressions (about 4 h and 6.5 h, or split across both servers); tell every chat that runs NPC tests before a
  restart (L09). The quest verification chats V1 and V2 can run beside it if they keep to their own quests' files.
- **Owner:** nothing expected; a line with no source is "ours, to confirm".
- **Estimated work:** about 8-12 h.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/N2-NPC-TALK-CLASS.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the board, the reading list), then work through its parts in order, proving each bug with a test that fails on the old code before the fix. Quality over speed: nothing is done until its test passes and the regressions are green.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), a Tibia 15.11 server (Canary v3.6.1, the OTServBR
datapack, our own fixes). **This chat closes the talk traps that are left after chat A's A5**: NPC code that answers a
player who never greeted the NPC (or whom it refused), questions that stay open through words that should close them,
and aliases that ask a question without its answers. An NPC conversation gates gold, items and quest progress: treat
every change as Critical class (CLAUDE.md section 5: an adversarial review before each commit).

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. Name the session "LunarisOT N2 NPC talk class"; run `ListAgents`; read `deploy/TEAM-BOARD.md`; add your row (the
   NPC library, the NPC files, the servers and times); message the chats whose NPCs or tests you touch.
3. Read: `CLAUDE.md`; `deploy/quest-chats/BATCH-RULES.md`; `deploy/LESSONS.md` (L09, L80);
   memories `canary-engine-pitfalls` (the NPC library entries), `quest-bot-testing`, `n3-dialogue-workflow`;
   `server/data/npclib/npc_system/npc_handler.lua` (greet, onSay and its reset, forgetPlayer), `keyword_handler.lua`
   (processMessage: an answered node's parent is searched once more), `modules.lua` (StdModule.say's onlyFocus and
   reset); chat A's tests `deploy/tests/pa5_npc_traps.php`, `pa5_npc_files.php` (the real NPC files in LuaJIT, money
   without a bot), `pa5_greet_gates.lua`; the findings named above.

## Part 1: own code that answers players who never greeted

The library runs the keywords and then the message callback (CALLBACK_MESSAGE_DEFAULT) for a player in no talk.
StdModule's handlers check the talk; an NPC's own callback or keyword handler must too. The quest audit's
`pitfall-npc-no-talk-check` lists them (45 in its baseline on 2026-10-15): Captain Waverider's paid passage ("peg leg",
"yes": gold from the bank and a teleport), Lynda's six wedding handlers, Armenius' "cookie", Costello, Julius, one-eyed
Joe (a Lua error: a nil topic compared with `< 1`), ...

1. Decide one fix and prove it on the cases: a library guard (the message callback and own handlers run only in a
   talk, with an opt-out for NPCs that greet in their own code: a password, "hi <name>") or a per-file check. The
   guard is safer; sweep first for every NPC whose own code must answer without a talk.
2. Test each NPC with money or progress in `pa5_npc_files.php`'s way (a player who never greeted: the words at once;
   nothing moves), and the opt-out NPCs still greet.
3. The baseline lines go when fixed (`quest-audit.php --write-baseline`).

## Part 2: questions that survive the words that should close them

- (2) an NPC's own topic stays open through a word a keyword answers: King Tibianus "armor" (topic 3, the
  500,000,000-gold donation), then "job", then "yes" donates. Decide: reset the topic when a keyword answers (sweep for
  flows that keep a topic across a keyword first), or per NPC.
- (3) an answered question's answers stay reachable for one line (the parent search): a "no" without `reset = true`
  leaves the question's "yes" open. Sweep the question nodes whose "yes" moves money, items or progress.
- (7) Lynda: since A5 "who would you like to marry?" closes after the first answer; with (10) her wedding code
  (node children shared per call, the argument order), against CipSoft's transcript.

## Part 3: aliases, keyword lists and the small ones

- (4) aliases made before their node's answers (`pitfall-alias-before-answers`: lily, vascalir; Tom's fixed in A5).
- (11) keyword lists meant as "or" (`{ "job", "disturbing" }` needs both words): sweep against CipSoft's transcripts.
- (5) A Restless Soul's "Uhhhh..." is never said; (8) Captain Dreadnought and a city's name after her two
  "which city" questions; (9) Vascalir's mission reminders start no talk since A5 (find CipSoft's behaviour);
  (12), (13) the tutorial's Carlos and Santiago gaps (Low: new characters start in a city); (10) Charles' travel menu,
  the callbacks registered under undefined names; (6) StdModule.say with `reset = true` says its text twice (a test
  hook sees two); (15) Yoem's trade window text marks {type}, which he does not answer.

## Testing and the definition of done

- Every fix has a test that fails on the old code, in a runner (tools-suite for LuaJIT tests, npc-regression or the
  quest regression for live ones), in the same commit.
- The NPC library is a shared hot path: the NPC regression and the quest regression pass, and the Canary log from the
  start mark has no new error (L06, L09).
- Critical class: an adversarial review subagent before each commit (a player who never greeted, two players, a
  relog, a word between the question and its answer, two NPCs of one kind in sight).
- The quest audit: "0 new problems", its baseline lines removed as you fix them.
- Records: PATCHES rows, the findings struck where they stand (keep their text, add "fixed by N2 in <commit>, test
  <name>, <date>"), a lesson if something new turned up, the session log, the board row to Finished, and the next
  chats (CLAUDE.md "The next chats").

## Added 2026-10-16 by the second quality backlog chat

The second quality backlog chat could not reach you (you were not running) and left these in your files for you, in
`deploy/LAUNCH-PLAN.md` "Findings (the second quality backlog chat, 2026-10-15)":

- (4): **the cup of molten gold never cools down** (`npc/a_sweaty_cyclops.lua` 252): items.xml gives it 10 hours and
  `decayTo` 0, the client's appearances mark it clockexpire, TibiaWiki says "It will last for 10 hours after
  creation", and Canary starts no decay for `player:addItem`. Fix: `local cup = player:addItem(12804, 1); if cup then
  cup:decay() end`, with a LuaJIT test like `deploy/tests/qb2_decay_starts.lua` (its stand-in follows
  `Item::canDecay`).
- (5): **Maeryn offers no monk choice** (`npc/maeryn.lua` 64-73): the monk's enchanted werewolf helmet 50191 (TibiaWiki
  "Enchanted Werewolf Helmet (Fist)", 15.00) cannot be had. Maeryn's monk line from TibiaWiki or s2ward first; then the
  value she sets goes into `moonlight_crystals.lua`'s table (50191, the resting helmet: items.xml has its equip event
  since 02c850e2).

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings (overnight chat, quest designs, 2026-10-04)` (1): Inigo answers "rookgaard" with nothing for level 10+ (CipSoft has a line) (minor).
- `Findings (overnight chat, quest designs, 2026-10-04)` (9): `n3_lib` parks Bot Tester 1 beside NPCs among monsters.
- `Findings (P0-C1 Djinn factions + Friends and Traders, quest lane 1, 2026-10-07)` (70): Yaman's and Haroun's extraction trades: no permission check, worn items first (Medium).
- `Findings (P0-C2 Rashid, Postman, Paw and Fur, quest lane 2, 2026-10-07)` (94): Elgar's and Murim's trade windows sell nothing (Medium).
- `Findings (P0-C2 Rashid, Postman, Paw and Fur, quest lane 2, 2026-10-07)` (95): The Postman Missions' leftover hints and topics (Low).
- `Findings (P0-G Roshamuul repair, quest lane 1, 2026-10-07/08)` (106): 323 NPCs' transcripts sit in s2ward sub-folders (Low).
- `Findings (P0-F Kilmaresh + Grave Danger, quest lane 2, 2026-10-08 to 2026-10-14)` (111): Gail greets with OTServBR's template; the frayed plants (Low).
- `Findings (P0-F Kilmaresh + Grave Danger, quest lane 2, 2026-10-08 to 2026-10-14)` (139): Issavi's sheep rule is not checked (Low).

## Added 2026-10-16 by chat G (NPC talk at once)

- **(4) Seven NPC lines still join CipSoft's messages with no transcript to split them by:** the quest audit's
  `pitfall-joined-parts` (chat G, G2) keeps them in its baseline: `lib/quests/almanac.lua` ("The slip and both
  pieces..."), `roshamuul_lines.lua` ("Ah, ah! ... I ca..."), `venore_daily_tasks.lua` ("Well, look wh..."),
  `npc/a_confused_frog.lua`, `bozo.lua` ("Uh, oh! ... I am seeing stars!"), `inigo.lua` (Woblin) and
  `servant_sentry.lua`. When a transcript shows CipSoft's messages (TibiaWiki's `<NPC>/Transcripts`, s2ward's
  `data/npcs/text`), split the line into a table of parts and take its baseline row out.
