# Prompt V2: the Isle of Destiny route (Child of Destiny) and An Ancient Feud, verified the lane way

Written 2026-10-15 by playtest chat A (`deploy/playtest-fixes/A-QUESTS-NPC-TALK.md`, part A6, item 2). Both quests
were built on 2026-10-04 by the game content chat, before the lane process (a truth sheet, the quest audit, a
walkthrough against real Tibia) existed, and their bot tests check our own design. The owner's playtest of 2026-10-14
showed that such tests pass while the quest is wrong (The Curse Spreads, the other half of the Grimvale Quest: tracker
"Findings (the owner's playtest, 2026-10-14)", item (12)). Chat A's parts A1-A3 fixed the shared side for every quest
(the pace, the `{keyword}` highlights, the questlog message after the NPC's line); its A6 sweep found nothing more in
these quests' files with the new audit checks. What is left is the comparison with real Tibia, as chat A did it for
The Curse Spreads (`deploy/quests/truth/grimvale-quest.md`, `deploy/tests/cs8_full.lua`). Everything below the line is
the prompt.

- **Model and effort:** Opus 5.5, **extra** effort: the lane process is a known plan; quest progress and rewards are
  Critical class, so each commit that moves them gets an adversarial review (CLAUDE.md section 5).
- **Order:** after playtest chat A's commits. It can run beside V1 and N2 (each on its own quests or files, and its own
  server: book server 1 or 2 by message); rerun your rows after N2's library commit.
- **Owner:** answers where real Tibia is unclear or our design differs from it, one question at a time.
- **Estimated work:** about 8-12 h.

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/V2-VERIFY-IOD-AF.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the board, the reading list), then verify the two quests in its order the lane way (deploy/quest-chats/BATCH-RULES.md "How to work on one quest"): a truth sheet first, then each fix with a test that fails on the old code. Quality over speed: a quest is VERIFIED only when its walkthrough against the truth sheet passes.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), a Tibia 15.11 server (Canary v3.6.1, the OTServBR
datapack, our own fixes). **This chat checks two quests built on 2026-10-04 against real Tibia, the lane way**, and
fixes what differs: the route every new Rookgaard character takes to its vocation, and the first mission of the
Grimvale Quest.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. Name the session "LunarisOT V2 Isle of Destiny and An Ancient Feud verified"; run `ListAgents`; read
   `deploy/TEAM-BOARD.md`; add your row (the two quests' files, your server and times); message the chats whose files
   or servers you touch (the quest lanes, N2 if it runs).
3. Read: `CLAUDE.md`; `deploy/quest-chats/BATCH-RULES.md` (with playtest chat A's additions to "Test like a player");
   `deploy/LESSONS.md` (L66, L76, L80); memories `tibia-quest-mechanics` (the "before calling a quest done" checks and
   "what turned out different"), `quest-bot-testing`, `n3-dialogue-workflow`, `npc-audit-sources`; the example of a
   finished verification: `deploy/quests/truth/grimvale-quest.md` (the Grimvale Quest's sheet: An Ancient Feud is its
   other mission), `deploy/tests/cs8_full.lua`, `cs9_symbol_*.lua`, `pa4_cs_logic.php`.

## The quests, in this order

1. **Child of Destiny, the Isle of Destiny route** (Rookgaard: the Oracle, the island's masters and its gate; two
   missions). Register: LIKELY OK. Our design: `deploy/quests/isle-of-destiny.md`; code
   `lib/quests/child_of_destiny.lua`, `lib/others/isle_of_destiny.lua` and their NPCs; tests `iod1_oracle` to
   `iod9_full` (row `iod`). Five of its library lines got TibiaWiki's marks in part A2; the Oracle refuses players below
   level 8 and from level 10 (`pa5_npc_files` checks her refusal starts no talk since part A5).
2. **An Ancient Feud** (the Grimvale Quest's first mission: Domizian, Rhargu, the Lion's Rock). Register: the Grimvale
   row, PARTIAL (The Curse Spreads VERIFIED by chat A; this mission not yet). Our design and its tests: `af1_start` to
   `af13_stump` and `af8_full` (row `af`). Known today: `af1_start` fails on Domizian's look (finding (3) of C3's row)
   and `af3_rhargu` on two stray casks Bot Tester 1 holds (tracker "Findings (A: NPC talk, Quest Log, Curse Spreads)",
   (19)): settle both first.

For each quest:
1. **A truth sheet** (`deploy/quests/truth/<slug>.md`, from `TEMPLATE.md`; for An Ancient Feud, a section in
   `grimvale-quest.md`): TibiaWiki's quest page and spoiler, every NPC's transcripts (through the API: memory
   `npc-audit-sources`), TibiaWiki BR as a second opinion, s2ward's transcripts; every step, line, object, message,
   reward and Quest Log text, at 15.11.
2. **Compare our code with it**, line by line and object by object (each square with `tools/mapaudit`); fix the
   smallest correct change; each fix with a test that fails on the old code.
3. **The walkthrough** against the truth sheet: the stage, the Quest Log text and "Your questlog has been updated."
   counted at every step (`cs8_full`'s `marked` / `once`), one use by a real client for every quest item used "on"
   something (`cs9_symbol_*`), and the money and items in an NPC's talk in `pa5_npc_files.php`'s way.
4. **The quest audit** says "0 new problems"; the register row VERIFIED only when the walkthrough passes (the Grimvale
   row stays PARTIAL while Paradise Lost is not built); the playtest guide (`deploy/QUESTS-PLAYTEST.md`) says what
   changed.

## Testing and the definition of done

- Every fix has a test that fails on the old code, in a runner (`quest-regression.ps1`'s row, `tools-suite.ps1` for
  LuaJIT tests), in the same commit; the quest's row and the area's regressions pass, and the Canary log from your
  start mark has no new error.
- An adversarial review before each commit that moves progress, items or rewards.
- Records: the truth sheets, the register rows, PATCHES rows, a findings row for what is left (owner and severity), the
  session log, the board row moved to Finished, and the next chats (CLAUDE.md "The next chats").

## Added 2026-10-15 by the quality backlog chat

`child_of_destiny_events.lua:18` (yours) reads `ChildOfDestiny.TOWN` straight in its login event: a Lua error there
refuses every login (finding (121), lesson L70). Guard it as aee6d383 guarded the Almanac's and The Way of the Monk's
(look the library up when the event runs, `if cod and cod.TOWN and ...`, or `pcall`), then take its row out of
`tools/quest-audit/baseline.tsv` (`pitfall-login-unguarded`): the audit then blocks a new case.

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings (overnight chat, quest designs, 2026-10-04)` (2): Isle of Destiny leftovers: Party Skeletons hit harder, sword 17109 has no `weaponType`, no PZ/bank limit on the Isle.
- `Findings (Lion Sanctum follow-up chat)` (11): An Ancient Feud kill tests and `p3_moon_hunts` keep the shielding tries and proficiency they give; R2 takes a part (the tracker says which).
- `Findings (C4 Phase Regalia chat, 2026-10-07)` (13): `af11_boss_kill` gives Bot Tester 1 the kill's proficiency (low).
- `Findings (C3 Almanac build chat, 2026-10-05/06)` (9): kill tests leak weapon proficiency (`af8_full`, `gm5_kills`, `vdt4_sabotage` ...); R2 takes a part (the tracker says which).
- `Findings (P0-G Roshamuul repair, quest lane 1, 2026-10-07/08)` (102): older tests raise Bot Tester 1's proficiency (af4, vdt4, cs3, dp1, dp3) (Low); R2 takes a part (the tracker says which).

## Added 2026-10-21 by the cloud steward for T2

- **(20) Grimvale's teleport-out before the map reload never runs** (cloud T2-14, upstream; the tracker's Phase 6 row
  "Findings (cloud T2, 2026-10-21)"): `lib/quests/grimvale.lua` 105, `addEvent(teleportPlayer, 1, 60 * 1000,
  spec:getId(), oldpos)` calls `teleportPlayer(60000, id)` after 1 ms (`Player(60000)` is nil), for monsters too, with
  `oldpos` a module global: on Feroxa's nights the area's items are removed and the map reloaded with players standing
  there. Real Tibia's behaviour first (TibiaWiki), then e.g. `if spec:isPlayer() then addEvent(teleportPlayer, 60 *
  1000, spec:getId(), spec:getPosition()) end`. Low.
