# Prompt V1: Ravenous Madness, the Goblin Merchant and the Venore Daily Tasks, verified the lane way

Written 2026-10-15 by playtest chat A (`deploy/playtest-fixes/A-QUESTS-NPC-TALK.md`, part A6, item 2). These three
quests were built on 2026-10-04 by the game content chat, before the lane process (a truth sheet, the quest audit, a
walkthrough against real Tibia) existed, and their bot tests check our own design. The owner's playtest of 2026-10-14
showed that such tests pass while the quest is wrong: The Curse Spreads, built the same day, kept items it should not,
lacked a plant and had totems no client could cleanse (tracker "Findings (the owner's playtest, 2026-10-14)", item
(12)). Chat A's parts A1-A3 fixed the shared side for every quest (the pace of NPC answers, the `{keyword}` highlights,
the questlog message after the NPC's line), and its A6 sweep found nothing more in these quests' files with the new
audit checks. What is left is the comparison with real Tibia, as chat A did it for The Curse Spreads
(`deploy/quests/truth/grimvale-quest.md`, `deploy/tests/cs8_full.lua`). Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort: the lane process is a known plan, step by step; quest progress and
  rewards are Critical class, so each commit that moves them gets an adversarial review (CLAUDE.md section 5).
- **Order:** after playtest chat A's commits. It can run beside V2 and N2 (each on its own quests or files, and its own
  server: book server 1 or 2 by message); rerun your rows after N2's library commit.
- **Owner:** answers where real Tibia is unclear or our design differs from it, one question at a time.
- **Estimated work:** about 8-12 h.

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/V1-VERIFY-RM-GM-VDT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the board, the reading list), then verify the three quests in its order the lane way (deploy/quest-chats/BATCH-RULES.md "How to work on one quest"): a truth sheet first, then each fix with a test that fails on the old code. Quality over speed: a quest is VERIFIED only when its walkthrough against the truth sheet passes.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), a Tibia 15.11 server (Canary v3.6.1, the OTServBR
datapack, our own fixes). **This chat checks three quests built on 2026-10-04 against real Tibia, the lane way**, and
fixes what differs. A player meets these quests early (Thais and Venore), so they decide a first impression.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. Name the session "LunarisOT V1 Ravenous Madness, Goblin Merchant, Venore Daily Tasks verified"; run `ListAgents`;
   read `deploy/TEAM-BOARD.md`; add your row (the three quests' files, your server and times); message the chats whose
   files or servers you touch (the quest lanes, N2 if it runs).
3. Read: `CLAUDE.md`; `deploy/quest-chats/BATCH-RULES.md` (with playtest chat A's additions to "Test like a player");
   `deploy/LESSONS.md` (L66, L76, L80); memories `tibia-quest-mechanics` (the "before calling a quest done" checks and
   "what turned out different"), `quest-bot-testing`, `n3-dialogue-workflow`, `npc-audit-sources`; the example of a
   finished verification: `deploy/quests/truth/grimvale-quest.md`, `deploy/tests/cs8_full.lua`, `cs9_symbol_*.lua`,
   `pa4_cs_logic.php`.

## The quests, in this order

1. **Ravenous Madness** (Tibia Tales; Hector the Mentor, Thais). Register: LIKELY OK, "minor open: the brass-shod
   chests and the scholar's remains have no item name" (finding (6) of the game content chat's row). Our design:
   `deploy/quests/ravenous-madness.md`; tests `rm1_hector` to `rm7_full` (row `rm`; `rm7_full` is the walkthrough);
   Benjamin's lines got TibiaWiki's marks in part A2.
2. **The Goblin Merchant** (Rafzan, east of Venore; six missions). Register: LIKELY OK, "to check in game: a loose
   bottle with rat urine at 33055,32348,10" (finding (10)). Our design: `deploy/quests/goblin-merchant.md`; tests
   `gm1_rafzan` to `gm6_daily` (row `gm`; no walkthrough yet: write one).
3. **The Venore Daily Tasks** (Norman the Foreman; four missions). Register: LIKELY OK, "minor open: the little corym
   charlatan's corpse and melee" (finding (4), D30). Our design: `deploy/quests/norman-the-foreman.md`; tests
   `vdt1_norman` to `vdt5_daily` (row `vdt`; no walkthrough yet: write one); one library line got TibiaWiki's marks
   in part A2.

For each quest:
1. **A truth sheet** (`deploy/quests/truth/<slug>.md`, from `TEMPLATE.md`): TibiaWiki's quest page and spoiler, every
   NPC's transcripts (through the API: memory `npc-audit-sources`), TibiaWiki BR as a second opinion, s2ward's
   transcripts; every step, line, object, message, reward and Quest Log text, at 15.11.
2. **Compare our code with it**, line by line and object by object (each square with `tools/mapaudit`); fix the
   smallest correct change; each fix with a test that fails on the old code.
3. **The walkthrough** `deploy/tests/<prefix>_full.lua` against the truth sheet: the stage, the Quest Log text and
   "Your questlog has been updated." counted at every step (`cs8_full`'s `marked` / `once`), one use by a real client
   for every quest item used "on" something (`cs9_symbol_*`), and the money and items in an NPC's talk in
   `pa5_npc_files.php`'s way (a bot cannot safely carry the gold).
4. **The quest audit** says "0 new problems"; the register row VERIFIED only when the walkthrough passes; the playtest
   guide (`deploy/QUESTS-PLAYTEST.md`) says what changed.

## Testing and the definition of done

- Every fix has a test that fails on the old code, in a runner (`quest-regression.ps1`'s row, `tools-suite.ps1` for
  LuaJIT tests), in the same commit; the quest's row and the area's regressions pass, and the Canary log from your
  start mark has no new error.
- An adversarial review before each commit that moves progress, items or rewards.
- Records: the truth sheets, the register rows, PATCHES rows, a findings row for what is left (owner and severity), the
  session log, the board row moved to Finished, and the next chats (CLAUDE.md "The next chats").
