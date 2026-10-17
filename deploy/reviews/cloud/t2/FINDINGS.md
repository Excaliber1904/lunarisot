# Cloud T2 findings: our Lua datapack (the stability classes)

Base `1ce50bcf`. Format of `deploy/SOL-STABILITY-PROMPT.md` section 6; IDs `T2-01`, `T2-02`, ...

## Findings

### T2-02 · High · Moon Hunts takes the Marks in the database at once, while what they bought waits for the player's save
- Status: fixed on the branch (commit: the one that adds this entry)
- File: `data/libs/systems/moon_hunts.lua:849-870` (`MH.buy`); the same root cause in `:605-650` (`MH.claim`, the claim's
  experience) and `:652-666` (`MH.claimAll`). The caller, `data-otservbr-global/npc/orion.lua:142, 169, 245` (an NPC
  file, not changed), saves nothing.
- Class: `CLAUDE.md` section 3, "Money and the flag that says paid or done change together: one SQL statement, or the
  player's own save" / lesson L05; the same as engine chat M's (187) for the Store, fixed there in ed43cd55 (the
  `player:save()` in `parsers.lua:414`), not here.
- Problem: `MH.buy` takes the offer's price from `s.marks`/`s.spent` and writes them with `MH.savePlayer` (a
  synchronous `db.query` upsert, `:392`), while the goods are only in the player's memory: `addMount`, `addOutfit` /
  `addOutfitAddon`, `addPreyCards`, the Moon Backpack via `addItemStoreInboxEx`. They reach the database at the
  player's next save (a logout, the hourly `saveServer`, the shutdown). `MH.claim` writes the Marks and the hunt's
  reset at once (`MH.flush`, `MH.savePlayer`) and gives the experience in memory.
- Trigger: a player buys the Obstinate Ox (450 Marks) or a Darklight Evoker addon (350) at Orion; the server crashes
  (or is killed) before that player's next save, up to an hour later. After the start the Marks are spent and the
  mount is gone; the week's wildcard count is used up with no wildcards. A claim then a crash: the hunt is reset, its
  Marks kept, its experience (a quarter of the hunt's base experience times the stage) lost.
- Impact: earned progress currency and what it bought are lost for good (no wipes after the launch); a crash is the
  trigger, so High as (187) was rated, not Critical: nothing is duplicated and it needs a crash.
- Proof: `deploy/tests/cloud_t2_moon_hunts_save.php` (runs `cloud_t2_moon_hunts_save.lua`: the real `MH.buy`, `MH.claim`
  and `MH.claimAll` on a stand-in player that counts what it was given since its last save). Base (1ce50bcf): "FAIL
  [fault] mount: a crash right after the purchase loses nothing it bought (unsaved: mount 213)", the same for the
  outfit, addon, wildcards and item, "FAIL [fault] a crash right after the claim loses none of its experience
  (unsaved: 10000 experience)", "FAIL [fault] claim all: nothing is left unsaved (unsaved: 10000 experience)". With the
  fix: the seven lines PASS "(unsaved: )"; the runner "62 passed, 0 failed / VERDICT PASS".
- Fix: `player:save()` after the last grant, as the Store does: at the end of `MH.buy`, after the experience in
  `MH.claim`; `MH.claimAll` passes `noSave` to each claim and saves once. `toggleSaveAsync` is false (Canary's default;
  `deploy/config-settings.lua` leaves it), so `SaveManager::savePlayer` saves an online player synchronously
  (`save_manager.cpp:118-132`): the window between the Marks and the goods shrinks from up to an hour to the same call.
- Tried to break: a refused purchase (too few Marks) takes nothing and saves nothing (checked); the same hunt claimed
  twice: refused (checked); claim all with one hunt saves once (checked). A save that fails (`savePlayer` false): the
  goods stay in memory and the next save writes them (m10 keeps the keys changed), as before. Twice in the same
  second (two NPC answers): each purchase is checked against `s.marks` on the game thread, one after the other, and each
  saves. A kill inside the call between `MH.savePlayer` and `player:save()`: the same window the Store keeps (one
  dispatcher task). Relog: `MH.load` keeps memory when the state is still there (`:405-409`).
- Held by: -. `orion.lua` (an NPC file) is not changed.
- For the records: a PATCHES row: "`data/libs/systems/moon_hunts.lua` (`MH.buy`, `MH.claim`, `MH.claimAll`) | A Moon
  Hunts purchase wrote the Marks at once and left the mount, outfit, wildcards or backpack in memory until the player's
  next save, and a claim its experience: a crash in between lost them. The player is saved after the last grant, as the
  Store since ed43cd55 (cloud T2-02; test `cloud_t2_moon_hunts_save.php`)." Lesson L05, "seen again" (a second shop of
  ours missed the Store's fix: a sweep for `db.query` currency writes next to in-memory grants). The steward's server
  tests: `p3_moon_hunts`, `p3_moon_hunts_shop`, `p3_moon_hunts_gm`, `p2_store_r3` (each with a `bot_snapshot.php`
  compare: the bot's purchases are now saved at once, so their put-back must be saved too).
- Confidence: High.

### T2-03 · High · A hireling's row is written only at a clean shutdown: a crash loses a paid hireling or gives its lamp again
- Status: fixed on the branch (commit: the one that adds this entry)
- File: `data/libs/systems/hireling.lua:327` (`Hireling:spawn`), `:381-395` (`Hireling:returnToLamp`), `:100-115`
  (`checkHouseAccess`). The only writers of the row were `Hireling:save` from `SaveHirelings`
  (`data/scripts/globalevents/hireling_save.lua`, onShutdown; `/save`, `/reload`), the purchase (`PersistHireling`) and
  the paid name and sex changes. The lamp's action is upstream's `data/scripts/actions/items/hireling_lamp.lua:27-35`
  (not an override: unchanged).
- Class: `CLAUDE.md` section 3, money and its "done" flag in two steps / lesson L05 (the lamp moves with the player's
  save, the hireling's state with the shutdown); L84 (a crash at or after the start).
- Problem: using the lamp removes it (in memory, saved with the owner) and sets the hireling active at its square only
  in memory; the row says `active = 0` at 0,0,0 until a clean shutdown. A recall and the start-up's house check give a
  lamp (saved with the owner) and set `active = 0` only in memory.
- Trigger: a player buys a hireling in the Store (coins), uses the lamp in the house, logs out (or the hourly save runs),
  and the server crashes before the next clean stop (up to a day: the daily restart is the clean stop). At the start the
  row is inactive (`checkHouseAccess` returns false for `active == 0`) and there is no lamp: the hireling is gone, and
  still counts against the ten per character; only staff can bring it back. The reverse: the owner lost the house, the
  start's check gives a lamp and saves the owner, then a crash: every such start gives one more lamp (each spawns the
  same hireling again).
- Impact: a hireling bought with Store coins lost for good by a crash (High, as engine chat M's (187) for the Store's
  goods); the doubled lamps are cosmetic (one hireling, several NPCs of it until a restart).
- Proof: `deploy/tests/cloud_t2_hireling_row.php` (runs `cloud_t2_hireling_row.lua`: the real `Hireling:spawn`,
  `returnToLamp` and `Hireling.checkHouseAccess` against a stand-in database of the rows and the owners' saved lamps).
  Base (1ce50bcf): "FAIL [fault] after the lamp's use, a crash keeps the hireling in the database, active in the house
  (0 at 0,0,0)", "FAIL [fault] a crash right after the recall loses nothing: the row says active or the lamp is saved
  (row 0, lamps saved 0)", "FAIL [fault] a crash after the owner's save keeps the lamp and the hireling (row 0, lamps
  saved 1)", "FAIL [fault] its row says inactive at once (1)", "FAIL [fault] the next start gives no second lamp (2
  lamps)". With the fix: the five PASS; the runner (after the review's change below) "VERDICT PASS".
- Fix: `Hireling:spawn` ends with `self:save()` (the row now says active at the square; at the start it rewrites the
  same values, one UPDATE per placed hireling); the house check, which already saved the owner, saves the row after
  (a kill between the two: the lamp saved and the row still active, nothing lost). The recall writes nothing: the row
  still says active, so a crash before the owner's next save places the hireling again and one after it leaves the
  lamp as well (a second NPC at most until a restart, as on the base); the shutdown's `SaveHirelings` writes it.
- Review (2026-10-18, the independent reviewer, read only): the first version also saved the owner and the row at
  every recall (commit 51139f6): a full synchronous player save a player could repeat at will (lamp, recall, lamp...;
  `leave_house.lua` recalls every hireling of a house at once), and not needed for safety once `spawn` writes the row.
  Taken out in the follow-up commit; the test now checks "the recall saves no player" (it fails on 51139f6's file). Its
  second point stays as a note: a crash after the lamp's use and before the owner's next save now leaves the hireling
  standing and its lamp in the saved inbox (the base lost nothing there but lost the hireling in the reverse order):
  cosmetic, closed by the lamp refusal proposed below (Improvements 5).
- Tried to break: a crash between the lamp's use and the owner's save: the row says active, the lamp is still in the
  saved inbox (two ways to the same hireling, nothing lost). An offline owner at the start: `Game.getOfflinePlayer`'s
  save is synchronous (`save_manager.cpp:174-180`). The recall with a full inbox: refused before any write (as before).
  Two recalls in one second: `self.recalling` (as before). A failed UPDATE: `db.query` false, the row stays as it
  was and the next write or the shutdown's `SaveHirelings` writes it.
- Left as it is (upstream, not ours): `hireling_lamp.lua` does not refuse a lamp whose hireling is already active (the
  doubled-lamp case then places a second NPC and overwrites `hireling.cid`). A one-line check there
  (`if hireling.active == 1 then ... end`) would close it; it is upstream's file, not an override: proposed only.
- Held by: -.
- For the records: a PATCHES row: "`data/libs/systems/hireling.lua` (`Hireling:spawn`, `returnToLamp`,
  `checkHouseAccess`) | A hireling's row (active, square) was written only by a clean shutdown while its lamp moved with
  the owner's save: a crash lost a Store-bought hireling or gave its lamp again at every start. The row is written when
  it is placed, recalled or sent back (cloud T2-03; test `cloud_t2_hireling_row.php`)." Lesson L05 "seen again" (a
  state kept apart from the item it belongs to, saved at another time). The steward's server tests: the Store suites
  that buy and use a hireling (`p2_store*`), then a recall and a relog.
- Confidence: High (the code path; a server test with a kill between the lamp's use and the shutdown, `j02_crash.ps1`'s
  method, would show it on the base).

### T2-01 · Medium · Keys our code leaves missing in the key-value store are read from the database on hot paths
- Status: fixed on the branch (commit: the one that adds this entry)
- File: every place the same root cause shows up:
  - `data/scripts/creaturescripts/player/login.lua:182` (the daily reward streak, never set for a character that never
    claimed; read by the engine's `ConditionRegeneration::executeCondition`, `condition.cpp:1484`, every second for
    every fed player, by `ProtocolGame::sendRestingStatus`, and by `tibiaot_resting_bonuses.lua:47` every second on a
    Resting Area);
  - `data/libs/functions/player.lua:400` (`Player.syncStoreInboxCapacity`: "store-inbox-allowance", never set while
    the inbox weighs 0; every 2 s for every such character, `globalevents/tibiaot_store_inbox_weight.lua`);
  - `data/libs/systems/vip.lua:294` (`Player.syncVip`: "account.vip-system", never set for a character that was never
    VIP; every minute for each of them, `globalevents/tibiaot_vip_sync.lua`);
  - `data-otservbr-global/lib/quests/the_way_of_the_monk.lua:131` (`T.syncAttackBonus`: "monk-basic-atk-bonus" left
    unset when the bonus is 0; the engine reads it at every basic attack of a monk, `combat.cpp:750`).
- Class: `CLAUDE.md` section 3, "No database query on a hot path ... no query per player in a tick over every player"
  / lesson L14 (the VIP sync), L85 (the steady state). The engine side is the class engine chat M recorded as "a key
  never set is read from the database every time" (the tracker's engine chat M row, (2), struck for the potion only):
  these four reads were not in it.
- Problem: `KVStore::get` (`src/kv/kv.cpp:190-236`) loads a key that is not in memory with
  `SELECT ... FROM kv_store WHERE key_name = ...` (`kv_sql.cpp:21-24`) and keeps only a value it found
  (`if (value) { setLocked(...) }`); a key never set is never kept, so every read of it is a synchronous query under
  the database lock on the game thread. A removed key stays in memory as removed (no query). Each of the four keys
  above stays missing for a large share of the players, for good.
- Trigger: nothing special. A character that never claimed a daily reward (every new character at launch) costs one
  query a second while fed (food is eaten by nearly everyone), wherever it stands; a character whose Store inbox never
  held anything costs one every 2 s; a character never VIP one a minute; a monk with no attack shrine one per basic
  attack. At 500-1,500 online, mostly new characters at the launch, that is several hundred synchronous queries a
  second, sharing the one connection with saves and logins.
- Impact: cost at scale on the game thread (the server lags for everyone as the queries queue on the database lock).
  Medium, not Low: it is not "one query too many per login" but hundreds a second in the steady state at launch scale.
  Not measured on a server (the cloud has none): the steward can count them with the general log or
  `SHOW GLOBAL STATUS LIKE 'Com_select'` on server 2 with one fed bot standing still for a minute.
- Proof: `deploy/tests/cloud_t2_kv_misses.php` (runs `cloud_t2_kv_misses.lua`, a stand-in key-value store that loads as
  `KVStore::get` does and counts the loads that found nothing). Base (1ce50bcf):
  "FAIL [fault] after the login, 60 s of food regeneration read the missing streak from the database 0 times (60)",
  "FAIL [fault] 30 ticks of the Store inbox's weight read the missing allowance from the database at most once (30)",
  "FAIL [fault] ten minutes of the VIP sync read the missing VIP flag from the database at most once (10)",
  "FAIL [fault] 100 basic attacks of a monk with no attack shrine read the missing bonus from the database 0 times
  (100)". With the fix: the same four lines PASS with (0), (1), (1), (0); the runner: "47 passed, 0 failed / VERDICT
  PASS".
- Fix: each place writes the value it already takes for "missing" (streak 0, allowance 0, VIP false, bonus 0), once,
  so the key is in memory from then on (and in `kv_store` after the player's next save, j02). Every reader treats the
  written value as it treated the missing key: `getStreakLevel() or 0`, `checkLoginStreak` (`>= amount`),
  `sendRestingStatus` (`< 2`), the regeneration (`dailyStreak` 0), `tonumber(stored) or 0`, `get(...) or false`,
  combat's `1.0 + 0.05 * 0`. One `kv_store` row more per character for each key.
- Tried to break: a character with a streak of 5 keeps 5 (checked); VIP bought on the website is still given at the
  next sync (checked: the stored `false` reads as "had no VIP"); a non-monk gets no key (checked); the inbox's 12.5 oz
  still adds 13 oz and goes back to 0 (checked). Relog: the key is kept, so the next login reads it from `kv_store`
  once (one query per login, as before for keys found). A failed save keeps the key changed for the next save (m10).
- Held by: - (nobody holds a file today, per the cloud brief). `login.lua`, `data/libs/functions/player.lua` and
  `data/libs/systems/vip.lua` are shared hot paths (L09): the steward runs the login group and the systems suite;
  `the_way_of_the_monk.lua` needs the quest regression's Way of the Monk rows (`wotm_*`).
- For the records: a PATCHES row under "Launch changes": "`data/scripts/creaturescripts/player/login.lua`,
  `data/libs/functions/player.lua` (`Player.syncStoreInboxCapacity`), `data/libs/systems/vip.lua` (`Player.syncVip`),
  `data-otservbr-global/lib/quests/the_way_of_the_monk.lua` (`syncAttackBonus`) | Keys left missing in the key-value
  store were read from the database at every read (Canary keeps no "missing"): the daily reward streak (the engine's
  food regeneration, every second per fed player), the Store inbox allowance (every 2 s), the VIP flag (every minute),
  a monk's basic-attack bonus (every basic attack). Each now writes the value it took for missing, once (cloud T2-01;
  test `cloud_t2_kv_misses.php`)." A tracker line in the engine chat M row's (2) area: the four reads fixed in Lua;
  the class stays open in the engine for keys no script can seed (the Bosstiary's). Lesson: L14's "seen again" (a key
  missing for good is a query per read), with the prevention "a hot-path read of a key that can stay missing writes its
  default once" as a rule in QUALITY-STANDARDS 2.2 "Hot paths".
- Confidence: High (the engine's code and the stand-in agree; the server count above confirms the size).


### T2-04 · Medium · A crash in the hour after the daily start resets the boosted boss's cooldowns again (fought twice a day)
- Status: fixed on the branch (commit: the one that adds this entry)
- File: `data/libs/systems/daily_boosts.lua:226-249` (`DailyBoosts.onStartup`, called by
  `data/scripts/globalevents/tibiaot_daily_boosts.lua` at every start).
- Class: `CLAUDE.md` section 3, "Money and the flag ... change together ... Canary's global key-value store reaches the
  database only at the hourly save" / lesson L05 (the same shape as the house rent's "paid until"), L84 (a crash after
  the start).
- Problem: the step deletes every character's cooldown for the day's boosted boss in `kv_store` and its bosstiary
  slots by SQL at once, guarded by `KV.scoped("daily-boosts"):set("recorded", pair)`. "daily-boosts" is a global scope
  (no `player.`/`account.` owner), so `IOLoginData::savePlayer`'s `saveOwnerKeys` never writes it; only
  `SaveManager::saveAll`'s `saveKV` (the hourly `saveServer`, the shutdown) does. The cooldowns themselves are the
  players' keys, written at each player's save since j02.
- Trigger: after the 06:05 restart a player kills the boosted boss (its cooldown, 20 h, is written at the player's
  logout or at the next hourly save of the player); the server crashes before the first hourly save (the boss's
  busiest hour). The next start finds no "recorded", deletes the cooldowns again (the killer's among them) and clears
  the bosstiary slots again: the boss can be fought, and looted, a second time that day; the 30-day history gets the
  names twice.
- Impact: boss loot gained twice by everyone who killed the boosted boss in that hour, plus bosstiary slots cleared a
  second time. Needs a crash in a one-hour window a day: Medium.
- Proof: `deploy/tests/cloud_t2_boosts_crash.php` (runs `cloud_t2_boosts_crash.lua`: the real `onStartup`, the
  key-value store's memory wiped by a "crash", the database's rows kept). Base (1ce50bcf): "FAIL [fault] the start
  after a crash the same server day resets nothing again (2 resets, 4 slot updates)", "FAIL [fault] the cooldown of
  the kill since the start stays: the boss is not fought twice the same day". With the fix: both PASS ("(1 resets, 2
  slot updates)"); the runner "20 passed, 0 failed / VERDICT PASS". The existing `p3_daily_boosts_rules.php` (its
  Linux copy in `.cloud-scratch/`) still passes: "23 passed, 0 failed".
- Fix: the pair is also written to Canary's `global_storage` (`key` 'lunaris_boosts_recorded', an upsert by
  `db.query`) right after the reset, and read when the memory has no "recorded"; the key-value store's "recorded"
  stays the first check (no query at a normal restart). The 30-day history (a global key too, lost with the same
  crash) gets today's pair back on that path when its last entry is not it.
- Review (2026-10-18, the independent reviewer): the first version (e0a053e) returned on the `global_storage` match
  before `remember`, so after a crash today's creature and boss were missing from the 30-day history for good and
  could be boosted again the next day (the base re-ran `remember`). Fixed in the follow-up commit; the test's check
  "the 30-day history lost with the crash has today's pair again, once" fails on e0a053e's file ("( / )") and passes
  now. The reviewer also notes that `RetrieveGlobalStorage`/`getGlobalStorage` compare `key` with a number
  (`WHERE key = 14110`), so the first non-numeric row in `global_storage` makes those SELECTs warn "Truncated incorrect
  DOUBLE value" (harmless for a SELECT; an UPDATE or DELETE written that way would fail in strict mode: none exists). A kill between the reset and the INSERT at the start: no one is
  online during the start-up step, so nothing is lost by doing the reset again.
- Held by: -.
- For the records: a PATCHES row: "`data/libs/systems/daily_boosts.lua` (`DailyBoosts.onStartup`) | The once-a-day
  reset of the boosted boss's cooldowns was guarded by a global key, written only at the next hourly save: a crash
  before it reset them again (the boss fought twice the same day). The guard is also kept in `global_storage` by SQL
  (cloud T2-04; test `cloud_t2_boosts_crash.php`)." Lesson L05 "seen again" (a global key as the guard of a SQL
  action); its sweep: `rg 'KV.scoped|kv.scoped' data/libs/systems data/scripts/globalevents` for a global key guarding
  a `db.query` (the house upkeep's `oldRentKV` is a carry-over read, not a guard; the daily reward's grace key is set
  before `saveAll` at the shutdown: both checked, see "Rejected").
- Confidence: High (the save path in `iologindata.cpp:219-229` and `save_manager.cpp:85-95` read; a server test: start
  server 2, kill the boosted boss with a bot, log it out, kill `canary.exe` within the hour, start, and read the bot's
  `player.<guid>.boss.cooldown.<race>` row: gone on the base, kept with the fix).

### T2-05 · Medium · The guild leader's !outfit saves a member's disguise (a monster's or an item's look) as their outfit
- Status: fixed on the branch (commit: the one that adds this entry)
- File: `data/scripts/talkactions/player/tibiaot_commands.lua:103-112` (`guildOutfit.onSay`, ours: the tracker's
  "Player commands" row, 8b91f1e).
- Class: a lookup that is not what its name says (lesson L61: "four Canary Lua functions did not do what their names
  say"): `creature:getOutfit()` is the outfit shown, `creature:setOutfit()` writes the saved one.
- Problem: for every member online the command reads `member:getOutfit()` (`luaCreatureGetOutfit` pushes
  `getCurrentOutfit()`, `creature_functions.cpp:717-726`), changes the colours and calls `member:setOutfit()`, which
  sets `defaultOutfit` (`:728-744`) with no check that the player may wear it. A member under an outfit condition
  (the illusion spell, a costume item, a quest's disguise) gets the disguise as their default outfit; when the
  condition ends `ConditionOutfit::endCondition` goes back to the default (`condition.cpp:2711-2713`), now the
  disguise, and it is saved (`iologindata_save_player.cpp`) and loaded at every login with no ownership check.
- Trigger: a guild leader says `!outfit` (every 5 minutes) while a member is disguised. A member can arrange it on
  purpose (cast the illusion on a demon, ask the leader) and keep a monster's look for ever; an item illusion leaves a
  look type 0 saved (the character shown as an item). The login only corrects the three staff look types (75, 266,
  302, `login.lua`), whose comment says such outfits crash the client's outfit window.
- Impact: players notice; an exploit to keep any creature's look; the outfit window with a look the client does not
  list may misbehave (not checked: the cloud has no client). Medium.
- Proof: `deploy/tests/cloud_t2_guild_outfit.php` (runs `cloud_t2_guild_outfit.lua`: the real command on stand-in
  members whose shown and saved outfits differ as in Canary). Base (1ce50bcf): "FAIL [fault] a member under an
  illusion is back in their own outfit when it ends, not the demon's look (35)", "FAIL [fault] a member disguised as an
  item is back in their own outfit when it ends (0)". With the fix: both PASS "(128)"; the runner "16 passed, 0 failed
  / VERDICT PASS".
- Fix: a member is dressed only with no outfit condition (`hasCondition(CONDITION_OUTFIT)`, the illusion's sub id 0)
  and wearing an outfit they own (`hasOutfit(lookType, lookAddons)`: `Player::canWear`, false for a monster's or an
  item's look and for another sex's outfit, `player.cpp:6732-6762`); the second also covers disguises with another
  sub id. Words and the cooldown unchanged; the leader's message counts only the members dressed (as it did).
- Held by: -.
- For the records: a PATCHES row: "`data/scripts/talkactions/player/tibiaot_commands.lua` (`!outfit`) | The guild
  colours read the outfit shown (a disguise) and wrote it as the saved outfit: a member under an illusion kept the
  monster's look for good. Only members in an outfit of their own, with no outfit condition, are dressed (cloud T2-05;
  test `cloud_t2_guild_outfit.php`)." Sweep: `rg ':getOutfit\(\)' -A4` for a `setOutfit` of the same creature in our
  files: `login.lua:196-201` (a staff look type at login: no condition at login) and `vip.lua`'s `removeVipOutfits`
  (only when the shown look is the VIP outfit: a disguise is not), `founder.lua:192-197` (only when the shown look is a
  Founder outfit taken away) and upstream's `globalevents/others/check_mount.lua:16-19` (only when the shown look rides
  a rented horse; an illusion carries no mount): fine. The steward's server test: `p1_commands`.
- Confidence: High.

### T2-06 · Medium · Any player can make the game thread load a whole offline character again and again (!transfer)
- Status: fixed on the branch (commit: the one that adds this entry)
- File: `data/libs/functions/game.lua:190-205` (`Game.getExistingPlayerName`, ours, A6); its callers
  `data/scripts/talkactions/player/bank.lua:109` (`!transfer`, before the balance check at `:123`),
  `data/npclib/npc_system/bank_system.lua:241, 294` (the bank NPCs: an NPC-library file, not changed, it gains the same),
  `talkactions/god/add_money.lua:20`.
- Class: `CLAUDE.md` section 3, "No database query on a hot path" / lesson L14 (a player-repeatable action that costs a
  burst of queries); L61 (a binding that does more than its name says).
- Problem: after one indexed `SELECT id`, the function calls `Game.getNormalizedPlayerName(name)` for the name's
  spelling. Its binding (`game_functions.cpp:840-851`) calls `Game::getPlayerByName(name, true)`, which for a character
  not online builds a player and runs `IOLoginData::loadPlayerByName` (`game.cpp:1279-1302`): the row, then the
  inventory, Store inbox, depot items, inbox, storages, VIP list, prey, hunting tasks, spells, forge history
  (`iologindata.cpp:100-200`), all synchronous on the game thread. `!transfer` does it for any existing name before it
  looks at the balance (a character with 0 gold too) and has no cooldown (`talkaction.cpp`).
- Trigger: a player says `!transfer <a big offline character>, 1` over and over (the client lets about 25 packets a
  second through, `maxPacketsPerSecond`): each say is a full load of that character, depot and all; several players at
  once multiply it. The same for each line of a bank NPC's transfer talk.
- Impact: one player can lag the game thread for everyone (cost at scale, an abuse within reach of anyone). Medium.
  Not measured (no server here): the steward can time `Game.getExistingPlayerName` on a character with a full depot
  (`os.clock()` around it, QUALITY-STANDARDS 3.8) on the old and the new file.
- Proof: `deploy/tests/cloud_t2_existing_name.php` (runs `cloud_t2_existing_name.lua`: the function alone with
  stand-ins that count the full loads). Base (1ce50bcf): "FAIL [fault] 25 name checks of an offline character in one
  second load no character (25 full loads)". With the fix: "PASS ... (0 full loads)"; the runner "18 passed, 0 failed
  / VERDICT PASS".
- Fix: the function reads `name` from the same row (`SELECT name ... LIMIT 1`): the spelling as it is stored, which is
  what the full load returned (`player->getName()` comes from that column; the comparison is the same `WHERE name =`).
  An online character's name is the same row's.
- Review (2026-10-18, the independent reviewer): one behaviour change, Low: a receiver that cannot be loaded (its
  vocation or group gone, the T2-10 case) was "does not exist" with the old full load; now the name passes, and
  `Bank.transfer` finds no destination (`bank_functions.cpp:89-93`: a Lua script error logged, no value pushed, so
  `transferMoneyTo` reads the amount argument as its answer): the player is told "You have transferred N gold coins"
  and `Economy.logTransfer` writes a transfer that did not happen. No gold moves. The proper fix is in the engine's
  binding (push false) or `Player.transferMoneyTo` (`data/libs/functions/player.lua:109`) checking the answer's type:
  recorded for engine chat N, not changed here.
- Left as it is: a `!transfer` with enough gold still loads (and saves) an offline receiver in `Bank.transfer`, as any
  transfer must; each such say moves at least 1 gold. A cooldown on `!transfer` would close that too, but it is a
  player-visible rule (a message, a wait): proposed for the owner, not built.
- Held by: -. `bank_system.lua` (the NPC library) is not changed.
- For the records: a PATCHES row: "`data/libs/functions/game.lua` (`Game.getExistingPlayerName`) | The name check of
  !transfer and the bank NPCs loaded the whole offline character (Game.getNormalizedPlayerName) for its spelling, before
  any balance check: a player could repeat it many times a second. The spelling comes from the same row (cloud T2-06;
  test `cloud_t2_existing_name.php`)." The steward's server test: `a6_transfer_names` (the same answers, no log
  lines). An Owner to-do: "a cooldown for !transfer (2 s, 'You can transfer gold again in a moment.')?".
- Confidence: High.

### T2-07 · Medium · The Rookie Guard's Kraknaknork timer takes a rookie who died there from the temple back into the fortress
- Status: fixed on the branch (commit: the one that adds this entry)
- File: `data-otservbr-global/scripts/quests/the_rookie_guard/mission12_into_fortress.lua:516-536`
  (`finishBossFight`), armed at `:578`, stopped only at `:564` (the boss's death) and `:596` (the exit teleport).
  Upstream code in a file we override (our changes there are at `:327` and `:467`).
- Class: `CLAUDE.md` section 3, "Never keep a Player ... across addEvent. Pass the id and fetch the object again
  inside" done, but without checking the state the event was for (lessons L54, L59: a delayed event acts on whatever
  is there when it fires); L18 (a bug in upstream code we override: fixed in our path, small).
- Problem: the 5-minute event teleports `Player(playerUid)` to 31980,32173,10 (the fortress outside the throne room)
  and heals it, wherever the player is. A player's death or logout does not stop it; player ids are stable across a
  relog (`player.cpp:208`, 0x10000000 + guid).
- Trigger: a rookie (Mission 12) enters the throne room and dies to Kraknaknork; they respawn in the Rookgaard temple
  and up to 5 minutes later are teleported deep into the orc fortress (at level 6-8, among orcs). The same for a
  rookie who left the room any other way and is anywhere in the world.
- Impact: players notice; a low level put among monsters may die again (experience lost). Medium.
- Proof: `deploy/tests/cloud_t2_rookie_boss_timer.php` (runs `cloud_t2_rookie_boss_timer.lua`: the room's block of the
  file alone with stand-ins). Base (1ce50bcf): "FAIL [fault] a player who died and stands in the temple is not taken
  back into the fortress (31980,32173,10)". With the fix: "PASS ... (32097,32219,7)"; the runner "14 passed, 0 failed
  / VERDICT PASS".
- Fix: the event moves and heals only a player still inside the throne room: the box the entry teleport checks for
  spectators (`boss.roomCenter`, 8 squares east-west, 5 north-south, the same floor). The boss is removed as before.
- Left as it is (a quest rule, reported): a player who logs out in the room before Kraknaknork reaches them, and is
  offline when the timer fires, finds no boss at the next login, so the treasure teleport (`:614-641`, it checks only
  that no Kraknaknork stands in the room) lets them on to state 13 without a kill. A kill flag set by `KraknaknorkDeath`
  would close it; the quest's flow is the quest lanes' (Low).
- Held by: -.
- For the records: a PATCHES row: "`data-otservbr-global/scripts/quests/the_rookie_guard/mission12_into_fortress.lua`
  (`finishBossFight`) | The Kraknaknork fight's 5-minute end pushed the player out of the throne room wherever they were:
  a rookie who had died there was taken from the temple into the orc fortress. Only a player still in the room is moved
  (cloud T2-07; test `cloud_t2_rookie_boss_timer.php`)." A tracker line for the logout case (Low, a quest lane).
- Confidence: High (the code path); a server test: a bot enters at state 11, is killed with `/hit kill` by GOD, and
  stands in the temple 5 minutes later.

### T2-08 · Low · The login loads the tracked quest missions outside its pcall: an error in a mission's text refuses every login
- Status: fixed on the branch (commit: the one that adds this entry)
- File: `data/scripts/creaturescripts/player/login.lua:171-176` (`playerLoginGlobal.onLogin`), calling
  `data/libs/functions/quests.lua:370` (`Player.loadTrackedMissions`) -> `getTrackedMissionDataByIds` ->
  `getMissionDescription` (`:1150`) -> `evaluateText(mission.description, player)`: our Quest Log catalog
  (`data-otservbr-global/lib/core/quests/catalog/*.lua`, 14 files with `description = function`, e.g.
  `052_moon_hunts.lua` -> `MoonHunts.questDescription`, `031_tibia_tales.lua` -> `RavenousMadness.questLog`).
- Class: lesson L70 (a login event calls a library straight: one Lua error refuses the login,
  `CreatureEvents::playerLogin`). The second quality backlog chat (779a8de1) guarded every other library call of this
  event and left these as "Canary's own helpers of data/libs/functions"; this one runs our catalog's code.
- Problem: `player:loadTrackedMissions(false)` runs bare in the login event. The tracked missions are kept in the
  player's keys (`getQuestTrackerKV`), so a mission whose text raises an error (a description function meeting a state
  it does not expect, a library it calls not loaded) refuses that character's every login until the code is fixed.
- Trigger: none found in today's description functions (each checked: they read storages, or `MH.questDescription`,
  which copes with a state not yet loaded); any later error in one of the 14 catalog files, or in a library one calls,
  would be it. Hence Low: hardening of a known class.
- Proof: `deploy/tests/cloud_t2_login_tracker.php` (runs `cloud_t2_login_tracker.lua`: the real `onLogin` with the
  stand-ins of `cloud_t2_kv_misses.lua` and a tracker that throws). Base (1ce50bcf): "FAIL [fault] a tracked mission's
  text that raises an error refuses no login (...: attempt to index a nil value (a mission's description))", "FAIL
  [fault] the error is logged once, with what was left undone ()". With the fix: both PASS; the runner "14 passed, 0
  failed / VERDICT PASS". The existing `qb2_login_guards` on the changed file: its 235 "now" checks PASS (its "before"
  half needs 21589f9c, not in this shallow clone).
- Fix: the call goes through the event's own `guardedCall` (logged once a start with what was left undone); the
  delayed load 0.5 s later (an `addEvent`, whose error refuses nothing) loads it again. `beginQuestTrackerInitialSync`
  only sets a table entry: left as it is.
- Held by: -. A shared hot path (L09): the login group's regression.
- For the records: a PATCHES row: "`data/scripts/creaturescripts/player/login.lua` | The tracked quest missions were
  loaded outside the login's pcall; their texts come from our Quest Log catalog, so an error there refused every login
  of a character tracking that mission. Under pcall as the other calls (cloud T2-08; test
  `cloud_t2_login_tracker.php`)." Lesson L70 "seen again" (a helper of `data/libs/functions` that calls our code is not
  "Canary's own"). The quest audit's `pitfall-login-unguarded` could count a method call on `player` whose method is
  defined in a file we changed (the second quality backlog chat's (11) records what it cannot see).
- Confidence: High (the path); Low that it is hit today.

### T2-09 · Low · Turning the magic gold converter off and on piles up 300 ms loops, each searching everything the player carries
- Status: fixed on the branch (commit: the one that adds this entry)
- File: `data/scripts/actions/items/magic_gold_converter.lua:36-56` (`startConverter`), `:60-65` (`onUse`). The loop is
  upstream's; our change (the backpack walk, PATCHES "magic gold converter") made each pass heavier.
- Class: `CLAUDE.md` section 3, "No database query on a hot path" in its wider sense (work per tick that a player can
  multiply); a table keyed by player, bounded.
- Problem: every use calls `startConverter`, which reschedules itself every 300 ms while the player carries a converter
  that is on (28526). A converter turned off and on again within 300 ms leaves the first loop running beside the new
  one; nothing ties a loop to its use. Each pass: `getItemById(28526, true)` (a deep search), `getItemCount` twice and,
  with 100 coins of a kind, a recursive walk of the backpack.
- Trigger: a player with a magic gold converter uses it on, off, on quickly, again and again (one click each): N loops,
  3N deep searches a second, until the converter is turned off or runs out. No gold is duplicated (each pass converts at
  most one stack for one charge).
- Impact: CPU on the game thread a player can raise at will (cost at scale); Low.
- Proof: `deploy/tests/cloud_t2_gold_converter.php` (runs `cloud_t2_gold_converter.lua`: the real action with an event
  queue and a stand-in player). Base (1ce50bcf): "FAIL [fault] one loop runs, however often it was turned off and on
  (8 loops)", "FAIL [fault] 3 seconds cost at most 10 searches of what the player carries (80)". With the fix: "(1
  loops)", "(10)"; the runner "22 passed, 0 failed / VERDICT PASS".
- Fix: the loop's next event is kept by player id (`running`), cleared at the start of each pass (so a pass that ends
  the loop, the player gone, the converter off or out of charges, leaves nothing); a use starts a loop only when none
  runs. Conversion unchanged (checked: 100 gold coins become a platinum coin for one charge).
- Held by: -.
- For the records: a PATCHES row: "`data/scripts/actions/items/magic_gold_converter.lua` | Each use that turned the
  converter on started a 300 ms loop of its own, and quick toggling kept the old ones: one loop per player now (cloud
  T2-09; test `cloud_t2_gold_converter.php`)."
- Confidence: High.

### T2-10 · Low · One hireling whose owner cannot be loaded stops the hirelings after it from being placed at the start
- Status: fixed on the branch (commit: the one that adds this entry)
- File: `data/libs/systems/hireling.lua:81-95` (`checkHouseAccess`), from `spawnNPCs` (`:117-125`), from `HirelingsInit`
  (Canary's `globalevents/server_initialization.lua`).
- Class: `CLAUDE.md` section 3, "Nil-check every lookup before you use it: ... `Game.getOfflinePlayer`" / L18.
- Problem: for a hireling in a house its owner no longer has, the owner is loaded with `Game.getOfflinePlayer`, which is
  nil when `IOLoginData::loadPlayer` refuses the row (`loadPlayerBasicInfo`: a vocation id or a group id that no longer
  exists, `iologindata_load_player.cpp:135-151`). `player:getName()` (in `logger.debug`'s arguments, evaluated even with
  debug off) then raises an error: `spawnNPCs` stops, and every hireling after that one in `HIRELINGS` stays unplaced
  for that start.
- Trigger: one such owner (a character left with a removed vocation or group, after a data change) whose hireling's
  house changed hands. A deleted character is not it (`player_hirelings` cascades).
- Impact: other players' hirelings missing until the next start without that row; a Lua error at every start. Low.
- Proof: `deploy/tests/cloud_t2_hireling_owner.php` (runs `cloud_t2_hireling_owner.lua`: three hirelings, the first's
  owner unloadable). Base (1ce50bcf): "FAIL [fault] an owner that cannot be loaded raises no error at the start
  (...hireling.lua:94: attempt to index local 'player' (a nil value))", "FAIL [fault] the hirelings after it are still
  placed ()". With the fix: both PASS ("(12, 13)"); the runner "12 passed, 0 failed / VERDICT PASS"; T2-03's test still
  "28 passed, 0 failed".
- Fix: no owner, a warning and `false` (the hireling is not placed and nothing changes; the next start tries again).
- Held by: -.
- For the records: a PATCHES row: "`data/libs/systems/hireling.lua` (`checkHouseAccess`) | An owner that cannot be
  loaded (Game.getOfflinePlayer nil) raised an error at the start and no hireling after it was placed: skipped with a
  warning (cloud T2-10; test `cloud_t2_hireling_owner.php`)."
- Confidence: High.

### T2-11 · Low · A house passed to another character starts a new paid week: rent can be avoided by passing it back and forth
- Status: report only (a design question for the owner)
- File: `data/scripts/globalevents/tibiaot_house_upkeep.lua:195-197` (`upkeepHouse`: "new owner (auction, transfer or first
  run): the first period counts as paid").
- Class: money rule (L05's area); not a code fault: the header says it on purpose.
- Problem: any change of owner sets `paidUntil = now + period`. Canary's house transfer takes any price
  (`game.cpp` `playerCyclopediaHouseTransfer`, `player.cpp` `canTransferHouse`: no same-account rule; premium is free
  here), applied at the next start (`iomapserialize.cpp`).
- Trigger: two characters (even of one account) pass a house to each other each week for 0 gold: no rent is ever paid.
- Impact: a gold sink skipped; the economy, not a player's loss. Low.
- Proof: read (the lines above; the survey helper's trace through the engine, not re-run here).
- Fix (proposed, for the owner): keep `paid_until` across a transfer (only an auction or a first run starts a paid
  period), or charge the period at the transfer. A player-visible rule: the owner decides.
- For the records: an Owner to-do: "a house transferred to another character: keep its paid-until (recommended), or a
  free first week as now?".
- Confidence: Medium (the transfer path was traced by a helper, the upkeep's lines read by hand).

### T2-12 · Low · Two economy snapshots in a row can interleave their writes
- Status: report only
- File: `data/libs/systems/economy.lua:570-575` (`running = false` when the reads end) and `:512-525` (the chained async
  writes start then).
- Class: L01 (async writes whose order matters).
- Problem: the guard drops before the first snapshot's DELETE/INSERT chain has landed; a second snapshot (a GM's
  `/economy` seconds later, or the daily one meeting it) starts its own chain, and the two chains' DELETE and INSERT
  of the same day can interleave (a duplicate key stops one chain; the day keeps a mix).
- Impact: the admin report only (`lunaris_economy_*`), with 500 holders or more. Low.
- Proof: read. Fix (proposed): clear `running` in the last write's callback (and on a failed write), not after the reads.
- Confidence: Medium.

### T2-13 · Low · Dangerous Depths: a boss kill's "close the way" timer closes the next team's way
- Status: report only (a quest file; the quest lanes')
- File: `data-otservbr-global/scripts/quests/dangerous_depth/creaturescripts_bosses_mission_depths.lua:25-27`
  (`addEvent(closeWay, DangerousDepths.WAY_OPEN * 1000, room.name)`), `lib/quests/dangerous_depths.lua:135-145`.
- Class: L54 (a delayed event without a token acts on a later visit).
- Problem/trigger: team A kills, its 20-minute `closeWay` is due; team A's time-out comes first, team B enters and
  kills; A's timer closes B's way after a few minutes (B can miss the lava pump's achievements).
- Impact: achievements only. Low. Fix (proposed): the visit token the lib already uses for its time-out.
- Confidence: Medium.

### T2-14 · Low · Grimvale's teleport-out before the map reload never runs (arguments shifted)
- Status: report only (upstream code, unchanged by us; a behaviour change)
- File: `data-otservbr-global/lib/quests/grimvale.lua:105`: `addEvent(teleportPlayer, 1, 60 * 1000, spec:getId(),
  oldpos)` calls `teleportPlayer(60000, id)` after 1 ms (`Player(60000)` is nil); scheduled for monsters too, `oldpos`
  a module global.
- Impact: on Feroxa's nights the area's items are removed and the map reloaded with players standing there; what they
  dropped there is destroyed. Low (upstream's behaviour; the fix moves players, so it is the quest lanes' call).
- Fix (proposed): `if spec:isPlayer() then addEvent(teleportPlayer, 60 * 1000, spec:getId(), spec:getPosition()) end`
  after reading `teleportPlayer`'s parameters.
- Confidence: High (the bug); Low (the impact).

### T2-15 · Low · Killing in the Name of: the boss chance is spent before an unchecked teleport into the room
- Status: report only
- File: `data-otservbr-global/scripts/quests/killing_in_the_name_of/movements_boss.lua:471-472`
  (`setStorageValue(room.storage, 2)` then `teleportTo(room.playerPosition)` unchecked).
- Problem: the engine refuses a teleport under its rate or recursion guards (`game.cpp`), and the chance (once for some
  bosses) is then spent with the boss alone in the room until its timer.
- Impact: unlikely in play. Low. Fix (proposed): teleport first, check its answer, then the storage (as `kilmaresh.lua`
  `sendTo` does).
- Confidence: Low (the rate guards are hard to reach in play).

### T2-16 · Low · The New Frontier's arena lever raises a Lua error when a creature that is not a player stands on its square
- Status: report only
- File: `data-otservbr-global/scripts/quests/the_new_frontier/action_arena.lua:72-78` (`getTopCreature()` used with
  `getStorageValue`, a Player method), `:91-96`.
- Trigger: a summon or monster on 33080/33081,31014,2 when the lever is pulled: an error, the arena does not start.
- Impact: Low. Fix (proposed): `local creature = ...; if not creature or not creature:isPlayer() then return false end`.
- Confidence: Medium.

### T2-17 · Low · The Queen of the Banshees' first seal: `stopEvent` is given a function, so a re-pulled lever adds a second wall
- Status: report only (upstream code)
- File: `data-otservbr-global/scripts/quests/the_queen_of_the_banshees/action-1-first_seal_lever.lua:27, 32`
  (`addEvent(Position.revertItem, ...)` not kept; `stopEvent(Position.revertItem)`).
- Impact: two magic walls (2129) on one square until a pull removes one. Low. Fix (proposed): keep the event id in a
  local per wall and stop that.
- Confidence: High.

### T2-18 · Low · `!livestream` writes to the database at every say, with no cooldown
- Status: report only
- File: `data/scripts/talkactions/player/livestream_system.lua:118-140, 201-304` (mostly upstream; our hunks at
  `:176-183`, `:369-373`).
- Problem: each "!livestream on" or "password ..." runs a synchronous upsert (also when already streaming), each login
  an UPDATE, and every 10 s each streamer an UPDATE (no pcall per player).
- Impact: cheap indexed statements a player can repeat; Low. Fix (proposed): skip the upsert when nothing changed; a
  short cooldown (player-visible: the owner).
- Confidence: Medium.

## Candidates

All checked (2026-10-18, 04:30 UTC): each is a finding above, or under "Rejected" below.

## Rejected

- Tables keyed by creature or player never emptied (`shargon_growth_check.lua:142-153`, `the_pale_count_kill.lua`,
  `creaturescripts_think_the_ravager_heal.lua:5`, `their_masters_voice.lua:51`, `soul_war.lua:1262-1293`,
  `hall_of_fame.lua`'s `HOF.excluded` after an async login read): a few numbers per fight or per player, bounded by the
  daily restart, the rule the quality review's (11) applied ("won't fix: bounded by the daily restart"). `soul_war.lua`'s
  `TaintTeleportCooldown` left `true` by a logout inside its 10 s keeps that one character from the taint teleport until
  the restart: Soul War is a quest lanes' file; noted here, not a finding.
- `data/events/scripts/player.lua:310-325` (the two-handed block's `parent:getSize()` with a Player parent): the
  engine's slot rules (`player.cpp` 4588-4630) and `enablePlayerPutItemInAmmoSlot = false` keep a two-hander out of
  any slot but the left hand, so the parent is a container on that path (a survey helper's trace, re-read).
- `data/scripts/globalevents/tibiaot_house_upkeep.lua:322-331`, `:156` (key-value misses once per login, once per house
  per start): one query at a login or a start is not a hot path; listed under "Improvements".

- `data/libs/systems/hall_of_fame.lua:570-587` (`HOF.sweep` has no pcall per player): its cursor moves past a player
  before the check, so one that raises an error is skipped at the next call and the rest are checked; no realistic
  error found in `HOF.checkBestiary` either. `tibiaot_vip_sync.lua:17` (`VipPerks.refreshAccounts` outside the pcall):
  it only reads `getAccountId()` of players `Game.getPlayers()` returned, and one query. Neither is worth a change.

- `data-otservbr-global/scripts/globalevents/tibiaot_map_fixes.lua:275-283` (`rescueLogin`, `getTown()` unchecked): a
  player that logs in always has a town: `IOLoginDataLoad::loadPlayerBasicInfo` puts Thais (or the first town) in for
  an invalid town id (`iologindata_load_player.cpp:189-205`).

- The daily reward's grace key (`DailyReward.onServerStop`, a global key): set by `g_globalEvents().shutdown()` before
  `saveAll` at a clean stop (`game.cpp:881-892`); a crash has no clean stop to record by design. Fine.

- `data/libs/systems/moon_hunts.lua:401-447` (`MH.load` takes a failed read for a new character): `Database::storeQuery`
  retries a lost connection for ever (`database.cpp:301-315`, `isRecoverableError`), and a plain indexed SELECT outside
  a transaction has no other realistic error (no lock wait for a consistent read); a schema fault fails every login,
  not one. Not a realistic trigger.
- Event names registered twice (CreatureEvent, GlobalEvent, EventCallback, TalkAction) over `server/data` and
  `server/data-otservbr-global`: none (`rg --no-ignore -o` of each constructor's name, `uniq -d`; the only repeat is
  `UniqueCallbackName` in `eventcallbacks/README.md`, not a script).
- SQL built with `'%s'` in our files (`economy.lua`, `anti_bot.lua`, `hireling.lua`): each value is a date string the
  code makes, a fixed outcome word, or a list of numbers; no player text reaches them.

## Improvements

1. **A check that blocks T2-01's class** (stability, cost): the quality gate could flag a `kv():get(...)` in a function
   reached from a global event's `onThink`, a `playerOnThink` callback or the engine's known hot readers, when no code
   path sets that key before it is read. Cost: a gate rule (the quality gate chat's tools). Bends nothing.
2. **The engine's uncached misses** (engine chat M's (2)): a cached "absent" in `KVStore::get` would end the class for
   every key, Lua or C++ (the Bosstiary's `boss.cooldown` reads in `protocolgame.cpp:10231`). Its care points are in
   that finding (k04's removals, j02's evictions, m10's changed keys). Engine chat N.
3. **The house upkeep's per-login notice read** (`tibiaot_house_upkeep.lua:322-331`): one `kv_store` query at nearly
   every login (a notice is rare); write `false` when it is missing, as T2-01. Cost: one key per character.
4. **`!transfer` cooldown** (T2-06's rest): a 2 s cooldown would bound the offline loads a player with gold can still
   make. Player-visible: the owner first.
5. **Hireling lamps** (T2-03's rest): `hireling_lamp.lua` (upstream, not an override) could refuse a lamp whose
   hireling is already active, closing the doubled-lamp case.
