# LAUNCH-PLAN.md: every quest statement, split per quest

Source: `C:\Users\svega\TibiaOT\deploy\LAUNCH-PLAN.md`, 578 lines, 335,087 characters. Read in full on 2026-10-04: all 578 lines, printed in 13 PowerShell chunks, plus the Select-String passes listed under "Search coverage". This is a snapshot of the tracker on that date (git tree clean, branch main). Nothing under `C:\Users\svega\TibiaOT` was changed.

Line format: `- <quest> | <LAUNCH-PLAN section, line, row/item id> | <fact type> | <summary>`.
Status tags at the start of each summary:
- `[DONE]` or `[FIXED]`: the tracker records the item as finished.
- `[OPEN]`: the tracker records it as still to do.
- `[TO CONFIRM]`: decided for the owner and waiting for the owner's confirmation.
- `[DECIDED]`: an owner decision is recorded.
- `[ACCEPTED]`: known and kept on purpose.
- `[UNKNOWN]`: the tracker does not say.
- `[STALE]`: overtaken by a later line in the tracker.

Section map (line ranges):
- Header and "Current phase": 1-17
- Owner to-do: 19-44
- Decisions: 46-130
- Blocked: 132-146
- Phase 0: 148-170
- Phase 1: 172-211
- Phase 2: 212-266
- Phase 3: 268-339
- NPC completeness (inside Phase 3): 340-360
- Owner requests before the next phase: 362-372
- Chat 5: 374-390
- Lion Sanctum chat: 392-417
- Phase 4: 419-462
- Phase 5: 464-503
- Phase 6: 505-519
- Phase 7: 521-529
- Phase 8: 531-535
- Session log: 537-578

**Status across all quests (the N4 row, L357).** N4 reads "todo (the Lion Sanctum's: done 2026-10-02; six designs ready to build, overnight chat 2026-10-04)".
- **Built:** An Ancient Feud is the only new quest built so far.
- **Designed, not built:** Ravenous Madness, Isle of Destiny / Child of Destiny, Goblin Merchant, Venore Daily Tasks and The Curse Spreads. Their designs are in `deploy/quests/`. The tracker has no build row for any of them yet.
- **What the game content chat has done:** it was started on 2026-10-04 (session log L541). So far the tracker records two results from it: the Inigo fix and the first round of decisions (D-RM, D-IoD, D-GM, D-VD, D-CS). The builds follow per the order in L541.

---

## An Ancient Feud (Grimvale Quest) / the Lion Sanctum

- An Ancient Feud | Header "Current phase" L8 | NOTE | [DONE] Lion Sanctum chat (2026-10-02, owner asleep, delegated): built and tested from Daniel's "lion" to Domizian's reward, in 8 steps (tests `af1`-`af9`). The Lion Sanctum opens. The datapack half of the first upstream round was done in the same chat (#4034, #4133).
- An Ancient Feud | Header L8 | OWNER-DECISION | [DECIDED] The owner confirmed D40, the 9 lines we wrote and the Quest Log texts on 2026-10-02.
- An Ancient Feud | Header L8 | NOTE | [DONE] The Lion Sanctum follow-up chat (2026-10-02) finished findings (1)-(4) and (6): the level guard, the 20 h beasts, the stump, Domizian's look and Daniel's topics. It also wrote the playtest guide.
- An Ancient Feud | Owner to-do L27 | OWNER-TODO | [OPEN] "Playtest An Ancient Feud with `deploy/LION-SANCTUM-PLAYTEST.md`, then say how to proceed". Source: Lion Sanctum follow-up chat, 2026-10-02 (kept open).
- An Ancient Feud | Decisions D38 L86 | OWNER-DECISION | [DONE] The Lion Sanctum (An Ancient Feud) got its own chat, prompt `deploy/LION-SANCTUM-CHAT-PROMPT.md` (owner, chat 5, 2026-10-01).
- An Ancient Feud | Decisions D40 L88 | OWNER-DECISION | [DECIDED] Built as real Tibia's quest. Where no source says what happens, the safe choice was taken. Details and reasons in `deploy/LION-SANCTUM-DESIGN.md` (D-AF1..D-AF20). Decided for the owner (delegated 2026-10-01); the owner confirmed all of it and our lines on 2026-10-02.
- An Ancient Feud | D40 L88, D-AF1 | DESIGN | [DONE] The blood-stained pagoda is missing on our map. It is created from Lua at startup.
- An Ancient Feud | D40 L88, D-AF2 | DESIGN | [DONE] Short messages of ours where no source has one: the three places, boiling the egg, petals at the wrong place, the statue twice.
- An Ancient Feud | D40 L88, D-AF3 | DESIGN | [DONE] Lines:
  - Rhargu's "yes" without all the food: written by us.
  - Her "lost torch": written by us.
  - "lost cask" and "lost lion ring": reuse CipSoft's own lines.
- An Ancient Feud | D40 L88, D-AF4 | DESIGN | [DONE] Between steps, the NPCs repeat the current step's line.
- An Ancient Feud | D40 L88, D-AF5 | DESIGN | [DONE] The four beasts always drop their item for a participant who is on that step. Everyone else keeps the normal 3.9-8.2% chance.
- An Ancient Feud | D40 L88, D-AF6 | DESIGN | [DONE] The statue takes the four items together.
- An Ancient Feud | D40 L88, D-AF7 | DESIGN | [DONE, later changed] Looks:
  - Domizian: a Citizen in white and red. Later changed to the Sun Priest with its first addon (follow-up chat, L414/L416 (4)).
  - Rhargu: a werehyaena.
  - Heliodor: a werelion.
  - A Skull: invisible.
- An Ancient Feud | D40 L88, D-AF8 | DESIGN | [DONE] CipSoft's "und" is written "and".
- An Ancient Feud | D40 L88, D-AF9 | DESIGN | [DONE] The Quest Log entry is "Grimvale Quest", with the missions "An Ancient Feud" and "Rhargu's Demand". The texts are ours.
- An Ancient Feud | D40 L88, D-AF10 | DESIGN | [DONE] The phrase opens the door for good from Domizian's ritual on. It must be said in normal chat within 2 squares.
- An Ancient Feud | D40 L88, D-AF11 | DESIGN | [DONE] Kills count from Daniel's "yes".
- An Ancient Feud | D40 L88, D-AF12 | DESIGN | [DONE] Three door keys.
- An Ancient Feud | D40 L88, D-AF13 | DESIGN | [DONE] The column needs the worn ring only during the quest.
- An Ancient Feud | D40 L88, D-AF14 | DESIGN | [DONE] Domizian trades only after the quest.
- An Ancient Feud | D40 L88, D-AF15 | DESIGN | [STALE] No "stump" with 5 lion's manes: TibiaWiki only names its place. Later overridden: the stump was built our way (L414 (5), L416 (3)).
- An Ancient Feud | D40 L88, D-AF16 | DESIGN | [DONE] The goblin zombie cask animates.
- An Ancient Feud | D40 L88, D-AF17 | DESIGN | [DONE] "special" and "therianthropes" work at any time.
- An Ancient Feud | D40 L88, D-AF18 | DESIGN | [DONE] A Skull's EN lines.
- An Ancient Feud | D40 L88, D-AF19 | DESIGN | [DONE] CipSoft's keywords plus TibiaWiki's.
- An Ancient Feud | D40 L88, D-AF20 | DESIGN | [DONE] Domizian's ring speech as CipSoft's file has it, without TibiaWiki BR's extra warning line.
- An Ancient Feud | D40 L88 | OWNER-DECISION | [DONE] 9 lines written by us (the table in the design) and the Quest Log texts (also ours). Approved by the owner 2026-10-02 (L415).
- An Ancient Feud | Phase 3 "Findings to address later (chat 4)" L315 (3) | BUG-FIXED | [DONE] Before the Lion Sanctum chat, An Ancient Feud's NPCs (Domizian, Rhargu, Heliodor) were missing. So `GrimvaleQuest.AncientFeudDoors` and `GrimvaleQuest.AncientFeudShortcut` were never set, and only 1 of 100 werelion spawns was reachable. Now built (2026-10-02): the three doors have a key each, and the Werelions hunt's note and `p3_moon_hunts` are updated.
- An Ancient Feud | NPC completeness N4 L357 | NOTE | [DONE] Done in the Lion Sanctum chat (2026-10-02), with Domizian, Rhargu, Heliodor and the two talking skulls (`deploy/LION-SANCTUM-DESIGN.md`).
- An Ancient Feud | Lion Sanctum chat intro L394-397 | NOTE | [DONE] Overnight prompt `deploy/LION-SANCTUM-OVERNIGHT-PROMPT.md` (brief `deploy/LION-SANCTUM-CHAT-PROMPT.md`). Built from Daniel Steelsoul's "lion" to Domizian's reward. Before it, nothing set the Sanctum's keys and 1 of 100 werelion spawns was reachable.
- An Ancient Feud | Lion Sanctum chat "Research and design" L401 | DESIGN | [DONE] Commits 0d9bf696, ddcc8e0e (mapaudit `DUMPBOX`).
  - Sources:
    - CipSoft's Domizian and Daniel transcripts (s2ward). A Skull, Rhargu and Heliodor have empty files.
    - TibiaWiki EN: spoiler, item pages, five in-game messages read off its screenshots.
    - TibiaWiki BR through firecrawl: exact places, Rhargu's and Heliodor's greetings, the chopping message, "Rhargu's Demand".
    - The client's NPC places and Domizian's trade.
  - Map facts:
    - The pagoda is missing.
    - Heliodor's room is closed off.
    - The Lion Ring fits the ring slot.
    - A Skull talks at Tibian night, which is real xx:45-xx:15.
- An Ancient Feud | Lion Sanctum chat "Step 1" L402 | TEST | [DONE] 70e4b4de. Tests `af1_start` 22/22 and `n3_ancient_feud` 11/11. Domizian new at the client's place; shared library `AncientFeud`; Quest Log "Grimvale Quest".
- An Ancient Feud | Lion Sanctum chat "Step 2" L403 | TEST | [DONE] 3ae6aef6. Test `af2_investigation` 23/23. Investigating the Hyaena Lairs: three zones, the pagoda created at startup (D-AF1), two night-only skulls.
- An Ancient Feud | Lion Sanctum chat "Step 3" L404 | TEST | [DONE] 369dddc7. Test `af3_rhargu` 21/21. Rhargu's food:
  - the net (Halif, 1 in 5)
  - salt (Mugluf)
  - the cask's five steps
  - the egg on the pot campfire or an oven
- An Ancient Feud | Lion Sanctum chat "Step 4" L405 | TEST | [DONE] 8fe7d177. Tests `af4_ritual` 40/40, then `af4_phrase_setup` + `"@say ..."` + `af4_phrase_check` 4/4.
  - Shrine, phrase door, blessed torch.
  - One key per door (D-AF12).
  - The phrase is heard by a talkaction on the first word that lets the message through.
  - Every chopping tool works.
  - The phrase test uses `run.ps1 "@say <text>"`.
- An Ancient Feud | Lion Sanctum chat "Step 5" L406 | TEST | [DONE] 7fcd311b. Test `af5_kills` 21/21. Three hundred werehyaenas and the Lion Ring. Kills use the Moon Hunts kill-credit rule and count from Daniel's "yes".
- An Ancient Feud | Lion Sanctum chat "Step 6" L407 | BUG-FIXED | [DONE] c9d77842. Test `af6_column` 14/14. The ring and the lion column: the old entrance script needed a key nobody could get, also for the ways back.
- An Ancient Feud | Lion Sanctum chat "Step 7" L408 | TEST | [DONE] 4cd65b4e. Test `af6_heliodor` 17/17. The statue, the four beasts, Heliodor. Boss items always go to a participant on that step (reward roll). Also the mosaics and Drama in Darama.
- An Ancient Feud | Lion Sanctum chat "Step 8" L409 | TEST | [DONE] bfe6e8f4. Tests `af7_end` 16/16 and `tools/npc-shops.php` 0 differences. Domizian's reward, both lion mosaics, the shortcuts, his 18 offers. The goblin zombie cask animates (items.xml decay).
- An Ancient Feud | Lion Sanctum chat "The whole quest in one bot run" L410 | TEST | [DONE] 29dab086. Test `af8_full` 65/65: Bot Tester 1 goes from "never started" to the end, and everything given or gained is taken back.
- An Ancient Feud | Lion Sanctum chat "Moon Hunts: Werelions and Werehyaenas" L411 | TEST | [DONE] ba270e58. Test `p3_moon_hunts` 43/43. The note in `moon_hunts.lua` and `TASK-SYSTEM.md` and the test now say the sanctum opens through the quest.
- An Ancient Feud | Lion Sanctum chat "Review of the finished quest" L412 | BUG-FIXED | [DONE] 4a61b019, 76fc5309, b1b8ec7b. Tests `af4_ritual` 41/41, `af9_spawn_events` 2/2, `af2_investigation` 23/23. Fixed or added:
  - Domizian repeats the ritual at its step ("mission" gave the step-3 report).
  - He moves on at "shrine destroyed" ("shrine" was swallowed at every later step).
  - The Quest Log's ring step names the working column (south-west, per TibiaWiki) and the statue below.
  - New test: the 459 werehyaenas spawned at startup carry the kill counter.
  - `af2` now ignores the stamina zone notices.
- An Ancient Feud | Lion Sanctum chat "Checks" L413 | TEST | [DONE] Results:
  - Startup 0 warnings.
  - `tools/storage-check.php` 0 missing (2,625 paths).
  - `npc-shops` 0 differences.
  - `npc-regression.ps1`: 51 tests, 3,008 checks, 0 failed.
  - All af tests passed; no Lua error.
  - The test method: one-tick visits, the Lairs NPCs moved next to the bot, kills from Lua outside the Thais temple. No quest storage was left on GOD or the bots.
- An Ancient Feud | Lion Sanctum chat "Follow-up chat: the last 5%" L414 | TEST | [DONE] Commits 850a5111 … 56797ee1. Tests:
  - `lv1_level_stats` 11/11; `lv2_death_setup` + `lv2_death_check` 4 + 8
  - `p3_moon_hunts` 45/45
  - `af10_boss_timer` 14/14; `af11_boss_kill` 12/12
  - `af12_skull_clock` 9/9 at night and 9/9 by day
  - `af1_start` 23/23
  - `af13_stump` 12/12, plus the real client's use 5/5
  - `pg_setup`/`pg_check` 10/10 and `pg2` 7/7 (every GM command of the guide)
  - `n3_ancient_feud` 55/55
  - NPC regression 51 tests, 3,052 checks, 0 failed
  - storage-check 0 missing (2,626)
  - 56797ee1: GOD's tests clear their quest-tracker entries
- An Ancient Feud | L414 follow-up (2) | OWNER-DECISION | [DONE] The four beasts respawn every 20 hours (TibiaWiki EN/BR).
- An Ancient Feud | L414 follow-up (5) | OWNER-DECISION | [DONE] The stump was built our way (owner's pick): tree stump 7958 at 33136,32353,5. It gives five lion's manes once per character while Rhargu's demand is open.
- An Ancient Feud | L414 follow-up | OWNER-DECISION | [DONE] Domizian is the Sun Priest with its first addon. Every look type was drawn from the client and matched against TibiaWiki's sprite.
- An Ancient Feud | L414 follow-up (3) | TEST | [DONE] One real boss kill: Yirkas, through its real slab and room. The egg was added by the D-AF5 rule, the statue took it, and everything was put back (database snapshot equal).
- An Ancient Feud | L414 follow-up (4) | TEST | [DONE] The skulls talk at the real night and day. The engine clock runs up to ~5 min late before the restart.
- An Ancient Feud | L414 follow-up (6) | NOTE | [DONE] Playtest guide `deploy/LION-SANCTUM-PLAYTEST.md` written. Extra: Daniel Steelsoul's 42 plain CipSoft topics (N3) and his CipSoft greeting.
- An Ancient Feud | L414 follow-up (1) | DESIGN | [DONE] The `LevelStats` Lua guard: base health, mana and capacity of levels <= 9 come from the formula; base(8) = the samples' 185/90/470. It runs at login, at level-up and right after an experience loss. `p3_moon_hunts` gives the bots' stats back.
- An Ancient Feud | Lion Sanctum chat "Owner: confirm D40" L415 | OWNER-DECISION | [DONE] The owner confirmed everything on 2026-10-02. The lines are in `deploy/LION-SANCTUM-DESIGN.md` under "Lines written by us", with the Quest Log texts.
- An Ancient Feud | Lion Sanctum chat "Findings" L416 (1) | BUG-FIXED | [DONE] 49943932: Daniel Steelsoul's 42 plain CipSoft topics (N3 block). Still N4: The Curse Spreads missions (see that heading).
- An Ancient Feud | L416 (2) | BUG-FIXED | [DONE] 2a96e75f: the four beasts every 20 hours. Canary and Crystal Server had 10 hours.
- An Ancient Feud | L416 (3) | BUG-FIXED | [DONE] 5067443f: the stump built our way (D-AF15).
- An Ancient Feud | L416 (4) | BUG-FIXED | [DONE] 03d0a323: Domizian is the Sun Priest with its first addon.
- An Ancient Feud | L416 (5) | BUG-OPEN | [OPEN] Halif, Mugluf and Asima (Rhargu's net and salt suppliers among them) also have a second spawn far outside the world. Same as N2 follow-up (8), L355.
- An Ancient Feud | L416 (6) | BUG-FIXED | [DONE] 850a5111, 7b5b0fee: the level 8/9 quirk. `p3_moon_hunts` restores the stats, and the `LevelStats` guard corrects every player of level <= 9. The C++ is unchanged; upstream main has the same bug.
- An Ancient Feud | Lion Sanctum chat "Findings (follow-up)" L417 (8) | BUG-OPEN | [OPEN, engine] Lua `player:removeReward(id)` reads the reward id as 32 bits, but ids are 64-bit timestamps, so it never removes a reward. Lua also cannot move items out of a reward container. Only tests need either.
- An Ancient Feud | L417 (9) | BUG-OPEN | [ACCEPTED, engine] The Tibian clock starts without the real seconds and loses about 10 s an hour. Time-of-day content (the talking skulls' night) runs up to ~5 minutes late before the 06:00 restart. Written in the playtest guide.
- An Ancient Feud | L417 (11) | BUG-OPEN | [OPEN, tests] The kill tests (`af5_kills`, `af8_full`, `af11_boss_kill`) give back experience but not the shielding tries and weapon proficiency Bot Tester 1 gains; the same for Bot Tester 2 in `p3_moon_hunts`. Both were put back by hand on 2026-10-02 (shielding back to 26 with 0 tries). The tests should record and restore both.
- An Ancient Feud | Decisions D42 L90 / L417 (10) | OWNER-DECISION | [OPEN, engine] The level 8/9 stat bug in Canary's `Player::removeExperience` (found in the Lion Sanctum follow-up) "must not stay". Report it upstream and fix it in the engine when we build it ourselves. The `LevelStats` Lua guard stays until then (Phase 6 "Upstream sync").
- An Ancient Feud | Phase 5 "Website tests after the go-ahead" L477 | NOTE | [ACCEPTED] The LevelStats guard set Bot Tester 10's capacity and Test Sorcerer's mana at their logins. Expected (Lion Sanctum chat).
- An Ancient Feud | Session log 2026-10-02 follow-up L564 | OWNER-TODO | [OPEN] "🛑 Owner: playtest the quest with the guide; finding (7) (Grimvale minis 10 h vs 20 h); (10) an upstream report of the level quirk". Finding (7) is done since (L417).
- An Ancient Feud | Session log 2026-10-02 Lion Sanctum chat L565 | NOTE | [DONE] Summary of the build:
  - Domizian (CipSoft's lines, 18 offers after the quest), Rhargu, Heliodor, two night-only talking skulls.
  - The three places in the Hyaena Lairs.
  - Rhargu's food; the shrine, the phrase door, the blessed torch.
  - 300 werehyaenas; the Lion Ring and the column; the statue, the four beasts' items, both mosaics, Heliodor and Drama in Darama.
  - The reward, the shortcuts, the Quest Log.
  - Found: the PATCHES table's quest rows had been cut off by a blank line (fixed).
  - "🛑 Owner: the Lion Sanctum findings (1)-(6)". All of them are done since, except (5).

## Grimvale (wider): the minis, the travel line, the Full Moon, The Curse of the Full Moon / Feroxa

- Grimvale minis | Lion Sanctum chat "Findings (follow-up)" L417 (7) | BUG-FIXED | [DONE] dad16899 (owner 2026-10-02): Grimvale's five minis (Bloodback, Darkfang, Sharpclaw, Shadowpelt, Black Vixen) respawn every 20 hours, as TibiaWiki EN gives (Canary had 10). Test `gv1_minis_timer` 17/17.
- Grimvale | Phase 3 "Findings (chat 3)" L306 (5) | NOTE | [OPEN] Grimvale (with Soul War and Ferumbras' Ascension) is covered in the Hall of Fame only as boss firsts. Quest firsts may come once the N4/N5 quest work lands.
- Grimvale (Cornell's boat) | Phase 4 "Finding: NPC keywords on the game screen" L439 | BUG-FIXED | [DONE] 3d117b92. Cornell's greeting showed on the game screen as "{sail? you today, to {Grimvale? or {Edron??" in the Lunaris Client. Fixed by the client diff `deploy/ltc/fixes/npc-text-keywords.diff`, test `p4_npc_screen_text` 25/25. Also in session log L564.
- Full Moon / Feroxa | Phase 3 "#1 Full Moon 12th-15th with werebears" L275 | BUG-FIXED | [DONE] 7cfb26c. Tests `p3_full_moon` 16/16 and `mon001_feroxa_once` 3/3. Canary had the Full Moon on the 13th only and no werebears on the surface.
- Full Moon / Feroxa | Decisions D20 L68 | OWNER-DECISION | [DECIDED] Full Moon on the 12th-15th every month (real Tibia), a 3-day full moon.
- Feroxa | Phase 3 regressions L282, L297, L305 | TEST | [DONE] The Feroxa test was green in all three Phase 3 regression runs.
- Feroxa | Owner requests "Creature pages" L371 | BUG-FIXED | [DONE] e6b3f27: Feroxa was hidden on the website's creature pages; now shown.
- The Curse of the Full Moon | Phase 3 "Findings (overnight chat, quest designs)" L359 (3) | BUG-OPEN | [OPEN] No storage tracks The Curse of the Full Moon (Maeryn, access to Feroxa's lair). Found by The Curse Spreads design.
- Full Moon | Phase 7 "Findings (launch kit chat)" L529 (6) | NOTE | [ACCEPTED] The calendar has no event before the launch, so the Full Moon can't be filmed in the beta. The clip moved to after the launch.
- Werecreatures Moon Hunt | Decisions D-CS L127; N4 L357 | OWNER-DECISION | [DECIDED] The Werecreatures Moon Hunt stays doable in Edron's cave and in Grimvale, even with the Last Sanctum closed behind The Curse Spreads.

## The Curse Spreads (Grimvale / Daniel Steelsoul / Milos)

- The Curse Spreads | Decisions D-CS L127 | OWNER-DECISION | [DECIDED] Owner (2026-10-04): the Last Sanctum's mystic flame and the two death portals open only through the quest, as in real Tibia (D-CS5, D-CS6). The Werecreatures Moon Hunt stays doable in Edron's cave and Grimvale.
- The Curse Spreads | Decisions D-CS L127 | OWNER-DECISION | [TO CONFIRM] The rest of D-CS1..D-CS18 is "to confirm".
- The Curse Spreads | Owner to-do L43 | OWNER-TODO | [OPEN] Confirm or change the overnight report's decisions, including the six quest designs' lists (D-CS among them).
- The Curse Spreads | NPC completeness N4 L357 | DESIGN | [OPEN, designed, not built] `deploy/quests/the-curse-spreads.md` (overnight chat 2026-10-04, commit 7407209d). Contents:
  - The whole mission: Milos, Yoem, the Moonshadow Temple, the Last Sanctum, three totems, the five alpha leaders, the Foxtail Amulet.
  - About 6-7 h of build work; D-CS1-18.
  - The biggest decision: the Last Sanctum's flame and the death portals open only through the quest.
  - Storages 45163-45168; Grimvale's catalog 054, mission 54003.
- The Curse Spreads | N4 L357 | BUG-OPEN | [OPEN] Found by the Lion Sanctum chat: Daniel Steelsoul lacks The Curse Spreads missions and most of his CipSoft topics. The topics are done since (L416 (1)); the missions are not.
- The Curse Spreads | Lion Sanctum chat "Findings" L416 (1) | BUG-OPEN | [OPEN] Still N4: Daniel's "curse", "moon" and "were" lines, the five alpha leaders, the Foxtail Amulet. Design ready: `deploy/quests/the-curse-spreads.md`.
- The Curse Spreads | Phase 3 "Findings (overnight)" L359 (3) | BUG-OPEN | [OPEN] The Last Sanctum's mystic flame (33399,32025,9) and both death portals let everyone through today.
- The Curse Spreads | L359 (3) | BUG-OPEN | [OPEN] The Foxtail Amulet has no source, and the achievement "Over the Moon" is never given.
- The Curse Spreads | L359 (3) | BUG-OPEN | [OPEN] Map gaps: the academy's grinder, the note box near Puffels, the three ley-line totems, the Earth Elemental cave's shadow bite plant.
- The Curse Spreads | L359 (3) | BUG-OPEN | [OPEN] Daniel's TibiaWiki-only topics are missing. Milos lacks "research notes" (Shadows of Yalahar).
- The Curse Spreads | L359 (3) | NOTE | [OPEN] No source says what the ley-line tablet or the decoy nuggets do.
- The Curse Spreads | L359 (3) | BUG-OPEN | [OPEN] No storage tracks The Curse of the Full Moon (Maeryn, Feroxa's lair access). Also listed under Grimvale above.
- The Curse Spreads | Session log 2026-10-04 L541 | NOTE | [OPEN] Last in the game content chat's build order (after Ravenous Madness, Isle of Destiny, Goblin Merchant, Venore Daily Tasks).
- The Curse Spreads (Daniel Steelsoul) | Owner requests "Findings" L372 (4); Chat 5 A2 L382 | BUG-FIXED | [DONE] Daniel Steelsoul now answers swearing as in his CipSoft transcript: burn 10 x 9, plus his bribe answer (chat 5 A2, commits 88ec6e8a etc., test `a2_officers` 36/36).

## Ravenous Madness (Hector the Mentor, Thais)

- Ravenous Madness | Decisions D-RM L123 | OWNER-DECISION | [DECIDED] Owner (2026-10-04): Hector's mission lines are ours (no source has them) and the 20 rabid wolves are required (D-RM1, D-RM2).
- Ravenous Madness | Decisions D-RM L123 | OWNER-DECISION | [TO CONFIRM] D-RM3..D-RM20, as the design recommends: decided for the owner (delegated 2026-10-04). The design's "Lines written by us" are also to confirm. Design file `deploy/quests/ravenous-madness.md` (game content chat, one round of decisions).
- Ravenous Madness | Phase 3 "Owner playtest: Hector the Mentor missing" L300 | BUG-FIXED | [DONE, NPC only] Canary v3.6.1's datapack never had Hector (upstream main neither).
  - Added at the client's map position 32476,32286,7, walkable from the Thais temple.
  - Transcript dialogue, the client's 64 trades with vocation limits, bank, healing, spells per vocation.
  - Test `p3_hector_flow` 90/90. The owner picked option (a).
- Ravenous Madness | Phase 3 L300 | DESIGN | [OPEN, not built] His quest (Ravenous Madness: Rabid Wolf Cave, Rabid Wolf, Ragged Rabid Wolf, Trollwut) is not built; NPC plan N4. Design ready: `deploy/quests/ravenous-madness.md` (overnight chat, 2026-10-04, 9ff9e8cf).
- Ravenous Madness (Hector) | Phase 3 L300 | BUG-OPEN | [OPEN, minor] Every banker logs a `[warning]` + `[error] Failed to load player <name>` when a transfer names a character that does not exist. Later fixed by chat 5 A6 (L386, ec9d9edc, `a6_transfer_names` 16/16), so effectively [FIXED].
- Ravenous Madness | NPC completeness N4 L357 | DESIGN | [OPEN, designed, not built] Contents:
  - Hector the Mentor's quest: the Thais Wolf Den, Rabid Wolf, Ragged Rabid Wolf, Trollwut, the vocation rewards.
  - About 5-6 h; D-RM1-20.
  - The biggest decisions: Hector's mission lines are ours, and the 20 wolves are required.
  - Storages 47971-47977 (a new U13_32 block); Tibia Tales mission [17] (58001).
  - "Start with small packs whose area exists (Ravenous Madness / Hector's cave …)".
- Ravenous Madness | Phase 3 "Findings (overnight)" L359 (6) | NOTE | [OPEN] Tibia Tales missions must be numbered without a gap, because the quest code counts them.
- Ravenous Madness | L359 (6) | NOTE | [OPEN] `world/otservbr-monster.xml` has no override copy yet. Both the Child of Destiny build and the Ravenous Madness build add spawns to it; the second build adds to the first one's copy.
- Ravenous Madness | L359 (6) | BUG-OPEN | [OPEN] The brass-shod chests and the scholar's remains have no item name.
- Ravenous Madness | L359 (6) | NOTE | [OPEN] The website needs pictures for the three new creatures once they exist.
- Ravenous Madness (Hector) | NPC completeness L344-L347 | NOTE | [DONE] The presence and trade audits include Hector. Crystal Server's Hector "had no bank, spells or quest and wrong trades", so its files are a starting point only (GPL notice in PATCHES.md).
- Ravenous Madness (Hector) | Regressions L305, L352, L354, L356, L369 | TEST | [DONE] `p3_hector_flow` passes in every regression: 90 checks, then 85 after D29's spell change (L356, L369).
- Ravenous Madness | Session log 2026-10-04 L541 | NOTE | [OPEN] First quest build in the game content chat's order, right after the Inigo fix and the decisions round.
- Ravenous Madness | Session log 2026-10-04 overnight L548 | NOTE | [DONE] Design commit 9ff9e8cf.

## Isle of Destiny / Child of Destiny (Oracle, vocation masters, Narai, Captain Kurt)

- Isle of Destiny | Header L8 | NOTE | [DONE] N3 batches 1-13 done, "next the Isle of Destiny" (Phase 4 + N3 chat). Then chat 5 finished N3, including the Isle.
- Isle of Destiny | Decisions D37 L85 | OWNER-DECISION | [DECIDED] Owner, chat 5: N3 writes the talk, N4 builds the island route.
  - The four vocation masters: their topics now, and for players without a vocation, their questions, lecture and quiz. The vocation itself comes later.
  - The festival (Neill, Tylius, Shanoya): talk now, tour steps and gifts later.
  - Captain Kurt: city talk now, passage later.
  - Willem is included (his apple).
- Isle of Destiny (Narai) | D37 L85 | OWNER-DECISION | [STALE → DECIDED in D-IoD] To confirm then: Paladin Narai's transcript has no line for three right quiz answers. Searched 2026-10-01 with no source found: TibiaWiki EN/BR/ES/PL and its history, s2ward, Tales of Tibia, tibia.pl's 2009 guide, the web and GitHub. Owner (2026-10-01): write the four lines in her tone in a separate chat, `deploy/NARAI-CHAT-PROMPT.md`.
- Isle of Destiny | Decisions D-IoD L124 | OWNER-DECISION | [DECIDED] Owner (2026-10-04): as in 15.11. The Oracle sends level 8-9 players without a vocation to the Isle; the four masters give the vocation; Monk comes only through Dawnport (D-IoD1, D-IoD2).
- Isle of Destiny (Narai) | D-IoD L124 | OWNER-DECISION | [DECIDED] Narai's four right-answer lines (D37) are written in her voice. The owner kept the first three as drafted and picked the short version of the last: "Arrows! Hooray, all correct! You were listening, smartypants! I can turn you into a paladin right away if you like. What do you think?".
- Isle of Destiny | D-IoD L124 | OWNER-DECISION | [TO CONFIRM] D-IoD3..D-IoD25: to confirm.
- Isle of Destiny | Owner to-do L43 | OWNER-TODO | [OPEN] Confirm the six quest designs' lists (D-IoD among them), from the overnight report part 3.
- Isle of Destiny | Decisions D65 L113 | NOTE | [DONE] The C++ policy (D65) was written into the unrun Narai prompt too.
- Isle of Destiny | NPC completeness "Presence" L344 | BUG-OPEN | [STALE] The Isle of Destiny's NPCs had scripts but were never spawned (among 38 such NPCs). N2 spawned most of them (L354/L355).
- Isle of Destiny | NPC completeness "N2 follow-ups" L355 (1) | BUG-OPEN | [OPEN, designed] The Isle is on the map with its NPCs spawned, but our Oracle sends level-8 players straight to Carlin, Thais or Venore. Per TibiaWiki, players who mastered Rookgaard can ask the Oracle to go to the Isle.
  - The Destiny Seer, Salbra and Willow are not spawned.
  - Rookgaard NPCs (Al Dee, Dixi, Seymour, Vascalir, the Rookie Guard quest log) tell players to go there.
  - Either build the route (N4) or change those lines. Chat 5 did its talk in N3 batch 14 (D37).
- Isle of Destiny | NPC completeness N3 L356 | TEST | [DONE] Batch 14 (owner D37), test `n3_isle_of_destiny` 439/439. Covered:
  - Kurt.
  - The four vocation masters: topics, and for players without a vocation, their questions, the short or detailed lecture and the quiz, built from CipSoft's transcripts by exchange number.
  - Neill's festival welcome, Tylius' and Shanoya's lessons, Willem's apple, Ula.
  - A new spec key `dialogue` runs the questions through `IsleOfDestiny.dialogue` (`data-otservbr-global/lib/others/isle_of_destiny.lua`).
  - The owner also asked for "the Isle of Destiny's 11" to be written.
- Isle of Destiny | N3 L356 | NOTE | [OPEN] Of the 63 still-silent NPCs, the Isle of Destiny's Weaponmaster is one of the 9 whose real-Tibia talk is a quest, an event or a route (N4).
- Isle of Destiny | NPC completeness N4 L357 | DESIGN | [OPEN, designed, not built] `deploy/quests/isle-of-destiny.md` (commit 7407209d). Contents:
  - Child of Destiny: the Oracle, the festival's later steps, the vocation, the cellars, Kurt's passage.
  - About 7-9 h; D-IoD1-25 to confirm.
  - The biggest decision: the Oracle sends level 8-9 to the Isle instead of picking town and vocation, and Monk comes only through Dawnport as in 15.11.
  - Storages: Child of Destiny 44001-44030 (uses 44001-44016), catalog 055 (55001-55002).
- Isle of Destiny | N4 L357 | BUG-OPEN | [OPEN] The Isle of Destiny route (N2 follow-up (1); the talk and the masters' quiz are done, chat 5, D37). Still missing:
  - The vocation itself: each master's last "yes" stays unanswered.
  - The festival's later greetings and steps: Neill's training sword and "skip", Tylius' staff and "skip tutorial", Shanoya's greetings by tour progress, and the check "you did not learn all there is to know at the festival".
  - The Weaponmaster's first weapon.
  - Captain Kurt's passage, and his greeting for players with a vocation (it offers the passage).
- Isle of Destiny | N4 L357 | NOTE | [OPEN] Lines no transcript has: Estrella's and Yandur's greeting for other vocations, and Hykrion's and Narai's greeting for their own vocation. They use the usual greeting until then.
- Isle of Destiny | Phase 3 "Findings (overnight)" L359 (2) | BUG-OPEN | [OPEN] The Oracle's level-10 line says "LEVEL 9 OR LOWER"; CipSoft's says "8 OR 9".
- Isle of Destiny (Seymour) | L359 (2) | BUG-OPEN | [OPEN] `npc/seymour.lua:203` shows a placeholder line.
- Isle of Destiny | L359 (2) | BUG-OPEN | [OPEN] Captain Kurt, the Weaponmaster, Salbra, Willow and the Destiny Seer use the female Noblewoman look (140).
- Isle of Destiny | L359 (2) | BUG-OPEN | [OPEN] The empty knight cellar chests would hand out the chest item itself if reached.
- Isle of Destiny | L359 (2) | BUG-OPEN | [OPEN] The sorcerer dungeon has no way down.
- Isle of Destiny | L359 (2) | BUG-OPEN | [OPEN] Party Skeletons hit harder than TibiaWiki's (life drain).
- Isle of Destiny | L359 (2) | BUG-OPEN | [OPEN] The mean knight sword 17109 has no `weaponType`.
- Isle of Destiny | L359 (2) | BUG-OPEN | [OPEN] There is no protection zone and no bank limit on the Isle.
- Isle of Destiny (Narai) | L359 (2) | NOTE | [STALE] "Narai's right quiz answers wait for the Narai chat". Overtaken by D-IoD (L124: lines picked by the owner) and by session log L541 (the Isle build takes over `deploy/NARAI-CHAT-PROMPT.md`).
- Isle of Destiny | L359 (6) | NOTE | [OPEN] The Child of Destiny build adds spawns to `world/otservbr-monster.xml`, which has no override copy yet. See Ravenous Madness.
- Isle of Destiny | Session log 2026-10-04 L541 | NOTE | [OPEN] Second build in the game content chat's order: "the Isle of Destiny (with Narai's lines: it takes over `deploy/NARAI-CHAT-PROMPT.md`)".
- Isle of Destiny | Session logs L564, L565, L566, L567 | NOTE | [STALE] Earlier "next" lines list the Narai chat (`deploy/NARAI-CHAT-PROMPT.md`, D37) as a separate chat, with 🛑 owner on the Narai chat (L566). L567 says the N3 Isle of Destiny drafts were saved.
- Isle of Destiny | Header L8 | NOTE | [STALE] "Still to run: … the Narai chat". Overtaken by L541.

## Dawnport (Inigo, Coltrayne, Menesto)

- Dawnport / Inigo | Phase 3 "Findings (overnight chat, quest designs)" L359 (1) | BUG-FIXED | [DONE] Game content chat, 2026-10-04 ("fix(npc): Inigo …"). Test `npc025_inigo_rookgaard` 67/67; Bot Tester 1 unchanged in the database (`bot_snapshot.php`).
  - The fix adds the missing brackets.
  - An answer with "no", "not", "don't" or "never" never counts.
  - Both questions must be answered right away (a `CALLBACK_ON_SAY` drops them).
  - "loso" is corrected to "lose" (Canary's own line).
  - PATCHES row "Inigo sends a player to Rookgaard only after his two questions".
- Dawnport / Inigo | L359 (1) | BUG-FIXED | [DONE] Was HIGH: `npc/inigo.lua:573` lacked brackets around `MsgContains(...)` ("yes", "sure", "leave"). Anyone saying "sure" or "leave" to him, at any level, with no question asked, was sent to Rookgaard:
  - the town set to Rookgaard and `changeVocation(NONE)`
  - teleported there
  - equipped items deleted (except a few ids) and most of the backpack
  - no confirmation
  A scan of every NPC and quest script for the same `and ... or MsgContains` pattern found no other case.
- Dawnport / Inigo | L359 (1) | BUG-OPEN | [OPEN, minor] For a level 10+ character, Inigo answers "rookgaard" with nothing. CipSoft's transcript has a line for it (`Dawnport/Inigo.txt` line 168, "So you heard of it. ... You're too grown up to be there, anyway ..."); its condition is not recorded.
- Dawnport / Inigo | Owner to-do L44 | OWNER-TODO | [OPEN, optional] Post the Inigo bug to upstream Canary as a GitHub issue. The text is ready in `deploy/upstream/report-inigo-rookgaard.md`. Upstream main has the same line; our server is already fixed. Source: game content chat, 2026-10-04.
- Dawnport / Inigo | Session log 2026-10-04 L541, L548 | NOTE | [DONE] The overnight chat found Inigo (HIGH). The game content chat fixed it first (order: "the Inigo fix (finding (1) of the quest designs' findings)").
- Dawnport / Inigo | NPC completeness "Trades" L345 | BUG-OPEN | [UNKNOWN, likely fixed] In the 2026-09-30 baseline, Inigo had no shop list (35 client offers missing). N1 (L352) rewrote 159 NPC shop files ("13 NPCs got a whole shop"), and `n1_shops_live` shows 0 differences. Not stated per NPC.
- Dawnport / Inigo | NPC completeness N1 L352 | NOTE | [DONE, tests] `npc017` only passed on a fresh character: Seymour's destiny is once per character, and Inigo's hint position lives in his file until a restart. Fixed on the way.
- Dawnport / Inigo | Chat 5 A2 L382 | BUG-FIXED | [DONE] Inigo's (with Cipfried's and Edowir's) remarks to swearing are as in CipSoft's transcripts. Test `a2_remarks` 14/14.
- Dawnport (Coltrayne, Menesto) | NPC completeness "Presence" L344 | NOTE | [PARTLY DONE] Dawnport's Coltrayne and Menesto had scripts but were never spawned. N2 spawned Coltrayne (L354).
- Dawnport (Menesto) | NPC completeness "N2 follow-ups" L355 (2) | BUG-OPEN | [OPEN] Menesto runs the offline tutorial below Dawnport, which is not on our map. He is not spawned and his role is a missing quest: N4/N5.
- Dawnport (Monk) | Decisions D-IoD L124 | OWNER-DECISION | [DECIDED] Monk comes only through Dawnport, as in 15.11 (D-IoD2).
- Dawnport | Phase 6 "Findings: command bugs" L518 (2) | BUG-FIXED | [DONE] `!transfer` now names the real reason when it refuses, including the Rookgaard/Dawnport refusal (922ca98 etc.).

## Rookgaard (Rookie Guard, Seymour, Asralius, Rookgaard NPCs)

- Rookgaard | NPC completeness "N2 follow-ups" L355 (1) | BUG-OPEN | [OPEN, designed] Rookgaard NPCs (Al Dee, Dixi, Seymour, Vascalir, the Rookie Guard quest log) tell players to go to the Isle of Destiny, but our Oracle does not send them there. Build the route (N4) or change those lines. Covered by the Isle of Destiny design (D-IoD1).
- Rookgaard (Rookie Guard / Asralius) | N3 L356; N4 L357 | BUG-OPEN | [OPEN] Asralius (the Rookie Guard death scene) is one of the 9 NPCs whose talk is a quest, event or route; listed in N4.
- Rookgaard | N3 L356 | TEST | [DONE] Test `n3_gray_beach_nostalgia_rookgaard` 33/33.
- Rookgaard (Seymour) | N1 L352 | NOTE | [DONE] Seymour's destiny is once per character (the `npc017` test fix).
- Rookgaard (Seymour) | Phase 3 "Findings (overnight)" L359 (2) | BUG-OPEN | [OPEN] `npc/seymour.lua:203` shows a placeholder line.
- Rookgaard (Inigo) | L359 (1) | BUG-FIXED | [DONE] Inigo no longer sends players to Rookgaard on "sure" or "leave" (see Dawnport).
- Rookgaard | Blocked "House bid rules" L142 | NOTE | [OPEN, engine; not a quest] `Game::playerCyclopediaHouseBid` sends the refusal (including "no Rookgaard") but does not return, so the bid still goes through. Mentioned only because it names Rookgaard.

## Yalahar city gates (Peter and the gate guards)

- Yalahar gates (Peter) | Phase 3 "#4 Grizzly Adams + Walter Jaeger" L279 | BUG-FIXED | [DONE] Found then (minor): Peter (Yalahar gate) teleported on "factory" or "trade" without "pass" (port keywords). Fixed in chat 5 (A3, eb5e7c33).
- Yalahar gates (Peter) | Phase 3 "Findings (chat 1)" L280 (3) | BUG-FIXED | [DONE] eb5e7c33 (chat 5, A3). The overnight chat checked it again (`deploy/quests/peter-yalahar-gate.md`): the other six gate guards already need "pass".
- Yalahar gates (Peter) | Chat 5 A3 L383 | TEST | [DONE] eb5e7c33, test `a3_npc_fixes` 25/25. Peter opens the gate on "pass" or "gate" only (factory or trade side, as CipSoft).
- Yalahar gates (Peter) | NPC completeness N4 L357 | DESIGN | [DONE] `peter-yalahar-gate.md`: "nothing left: fixed in A3".
- Yalahar gates (Peter) | Session log L548, L566 | NOTE | [DONE] Design 7407209d; the chat 5 Part A summary includes "Peter".
- Yalahar | N3 L356 | TEST | [DONE] Test `n3_yalahar` 15/15.

## In Service of Yalahar

- In Service of Yalahar | Decisions D25 L73 | DESIGN | [DONE] One of the ten classic quests whose last step gives a Hall of Fame first.

## Shadows of Yalahar (Milos, Boveas, Dreadeye, Scutty, Telas)

- Shadows of Yalahar | NPC completeness N2 L354 | NOTE | [DONE] N2 spawned Milos, Boveas, Dreadeye and Scutty, among 29 NPCs.
- Shadows of Yalahar | N2 follow-ups L355 (3) | BUG-OPEN | [OPEN] The quest parts of these spawned NPCs are not built (Milos, Boveas, Dreadeye, Scutty, Telas): N4/N5.
- Shadows of Yalahar | Phase 3 "Findings (overnight)" L359 (3) | BUG-OPEN | [OPEN] Milos lacks "research notes" (Shadows of Yalahar). Found by The Curse Spreads design.

## Goblin Merchant Quest (Rafzan, east of Venore)

- Goblin Merchant | Decisions D-GM L125 | OWNER-DECISION | [DECIDED] Owner (2026-10-04): each task can be taken again 20 hours after its payment, not at the server save (D-GM1). The guardcatcher hits one time in two (D-GM5).
- Goblin Merchant | D-GM L125 | OWNER-DECISION | [TO CONFIRM] "The rest to confirm" (D-GM1..D-GM23 per N4).
- Goblin Merchant | Owner to-do L43 | OWNER-TODO | [OPEN] Confirm the six quest designs' lists (D-GM among them).
- Goblin Merchant | NPC completeness N4 L357 | DESIGN | [OPEN, designed, not built] `goblin-merchant.md` (c5d5dbb3). Contents:
  - The Goblin Merchant Quest: Rafzan's six daily tasks east of Venore, missing until now.
  - About 5-6 h; D-GM1-23.
  - The biggest decisions: each task again 20 hours after payment, and the guardcatcher hits one time in two.
  - Build it before or after the Venore Daily Tasks, never at the same time: they share files.
  - Storages 44031-44049, catalog 057 (57001-57006).
- Goblin Merchant | Phase 3 "Findings (overnight)" L359 (4) | BUG-OPEN | [OPEN, designed] Found in the Venore Daily Tasks design: the Goblin Merchant Quest is missing.
  - Rafzan's "task" leads nowhere, and his task tools 17668-17671 do nothing.
  - It is a 9.80 quest; storages 44031-44050 are kept for it.
  - "add to N4" is crossed out: the design is ready (`deploy/quests/goblin-merchant.md`, c5d5dbb3).
- Goblin Merchant | L359 (5) | BUG-OPEN | [OPEN] Rafzan was never in N3: he has Canary's 14 older lines and no greeting or farewell.
- Goblin Merchant | L359 (5) | BUG-OPEN | [OPEN, fixed by the build per the design] items.xml: the three part-filled perfume gatherers all read "filled with smelly goo", and the placed sign 17680 never decays. "all fixed by its build", which has not run yet.
- Goblin Merchant | L359 (5) | BUG-OPEN | [OPEN, check in game] A loose bottle with rat urine at 33055,32348,10 may be a free task tool after every server start.
- Goblin Merchant | Session log 2026-10-04 L541, L548 | NOTE | [OPEN] Third build in the game content chat's order. Design commit c5d5dbb3.

## Venore Daily Tasks (Norman the Foreman, Venore swamp)

- Venore Daily Tasks | Decisions D-VD L126 | OWNER-DECISION | [DECIDED] Owner (2026-10-04): repeatable 20 hours after payment, as Norman says, not at the server save (D-VD1).
- Venore Daily Tasks | D-VD L126 | OWNER-DECISION | [TO CONFIRM] "The rest to confirm" (D-VD1..D-VD16).
- Venore Daily Tasks | Owner to-do L43 | OWNER-TODO | [OPEN] Confirm the six quest designs' lists (D-VD among them).
- Venore Daily Tasks | NPC completeness N4 L357 | DESIGN | [OPEN, designed, not built] `norman-the-foreman.md` (7407209d). Venore Daily Tasks, repeatable 20 hours after payment as in real Tibia. About 4-5 h; D-VD1-16. Storages 44051-44061, catalog 056 (56001-56004).
- Venore Daily Tasks | N4 L357 "Found by N3" | BUG-OPEN | [OPEN] Norman the Foreman's daily jobs in the Venore swamp:
  - sabotage (corym rats), maintenance, pathfinder help
  - a bonus for all three in a day
  - Scott the Scout's grind stone and Frank the Plank's pathfinder kit belong to them
  Their greetings were shortened to "Hello, <name>." / "Hello, friend!" until then.
- Venore Daily Tasks | Phase 3 "Findings (overnight)" L359 (4) | BUG-OPEN | [OPEN / ACCEPTED] The little corym charlatan uses the big corym's corpse 17449 (items.xml has 17690). Its melee is 0-10 (TibiaWiki 0-14); creature stats are kept for now (D30).
- Venore Daily Tasks | L359 (4) | BUG-OPEN | [OPEN] Their cave (bestiary race 920) is unreachable until the jobs exist.
- Venore Daily Tasks | L359 (4) | NOTE | [UNKNOWN] TibiaWiki's Leech page says it "may be" a reward (unconfirmed).
- Venore Daily Tasks | Session log 2026-10-04 L541, L548 | NOTE | [OPEN] Fourth build in the game content chat's order. Design 7407209d.
- Venore Daily Tasks | N3 L356 | TEST | [DONE] Test `n3_venore` 396/396 (Venore NPC talk).

## The Cradle of Monsters (Vasko, Lower Ingol)

- The Cradle of Monsters | Header L8 | NOTE | [DONE, partial] Part D (D38) includes "Vasko".
- The Cradle of Monsters | Decisions D38 L86 | OWNER-DECISION | [DECIDED] Vasko opens only his Laboratory door. The deeper Lower Ingol floors wait for the rest of The Cradle of Monsters.
- The Cradle of Monsters | Phase 3 "Findings (chat 4)" L315 (4) | BUG-OPEN | [OPEN] Lower Ingol (z9-12): `CradleOfMonsters.Access.LowerIngol` is never set, so boar men, carnivostriches and liodiles are mostly unreachable. The Ingol hunt works upstairs. Chat 5 built Vasko (bfdaf1fe), who opens only his Laboratory (D38).
- The Cradle of Monsters | Chat 5 "Part D: open the closed hunts" L388 | TEST | [DONE, partial] bfdaf1fe, test `d2_vasko` 9/9. Vasko: The Cradle of Monsters mission 1, his Laboratory door only (D38).
- The Cradle of Monsters | NPC completeness N4 L357 | BUG-OPEN | [OPEN] Still to build after mission 1 (chat 5 did Vasko's Laboratory door):
  - the apparatus puzzle
  - Avan's rhindeers and mutagens
  - Aletta, Ivora, Geoffray
  - the deeper Lower Ingol floors (owner D38: closed until then)
- The Cradle of Monsters | NPC completeness "Presence" L344 | NOTE | [OPEN] Ingol is among the 2020-2025 areas whose NPCs have no file (144 NPCs).
- The Cradle of Monsters | Phase 3 "#5 Research" L309 | NOTE | [DONE] Ingol creatures spawn on our map (among 646 non-boss creatures).
- The Cradle of Monsters | Session log L566 | NOTE | [DONE] Chat 5 Part D: "Vasko's Laboratory".

## 20 Years a Cook (Nimmersatt's Breeding Ground)

- 20 Years a Cook | Phase 3 "#5 Moon Hunts in the game" L310 | NOTE | [OPEN] The Nimmersatt's Dragons Moon Hunt is closed until its ground can be reached.
- 20 Years a Cook | Phase 3 "Findings (chat 4)" L315 (2) | BUG-OPEN | [OPEN] Nimmersatt's Breeding Ground can only be reached through 20 Years a Cook. The trashcan 44563 at 33187,31190,7 has no script, and the entry room 33259,31421,15 is unreachable. N4/N5, then reopen the hunt.
- 20 Years a Cook | NPC completeness N4 L357 | BUG-OPEN | [OPEN] 20 Years a Cook (Nimmersatt's Breeding Ground: its Moon Hunt stays closed).
- 20 Years a Cook | Chat 5 "Part D" L388 | NOTE | [OPEN] Not built: Nimmersatt's Breeding Ground (20 Years a Cook), estimated at 2-3 chats.

## Bakragore's Final Taint / promotion scrolls (Rotten Blood)

- Bakragore's Final Taint | Decisions D38 L86 | OWNER-DECISION | [DECIDED] Bakragore's Final Taint drops (promotion scrolls, the four boss essences) are left out until the taint system exists.
- Bakragore's Final Taint | Decisions D55 L103 | OWNER-DECISION | [DECIDED] Promotion scrolls: D38 stays. There is no source until the taint system exists (tracker row).
- Bakragore's Final Taint | NPC completeness N4 L357 | BUG-OPEN | [OPEN] Bakragore's Final Taint: the promotion scrolls and boss essences drop only under it (owner D38).
- Bakragore's Final Taint | Owner requests "Findings" L372 (2); Chat 5 "Part D: missing loot items" L390 | BUG-FIXED | [DONE] 349c64fc: 40 items TibiaWiki lists were added to items.xml (promotion scrolls among them). The Final Taint drops stay out (D38).
- Bakragore's Final Taint | Phase 6 "Promotion scrolls: a source once the taint system exists" L516 | OWNER-DECISION | [OPEN, waiting] Owner 2026-10-03: keep D38 for now. Nothing gives the five scrolls (+3/+5/+9/+13/+20 wheel points) until Bakragore's Final Taint exists, as in real Tibia. Revisit with the taint system, or if the owner wants an event source.
- Rotten Blood | Phase 3 "#5 Research" L309 | NOTE | [DONE] Rotten Blood creatures spawn on our map.

## The Way of the Monk (wheel points)

- The Way of the Monk | Decisions D55 L103 | OWNER-DECISION | [DECIDED] The 15.11 values include "the monk quest's 10 points for every vocation".
- The Way of the Monk | Phase 4 "Finding: Canary v3.6.1's own Wheel of Destiny code has bugs" L447 | BUG-FIXED | [DONE] The Way of the Monk quest's 10 wheel points went to monks only; real Tibia gives them to every vocation. Fixed in our engine build (35 engine diffs, wheel chat 2026-10-03). The wheel suite checks "the monk quest".
- The Way of the Monk | Phase 6 L516 | NOTE | [DONE] Players earn level points and The Way of the Monk's 10 points (every vocation after the D55 fix).
- The Way of the Monk (monk shrines) | Decisions D29 L77; Owner requests L369 | DESIGN | [DONE] Every spell comes with the level (`toggleLearnSpells = false`), but Wheel of Destiny spells and monk shrine spells are still earned.
- The Way of the Monk (shrines) | Phase 4 "the wheel review" L457 | TEST | [DONE] Test `p4_wheel_shrines` 11/11. It is a wheel-review test; the tracker does not say whether it covers the monk quest's shrines.

## Killing in the Name of… (Grizzly Adams, Paw and Fur) and Walter Jaeger's hunting tasks

- Killing in the Name of (Grizzly Adams) | Phase 3 "#4 Grizzly Adams + Walter Jaeger" L279 | BUG-FIXED | [DONE] 8cdbc1a, 016f288. Tests `p4_grizzly_data` 3/3 (all 42 tasks vs TibiaWiki), `p4_grizzly_flow` 17/17. Fixed:
  - Rank promotions gave no rewards; now real Tibia's experience, achievements and demon backpack.
  - 7 task values differed from TibiaWiki: Gargoyles, Mutated Tigers, Hellspawns, Mammoths, Terramites, Demons, and Ice Golems, whose achievement name raised a Lua error.
  - Kill counting, party sharing, reports and boss access already worked.
- Killing in the Name of (Walter Jaeger) | L279 | BUG-FIXED | [DONE] Test `p4_walter_flow` 10/10 (a bot talks to the NPCs). Fixed:
  - Nobody could buy the Falconer outfit or the Antelope (port keywords caught the words).
  - No answer when points were short.
  - "spent" never answered.
- Killing in the Name of | Phase 3 "#3 Tuning" L278 | DESIGN | [DONE] The hunting-task reroll is kept at 200 (owner). Walter Jaeger's Hunting Task Points shop (Thais) was tested in #4.
- Killing in the Name of | Phase 3 regressions L282, L297, L305; N3 regression L356 | TEST | [DONE] The p4 Grizzly and Walter tests pass in every regression (Grizzly 17/17, Walter 10/10 in the shared NPC regression).
- Killing in the Name of (Elite Hunter) | Decisions D25 L73 | DESIGN | [DONE] Grizzly Adams' Elite Hunter gives a Hall of Fame first.
- Killing in the Name of | Decisions D26 L74 | DESIGN | [DONE] Website highscores include Paw and Fur Points and Hunting Task Points (earned).
- Killing in the Name of | Decisions D27 L75 | DESIGN | [DONE] A Moon Hunts kill also counts for Grizzly, prey and bestiary.
- Killing in the Name of | Chat 5 "Part D: missing loot items" L390 | BUG-FIXED | [DONE] 349c64fc: "the dragon trophy at Grizzly Adams" (pickupable Dragon Trophy 44158 added to items.xml, L372 (2)).
- Hunting tasks (store) | Decisions D11 L130 | OWNER-DECISION | [DECIDED] The Permanent Hunting Task Slot store offer is kept.
- Hunting tasks | Phase 1 "QoL" L187 | NOTE | [DONE] Prey and task hunting are real Tibia; the third prey/task slots stay a store convenience.
- Hunting tasks (Task Board) | Phase 6 "Move to the newest stable version" L514 | OWNER-DECISION | [OPEN, at the upgrade] The official Task Board (#4090) overlaps Moon Hunts (D27). It turns the "Permanent Hunting Task Slot" store offer into the "Weekly Task Expansion". Owner decision then: what buyers of the old slot get.
- Hunting tasks | Phase 4 "Feasibility" L425 | TEST | [DONE] The Lunaris Client shows prey with its hunting tasks data.

## Moon Hunts (our own task system, D27)

- Moon Hunts | Header L8 | NOTE | [DONE] Chat 4 built "Moon Hunts" (D27): 62 hunts offered, 2 closed until reachable. The owner signed it off 2026-10-01 ("for now", improvements later).
- Moon Hunts | Decisions D27 L75 | OWNER-DECISION | [DECIDED] Approved as proposed.
  - Orion the Moonhunter in the Adventurers' Guild; 64 hunts, one hunting ground each (the proposal said 63: a miscount); six lists by level (8/50/100/200/300/500+); 3 hunts at once.
  - Kill credit: everyone who hit it, plus party members sharing experience nearby. A claimed hunt rests 20 hours.
  - Rewards: a quarter of the hunt's base experience times the player's stage, and Moon Marks 1-6 (double on the first clear). No gold.
  - Six ranks gate the shop; Hall of Fame firsts for the top three.
  - Shop items: Moon Backpack, Boisterous Bull, Surly Steer, Obstinate Ox, Doom Knight + addons, Darklight Evoker + addons, Glacier Wyrm, Bog Tyrant, Crimson Fang, prey wildcards.
  - Full text in `deploy/TASK-SYSTEM.md`.
- Moon Hunts | Decisions D28 L76 | OWNER-DECISION | [DONE] The other missing store mounts and outfits are D27's earned-only shop.
- Moon Hunts | Phase 3 "#5 Research + design proposal" L309 | DESIGN | [DONE] ab17938. Research:
  - The datapack already uses Hunting Task Points and Paw and Fur points.
  - Kill credit via the monster's `onDeath`.
  - 646 non-boss creatures spawn on our map, including Rotten Blood, Soul War, Gnomprona, Library, Ingol and the Inferniarchs.
  - The Adventurers' Guild is reachable from 17 temples.
- Moon Hunts | Phase 3 "#5 Moon Hunts in the game" L310 | TEST | [DONE] 287f82d, 4dd6ba1, 8339b96. Tests `p3_moon_hunts` 42/42, `_shop` 13/13, `_npc` 17/17, `_gm` 10/10. Contents:
  - Orion at 32203,32300,6.
  - Quest Log "Moon Hunts" (rank + 3 slots, the tracker refreshed per kill) and `!hunt`.
  - 64 hunts, 62 offered: Cobra Bastion and Nimmersatt's Dragons are closed.
  - GM command `/moonhunts`.
- Moon Hunts | Phase 3 "#5 Moon Hunts on the website" L311 | TEST | [DONE] bd7dadb, 4c43298. Tests `p3_moon_hunts_page.php` 35/35 and highscores 38/38 (19 lists). The outfit service crops Orion's hunter outfit, so the page shows a werewolf instead.
- Moon Hunts | Phase 3 "Findings (chat 4)" L315 | NOTE | Reachability of every 2020-2025 hunting ground:
  - (1) Cobra Bastion: done.
  - (2) Nimmersatt: open.
  - (3) Lion Sanctum: done.
  - (4) Lower Ingol: open.
  - (5) Easier gates than real Tibia: open.
  - (6) [OPEN] Tune kill counts, `expShare` and shop prices in the Phase 7 beta.
  - (7) [OPEN] In-game screenshots of Orion's spot; the outfit service crops some outfits.
  - (8) [DONE] A guild-hall NPC greeting.
  - (9) [OPEN, tests] Test bots that lose connection outside a protection zone stay online 10+ minutes.
  - (10) [DONE] Darklight Evoker and Doom Knight ranks swapped.
  - (11) [NOTE] Firecrawl low credits.
- Moon Hunts | Phase 3 "🛑 Owner check of chat 4" L316 | OWNER-DECISION | [DONE] Signed off as a first version on 2026-10-01 ("there will be enhancements and improvements in the future").
- Moon Hunts | Owner checklist L331-L337 | TEST | [DONE] Owner checklist for chat 4:
  - In game: "adventurer stone", meet Orion, hunt, then check `!hunt` and the Quest Log.
  - As GOD: `/moonhunts <name>, finish` and `marks 600`.
- Moon Hunts | Lion Sanctum chat L406, L411; follow-up L414 | TEST | [DONE] An Ancient Feud's 300 werehyaenas use the Moon Hunts kill-credit rule. The Werelions hunt note was updated; `p3_moon_hunts` 43 then 45.
- Moon Hunts | Chat 5 "Part D" L388 | BUG-FIXED | [DONE] The Cobra Bastion Moon Hunt is open again (63 hunts).
- Moon Hunts | Phase 5 "Ideas carried over" L492 | NOTE | [OPEN, not picked] Screenshots of Orion's spot on /moonhunts.
- Moon Hunts | Phase 6 L514 | NOTE | [OPEN] The Task Board (#4090) overlaps Moon Hunts at the Canary upgrade.
- Moon Hunts | Phase 4 "Feasibility" L425 | TEST | [DONE] Our Moon Hunts window works in OTClient. Its choice lines were cut at 28 letters, fixed in the Lunaris Client branding row (L428).

## Duelling Arenas (Brutus, Shadowpunch, Brom, Roughington)

- Duelling Arenas | Header L8 | NOTE | [OPEN] The Duelling Arenas chat is still to run (prompt `deploy/ARENA-CHAT-PROMPT.md`).
- Duelling Arenas | Decisions D38 L86 | OWNER-DECISION | [DECIDED] The Duelling Arenas get their own chat.
- Duelling Arenas | Decisions D44 L92 | NOTE | [OPEN] Opt-in PvP events are for the Duelling Arenas chat (tracker rows).
- Duelling Arenas | Decisions D65 L113 | NOTE | [DECIDED] The unrun Arena prompt now allows a small engine change for PvP zones as an option beside the map edit.
- Duelling Arenas | Decisions D46 L94 | DESIGN | [DONE] The Helper pauses completely in PvP zones; the server's zone-change event tells the Lunaris Client.
- Duelling Arenas | Decisions D13 L61 | NOTE | [DONE] Arena deaths lose nothing (`p1_world_type`).
- Duelling Arenas | Blocked "Guild wars on world 1" L138 | NOTE | [OPEN] The Lua-only alternative is arena PvP zones on the map.
- Duelling Arenas | NPC completeness "Dialogue" L346 | NOTE | [DONE, pre-N3 state] Brutus answered 2 of his 12 TibiaWiki keywords.
- Duelling Arenas | N3 L356 | OWNER-DECISION | [DONE] Owner (2026-10-01): "write … the 4 Duelling Arena bosses too". N3 wrote their full transcript dialogue.
- Duelling Arenas | N4 L357 | BUG-OPEN | [OPEN] "the four Duelling Arena bosses' fights (own row below)".
- Duelling Arenas | NPC completeness "Duelling Arenas working in full" L360 | DESIGN | [OPEN, own chat] Owner 2026-10-01: "we need to get working the 4 dueling arena bosses to full functionality". Chat 5 research:
  - On Optional PvP, the engine allows player hits only when both players stand on PvP-zone tiles (a map-file flag). None lies within 25 squares of the four supervisors, so the real arenas need the owner's exception for a flags-only map edit (or existing PvP rooms).
  - Victor at the Thais arena spot is scripted as a potion seller.
  - Brutus' stray "}}" was fixed (f574ef43).
  - Real Tibia removed the arenas (TibiaWiki: deprecated, not in the 15.11 NPC list), but they are on our map.
  - Still to build: starting a fight through the NPC (modes, team sizes, anteroom, time limits, cancel rules), the arena as a PvP zone with no loss, and winners and prizes as in the transcripts.
  - Order: check Canary/OTServBR first, then design, owner, build, bot tests (Opus, max effort).
- Duelling Arenas | Chat 5 intro L377 | NOTE | [OPEN] The Duelling Arenas went to their own chat.
- Duelling Arenas | Session logs L564, L565, L566 | NOTE | [OPEN] "Next" lines list the Duelling Arenas chat.
- Duelling Arenas (Shadowpunch) | N4 L357 | NOTE | [OPEN] Shadowpunch's first aid potions: no shop, not in the 15.11 trade data.

## Svargrond Arena

- Svargrond Arena | Decisions D25 L73 | DESIGN | [DONE] "Svargrond Arena Warlord" is one of the ten classic quests that give a Hall of Fame first.
- Svargrond | N3 L356; Owner requests L372 (4) | TEST | [DONE] Test `n3_svargrond_and_port_hope` 320/320. Svargrond's 3 guards use the TownGuard swear reaction.

## Soul War

- Soul War | Phase 3 "Findings (chat 3)" L306 (5) | NOTE | [OPEN] Covered in the Hall of Fame as boss firsts only; quest firsts once N4/N5 land.
- Soul War | Phase 3 "#5 Research" L309 | NOTE | [DONE] Soul War creatures spawn on our map.
- Soul War | Phase 3 "Findings (chat 4)" L315 (5) | BUG-OPEN | [OPEN] Easier than real Tibia: the Feaster of Souls and Soul War entrances check only level 250. Decide in N4/N5 whether to add the real gates.
- Soul War (Goshnar's Malice) | Owner requests "Findings" L372 (1); Decisions D30 L78 | OWNER-DECISION | [ACCEPTED, revisit later] Goshnar's Malice has 300,000 health here vs 550,000 on TibiaWiki, one of 165 creatures that differ. D30: keep ours for now and revisit later (Owner to-do L35).
- Soul War (taint) | Blocked "Client's Cyclopedia Highscores" L143 | NOTE | [OPEN, engine] Goshnar's Taint (with Loyalty, Achievements, Charms, Drome and Boss Points) exists in the code but is not offered by Canary v3.6.1's client highscores.
- Soul War (taint) | Phase 6 "Findings: command bugs" L518 (5) | BUG-FIXED | [DONE] `/removetaint` checked the caller's own taint. Fixed in chat 5 A5 (`a5_broken_commands` 22/22).

## Ferumbras' Ascension

- Ferumbras' Ascension | Phase 3 "Findings (chat 3)" L306 (5) | NOTE | [OPEN] Covered in the Hall of Fame as boss firsts only; quest firsts once N4/N5 land.

## Area access gates (2020-2025 areas; quest-gated entry)

- Cobra Bastion | Header L8; Phase 3 L315 (1); Chat 5 L388 | BUG-FIXED | [DONE] 8028f9e0, test `d1_cobra_bastion` 9/9. The boat at the broken bridge (30255) and the hawser back (30256) work, level 250+ (TibiaWiki). The Moon Hunt is open (63).
- Azzilon | Phase 3 "Findings (chat 4)" L315 (5) | BUG-OPEN | [OPEN] Easier than real Tibia: no No Rest for the Wicked gate. Decide in N4/N5.
- Marapur / Temple of the Moon Goddess | L315 (5) | BUG-OPEN | [OPEN] Easier than real Tibia: no Within the Tides gate. Decide in N4/N5.
- Feaster of Souls | L315 (5) | BUG-OPEN | [OPEN] The entrance checks only level 250. Decide in N4/N5.
- Falcon Bastion | L315 (5) | BUG-OPEN | [OPEN] No level check. Decide in N4/N5.
- Azzilon / 2020-2025 areas | NPC completeness "Presence" L344, L347 | NOTE | [OPEN] 144 NPCs have no file, nearly all from 2020-2025 areas and quests: Bounac, Candia, Rascacoon, Podzilla, Moonfall/Silvertides, Iksupan, Ingol, Oskayaat, Azzilon, Dream Labyrinth, Book World. Crystal Server has about 20 of them (Bounac, Hector, some Azzilon/Book World).
- Bounac and other area packs | N4 L357 | NOTE | [OPEN] The 144 come with their quests and areas. For each pack, check whether the area is on our map (mapaudit BOX), which creatures and items exist in 15.11, and how big the quest is. Start with small packs (Ravenous Madness, Bounac's NPCs from Crystal Server). The large 2023-2025 packs (Rascacoon, Podzilla, Moonfall) are world content, decided one by one.
- Oskayaat | Blocked "MAP-015 Oskayaat underground" L137 | NOTE | [BLOCKED, map] Needs an .otbm edit. The Lua alternative: the crack says "too narrow" until the tile exists (done). The tracker does not tie it to a quest.

## Hall of Fame classic quests (D25: a first at the quest's last step)

- Annihilator | Decisions D25 L73 | DESIGN | [DONE, recording built] One of ten classic quests recorded "at their last step". Tests `p3_hof_record` 27/27 and `p3_halloffame_page.php` (the website has a quests section, L304). The tracker does not say whether each quest's last step was tested in game.
- Demon Oak | D25 L73 | DESIGN | [DONE, recording built] Hall of Fame first at the last step. Per-quest in-game trigger: [UNKNOWN].
- Pits of Inferno | D25 L73 | DESIGN | [DONE, recording built] Same. [UNKNOWN] per-quest trigger test.
- Inquisition | D25 L73 | DESIGN | [DONE, recording built] Same. [UNKNOWN] per-quest trigger test.
- In Service of Yalahar | D25 L73 | DESIGN | [DONE, recording built] Same. [UNKNOWN] per-quest trigger test.
- Wrath of the Emperor | D25 L73 | DESIGN | [DONE, recording built] Same. [UNKNOWN] per-quest trigger test.
- Children of the Revolution | D25 L73 | DESIGN | [DONE, recording built] Same. [UNKNOWN] per-quest trigger test.
- New Frontier | D25 L73 | DESIGN | [DONE, recording built] Same. [UNKNOWN] per-quest trigger test.
- Grand Postman | D25 L73 | DESIGN | [DONE, recording built] Same. [UNKNOWN] per-quest trigger test.
- Svargrond Arena (Warlord) | D25 L73 | DESIGN | [DONE, recording built] Same. [UNKNOWN] per-quest trigger test.
- Hall of Fame quests | Phase 3 "#6 Hall of Fame: website" L304; Session log L570 | NOTE | [DONE] The website shows a quests tab; the in-game Hall of Fame covers "10 quests".
- Hall of Fame quests | Phase 3 "Findings (chat 3)" L306 (5) | NOTE | [OPEN] More quests for the Hall of Fame once the N4/N5 quest work lands. Soul War, Ferumbras' Ascension and Grimvale are covered as boss firsts.

## Other quests named as missing or partial (N2 / N3 / N4 lists)

- Scatterbrained Sorcerer | NPC completeness "N2 follow-ups" L355 (2) | BUG-OPEN | [OPEN] A Frog and Grodrik are not spawned; their role is a missing quest (no transcript). A Frog's current text is not CipSoft's. N4/N5.
- Top of the City | L355 (2) | BUG-OPEN | [OPEN] Jimmy (summons assassins) is not spawned; missing quest. N4/N5.
- Blood Brothers | L355 (2) | BUG-OPEN | [OPEN] A Fading Memory (the ghost's tear step) is not spawned; missing quest. N4/N5.
- The Primal Ordeal | L355 (2) | BUG-OPEN | [OPEN] Gnominer is not spawned; role unknown. N4/N5.
- Twenty Miles Beneath the Sea | N2 L354; L355 (3) | BUG-OPEN | [OPEN] Mr Brandon and the Guardian of the Deep Seas were spawned by N2. Their quest parts are not built (Mr Brandon's ring, the Guardian's "assist"). N4/N5.
- Oramond (Dr Merlay's letters) | N2 L354; L355 (3); N4 L357 | BUG-OPEN | [OPEN] Dr Merlay was spawned by N2. His letters (Oramond) are not built, nor Emily's news and Henry's letters. Emily's "emily" answer for female players waits for male/female lines.
- Glooth Bandits | N3 L356; N4 L357 | BUG-OPEN | [OPEN] Elbert (Glooth Bandits' capsules) is one of the 9 NPCs whose talk is a quest; N4. The seven Lower Glooth Factory staff were spawned by N2 (L354).
- Desert Dungeon | N4 L357 | BUG-OPEN | [OPEN] Adrenius' Netlios questions (Desert Dungeon).
- Threatened Dreams | N4 L357 | BUG-OPEN | [OPEN] Side missions not built: the Tooth Fairy's presents for children, map parts and tooth collection; the Grumpy Stone's back-scratching mission and map part (listed twice in the row).
- Threatened Dreams (Tooth Fairy) | N2 follow-ups L355 (7) | NOTE | [ACCEPTED] The client has the Tooth Fairy at Fae Village; TibiaWiki and ours have her near Ab'Dendriel. Kept.
- Mysterious Ornate Chest | N3 L356; N4 L357 | BUG-OPEN | [OPEN] The 'walls of testimony' puzzle (not in the 15.11 client). One of the 9 quest-talk NPCs.
- Repenter tasks (Ashari) | N4 L357 | BUG-OPEN | [OPEN] Ashari's Repenter tasks: her greeting offers them.
- Quandon's Ghost | N4 L357 | BUG-OPEN | [OPEN] Listed among N4 quest talk not built.
- Kilmaresh | N4 L357; N3 L356; N2 L354 | BUG-OPEN | [OPEN] Not built: the Crowned Tree's gift and The Empress' audience. The Crowned Tree was moved to the client's place by N2 and is a quest-talk NPC (N4).
- Guide Meruka | N4 L357 | BUG-OPEN | [OPEN] Guide Meruka's guide services.
- Grubokk's revolt | N4 L357 | BUG-OPEN | [OPEN] Grubokk's revolt task.
- The Secret Library | N4 L357; NPC completeness "Dialogue" L346 | BUG-OPEN | [OPEN] Oberon's phases (The Secret Library). Listed both as right to only greet (L346) and as N4 talk (L357).
- The Secret Library | Owner requests "Findings" L372 (3) | BUG-FIXED | [DONE] Chat 5 Part D: the three Secret Library flowers got TibiaWiki's loot.
- Blue Grotto | N4 L357 | BUG-OPEN | [OPEN] Old Rock Boy's map mark (Blue Grotto) and Deepling news.
- Peaceful Pooka dream game | N3 L356; N4 L357 | BUG-OPEN | [OPEN] The Peaceful Pooka's dream game.
- Marriage (Llathriel) | N4 L357 | BUG-OPEN | [OPEN] Llathriel's wedding ceremony needs a marriage system (blank wedding rings and outfit boxes; divorce refused).
- Benevola's starving wolf | N4 L357 | BUG-OPEN | [OPEN] Benevola's starving-wolf mission: magic traps, bring the shrunk wolf.
- 20th-anniversary NPCs | N3 L356 | NOTE | [ACCEPTED] Lora and Vigintius are 20th-anniversary NPCs not in 15.11.
- An Orc Guard | N3 L356 | NOTE | [ACCEPTED] Never answers, as in Tibia.
- Cassino / Larfion | N3 L356 | NOTE | [ACCEPTED] Cassino is on OTServBR's add-on map, which is off. Larfion the Shaman is in the client but has no lines anywhere.
- The Ice Islands | NPC completeness "N1 follow-ups" L353 (4) | BUG-OPEN | [OPEN] Quest-gated sale through dialogue: Hjaern sells shards after The Ice Islands.
- Dark Trails | L353 (4) | BUG-OPEN | [OPEN] Quest-gated sale through dialogue: Jondrin's necrometer.
- Captain Haba (bait) | L353 (4) | BUG-OPEN | [OPEN] Quest-gated sale through dialogue (bait). The tracker does not name the quest.
- Quest/seasonal extras | L353 (7) | NOTE | [ACCEPTED] 20 extras that no NPC trades in CipSoft's data are kept (quest and seasonal items: Valentina, Messenger of Santa, Hairycles…).
- Bigfoot's Burden | Phase 4 "Finding: NPC keywords on the game screen" L439 | BUG-FIXED | [DONE, client] 3d117b92. The gnomes' test line "{A}) ..." in Bigfoot's Burden was lost entirely in OTClient (console too). Fixed by `npc-text-keywords.diff`, test `p4_npc_screen_text` 25/25.
- Cults of Tibia | Phase 5 "Creature list … every creature animated" L482 | BUG-FIXED | [DONE] d82682dd, 679c74dc. The Cults pillars and symbols had wrong looks in the datapack; fixed in both copies (in the game from Canary's next start).
- Treasure Island | NPC completeness L344; N2 L354 | NOTE | [DONE, quest unknown] Treasure Island's three NPCs had scripts but were not spawned; N2 spawned them. The tracker says nothing about a quest there.
- Spike tasks | NPC completeness "Dialogue" L346 | NOTE | [ACCEPTED] The Spike task creatures only greet; right that way (quest objects).

## Generic / system-level quest issues

### Quest log (`lib/core/quests.lua`)
- Quest log | NPC completeness "N5 Missions NPCs offer" L358 | DESIGN | [OPEN] For each NPC with a mission keyword, check that the quest runs end to end (the audit only sampled quests; N3/N4 add more). Tie into the quest log (`lib/core/quests.lua`).
- Quest log | Phase 3 "Findings (overnight)" L359 (6) | NOTE | [OPEN] Tibia Tales missions must be numbered without a gap (the quest code counts them).
- Quest log | N4 L357 | DESIGN | [OPEN] Storage and Quest Log numbers kept apart per design:
  - Child of Destiny catalog 055
  - Goblin Merchant 057
  - Venore Daily Tasks 056
  - The Curse Spreads: Grimvale's 054, mission 54003
  - Ravenous Madness: Tibia Tales mission [17] (58001)
- Quest log | D40 L88 (D-AF9); L402, L412 | DESIGN | [DONE] Quest Log "Grimvale Quest" with An Ancient Feud and Rhargu's Demand. The ring step names the working column.
- Quest log | Phase 3 L310 | DESIGN | [DONE] Quest Log "Moon Hunts": rank + 3 slots, refreshed per kill.
- Quest log | Phase 4 "Feasibility" L425 | TEST | [DONE] The quest log works in OTClient 4.1 against our server.
- Quest log | N2 follow-ups L355 (1) | BUG-OPEN | [OPEN] The Rookie Guard quest log tells players to go to the Isle of Destiny (route not built).
- Quest tracker | Phase 4 "Finding: test runs leave progress on Bot Tester 9" L443 | NOTE | [CLOSED] Bot Tester 9 keeps a tracked quest, titles and progress in Canary's KV store from test runs. Clear the `player.22.*` rows while stopped. Owner: not a concern.
- Quest tracker | L414 | TEST | [DONE] 56797ee1: GOD's tests clear their quest-tracker entries.
- Quest tracker (competitor) | Phase 4 "Research" L423 | NOTE | [NOTE] RubinOT's client lists a quest tracker among its features.

### Storages
- Storages | Phase 0 "Baseline: storage-check" L154 | TEST | [DONE] `tools/storage-check.php`: 2,610 known paths, 0 missing.
- Storages | Regressions L192, L235, L282, L297, L305, L308 (2,618), L314 (2,623), L413 (2,625), L414 (2,626), L447, L564, L565 | TEST | [DONE] storage-check stays at 0 missing in every regression; the path count grows as quests are added.
- Storages | N4 L357 | DESIGN | [OPEN] Free storage blocks reserved by the designs:
  - Child of Destiny 44001-44030 (uses 44001-44016)
  - Goblin Merchant 44031-44049 (L359: 44031-44050 kept)
  - Venore Daily Tasks 44051-44061
  - Ravenous Madness 47971-47977 (a new U13_32 block)
  - The Curse Spreads 45163-45168
- Storages | L359 (3) | BUG-OPEN | [OPEN] The Curse of the Full Moon is tracked by no storage.
- Storages | L315 (3)/(4) | NOTE | `GrimvaleQuest.AncientFeudDoors`/`AncientFeudShortcut` were never set; fixed by An Ancient Feud. `CradleOfMonsters.Access.LowerIngol` is never set: [OPEN].
- Storages | Phase 6 "Findings: command bugs" L518 (5) | BUG-FIXED | [DONE] `/getstorage` and `/setstorage` by storage name were broken; fixed in chat 5 A5.
- Storages (bestiary) | Blocked L145 | NOTE | [BLOCKED, engine] Canary writes the bestiary storage without the update event, so the Hall of Fame polls every 10 minutes and at logout.
- Storages (KV) | L443 | NOTE | [CLOSED] Canary keeps some progress (tracked quest, titles) in its KV store, outside the test runners' row restore.

### Chests and the reward chest
- Reward chest | Decisions D25 L73 | DESIGN | [DONE] A boss's team is the reward chest's participant list (damage dealt, damage taken, healing). For bosses without a chest: everyone who damaged it.
- Reward chest | Phase 3 "#6 Hall of Fame: recording" L303 | NOTE | [ACCEPTED, engine] Real kills of Grorlam (reward chest) and Robby the Reckless (no chest) by a bot. Finding: a reward boss's participants come from its target list, so a boss killed before it targets anyone gives no loot to anyone. Real fights are fine.
- Reward chest | Decisions D24 L72 | NOTE | [DONE] The economy snapshot counts gold in reward chests.
- Reward chest | L417 (8) | BUG-OPEN | [OPEN, engine] `player:removeReward(id)` uses 32-bit ids and never removes; Lua cannot move items out of a reward container.
- Reward chest | Phase 4 "Findings: left for later from the wheel review" L458 (12) | NOTE | [OPEN] Five archfoes without reward chests drop gems into the corpse. No NPC buys or sells fragments, which TibiaWiki lists as traded.
- Quest chests | L359 (2) | BUG-OPEN | [OPEN] The Isle of Destiny's empty knight cellar chests would hand out the chest item itself.
- Quest chests | L359 (6) | BUG-OPEN | [OPEN] The Ravenous Madness brass-shod chests have no item name.
- Quest chests | N4 L357 | BUG-OPEN | [OPEN] The Mysterious Ornate Chest puzzle is not built.
- Levers | (no match) | NOTE | [UNKNOWN] The tracker never mentions levers (0 hits for "lever").

### Doors and teleports
- Doors | D40 D-AF10, D-AF12 L88; L405; L407 | DESIGN | [DONE] The phrase door, three door keys, and the column's entrance script needed an unobtainable key (fixed).
- Doors | D38 L86; L388 | DESIGN | [DONE] Vasko opens only his Laboratory door.
- Teleports | Phase 0 "Baseline: mapaudit" L155 | TEST | [DONE, baseline] The mapaudit issue files hold lua 60, spawn-monster 774, spawn-npc 18, **teleport 1523, teleport-runtime 9**, waypoint 2 lines. 0 new lines in every later baseline. The known teleport issue lines are not itemised in the tracker.
- Teleports | Phase 6 "Upstream sync" L513 | NOTE | [OPEN, watch] Upstream pull request to watch: **#4127, quest portal authorization**.
- Teleports | L279/L383 (Peter), L359 (Inigo) | BUG-FIXED | [DONE] Two NPC teleport bugs fixed: Peter's gate, and Inigo's Rookgaard send.

### Bosses (quest bosses, cooldowns, respawn)
- Bosses | Phase 3 "#1 Event calendar" L274 | NOTE | [ACCEPTED] Canary's `bosscooldown` event only changes the Cyclopedia display; the real cooldowns are set by dozens of quest scripts. Not used: 29 Jan got Fast Respawn 2x instead. Rapid Respawn also speeds up quest-room bosses that respawn from the map (engine; they already respawn in 60-90 s).
- Bosses | Decisions D44 L92 | NOTE | [OPEN, later chat] Crash compensation: boss cooldowns reset after a confirmed crash, plus a public policy (tracker row for later chats).
- Bosses | Phase 3 "#3 Tuning" L278 | DESIGN | [DONE] The boosted boss is an archfoe, with no repeat in 30 days, and everyone's cooldown reset; written at the server save.
- Bosses | Decisions D25 L73; L303 | DESIGN | [DONE] Every boss of the Bosstiary gives a Hall of Fame first (250 types; 242 found at startup).
- Bosses | L417 (7), L416 (2) | BUG-FIXED | [DONE] Quest boss timers set to TibiaWiki's 20 h: the Grimvale minis and An Ancient Feud's four beasts (Canary had 10 h). Tests `gv1_minis_timer` 17/17 and `af10_boss_timer` 14/14.
- Bosses | Decisions D17 L65 | DESIGN | [DONE] The Dragon Slayer outfit and the tournament house items stay as event and boss rewards.
- Bosses | Phase 5 "Every creature pictured (Brain Head)" L481; Phase 3 L280 (2) | BUG-FIXED | [DONE] 3f35474b. The boosted boss Brain Head is item-shaped; 297 new pictures. 10 creatures keep the fallback: Canopic Jars, Cosmic Energy Prisms A-D, Demon Summoner, Electric Sparks, Spyrat, Void. Originally 30 item-shaped quest-object creatures had no picture (Brain Head, Generator, Void…).
- Bosses (looks) | Phase 5 "Findings (chat 1)" L495 (19) | BUG-OPEN | [OPEN] Deaththrower, Flamethrower, Magicthrower, Plaguethrower, Shredderthrower, Magic Pillar and Pillar all look like object 2190. Check their looks in the datapack. The tracker does not tie them to a quest.
- Bosses (health) | D30 L78; L372 (1) | OWNER-DECISION | [ACCEPTED, revisit] 165 creature health/experience differences from TibiaWiki are kept for now (e.g. Goshnar's Malice).
- Bosses (loot) | Owner requests L370, L372 (3) | TEST | [DONE] a668a60, loot audit. Tests include `q1016` (a quest-numbered test, purpose not stated) with `mon003`-`mon005` and `mon015`-`mon018`. 26 creatures with no loot were checked: most are a boss's forms or summons and are right to drop nothing.

### NPC dialogue system (N1-N5)
- N3 | NPC completeness N3 L356 | DESIGN | [DONE] 15 batches; 190 silent NPCs → 76 → 63 at the end.
  - Of the 63: 9 talk in real Tibia, but their talk is a quest, event or route (N4): the Mysterious Ornate Chest, the Crowned Tree, the Peaceful Pooka, Elbert, Asralius, the Isle of Destiny's Weaponmaster, Lora, Vigintius, An Orc Guard.
  - 7 only greet (quest parts); 45 have no known lines; 2 were checked by hand.
  - Workflow: `deploy/n3/<city>.json` → `tools/npc-audit/n3-apply.php` → test `deploy/tests/n3_<city>.lua` → `npc-regression.ps1`.
- N3 | Header L8 | NOTE | [DONE] "N3 finished (190 -> 63 silent: the rest have no known lines or are quest parts, N4)".
- N4 | NPC completeness N4 L357 | DESIGN | [OPEN] "Missing NPCs = missing content". Status: todo; the Lion Sanctum is done; six designs are ready (commits 7407209d, c5d5dbb3, 9ff9e8cf).
- N5 | L358 | DESIGN | [OPEN] Mission NPCs: quest-side end-to-end check.
- N1/N2 order | NPC completeness L351 | OWNER-DECISION | [DONE] Owner: N1 first, then N2; "Next: N3, N4, N5 as proposed unless the owner reorders".
- NPC pattern scan | L359 (1) | TEST | [DONE] Every NPC and quest script was scanned for the `and ... or MsgContains` precedence bug: only Inigo had it.
- NPC spawns outside the world | N2 follow-ups L355 (8); L416 (5) | BUG-OPEN | [OPEN] 13 NPC spawns sit at coordinates outside the world (Tereban, Chief Grarkharok, Sane Mage, Halif, Azil, Asima, Mugluf, Habdel, Edoch, Dorbin, Yalahari, Palimuth, Julius). Halif, Mugluf and Asima matter for An Ancient Feud.
- NPCs on blocked tiles | N2 follow-ups L355 (9) | NOTE | [ACCEPTED] Yawno and A Sleeping Dragon stand on blocked tiles (as in the client).
- NPC name | N2 follow-ups L355 (5) | BUG-OPEN | [OPEN] The Lesser Messenger of Heaven type shows the name "Messenger of Heaven": check its in-game name.
- NPC keywords in OTClient | L439 | BUG-FIXED | [DONE, client] 267 of 2,456 datapack NPC lines with keywords showed wrong on screen and 29 were lost entirely, including quest NPCs (Bigfoot's Burden gnomes, Cornell). Fixed.
- Client word wrap | Phase 4 "Finding: OTClient's word wrap" L441 | BUG-OPEN | [OPEN, partly done] NPC windows and other wrapped texts can lose a letter at a line's end. The login screen is fixed; the other windows are to check in the next client pass.

### Test harness / quest bot
- Quest bot | L413 | TEST | [DONE] Method:
  - one-tick visits
  - NPCs moved next to the bot
  - kills from Lua outside the Thais temple
  - `run.ps1 "@say <text>"` (L405)
  - GOD and Bot Testers 1/2 restored exactly; no quest storage left on them
- Quest bot | L410 | TEST | [DONE] The whole-quest bot run pattern (`af8_full`): from "never started" to the end, everything taken back.
- Quest bot | L417 (11) | BUG-OPEN | [OPEN] Kill tests do not restore shielding tries or weapon proficiency.
- Quest bot | Phase 3 L315 (9) | NOTE | [OPEN] Test bots that lose their connection outside a protection zone stay online 10+ minutes. Run tests needing offline bots after a restart. The regression runner needs `TIBIAOT_BOT_SECURE=0` for `p1_world_type`.
- Quest bot | N3 L356; Session log L567 | NOTE | [ACCEPTED] The Percht sleighs stay out of the bot test (Percht Island's monsters kill the test bot). The test bot also died near An Ancient Priest's monsters (N3, 2026-10-01).
- Quest bot | Phase 2 findings L264-265; Header L14-17 | NOTE | [ACCEPTED] A test wrapper that restarts Canary hangs a caller that piped its output. Use `Start-Process` and output files.
- NPC regression | L356, L413, L414 | TEST | [DONE] `deploy/tests/npc-regression.ps1` (npc0xx, n2, Hector, Grizzly, Walter, royal guards, a2, every city): 51 tests, 3,052 checks, 0 failed at the last recorded run.
- Quest playtest guide | Session log 2026-10-04 L541 | NOTE | [OPEN] The game content chat is to write a playtest guide, `deploy/QUESTS-PLAYTEST.md`, for the new quests.

### Achievements, highscores, Hall of Fame
- Achievements | Decisions D25 L73 | DESIGN | [DONE] Achievement points are not a Hall of Fame first; there is a highscore instead (D26).
- Achievements | Blocked L143 | NOTE | [BLOCKED, engine] The client's Cyclopedia highscores do not offer Achievements, Boss Points, Drome or Goshnar's Taint; the website does (D26).
- Achievements | L279 | BUG-FIXED | [DONE] Grizzly rank achievements are given now; the Ice Golems' achievement name raised a Lua error (fixed).
- Achievements | L359 (3) | BUG-OPEN | [OPEN] "Over the Moon" (The Curse Spreads) is never given.
- Achievements | L408 | TEST | [DONE] "Drama in Darama" is part of An Ancient Feud step 7.
- Achievements / titles | L443 | NOTE | [CLOSED] Bot Tester 9 holds four titles from test runs (Trolltrasher, Apex Predator, Cyclopscamper, Legend of the Axe).

### Outfits, addons, mounts tied to quests or rewards
- Outfits | Chat 5 A5 L385; Session log L566 | BUG-FIXED | [DONE] The `/addaddon` test found that men could never own the Illuminator outfit (outfits.xml; an upstream bug too).
- Outfits/mounts | Phase 6 L518 (5) | BUG-FIXED | [DONE, A5] `/addmount all` missed ids 232-236; `/addaddon all` missed 10 outfits.
- Outfits | Phase 2 "Engine bug: removed outfits came back at login" L230; L266 | BUG-FIXED | [DONE] 6d75bac, 059b377. Any future script that takes an outfit away (e.g. a quest that removes one) must use `Player.removeOutfitsForever`, not `removeOutfit`.
- Outfits | Phase 3 L309 | NOTE | [DONE] `outfits.xml` and `mounts.xml` marked 5 outfits and 8 mounts "store", but no offer or script gave them. Now sold (D28) or earned (D27).

### Other system notes
- Player changelog | Phase 5 "Player changelog" L484 | NOTE | [DONE, claim] The row is titled 'Player changelog ("every quest works": the audit fixes and the tracker in plain words)': 96 entries. Treat "every quest works" as a public claim; the N4/N5 rows above show many quests are still missing.
- Spells | D29 L77; L369 | DESIGN | [DONE] Teachers no longer gate spells; Wheel and monk-shrine spells are still earned.
- Regeneration in quest rooms | Blocked L146; D45 L93 | NOTE | [OPEN, engine] Health regenerates in every protection zone, "quest rooms too", with a daily-reward streak. The owner wants real Tibia's Resting Areas only (engine fix with D42).
- Level 8/9 quirk | D42 L90; L414; L416 (6); L417 (10) | BUG-OPEN | [OPEN, engine; Lua guard in place] Affects quest test bots (Bot Tester 2 drift).
- Upstream | Phase 6 L513 | NOTE | [OPEN] The quest portal authorization pull request (#4127) is to watch.
- Hidden-content warning | Phase 3 L274 | NOTE | [ACCEPTED] "dozens of quest scripts" set the real boss cooldowns, not the Cyclopedia display.

## Owner to-do / Blocked / left-for-later items about quests

### Owner to-do (L19-L44)
- An Ancient Feud | Owner to-do L27 | OWNER-TODO | [OPEN] Playtest with `deploy/LION-SANCTUM-PLAYTEST.md` and say how to proceed (Lion Sanctum follow-up chat, 2026-10-02, kept open).
- Quest designs (D-IoD, D-CS, D-VD, D-GM, D-RM) | Owner to-do L43 | OWNER-TODO | [OPEN] Read `deploy/OVERNIGHT-REPORT-2026-10-04.md` and confirm or change its decisions (part 3), including "the six quest designs' lists". Only five ids are named; the sixth design, Peter, has nothing left to decide.
- Inigo (Dawnport) | Owner to-do L44 | OWNER-TODO | [OPEN, optional] Post the Inigo bug to upstream Canary (`deploy/upstream/report-inigo-rookgaard.md`).
- D30 health/experience (quest bosses) | Owner to-do L35 | OWNER-TODO | [OPEN, later] "revisit D30 (health/experience)".
- (No other Owner to-do row mentions quests: rows L26, L28-L34 and L36-L42 cover signing, Discord, SMTP, payments, host, backups and ads.)

### Decisions still "to confirm"
- Ravenous Madness | D-RM L123 | OWNER-DECISION | [TO CONFIRM] D-RM3..D-RM20 and "Lines written by us".
- Isle of Destiny | D-IoD L124 | OWNER-DECISION | [TO CONFIRM] D-IoD3..D-IoD25.
- Goblin Merchant | D-GM L125 | OWNER-DECISION | [TO CONFIRM] All except D-GM1 and D-GM5.
- Venore Daily Tasks | D-VD L126 | OWNER-DECISION | [TO CONFIRM] All except D-VD1.
- The Curse Spreads | D-CS L127 | OWNER-DECISION | [TO CONFIRM] All except D-CS5 and D-CS6.
- Narai (Isle of Destiny) | D37 L85 | OWNER-DECISION | [STALE → resolved by D-IoD L124] "To confirm: Paladin Narai's transcript has no line for three right quiz answers".

### Blocked table (L132-L146): quest-relevant rows
- Oskayaat | Blocked L137 (MAP-015) | NOTE | [BLOCKED, map] Oskayaat underground needs an .otbm edit; the crack says "too narrow" (done). Not tied to a quest in the tracker.
- Highscores (Achievements, Boss Points, Goshnar's Taint, Drome) | Blocked L143 | NOTE | [BLOCKED, engine] The client lists only 9 categories; the website covers the rest.
- Bestiary completions | Blocked L145 | NOTE | [BLOCKED, engine] The Hall of Fame polls every 10 minutes and at logout.
- Regeneration in protection zones ("quest rooms too") | Blocked L146 | NOTE | [BLOCKED, engine] Engine fix with D42 (D45: as real Tibia).
- (L136 shared account, L138 guild wars / arena PvP zones, L139 house level, L140 Founder title, L141 Report window, L142 house bids (mentions "no Rookgaard"), L144 shared-square spells: not quest items. L138 matters for the Duelling Arenas.)

### Left-for-later and open findings about quests
- Phase 3 "Findings (chat 3)" L306 (5) | NOTE | [OPEN] More quests for the Hall of Fame after N4/N5.
- Phase 3 "Findings (chat 4)" L315 (2), (4), (5), (6), (7), (9) | BUG-OPEN | [OPEN] The open reachability items:
  - (2) Nimmersatt / 20 Years a Cook
  - (4) Lower Ingol / Cradle of Monsters
  - (5) quest gates: Azzilon, Marapur, Feaster of Souls, Soul War, Falcon Bastion
  - (6) beta tuning of Moon Hunts
  - (7) Orion screenshots
  - (9) test bots offline
- NPC completeness "N1 follow-ups" L353 (4), (7) | BUG-OPEN | [OPEN] Quest-gated dialogue sales (Hjaern/The Ice Islands, Jondrin/Dark Trails, Captain Haba bait); quest/seasonal extras kept.
- NPC completeness "N2 follow-ups" L355 (1)-(3), (5), (8) | BUG-OPEN | [OPEN] Items still open:
  - (1) Isle of Destiny route
  - (2) unspawned NPCs whose quest is missing (Scatterbrained Sorcerer, Top of the City, Blood Brothers, Primal Ordeal, Menesto)
  - (3) quest parts of spawned NPCs (Shadows of Yalahar, Twenty Miles Beneath the Sea, Dr Merlay's letters)
  - (5) the Messenger of Heaven name
  - (8) 13 spawns outside the world
- NPC completeness N4 L357 | BUG-OPEN | [OPEN] The full N4 list (see the per-quest headings above).
- NPC completeness N5 L358 | DESIGN | [OPEN] Mission NPCs end to end; quest log tie-in.
- Phase 3 "Findings (overnight chat, quest designs)" L359 (2)-(6) | BUG-OPEN | [OPEN] (1) Inigo is done; (2) Isle of Destiny, (3) The Curse Spreads, (4) Venore Daily Tasks / Goblin Merchant, (5) Goblin Merchant and (6) Ravenous Madness findings are open. Row status: "doing ((1) done 2026-10-04)".
- Duelling Arenas L360 | DESIGN | [OPEN] Own chat (`deploy/ARENA-CHAT-PROMPT.md`).
- Lion Sanctum findings L416 (5) | BUG-OPEN | [OPEN] Halif, Mugluf and Asima spawns outside the world.
- Lion Sanctum follow-up findings L417 (8), (9), (11) | BUG-OPEN | [OPEN] removeReward and reward container (engine), the Tibian clock (engine, accepted), test restore of shielding and proficiency.
- Phase 4 "Findings: left for later from the wheel review" L458 (12) | NOTE | [OPEN] Archfoes without reward chests drop gems into the corpse; no fragment trader.
- Phase 4 "Findings: left for later (forge and engine audit)" L434 | NOTE | [OPEN, not quest] Items (1)-(16) are engine and client; none names a quest. (8) Gnomprona's lone exaltation forge pieces open the forge: an area item, not a quest.
- Phase 6 "Promotion scrolls" L516 | OWNER-DECISION | [OPEN, waiting] Bakragore's Final Taint / the taint system.
- Phase 6 "Move to the newest stable version" L514 | OWNER-DECISION | [OPEN, at the upgrade] Task Board #4090 vs Moon Hunts and the Permanent Hunting Task Slot.
- Phase 6 "Upstream sync" L513 | NOTE | [OPEN, watch] #4127 quest portal authorization.
- Decisions D44 L92 | NOTE | [OPEN, later] Crash compensation (boss cooldown resets).
- Phase 5 "Ideas carried over" L492 | NOTE | [OPEN, not picked] Orion's spot screenshots on /moonhunts.

### Session-log "Next" lines that concern quests
- L541 (2026-10-04, overnight chat morning) | NOTE | [OPEN] `deploy/GAME-CONTENT-CHAT-PROMPT.md`: datapack only, sharing the local Canary. Order:
  1. the Inigo fix
  2. one round of the designs' biggest decisions, with Narai's four lines
  3. Ravenous Madness
  4. the Isle of Destiny (it takes over `deploy/NARAI-CHAT-PROMPT.md`)
  5. Goblin Merchant
  6. Venore Daily Tasks
  7. The Curse Spreads
  8. `deploy/QUESTS-PLAYTEST.md`
  Recommended model: Opus 5.5, extra-high effort. Steps 1 and 2 are recorded as done (L359 (1), D-RM..D-CS).
- L548 (2026-10-04, overnight chat) | NOTE | [DONE] Package C: quest designs in `deploy/quests/` for Isle of Destiny, The Curse Spreads, Norman's jobs and Peter (7407209d), Goblin Merchant (c5d5dbb3) and Ravenous Madness (9ff9e8cf). Next: "a game chat: Inigo first, then the quest designs".
- L564 (2026-10-02, Lion Sanctum follow-up) | OWNER-TODO | [OPEN] Playtest An Ancient Feud with the guide; (10) upstream report of the level quirk. The minis (7) are done since.
- L565 (2026-10-02, Lion Sanctum chat) | NOTE | [MOSTLY DONE] "🛑 Owner: the Lion Sanctum findings (1)-(6)". Only (5) is still open. Next chats: client, Duelling Arenas, Narai.
- L566 (2026-10-01, chat 5) | NOTE | [STALE/OPEN] Next: four chats with ready prompts (client, Arena, Lion Sanctum, Narai). The Lion Sanctum is done; Narai was folded into the Isle of Destiny build; the Arena chat is still open.
- L567 (2026-10-01, Phase 4 + N3) | NOTE | [DONE] Next: N3 Isle of Destiny (drafts saved), Roshamuul, Gnomegate. All done in chat 5.
- L569 (2026-10-01, chat 4) | NOTE | [DONE] Moon Hunts: 64 hunts (62 offered after a reachability check of every 2020-2025 area), Quest Log, `!hunt`.
- L570 (2026-09-30, chat 3) | NOTE | [DONE] The Hall of Fame in game covers "10 quests".
- L573 (2026-09-28/29, Phase 3 chat 1) | NOTE | [DONE] #4 Grizzly Adams and Walter Jaeger fixed.

---

## Search coverage

**Method.**
- All 578 lines were read in full: PowerShell `Get-Content -Encoding UTF8`, printed in 13 chunks (1-74, 75-102, 103-129, 130-277, 278-320, 321-369, 370-427, 428-443, 444-470, 471-497, 498-527, 528-557, 558-578).
- Then `Select-String -Path LAUNCH-PLAN.md -Pattern <escaped literal> -AllMatches`, case-insensitive (PowerShell's default).
- Counts are matching lines (number of hit occurrences in brackets). Broad patterns such as "quest", "task", "mount" and "open" also hit other words: "request(s)", "amount", "opened". Everything was read in context, so false hits were dropped by hand.

Patterns from the brief:

| Pattern | Lines (hits) | Pattern | Lines (hits) |
|---|---|---|---|
| quest | 81 (146) | mission | 9 (21) |
| N4 | 12 (16) | Inigo | 7 (16) |
| boss | 35 (53) | lever | 0 (0) |
| chest | 8 (11) | quest log | 13 (16) |
| questlog | 0 (0) | Ravenous | 6 (11) |
| Goblin Merchant | 5 (7) | Isle of Destiny | 12 (17) |
| Norman | 3 (6) | Peter | 6 (8) |
| Yalahar | 7 (9) | Curse Spreads | 6 (7) |
| Ancient Feud | 10 (12) | Lion Sanctum | 19 (30) |
| Grimvale | 10 (11) | Cradle | 4 (5) |
| Vasko | 6 (9) | Narai | 10 (17) |
| arena | 19 (32) | Svargrond | 3 (3) |
| Soul War | 3 (3) | Rookgaard | 6 (12) |
| Dawnport | 6 (7) | storage | 31 (37) |
| door | 8 (11) | teleport | 6 (7) |
| addon | 7 (7) | outfit quest | 0 (0) |
| mount | 28 (47) | access | 5 (5) |
| task | 37 (58) | Killing in the Name | 0 (0) |
| Moon Hunt | 21 (26) | tutorial | 3 (3) |
| achievement | 5 (7) | D27 | 12 (12) |
| D40 | 5 (6) | left for later | 4 (5) |
| left-for-later | 2 (3) | later | 54 (69) |
| to confirm | 16 (18) | open | 77 (107) |

**Notes on the brief's patterns.**
- "lever", "questlog", "outfit quest" and "Killing in the Name": 0 matches. Grizzly Adams' tasks (the real quest "Killing in the Name of…") are tracked under "Grizzly" and "Paw and Fur".
- The "D27" count includes lines where the text is part of a commit hash (e.g. "d2752c68", "fd27689f"); the real D27 lines are L8, L75, L76, L309, L310, L514 and L569.

Extra patterns added for quest decision ids, NPCs and quests found while reading:

| Pattern | Lines (hits) | Pattern | Lines (hits) |
|---|---|---|---|
| N5 | 5 (7) | D-RM | 3 (7) |
| D-IoD | 3 (7) | D-GM | 3 (5) |
| D-VD | 3 (4) | D-CS | 3 (5) |
| D-AF | 7 (29) | Hector | 12 (18) |
| Grizzly | 13 (17) | Walter | 12 (15) |
| Daniel | 14 (16) | Domizian | 13 (21) |
| Nimmersatt | 4 (4) | 20 Years a Cook | 3 (3) |
| Bakragore | 3 (3) | Taint | 7 (11) |
| Way of the Monk | 2 (2) | Cobra Bastion | 5 (6) |
| Shadows of Yalahar | 2 (2) | Twenty Miles | 1 (1) |
| Bigfoot | 1 (1) | Cults | 1 (1) |
| Feroxa | 6 (6) | Threatened Dreams | 1 (1) |
| Secret Library | 2 (2) | Annihilator | 1 (1) |
| Oramond | 1 (1) | Rafzan | 3 (4) |
| Orion | 10 (13) | Wolf | 7 (13) |
| Oracle | 4 (6) | Kurt | 4 (5) |
| reward chest | 4 (4) | Lower Ingol | 3 (3) |
| Azzilon | 3 (3) | Falcon | 2 (2) |
| Feaster | 1 (1) | Gnomprona | 2 (2) |
| Ferumbras | 1 (1) | Bot Tester 1 | 8 (9) |
| q1016 | 1 (1) | Brain Head | 2 (3) |
| Blood Brothers | 1 (1) | Scatterbrained | 1 (1) |
| Top of the City | 1 (1) | Primal Ordeal | 1 (1) |
| Dark Trails | 1 (1) | Ice Islands | 1 (1) |
| Desert Dungeon | 1 (1) | Blue Grotto | 1 (1) |
| Kilmaresh | 1 (1) | Glooth | 3 (3) |
| wedding | 1 (2) | Repenter | 1 (1) |
| Rookie Guard | 2 (2) | Duelling | 10 (12) |
| Seymour | 3 (3) | Oskayaat | 2 (2) |
| Moonfall | 3 (3) | promotion scroll | 5 (5) |
| Illuminator | 2 (2) | Over the Moon | 1 (1) |
| Foxtail | 3 (3) | Maeryn | 1 (1) |
| Tibia Tales | 2 (2) | Child of Destiny | 3 (4) |
| Within the Tides | 1 (1) | No Rest for the Wicked | 1 (1) |
| Drama in Darama | 2 (2) | Yirkas | 2 (2) |
| Heliodor | 8 (13) | Rhargu | 8 (15) |
| Brutus | 3 (4) | Cornell | 2 (2) |
| Treasure Island | 2 (2) | In Service of Yalahar | 1 (1) |
| Inquisition | 1 (1) | Demon Oak | 1 (1) |
| Pits of Inferno | 1 (1) | Wrath of the Emperor | 1 (1) |
| Children of the Revolution | 1 (1) | New Frontier | 1 (1) |
| Grand Postman | 1 (1) | Warlord | 1 (1) |

**Sections read fully as asked.**
- Owner to-do (L19-L44): 19 rows; 3 are about quests (L27, L43, L44), and L35 covers D30.
- Blocked (L132-L146): 11 rows; none is a quest row outright. The quest-adjacent ones are L137, L143, L145 and L146.
- Every "Findings", "left for later", "to confirm" and "open" list in the file was read in context.

**Entry count** (counted from the file by its status tags; the Owner/Blocked/left-for-later section repeats some items on purpose):
- **Total:** 421 entries under 28 `##` headings (25 per-quest or quest-area headings, plus "Generic / system-level", "Owner to-do / Blocked / left-for-later" and "Search coverage").
- `[OPEN]`: 169.
- `[DONE]` or `[FIXED]`: 181.
- `[TO CONFIRM]`: 10 (5 decision groups, each listed twice).
- `[UNKNOWN]`: 12. These are the per-quest Hall of Fame triggers, Inigo's shop, the Leech reward, Captain Haba's quest, the lever system and Treasure Island.
- The rest are `[ACCEPTED]`, `[STALE]`, `[DECIDED]`, `[BLOCKED]` or `[CLOSED]`.
