# Prompt: the Reward Wall, the corpse's killer text, summons and protection zones

Written 2026-10-07 at the owner's request ("fix daily rewards wall and make sure system is rewarding as properly like in
real tibia ... when highlighting over options, there is text in the background and is shown under the text when you
hover over another option. mainly when highlighting over the resting are bonuses ... a dead player that was killed by
a hero summoned by god ... 'he was killed by a hero and others' however there were no others ... what happens to a
summon when a player enters a protected zone like a temple or depot. lets try to get it working to how real tibia
works"). The chat that wrote it had the code mapped and real Tibia researched first: the facts below come from that
(sources named), and the new chat checks each one again before it builds on it. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. Part A touches daily rewards (items and a streak: the Critical
  class), part B is most likely a small engine (C++) diff, and part C needs careful checks of engine behaviour against
  real Tibia. Switching to extra for part A's client-only steps is fine (the model picker keeps the context).
- **Order:** any time before the beta (Sat 14 Nov). It can run beside the quest lanes; it needs agreed slots on a
  server (part B's engine build restarts both servers) and on the Lunaris Client's test builds.
- **Owner:** needed at the start (one round of questions, then two minutes in the Standard Client, the one thing a chat
  can't do) and at the end (look at the wall, a corpse, a summon at a temple).
- **Estimated work:** about 12-16 h (A 5-7 h, B 3-4 h, C 3-5 h).

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/REWARD-WALL-DEATHS-SUMMONS-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and messages, the reading list, my questions in one round, then the Standard Client check while I'm here), then do parts A, B and C in order. Check every fact against the code and the sources before you build on it, prove each bug with a test that fails on the old code, commit each fix with its test before the next, and message the other chats before you restart a server or rebuild the engine. Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs
(`deploy/canary/fixes/`, built by `deploy/canary/build-canary.ps1`; the patched tree is
`deploy\out\canary-build\canary\src`, while `server\src` is stock), client 15.11 with two clients: the **Lunaris
Client** (our official client, OTClient 4.1 with our modules in `deploy/ltc/`, the owner's copy in
`deploy\out\LunarisClient`) and CipSoft's **Standard Client**. Launch Sat 12 Dec 2026, beta Sat 14 Nov. My words for
this project: stability, accuracy, quality, player immersion and Tibia identity, and "get it working to how real
Tibia works". The rules for every chat are in `CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask me with
AskUserQuestion: recommended option first, plain words.

This chat does three things:

- **A.** The Reward Wall: the hover text that stays under the next one, and the whole daily reward system checked
  against real Tibia 15.11.
- **B.** A player's corpse: "He was killed by a hero and others" when only the hero hit him.
- **C.** Summons and protection zones (temples, depots) as in real Tibia.

## At the start

1. Title your session "LunarisOT reward wall, corpse text, summons". Read out my open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, and add your row:
   - **files:** the daily reward files below (both datapack copies), `deploy/ltc/fixes/` (a new reward-wall fix),
     a new engine diff in `deploy/canary/fixes/` if part B or C needs one, the tests you add, your rows in LAUNCH-PLAN,
     PATCHES and LESSONS;
   - **uses:** a server slot agreed with the chats on the board (server 2 if it is free, else server 1), a bot only
     under `deploy/quest-chats/BATCH-RULES.md`, the Lunaris Client test builds.

   `git status` and `git log --since="6 hours ago"` on those files: another chat's uncommitted lines or recent commit
   make the file theirs (message first). Message the busy chats before a restart or an engine rebuild (an engine
   rebuild means both servers restart on the new exe: engine chat K's notes in PATCHES "Engine chat K's fixes").
3. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md`, then L21 (the resting bonus that doubled one the datapack already
     gave), L50 (the forge's hover texts, whose sweep left "the reward wall's info panel" unmeasured), L12, L17;
   - memory `canary-engine-pitfalls`, `otclient-ltc` (fixes with `make-fix.ps1` / `make-cxx-fix.ps1`, `build-ltc.ps1`,
     real input in client tests, the HTML-engine pitfalls), `quest-bot-testing`, `tibiaot-project-basics`;
   - the tracker: D45 and D83 (Resting Areas), the rows "Health and mana regenerate in protection zones" (fixed by
     j04), the open finding about "the reward wall's info panel" (search `game_rewardwall`), the owner to-do on which
     areas count; `deploy/PATCHES.md` j04 (engine) and its datapack half.
4. **🛑 One round of questions:**
   - **A:** which client showed the overlapping text (the Lunaris Client, I expect), and which hovers besides the
     resting-area bonuses. Then whether we follow real Tibia's reward lane exactly where ours differs (recommended:
     yes; list each difference you found with the source).
   - **B:** the corpse's wording as real Tibia (below; recommended), and whether the website's death list should name
     a summon as tibia.com does, "a <creature> of <Summoner>" (recommended: yes, for players' summons; GOD's test
     summons are staff, say how you treat them).
   - **C:** what I saw that looked wrong with a summon at a temple or depot (if anything), and the differences you
     found between our engine and real Tibia, each with its recommended fix.
5. **While I'm here (two minutes, the Standard Client):** ask me to open the Reward Wall in CipSoft's client on the
   same character and hover over the resting-area bonuses. If the text is clean there, the overlap is the Lunaris
   Client's alone (the code says so: the server sends only names and ids in 0xE4 and one status string in 0xA9).

## What real Tibia does (researched 2026-10-07; check again, quote briefly, paraphrase)

**The daily reward system** (TibiaWiki "Daily Reward System", "Resting Area", "Instant Reward Access"; tibia.com
manual 3.6.13; tibia.com support FAQ entry 158; tibia.com news 4109 (2017) and 5808 (2020-10-27, jokers)):

- One reward per server-save cycle, collected next to a Reward Shrine (temples and depots) or anywhere with an
  Instant Reward Access (Store: 30 uses for 100 coins, character-bound, at most 90).
- The lane, 7 days then day 1 again (free / premium): 1: 5 / 10 runes or potions of choice; 2: same; 3: 1 / 3 Prey
  Wildcards; 4: 10 / 20 runes or potions; 5: a temporary Gold Converter (100 charges) / the same plus a temporary
  Temple Teleport scroll; 6: 1 / 2 Training Weapons; 7: 10 / 30 minutes of a 50% XP boost. Fixed counts (no level
  scaling), vocation's own runes and potions, to the Store inbox, not tradeable. The wiki's lane section was last
  changed 2022-02-21: find any later change up to 15.11 before you call it final.
- The resting-area streak bonuses, only inside a **resting area** (depots except Krailos and Feyrist, temples, every
  rentable house, flat and guildhall, the Adventurers' Guild; not boats, banks or every PZ): streak 2 HP regeneration
  allowed and 3 mana regeneration allowed (free and premium); premium only: 4 stamina regeneration, 5 double HP
  regeneration, 6 double mana regeneration, 7 soul point regeneration. The doubles also apply to items like Soft Boots.
  The status icon reads "Within Resting Area" or "Within Active Resting Area".
- A missed cycle: the streak goes back to 1 at the next claim, but the bonuses stay until then; after an unplanned
  restart the streak is kept. **Jokers** (since 2020-10-27): one at the first server save of each month, at most 3,
  each covers one missed cycle, used automatically at the next claim (CipSoft's example: streak 5, two missed cycles,
  two jokers, claim in the third: streak 6). The character list shows whether today's reward is collected.

**A player's corpse and the death list** (in-game captures on tibiaring and others, TibiaWiki "Something Evil" and
"Death List", tibia.com character pages as saved in tibia.py's test data):

- The corpse: "You recognize <Name>. He was killed by <last hitter>[ and <the most damage, if another>][ and
  others]." At most two names; " and others" only when **more** creatures did damage than the names shown. Creatures
  get their article ("a hero"), players only their name, damage nobody can be blamed for (fields, damage over time, a
  creature already gone) reads "something evil". So a hero alone: "He was killed by a hero." Unknown and to check: how
  a summon is named on a corpse (no capture found).
- The death list on tibia.com: "Died at Level N by a werelion." when only creatures took part; "Killed at Level N by
  A, B and C." with players (Slain at 5-9 players, Crushed 10-14, Eliminated 15-19, Annihilated 20+), "Assisted by
  ..." for helpers; a summon is "a paladin familiar of <Name>".

**Summons and protection zones** (TibiaWiki "Protection Zone", "Summoned Creature", "Familiars", "Knight Familiar";
TibiaWiki BR "Sumonando Criaturas"; TibiaQA 23918 and 26052; tibia.com library "Summon Creature"):

- No creature enters a protection zone except familiars. Summon spells cannot be cast inside one.
- A normal summon (utevo res, Animate Dead, Convince Creature) stops at the edge, does not follow up or down stairs,
  and disappears when its master is 2 or more floors away or too far away (TibiaQA measured: stops following at about
  20 squares, gone at about 30). It also disappears when its master logs out or dies.
- A familiar follows everywhere: into protection zones, up and down stairs, through teleports and travel; it
  teleports to its master when left behind. It lasts 15 minutes (30-minute cooldown); its timer stops while its master
  is offline or swimming, and in lever-boss rooms where it may not go. Its look: "You see a knight familiar (Master:
  X). It will disappear in N minutes and N seconds." Whether its timer runs in an ordinary PZ, and whether it can
  fight from inside one, no source says: treat as open and keep Canary's behaviour unless you find a source.

## Part A: the Reward Wall and the daily rewards

**The client (Lunaris Client).** `modules/game_rewardwall/game_rewardwall.lua` and `game_rewardwall.html` are stock
OTClient 4.1 plus `deploy/ltc/fixes/forge-window.diff` (its server-error part only).

- **The overlap, the likely causes (prove which with a client test first):**
  1. one info box, two text layers: the bonus, streak and player hovers write the panel's own text
     (`infoPanel:parseColoredText`, cleared with `setText("")` on leave), the reward-type hover writes two child labels
     (`infoPanel.free`, `infoPanel.premium`) and clears only those; a missed leave leaves both layers drawn;
  2. two engine paths on one widget: `parseColoredText` -> `setColoredText` (draws at once) and `setText` on an HTML
     widget (deferred: `m_drawText` keeps the old string until the HTML pass; `uiwidgettext.cpp` 366-394 and 396-515),
     switched on every hover and leave;
  3. a confirmed leak: `updateDailyRewards` creates `RewardButton` and `GoldLabel2` widgets on every 0xE2 packet and
     never destroys the old ones, so labels pile up in the reward row.
  The fix: one text path and one layer per hover (clear everything the panel holds on every enter and leave), and
  destroy before re-create. Our module's way of fixing: a Lua fix diff (`make-fix.ps1`); C++ only if the HTML engine
  itself is wrong (then `make-cxx-fix.ps1`, a PATCHES row).
- **The wrong texts found on the way** (fix them as real Tibia words them): "Allow Allow ..." (the server's names
  "Allow Hit Point Regeneration" meet the client's "Allow %s"); "This bonus is active because you are Premium and
  reached a reward streak of at least N" whatever the real state; "Active bonuses:" lists all six; free accounts see
  every bonus "(Locked)" although streak 2 and 3 are theirs; placeholder texts in the player status ("This explains
  the reward streak system..."). Measure every hover text in the panel (L50's way) at the window's size.
- **Test:** a client test with real input (memory `otclient-ltc`): hover each bonus, each reward and the status in
  turn, read the panel's drawn text after each move; open the wall twice and count the reward row's children. It fails
  on the old client first.

**The server.** `data/modules/scripts/daily_reward/daily_reward.lua` (both copies; our marks at about 449, 453, 486),
`data/libs/systems/daily_reward.lua` (our rollover fix 02140a6f), `data/libs/functions/player.lua` 809-878, our
`data/scripts/eventcallbacks/player/tibiaot_resting_bonuses.lua` and `data/scripts/lib/tibiaot_resting_areas.lua`
(143 rectangles), the shrine `server/data/scripts/actions/objects/daily_reward_shrine.lua`, engine j04
(`Player::isInRestingArea`, free accounts capped at streak 3).

- Compare **every** rule above with ours, in a table for me: the lane per day and account type, counts, item ids,
  Store inbox and not tradeable, the XP boost's minutes, Instant Reward Access, the claim once per cycle, the streak
  after a missed cycle and after a crash, the jokers (given monthly, max 3, used at the claim), the bonuses per streak
  day and account type, where they apply (resting areas only: check the 143 rectangles against the wiki's list), the
  status icon's two texts, the character list column if our clients show it.
- Fix what differs with my OK at the 🛑. **The Critical class** (`CLAUDE.md` section 3): the reward and the "claimed"
  mark change together (one statement or the player's own save), a second claim in the same cycle is refused even from
  two clients at once, a crash between handing the item and marking the claim gives neither twice. Test those paths
  (`deploy/tests/p2_daily_reward.lua` and the j04 tests are the base), and the race with a second connection.
- The existing finding about the info panel: mark it fixed where it stands (strike through, commit, test, date).

## Part B: the corpse's killer text

- **Where:** `Player::getCorpse`, `server/src/creatures/players/player.cpp` 4284-4351 (the same in our patched tree;
  no diff of ours touches it). The responsible name is the last hitter or its player master, replaced by the most
  damage if that is a player or a player's summon. " and others" is set at 4317-4327 by **any** non-player attacker
  in the damage map within a fixed 5 minutes, **the killer itself included**: every solo creature kill reads "X and
  others", and a kill by only a player's summon reads "<Player> and others". GOD's `/m hero` makes a monster with no
  master (`talkactions/god/manage_monster.lua:87`), so the corpse said "a hero and others".
- **Build real Tibia's text** (above): the last hitter, the second name only when another creature did the most
  damage, " and others" only when more damage dealers remain beyond the names shown (not the dying player, not the
  named creatures or their masters), "something evil" where nobody can be named, the window the same as the engine's
  own death handling (`creature.cpp:530` uses the PZ-lock time). Lua first (D65): find out whether a death event can
  set the corpse's description properly (the corpse is passed to the player's death event; check the order against
  `Creature::onDeath` and `dropCorpse`, `creature.cpp` 502-653); if not, one small engine diff (a PATCHES row, the
  rollback kept).
- **The website's death list** (`data/scripts/creaturescripts/player/death.lua` writes `player_deaths`; the website
  `system/pages/characters.php` 340-375, `last-kills.php` 87-99, `plugins/lunaris-discord/lib/Feeds.php` 638-682):
  it read correctly in my test ("(soloed)"); with my OK, name players' summons as tibia.com does.
- **Tests:** a creature alone, two creatures, a player and a creature, a player's summon alone, a summon and its
  master, a field or poison death, the player's own damage; the corpse text and the `player_deaths` row each time.
  Fails on the old code first. Read the Canary log after.

## Part C: summons and protection zones

- **How ours works now** (stock Canary, nothing of ours; `teleportSummons = false`, no other key):
  `Creature::onCreatureMove` and `checkSummonMove` (`creature.cpp` 388-460): familiars are teleported to their master
  on another floor or past 15 squares, PZ or not; other summons are removed past 2 floors or 30 squares
  (`checkRemoveDist`), and stop following when the master's square is PZ (`canFollowMaster` 1021-1028); monsters
  cannot step into PZ except a familiar whose master is not attacking (`tile.cpp` 618-627); entering PZ clears the
  player's target and so the summons' (`player.cpp` 2792-2797, `creature.cpp` 949-951); a familiar on PZ cannot attack
  (930-934). Familiar spells `data/scripts/spells/familiar/*`, `player.lua` 245-335 (`createFamiliar`, the timer),
  our `tibiaot_vip_familiar.lua`.
- **Check each real rule above against the engine with a test**, not by reading only: a summon spell cast inside PZ;
  a utevo res summon at a temple's edge (stays out, stops, gone at about 30 squares; "2 or more floors" against our
  "past 2"); stairs; a teleport; a boat; logout; death; a familiar into a depot, up stairs, through a teleport, on a
  boat; its timer offline and swimming; its look text; a lever-boss room. Write the result as a table for me (real /
  ours / fix).
- Fix the differences I approve, in Lua or config first (D65); an engine diff only where the engine decides it. Keep
  our VIP familiar perk and the boss rooms' "no familiars" rule (PATCHES row 16) working.

## At the end

- `git diff` read line by line against `CLAUDE.md` section 3; `luajit -bl`, `php -l`, the client's and the engine's
  build checks, `storage-check`, `quest-audit` "0 new problems"; every new test in its runner (the client suite, the
  quest or NPC regression, the engine diffs' list) in the same commit.
- **Adversarial review** before each Critical-class commit (daily rewards, any engine diff): a reviewer subagent with
  section 3 and the diff, asked to break it.
- The records: PATCHES rows (client fix, engine diff, datapack), D numbers for my answers (the next free number right
  before you stage; `tools\php\php.exe tools\records-check.php` before and after), the session-log row, every finding
  not fixed in `deploy/LAUNCH-PLAN.md` with its owner and severity, a lesson for anything that got through
  (`CLAUDE.md` section 6), the owner to-do for what I should look at.
- Rebuild my client copy if part A changed it (`deploy\out\LunarisClient`, the build line in the to-do), and say which
  servers run the new engine. Move your board row to "Finished".
