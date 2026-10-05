# VIP and Loyalty v2 (D78): the execution plan

Written 2026-10-04 in the website wording review chat, with the owner present, and refined at the owner's request: "make
sure you go over the plan and it's detailed enough and refined enough and organized enough so the execution when it
comes time to execute will be perfect". Every fact in sections 2 and 3 was checked in our code that day (file:line).
Execute in the order of section 4. Each step has its tests and its commit, and is recorded before the next one starts.

**Contents:**
1. The decisions (D78)
2. What exists today (verified)
3. The design, part by part
4. The order of work, with gates
5. The tests
6. Risks and how each is handled
7. Sharing the server
8. To confirm with the owner

---

## 1. The decisions (D78, owner 2026-10-04)

The owner's words:
- **The request:** "create a loyalty section like rubin ot has. they have vip and loyalty benefits together in one
  page ... a solid loyalty plan like rubin ot has with our own titles to reward players that stay with us and are
  consistent. page must be well understood, and accurate to what we offer ... make it good".
- **The direction:** "we need more vip bonuses and implement a loyalty system similar to theirs", and "your
  recommendation keeps it possible for free players to do it just gives vip more comfort along the way".
- **The C++:** "if c++ changes are necessary to make it happen let's do it ... I'm more concerned with proper
  functionality, stability and consistency to provide a solid player experience".
- **The perks:** "change just slightly so it doesn't seem like we straight up copied them and we add our own identity".

RubinOT (researched the same day, rubinot.com.br/vip):
- **VIP:** +10% experience, exercise +10%, +10 health and +20 mana every 3 seconds, 10 days of house absence, 3 mounts,
  +3% critical chance, +30% familiar damage, +10% weapon proficiency experience, all 7 blessings from the Inquisition,
  protected imbuements, −30% Gift of Life and Avatar cooldowns, login priority.
- **Loyalty:** bought only, 1 point per 30 days of VIP; 11 tiers "X of RubinOT" with flat skills +1 up to +10 at 70
  points.
- **The page:** one plain page with no prices and no progress.

1. **Points:**
   - **1 point for every 30 days of account age**, plus **1 point for every 30 days of VIP bought** (the game's Store,
     the website, a Founder pack's VIP).
   - VIP points count **when bought**: 360 days at once give 12 points at once.
   - Points belong to the account; every character has them.
2. **Bonus:** the engine's own loyalty bonus, a share of skill progress on every skill and magic level, as today,
   **capped at +50%** (owner, 2026-10-05: "Let's actually do 50 percent for the skill", steps "+4% a title, then
   +5%"; first decided at +35% with +3% steps on 2026-10-04).
3. **Titles (the owner's pick):**

   | # | Title | Points | Free (time only) | VIP every month | Bonus |
   |---|---|---|---|---|---|
   | 1 | Moonlit Wanderer | 1 | month 1 | right away | +4% |
   | 2 | Night Watcher | 2 | month 2 | month 1 | +8% |
   | 3 | Lantern Bearer | 3 | month 3 | month 1 | +12% |
   | 4 | Crescent Guardian | 5 | month 5 | month 2 | +16% |
   | 5 | Moonsworn Ranger | 7 | month 7 | month 3 | +20% |
   | 6 | Silver Sentinel | 9 | month 9 | month 4 | +25% |
   | 7 | Keeper of the Tides | 12 | year 1 | month 6 | +30% |
   | 8 | Starwarden | 15 | month 15 | month 7 | +35% |
   | 9 | Eclipse Sage | 18 | month 18 | month 9 | +40% |
   | 10 | Celestial Savant | 21 | month 21 | month 10 | +45% |
   | 11 | Luminary of Lunaris | 24 | year 2 | year 1 | +50% |

   "VIP every month" (as built, `lib/Loyalty.php`): 30 days of VIP bought at the start of every month; that VIP point
   comes at once, the time point at the month's end, so month n has 2n + 1 points.
4. **New VIP perks**, slightly under RubinOT's:

   | Perk | Ours | RubinOT | Where it is built |
   |---|---|---|---|
   | Critical hit chance | +2.5% | +3% | Lua (a VIP condition) |
   | Familiar damage | +25% | +30% | Lua (a combat callback) |
   | "Full Protection": the Inquisition's blessing package | all 7, without its 10% surcharge | all 7 | Lua (Henricus, the blessings library) |
   | Weapon proficiency experience | +8% | +10% | engine |
   | Wheel of Destiny: Gift of Life and Avatar cooldowns | −20% | −30% | engine |
   | Every imbuement pauses in protection zones | yes | yes | engine |
   | Login queue | VIP first | yes | engine |

   These come on top of today's VIP: +10% experience, exercise 10% faster, +10 health and +20 mana every 3 seconds
   (outside protection zones), house kept 10 days offline, the Celestial Avenger outfit with both addons and the three
   Pegasus mounts.
5. **The page:** `/vip` becomes **VIP & Loyalty**, linked from **Library** (like RubinOT) and **Shop**.
6. **Character pages** show the loyalty title, the points and the bonus.

**What D78 changes:**
- **D7 pillar 3** ("loyalty earned, capped below +10, no unearnable gear power"): loyalty now also grows with VIP
  bought. The cap stays below +10: +50% of skill progress is about 4 levels at the top (the engine's formula: sword
  fighting or magic level 100 shows 104; the same top as Canary's original table).
- **D12** (no crit, no login priority for VIP): replaced.

## 2. What exists today (verified 2026-10-04)

**Loyalty:**
- **Config:** `config.lua:234-239`: `loyaltyEnabled = true`, `loyaltyPointsPerCreationDay = 7`, both premium-day values 0,
  multiplier 1.0.
- **Engine:**
  - Points = account age in days × 7 (`iologindata_load_player.cpp:114-116`). Age = whole days since
    `accounts.creation` (`account.cpp`, `getAccountAgeInDays`).
  - The bonus is a share of the tries or mana spent, added to every skill and magic level (`player.cpp:1077-1097`,
    `7250-7270`).
  - The title reaches the client's Cyclopedia (`protocolgame.cpp:4297`, `4377`) and the look text, "He is a ..."
    with a or an (`player.cpp:234-262`).
- **Lua:**
  - `data/libs/functions/player.lua` (already an override): `loyaltySystem` holds the titles "Scout of Tibia"
    (50 points) up to "Enlightened of Tibia" (7,000) and the bonus +5% per 360 points up to +50%.
  - `Player.initializeLoyaltySystem()` sets the title and bonus at every login (`login.lua`) and sends the login message.
- **Shown to players:** `!serverinfo` (`talkactions/player/server_info.lua`): "+5% skills per 360 points", "Maximum:
  +50%", the player's points. `SERVER-INFO.md` section Loyalty; `FACTS.md` `loyalty.points`, `loyalty.max`.
- **The character page** shows no loyalty.

**VIP:**
- **Where it lives:** `data/libs/systems/vip.lua`: `VipPerks` (exp 10, house 10 days, exercise 10, regeneration +10 and
  +20 every 3,000 ms, sub id 7301, the outfit 1725/1726, the mounts 224-226). VIP time is `accounts.vip_until`.
- **Perks applied:**
  - `Player.updateVipPerks` adds or removes the regeneration condition;
  - `syncVip` runs at login and every minute (`globalevents/tibiaot_vip_sync.lua`), so VIP bought on the website arrives
    within about two minutes;
  - `onAddVip` and `onRemoveVip` give and take the outfit and mounts.
- **VIP is added in four places:**

  | Place | Code | VIP bought? |
  |---|---|---|
  | The Store's VIP Shop | `gamestore/purchases.lua:84`, `player:addVipDays(offerId - 3000)`: offers 3030, 3090, 3180, 3360 = 30, 90, 180, 360 days | yes |
  | The website | `Payments::buyVip` (`lib/Payments.php:849-876`), one transaction | yes |
  | A Founder pack | delivered by the game at the first login after the launch (`systems/founder.lua:86`); revoked or restored by the website (`Payments::setFounderRevoked`, `:831-846`) | yes |
  | The GM command `/vip adddays` | `talkactions/god/manage_vip.lua:50` | **no** (a gift) |

**Blessings:**
- **The Inquisition:** Henricus (`npc/henricus.lua:65-79`, `254-269`) sells "the blessing of the inquisition": the five
  regular blessings, only after The Inquisition Quest. The price is `Blessings.getInquisitionPrice`: the regular cost ×
  missing × 1.1 (`systems/blessing.lua:234-247`, `InquisitonBlessPriceMultiplier = 1.1`).
- **`!bless`:** already sells everyone every missing blessing, enhanced ones too, with a command fee
  (`Blessings.BuyAllBlesses`).
- **The two enhanced blessings:** "Heart of the Mountain" and "Blood of the Mountain" (ids 7 and 8,
  `inquisition = false`). They cost more (`getBlessingCost(level, false, true)`).

**Familiars:** "Druid familiar", "Knight familiar", "Monk familiar", "Paladin familiar", "Sorcerer familiar"
(`monster/familiars`). They are summoned (the master is the player).

**Engine spots for the C++ perks:**
- **Damage callback:** `creatureOnCombat(caster, target, damage)` runs in `Combat::CombatHealthFunc`
  (`combat.cpp:712`). Lua may change `damage.primary.value` and `secondary.value`, which are written back
  (`event_callback.hpp`, `applyDamageReferences`).
- **Weapon proficiency:** `WeaponProficiency::addExperience` (`components/weapon_proficiency.cpp:738`).
- **Gift of Life:** `setGiftOfCooldown(getGiftOfLifeTotalCooldown(), false)` (`components/wheel/player_wheel.cpp:3114`).
- **Spell cooldowns (the Avatar spells):** `Condition::createCondition(... CONDITION_SPELLCOOLDOWN, spellCooldown /
  rateCooldown ...)` (`combat/spells.cpp:830`). The five Avatar spells are `spells/support/avatar_of_*.lua`.
- **Imbuements:** `ImbuementDecay::canDecayImbuement` (`imbuements/imbuements.cpp:488`). Damage imbuements already pause
  in protection zones and out of fight for everyone; the others don't.
- **Login queue:** `WaitingList::clientLogin` ranks by `player->isPremium()` (`waitlist.cpp:69-128`), and everyone is
  premium here.
- **Critical chance:** counted in hundredths of a percent (`combat.cpp:2499`); `CONDITION_PARAM_SKILL_CRITICAL_HIT_CHANCE`
  exists (`condition.cpp:1125`).

## 3. The design, part by part

### 3.1 Points data

- **The column:** `accounts.vip_days_bought` INT UNSIGNED NOT NULL DEFAULT 0. It is added by both sides with ADD COLUMN
  IF NOT EXISTS: `vip.lua` next to its `vip_until` line, and `Payments::migrate`.
- **What raises it:**
  - the Store: in `purchases.lua`, next to `addVipDays`, `player:addVipDaysBought(days)` (a new function in `vip.lua`,
    one UPDATE);
  - the website: in `Payments::buyVip`, the same UPDATE inside its transaction;
  - a Founder pack: `founder.lua:86` together with the VIP days;
  - `setFounderRevoked`: minus the pack's VIP days when revoked, plus when restored (never below 0).
- **What doesn't:** `/vip adddays` and `removedays` (gifts and GM fixes). A chargeback locks the account (D75); VIP days
  bought with those Lunari stay counted, so a lifted lock restores everything as it was.
- **At the launch:**
  - set `vip_days_bought = 0` with `accounts.creation` (D-L4: loyalty starts at the launch; the beta's VIP ends and its
    Lunari come back);
  - a line in `deploy/LAUNCH-DAY.md` and the timeline.

### 3.2 The loyalty in the game (Lua)

`data/libs/functions/player.lua`, `loyaltySystem` rewritten:
- **The ladder:** `titles` = the 11 rows of section 1 (name, points, bonus), one table.
- **`Player.getLoyaltyParts()`:**
  - reads `accounts.creation` and `vip_days_bought` (one query; cached per account for 60 s like `getVipUntil`);
  - age days = `floor((os.time() - creation) / 86400)`, as the engine counts them;
  - returns `timePoints = floor(ageDays / 30)` and `vipPoints = floor(vipDaysBought / 30)`.
- **`Player.initializeLoyaltySystem()`:**
  - points = timePoints + vipPoints; the highest row reached sets `setLoyaltyTitle` and `setLoyaltyBonus` (0 and "" below
    1 point);
  - the login message, in plain words: "Loyalty: Silver Sentinel, +25% on all skills (9 points: 6 from time, 3 from
    VIP). Next: Keeper of the Tides at 12 points."
- **The engine's own points** (age × 7) are no longer used for titles or the bonus. ~~Set `loyaltyPointsPerCreationDay`
  to 0~~ **Built (step 1): set to 1**, so they are the account's age in days. The grep found the Cyclopedia's badges
  reading them (`player_badge.cpp`): the Account Age badges count them as days (points / 365 = years; with 7 the 1-year
  badge came after 52 days), and 0 would have frozen every Account Age and Tibia Loyalist badge. Nothing else reads
  them (the client's highscores never list loyalty).
- **Refreshed:**
  - at login;
  - right after a Store VIP purchase;
  - when `syncVip` sees the account's `vip_days_bought` change. The minute sync already reads the account: compare the
    cached value, and refresh online characters of that account.
- **`!serverinfo`, Loyalty section** (in-game text style, lines up to 30 letters):
  - "1 point per 30 days";
  - "+1 per 30 days of VIP";
  - "Top: +50% at 24 points";
  - "You: <title>, +<n>%";
  - "<p> points (<t> + <v> VIP)".
- **What +50% means:** the bonus adds 50% of the tries spent so far. Work out one example from the engine's formula for
  the page (a knight at sword 100, a sorcerer at magic level 100): how many levels it shows.

### 3.3 The VIP perks in Lua

- **+2.5% critical chance:**
  - in `vip.lua`, a second condition next to the regeneration: CONDITION_ATTRIBUTES, sub id 7302, ticks −1,
    `CONDITION_PARAM_SKILL_CRITICAL_HIT_CHANCE` = 250;
  - added and removed in `updateVipPerks` exactly like the regeneration (at login, at VIP start and end, in the minute
    sync);
  - the client's skill window shows it.
- **+25% familiar damage:**
  - an EventCallback `creatureOnCombat` (`data/scripts/eventcallbacks/tibiaot_vip_familiar.lua`);
  - it returns at once unless the caster is a monster whose name ends in " familiar", whose master is a player, and
    whose master `isVip()`;
  - then primary and secondary damage values × 1.25 (rounded toward zero), never for healing (a value > 0);
  - cheap for every other hit (two checks).
- **"Full Protection" at the Inquisition** (owner, 2026-10-04: "Cheaper for VIP"):
  - in `henricus.lua` and `Blessings.getInquisitionPrice`, for VIP the package is all 7: the five regular blessings
    plus Heart of the Mountain and Blood of the Mountain;
  - VIP pays each at its **normal cost, without the Inquisition's 10% surcharge** (non-VIP: the five at × 1.1, as now);
  - The Inquisition Quest is still needed;
  - the NPC says "seven" for VIP and "five" for others;
  - `!bless` is unchanged.

### 3.4 The engine (C++): one VIP field, four small diffs (D65)

1. **`g01-vip-field.diff`:**
   - `Player::m_lunarisVipUntil` (`time_t`) and `isLunarisVip()` (the time is later than now);
   - filled at login from the account row (`vip_until`, loaded with the account);
   - a Lua binding `player:setEngineVipUntil(t)`, called by `vip.lua` whenever VIP changes (`setVipUntil`, `syncVip`).
2. **`g02-vip-proficiency.diff`:** `WeaponProficiency::addExperience`: experience × 1.08 when the owner `isLunarisVip()`.
3. **`g03-vip-wheel-cooldown.diff`:**
   - Gift of Life: the total cooldown × 0.8 at `player_wheel.cpp:3114`;
   - the Avatar spells: their `CONDITION_SPELLCOOLDOWN` × 0.8 at `spells.cpp:830`, chosen by spell name (the five
     "Avatar of ...");
   - the client's cooldown display matches (it sends the condition's ticks).
4. **`g04-vip-imbuements.diff`:** `canDecayImbuement`: no decay for any imbuement in a protection zone when the
   holder `isLunarisVip()`.
5. **`g05-vip-login-queue.diff`:** `WaitingList::clientLogin`: VIP ahead of non-VIP; within each group the order stays as
   it is.

6. **Found in step 1, for the owner's OK first** (tracker findings (31), (32); built 2026-10-05, the recommended "fix
   both" taken for the owner while delegated, to confirm): `g06-loyalty-texts.diff`:
   `PlayerBadge::loyalty` and `accountAge` take `uint16_t` (the Tibia Loyalist amounts 1000 and 5000 are cut to 232 and
   136 today, so Grade 3 comes before Grade 2); the self-look text gets "an" before a vowel ("You are an Eclipse
   Sage."), as the text others see already does.

For each diff:
- made with `deploy/canary/make-fix.ps1` on v3.6.1's source and built with `build-canary.ps1`;
- the previous `canary.exe` is kept for a rollback;
- 15.11, the Standard Client and saves stay compatible (no new packets, no save format change);
- `scripts/soak-test.ps1` passes after the set;
- the Linux build for the VPS follows the existing workflow (VPS deploy chat).

### 3.5 The website

- **`/vip` becomes "VIP & Loyalty"** (`plugins/lunaris-payments/pages/vip.php`; page title "VIP & Loyalty"), section by
  section:
  1. **Intro:** two paths side by side.
     - **VIP:** optional, paid, for the whole account.
     - **Loyalty:** comes with time, and faster with VIP.
     - A jump bar to the sections below.
  2. **What VIP Gives:**
     - every perk as a picture card with its exact number and one plain line: the 5 today, the 7 new;
     - the numbers come from the code (no copied numbers; `vip.lua` and constants).
  3. **Outfit and Mounts:** as today.
  4. **Prices:** as today, with the buy cards and the account's VIP time.
  5. **Loyalty:**
     - how points come (time and VIP, with examples);
     - the ladder table (title, points, free month, VIP monthly, bonus);
     - what the bonus means (the worked example);
     - where titles show.
  6. **Your Loyalty** (when logged in):
     - points from time, points from VIP and the total;
     - the current title and bonus;
     - the next title, its points, and the date it comes by time alone;
     - a progress bar.
  7. **Good to Know:** short answers, each one true by the code:
     - it counts for every character;
     - it never goes down (except a revoked Founder pack's VIP points);
     - gifts from staff don't count;
     - it starts at the launch;
     - VIP time that has started can't be refunded (the refund policy link).
- **Menu (bootstrap `myaac_menu`):** "VIP & Loyalty" in Library after Server Info, and Shop's "VIP" becomes "VIP &
  Loyalty" (both `vip`).
- **Character pages** (`characters.html.twig`, Account Information): "Loyalty: Silver Sentinel (9 points, +25% skills)",
  or "Loyalty: none yet (0 points)".
- **One ladder, two languages:** the website keeps the ladder in PHP (`lib/Loyalty.php`), and a test parses
  `player.lua`'s table and requires the same rows. The same for the formula (the 30-day periods).
- **Website purchases:** `vip_days_bought` in `buyVip` and `setFounderRevoked` (3.1).
- **Done early, in step 1** (they stated the old loyalty, or computed it from the setting that step 1 changed): the
  Loyalty Points ranking (`lunaris-rankings/lib/Highscores.php`: the game's points), Server Info (`deploy/SERVER-INFO.md`:
  the 11 titles; `ServerInfo.php`'s Important note: every title can be reached with time alone, VIP bought only gets you
  there faster), /vip's "VIP days add no loyalty" line, the client's Loyalty hint, `FACTS.md` and `check-facts.php`
  (`loyalty.*` from `loyalty.lua`), the changelog (`loyalty-v2`; the first entry hidden).
- **Still promising "loyalty is never sold"** (the owner words them; tracker Owner to-do): the landing page's fair-shop
  pillar (`Landing.php`), the login page's list (`account.login.html.twig`), the marketing texts; Where Your Money Goes
  (the legal read).
- **Wording:** the glossary (US spelling, Title Case headings, "Lunari", day-first dates with US Eastern), plain words,
  no cheesy taglines. Every number appears once and matches the code.

### 3.6 Texts and records

- **`SERVER-INFO.md`:** VIP (the 7 new perks) and Loyalty (rewritten).
- **The launch kit:** `FACTS.md` gets new facts (`vip.crit`, `vip.familiar`, `vip.proficiency`, `vip.wheel`,
  `vip.imbuements`, `vip.queue`, `vip.blessings`, `loyalty.*`); the rule line about VIP gets new wording (the owner
  approves it). Then `check-facts.php --site` and the marketing texts it flags.
- **Where Your Money Goes** (a trust page): v3, "Loyalty grows with your account's age, and faster with VIP". This
  changes meaning, so it needs **the owner's legal read** (with W-42).
- **The FAQ** entries that mention VIP or loyalty; the landing page's fair-play lines; the Store's VIP offer text in the
  game (the gamestore catalog).
- **Records:**
  - `PATCHES.md` (datapack rows, engine rows, MyAAC rows);
  - the tracker: D78, a Phase 2 row "VIP and Loyalty v2" with its steps, the Owner to-do (legal read, the wording to
    approve);
  - the player changelog; `LAUNCH-DAY.md` (the launch reset).

## 4. The order of work, with gates

Each step: build, then its tests (section 5) pass, then a commit (only this chat's files; shared files staged as exact
blobs), then the tracker.

| Step | What | Needs the server | About |
|---|---|---|---|
| 0 | Finish the name rules port first (its in-game tests and commits): **done** 2026-10-04 (e3d9f6d3, f6824fd4) | yes | 0.5 h |
| 1 | Loyalty v2 in the game (3.1 game side, 3.2) + its bot test: **done** 2026-10-04 (fe13b680; `p2_loyalty_v2` 33/33), with the website's loyalty facts (3.5 "Done early") | restart | 2 h |
| 2 | VIP perks in Lua (3.3) + tests: **done** 2026-10-05 (04039044; `p2_vip_perks` 19/19; Server Info and `!serverinfo` list them, and Server Info's "nothing you can't earn" lines went: the owner words the new VIP line) | restart | 2-3 h |
| 3 | The website (3.5) + tests, page-check, crawl: **done** 2026-10-05 (d205ea77; `p5_vip_loyalty_page` 39/39; the VIP line on the page waits for the owner's OK) | no | 3-4 h |
| 4 | The engine (3.4): five diffs, build, in-game tests, soak test: **done** 2026-10-05 in its own chat (`deploy/VIP-ENGINE-CHAT-PROMPT.md`): g01-g06 in our build (62 diffs; f3f5a16b), `p2_vip_engine` 19/19, `p2_vip_engine_badges` 3/3, `p2_vip_engine_queue` 7/7; the page, the Store, `!serverinfo`, the client hint and the facts list the four perks; g06 decided for the owner while delegated (to confirm). Found (tracker): a config reload question (most likely no bug; the test is part 1 of `deploy/VIP-ENGINE-FINDINGS-CHAT-PROMPT.md`), `!commands` listing a quest phrase, stale test clients | build + restart | 4-6 h |
| 5 | Texts and records (3.6), `check-facts`, final crawl | no | 1-2 h |

- **Why this order:** Steps 1-3 give the full loyalty system, the Lua perks and the page without engine risk. Step 4
  adds the engine perks on top. The page lists them only after step 4 passes, so it is never ahead of the game.
- **The engine step can run elsewhere:** step 4 may be its own chat (engine work, long builds), with this plan as its
  brief.

## 5. The tests

**Step 1, `deploy/tests/p2_loyalty_v2.lua`** (a bot; the account's `creation` and `vip_days_bought` set by the wrapper,
then restored):
- for each boundary (0, 1, 2, 3, 5, 7, 9, 12, 15, 18, 21, 24 points, and 30): the title and the bonus
  (`getLoyaltyTitle`, `getLoyaltyBonus`);
- points from time only, from VIP only, and from both;
- the look text "He is a Silver Sentinel.";
- `!serverinfo`'s lines;
- a Store VIP purchase raises `vip_days_bought` and the title at once;
- the GM `/vip adddays` doesn't.

**Step 2:**
- **Crit:** VIP characters have the condition and skill value 250, others don't; it is gone after VIP ends (the bot's
  VIP set and cleared).
- **Familiar:** the callback is called directly through `t.capture` with a VIP and a non-VIP master and a fake damage
  table (×1.25 and ×1); healing untouched; a non-familiar caster untouched.
- **Full Protection:** a VIP bot that has done the Inquisition gets 7 blessings at the expected price; a non-VIP bot
  gets 5; without the quest, refused.

**Step 3:**
- `p5_vip_loyalty_page.php`: every number on the page is checked against the code (`vip.lua`, the perk constants,
  `offers.php`, the ladder against `player.lua`);
- the logged-in "Your Loyalty" box for a test account;
- the character page row;
- the menu entries;
- `buyVip` raises `vip_days_bought` (mock mode);
- page-check 1280 and 375 px, the crawl, the whole website set.

**Step 4:**
- **Proficiency:** the experience added for a VIP and a non-VIP bot through the god command `weapon_proficiency.lua`
  (×1.08);
- **Gift of Life and Avatar:** the cooldown each sets for VIP and non-VIP (×0.8);
- **Imbuements:** a non-aggressive imbuement keeps its time in a protection zone for VIP and loses it for others;
- **Login queue:** a test with `maxPlayers` lowered on the local server: VIP gets in first;
- the soak test; the existing suites (`p2_store`, wheel, forge).

**Step 5:** `check-facts.php --site`, the crawl, the trust-pages test (the new text, marked for the legal read).

## 6. Risks and how each is handled

| Risk | Handling |
|---|---|
| Engine changes destabilize the server | Five small diffs, each tested; the soak test; the previous `canary.exe` kept for a rollback; no packet or save changes |
| The website and the game disagree on the ladder or the formula | One table per language and a test comparing them; the page's numbers checked against the code |
| VIP days counted twice or missed | Exactly four writers (3.1), each with a test; GM gifts excluded on purpose |
| A familiar callback slows every hit | Two cheap checks before any work; it touches only familiars of VIP masters |
| Beta VIP points carried into the launch | The launch reset of `vip_days_bought` with `accounts.creation` (`LAUNCH-DAY.md`) |
| The marketing promises the old model | `FACTS.md` and `check-facts --site` flag every text; the owner approves the new VIP line |
| The trust page's meaning changes | Marked for the owner's legal read before going live (Owner to-do) |
| Players read loyalty as pay-to-win | The page says plainly: free players reach every title with time; VIP gets there faster. The bonus stays a share of skill progress, capped at +50% |

## 7. Sharing the server

- Before every Canary restart: `ListAgents`, message the busy chats, and wait for their go. Avoid 06:00-06:10.
- One `run.ps1` at a time: count the `setup\bot.php` processes first and print only the count.
- Bot Tester 10 for Store tests; any other bot used is restored at the end.
- The engine build uses `tools\vcpkg` and `C:\CrystalBuildTools`. Tell the client launch chat before a build: it builds
  too.

## 8. To confirm with the owner

- **Settled 2026-10-04:**
  - the bonus steps (+3% per tier up to Eclipse Sage, then +4% twice); changed 2026-10-05 to +4% a title up to Moonsworn
    Ranger, then +5%, up to +50% (owner: "Let's actually do 50 percent for the skill");
  - "Full Protection" (all 7 at Henricus for VIP, without the 10% surcharge, the quest still needed).
- **Still open:**
  1. The new one-line VIP description for the site and the marketing. It replaces "comfort, looks and +10%
     experience" and is proposed when the page is ready.
  2. Where Your Money Goes v3 (the legal read).
