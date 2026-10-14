# C5: The Almanac of the Dark Orders on real Tibia creatures and a real boss (D100)

> **Not started, and not to be started (2026-10-14):** the owner's D102 scratched our custom quest content, the
> Almanac of the Dark Orders included (D100 no longer stands); only the Hall of Phases map goes on. This prompt is
> kept as a record only: do not paste it.

Written 2026-10-07 by client chat 3 at the owner's request: "i want to include the almanac of dark orders quest. but we
will use monsters and a boss already in tibia ideally ones not used very much that way it feels a bit unique. must
still be monsters and boss and loot that is appropriate for the level requirements." Everything below the line is the
prompt.

- **Model and effort:** Opus 5.5, **extra** effort. The quest is designed (C1), mapped (C2) and built (C3); this chat
  researches a bounded question (which real creatures and boss fit), the owner picks, and the rest is a rework with the
  tests C3 already wrote.
- **Order:** before the beta (Sat 14 Nov); start it now, beside the release build chat
  (`deploy/RELEASE-BUILD-CHAT-PROMPT.md`), which makes the launch packages and the VPS carry only what launches (D99,
  D100). This chat changes the Almanac's datapack files; that chat changes the build tools. Agree by message which
  Almanac files launch and which custom files stay out.
- **Owner:** one round of picks with pictures, about 1-2 hours in (about 10 minutes); the new lines to OK at the end
  (an Owner to-do).
- **Estimated work:** about 14-22 h (research 2-4 h, the picks, the rework 6-10 h, tests 4-6 h, records 1 h).

**To start the chat, paste this** (Opus 5.5, extra effort; be reachable about 1-2 hours in for the picks):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/C5-ALMANAC-REAL-CREATURES.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and messages to the other chats, the reading list), then do steps 1 to 5 in order: the research, my picks (one round with pictures), the rework, the tests, the records. Real Tibia data only for creatures, bosses and loot; both datapack copies for every change; prove each change with a test that fails on the old code; talk to the other chats before you use a server or a bot. Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 server, client 15.11, the OTServBR
real map; the Lunaris Client and CipSoft's Standard Client. Launch Sat 12 Dec 2026, beta Sat 14 Nov. My words for this
project: stability, accuracy, quality, player immersion and Tibia identity. The rules for every chat are in
`CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask me with AskUserQuestion: recommended option first,
plain words.

**Where the Almanac stands.** "The Almanac of the Dark Orders" is our own quest (track B): designed by C1
(`deploy/quests/almanac-of-the-dark-orders.md`, decisions D-AL), mapped by C2 (the Hall of Phases,
`data-otservbr-global/world/custom/lunaris-hall-of-phases.otbm`), built and tested by C3 (regression key `al`,
`deploy/ALMANAC-PLAYTEST.md`). Level 130 to start, the finale and the boss lever 200+ for a team of 2 to 5; a sequel to
An Ancient Feud (a real Tibia quest we built). Its creatures are **ours on existing looks** (design section 8): the
moonbound werehyaena, the moonbound shaman (also at night in the Darashia Wyrm Hills), the phase keeper, the moonwailer
(the Hall's spawns, 60 places), the bound werehyaena (the boss's adds), Antirra's echo (mission 5) and the boss,
**Antirra Grayhound** (a lich look; our Bosstiary race 10001; her own sprite is held, D-S1.14). Her rarest reward was a
Phase Regalia piece, which is paused (D93).

**My decisions:**
- **D99:** our custom content does not launch, except the Hall of Phases as a hunting area. **D100 (later the same
  evening):** the Almanac launches too, but on **real Tibia monsters and a real Tibia boss**, ideally ones not used
  very much, so it feels a bit unique; monsters, boss and loot fit its level requirements.
- **D93:** the Phase Regalia stays paused: no piece drops, its code stays switched off and out of the release.
- Nothing is deleted: the custom creature files, Antirra and the Phase Regalia stay in the repo; at launch they are
  simply not used (the release build chat leaves them out).

**What "done" means:** the whole quest (missions 1-7), the Hall of Phases hunting ground and the boss fight run on real
Tibia creatures and a real boss that I picked, with their real names, looks, numbers, Bestiary and Bosstiary entries and
loot (CipSoft's, as in our monster files and on TibiaWiki), at the right levels; the story still reads right; no custom
creature type, no Antirra creature and no Phase Regalia roll is used; every Almanac test and the quest walkthrough pass
on the new creatures; the log is clean.

## At the start

1. Title your session "LunarisOT C5: the Almanac on real creatures". Read out my open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md` and `deploy/quest-chats/BATCH-RULES.md`, and add your row:
   - **files:** the Almanac's files (design section 10.5: `lib/quests/almanac.lua`, `almanac_hall.lua`, the catalog
     entry, `scripts/quests/almanac/*`, the custom map's `-monster.xml`, `npc/suhayla.lua`, `npc/antaly_of_drefia.lua`
     and the NPCs with Almanac topics, `moon_hunts.lua`'s Hall of Phases hunt, `hall_of_fame.lua`'s Almanac entries,
     the `reward_chest.lua` hook), in both `server/` and `deploy/server-overrides/` (L12); `deploy/tests/al*`; the
     design doc (a dated D100 section); your rows in PATCHES, LAUNCH-PLAN, LESSONS and the quest register;
   - **uses:** a test server by agreement (the quest lanes hold servers 1 and 2: ask), its bot per BATCH-RULES, no
     restart without a message first.

   Message: the release build chat (if it runs; else note it for it); the chats on the servers; any chat in the
   Almanac's files (`git log -5` on them).
3. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md`, then the lessons for quests, NPCs and bosses (L24, L32, L39-L41,
     L45 and any the index ties to the Almanac or BossLever);
   - memory `quests-and-content-plan`, `quest-bot-testing`, `canary-engine-pitfalls` (raceless bosses share one
     cooldown key, BossLever lowercases names and keeps one room per boss name, onHealthChange's damage is negative,
     a boss's damage map survives relogs), `ingame-text-style`, `npc-looks-exact`, `custom-creature-looks`,
     `map-and-content-tooling`;
   - the design doc sections 1, 3 (the story), 5 (the texts), 7.5 (zones and spawns), 8 (creatures and boss), 9
     (rewards) and 10 (the code); `deploy/content-research/F-balance.md` sections 6.1-6.3 (the bands, the boss
     limits, loot rules); `deploy/quest-chats/C3-ALMANAC-BUILD.md` (how C3 tested); `deploy/ALMANAC-PLAYTEST.md`;
   - the tracker: D84, D93, D99, D100, the D-AL rows, C3's findings rows.

## Step 1: the research (nothing changed yet)

1. **The levels each use needs**, from the design and the code: the Hall of Phases hunting ground (aimed at levels
   200-300, F-balance 6.2), the Wyrm Hills night shamans, Antirra's echo in mission 5, the boss's adds, and the boss
   (lever level 200, a team of 2 to 5; the design's targets: a duo of level 200 in about 8-12 minutes, five players in
   about 2-3).
2. **Candidates for each use: real Tibia 15.11 creatures** (our monster files carry CipSoft's numbers; check against
   TibiaWiki: memory `npc-audit-sources`), that fit the theme (night, the moon, were-beasts, Drefia's undead, the
   House of Howls) and the band, and that are **seldom used**, measured two ways:
   - on our map: how many spawns each has in every `world/*-monster.xml` (fewer is better; none outside quests is
     best), and whether a Track A quest or another hunting ground nearby already uses it;
   - in real Tibia: how much it is hunted (TibiaWiki's hunting places for it; a quest-only or rarely met creature).
3. **Candidates for the boss: real Tibia bosses** with a recommended level near 200, fit for 2-5 players, seldom fought
   (an old quest's or event's boss, one with no lever room on our map), whose real loot fits level 200 (F-balance 6.3:
   no item above the band's ceiling; a rare signature drop is fine). Check that our datapack doesn't already use it
   (a raid, a lever, another quest: BossLever keeps one room per boss name). A real boss has its real Bosstiary entry,
   so both clients show it (Antirra showed blank in the Standard Client).
4. **The story:** every NPC line, Quest Log text, look text, book and message that names Antirra or the custom
   creatures (search both datapack copies and the design), and the smallest rewrite for each way of telling it. For
   example: Antirra stays the story's dark priestess (her treatise and Antaly's scroll are canon) and the boss is the
   real creature her rite bound; or the real boss takes her place. Recommend the way that keeps the approved story
   (D-AL) with the fewest new lines.
5. **The fight:** keep the binding circle's mechanics (the four mirrors and the sun-blessed lion ring, the bound pack,
   the Moon's Mark, the full moon) around the real boss, retuned to its real numbers, or let the real boss fight as it
   does in Tibia (its own spells and summons). Note what each means for the achievements ("Off the Leash" needs the
   bound pack) and for the adds: a real creature as an add gives experience and loot, a no-reward add is a custom
   type again.
6. **Pictures:** each candidate's look, rendered with the client's own sprites (`tools/npc-audit/outfitserver`,
   memory `npc-looks-exact`), in a scratch folder.

## Step 2: 🛑 my picks (one round, with the pictures)

For each use (the Hall's four roles, the night shamans, the echo, the adds, the boss): two or three candidates,
recommended first, each with its name, level band, health and experience, where it lives in real Tibia and on our map,
why it fits, and its loot value per kill against the band. Then the story's way and the fight's way. Record my answers
as a decision row (the number right before you stage) and in the design doc's D100 section.

## Step 3: the rework (both datapack copies, one commit per part)

- The Hall of Phases' spawns (`lunaris-hall-of-phases-monster.xml`), the Wyrm Hills night spawner, the echo, the adds
  and the boss: my picks, with their real monster files (unchanged CipSoft data; if a real creature must differ for the
  fight, say why and ask me first).
- The boss: the BossLever config (the boss's name, level 200, 2-5 players, its cooldown), the fight's events renamed
  for it, the reward chest hook (`Almanac.onBossReward`: the full-moon roll on the boss's own loot; **no Phase Regalia
  roll**: check that C4's hook cannot run, D93), the Hall of Fame's boss entry, the achievements as decided.
- `moon_hunts.lua`'s "Hall of Phases" hunt: the new creature names. The Bestiary: the real creatures count.
- The story's lines as decided; every new line marked ours and listed for my OK (an Owner to-do), in CipSoft's voice
  and our in-game text style.
- The custom creature files and Antirra's: left in the repo, no longer loaded by anything the Almanac uses; tell the
  release build chat which files that is.

## Step 4: the tests

- Every Almanac test (`quest-regression.ps1 -Only al`) on the new creatures: a test that names a custom creature
  fails on the old code once it checks the new ones; the creature checks (`al0d_creatures`) read the real files.
- The boss fight with real hits in one-tick visits (memory `quest-bot-testing`): the lever (level, team, cooldown),
  the mechanics as decided, the kill, the reward chest and the full-moon roll, the Hall of Fame entry, no Phase Regalia
  roll; a relog during the fight.
- The whole quest walkthrough (qw_lib) from mission 1 to the boss.
- The hunting ground's numbers: experience and gold per hour estimated from the spawn density and the creatures'
  numbers, against F-balance 6.2 (the design's target: 80-100% of the best real spot at 200-300); say if the beta must
  measure it.
- `tools\php\php.exe tools\storage-check.php`, `tools/quest-audit` ("0 new problems"), `luajit -bl` on every changed
  Lua file; Canary's log from each test's start (by a byte mark): no new error.
- **Adversarial review** before the commit of the boss's part (rewards and progress are the Critical class): a reviewer
  subagent with CLAUDE.md section 3 and the diff, asked to get two rewards, skip a step, or break the fight with a
  relog. Fix or record what it finds.
- **The release check (the release build chat, 2026-10-08; D101 (4); `deploy/BOSS-SPRITES.md` section 9):** the VPS
  bundle is built only once your rework is committed. On 2026-10-08 the release's server files still hold 69 places
  that stop it: the custom creature names (the Hall's spawns, `moon_hunts.lua`, `almanac_fight.lua`'s `name`,
  `fullMoonType` and `bound`, `almanac_hall.lua`'s `A.ECHO`) and `almanac_fight.lua:14`'s `race = 10001`, which is
  also what `A.onBossReward` (line 536) credits the kill by: the real boss's race goes there, with a kill-credit test.
  After your commit, `tools\php\php.exe deploy\release\release-datapack.php build --out <a new scratch folder>
  --server-appearances server\data\items\appearances.dat` must pass, and `deploy\tests\release-build-run.ps1` then
  builds from your files and drops its own test-only stand-in (real creatures by name in its scratch copy) by itself.
  The held files stay as they are in the release list (`deploy/release/release-list.json`): tell the release build
  chat, or the owner, if a file moves.

## Step 5: the records

- The design doc: a dated "D100: on real creatures" section (what changed and why; the approved parts kept, the
  replaced ones struck with D100, never rewritten); `deploy/ALMANAC-PLAYTEST.md` updated for the new creatures.
- `deploy/PATCHES.md` rows; `deploy/LAUNCH-PLAN.md`: the decision row for my picks, D100's points marked done where
  they are, new findings with owner and severity, an Owner to-do (the new lines to OK, a playtest), the session-log
  row; the quest register's Almanac row; a lesson if something nearly broke; memory `quests-and-content-plan`.
- Stage only your lines in shared files (`tools\php\php.exe tools\git-stage-rows.php <edits.json>`), the index empty
  before you stage, records checked (`tools\php\php.exe tools\records-check.php`) before and after, commit messages
  from a file.
- At the end: your board row to "Finished"; tell the release build chat the Almanac's final file list; a short plain
  summary for me: what players meet now, what I should try.
