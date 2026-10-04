# Wheel of Destiny: the engine changes and how we build them (D54)

Written 2026-10-03 in the wheel chat for the owner to approve before any C++ is touched ("First show me the list and
the build plan"). Facts: `deploy/WHEEL-RESEARCH.md` 2.10, 2.12 and section 7 (every item checked in our v3.6.1
source; the Standard Client's own data read for the 15.11 values). "No engine C++" still holds for everything that is
not the wheel.

## 0. Status (2026-10-03): built, installed and tested

- **All of lists A, B and C, and D1's C++ half, are diffs** in `deploy/canary/fixes/` (35 files, one per item, made
  with `deploy/canary/make-fix.ps1`; every row in `deploy/PATCHES.md` "Our own engine build"). B7 is Canary #4117 as it
  is. Canary #4117 and #4118 are named `00-upstream-4117.diff` and `00-upstream-4118.diff` (not `upstream-*.diff` as
  section 2 says), so they apply before ours.
- **Beyond the list, the same kind of fix, found while fixing:** B15 also gives Runic Mastery's level-formula runes the
  raised magic level (they used the plain one); B16 also fixes the Cyclopedia's momentum unit and shows the wheel's flat
  damage and healing (always sent as 0); D1 needed a C++ half (its stage bonus x1.00 / 1.16 / 1.32 and cooldown steps
  of 6 + 6 s) so the script can leave its cooldown to the engine and the -2 s supreme mod works; D4: Spiritual Outburst
  already hits 7 (the engine counts one more when a chain starts from the caster), only Executioner's Throw changed.
- **The datapack half:** D1 to D6 and C9's shrines in `deploy/server-overrides/` (PATCHES rows).
- **Installed** in `server\canary.exe` (the official exe kept as `server\canary-official-3.6.1.exe`;
  `deploy/canary/use-official.ps1` puts it back). It starts with no warnings or errors.
- **Tests:** `p4_wheel_data` 19/19 (the wheel's functions translated from this source; the client's `wheel_data.lua`
  made again from it), `p4_wheel_codec` 45/45, `p4_wheel_engine` 6/6 (fragments, drop rates), and the wheel suite
  (`deploy/ltc/feasibility/wheel-run.ps1`, rounds 2 to 4: saves, points after a level loss, the place rule, two-byte gem
  numbers, the Gem Atelier and Fragment Workshop checks, foreign mod ids, Gift of Life, Battle Instinct, the vessel bonus,
  the monk quest; crafted messages for A1, A2, A3, A4 and A6) 34/34 client and 27/27 server checks, and with round 5
  (the window itself, logging out and in) 51/51 and 29/29 (`logs/wheel-suite-20261003-164732`); the storage check 0;
  the soak test, 10 minutes with 10 bots (11/11, no warnings: `logs/soak-20261003-154902.txt`).
- **2026-10-04, the forge chat (D60):** 14 more diffs in the same build (5 Canary upstream ports and 9 of our own for
  the Exaltation Forge and the engine's stability); 49 in all. Section 7.
- **2026-10-04, the wheel review** (the owner's: 15 independent reviewers, every finding adversarially verified, 45
  of 48 confirmed, none critical, no security hole in the engine): `a03` reworked, `a08`, `b17` and `c11` added (52
  diffs, installed), the datapack and client fixes and the test fixes. Section 8.
- **Still open:** the Linux build on the VPS (section 5; tracker row, Phase 6); the in-game checks that need real fights
  (Divine Grenade, Sap Strength and Magic Shield numbers, Executioner's Throw's targets, a net weakness, Drain Body's
  leech, Runic Mastery's rate, agony and Gift of Life) and the same character in the Standard Client (tracker row).

## 1. What changes

### A. Security and exploits (first)

| # | What is wrong today | The fix |
|---|---|---|
| A1 | A modified client can send any mod id to the Fragment Workshop: the server uses it as a position in a list without checking, so it can read and write outside the list | Only mod ids of the player's own vocation are accepted; the fragment kind is checked first |
| A2 | A crafted save can keep slices that are not connected to the centre, and slices that fail keep their old points | The save is checked as a whole: every slice within its limit, the total within the points, every slice connected by full slices, the minimum totals; all or nothing, with a plain message when refused |
| A3 | After a level loss the unused points wrap round (a number that cannot go below 0), so a crafted save can fill the wheel; the bonuses are never recalculated when the level changes | The points are counted without wrapping; the bonuses are recalculated on every level change; a wheel over its limit gives no perks until points are removed (real Tibia; our window explains it) |
| A4 | The server never enforces where points may be removed (the `options` byte), and gem and fragment actions never check level, promotion or Premium | Outside the allowed place a save may only add points (or change nothing); gem and fragment actions follow the same rule and the "can use the wheel" check. The place: owner's choice (question below) |
| A5 | The server's "near a temple" test is a strip 3 squares wide and 21 tall through each temple's centre, on any floor | A proper test: inside the temple's protection zone on the temple's floor (or any protection zone, the owner's choice) |
| A6 | Gem actions read the gem's number as one byte, OTClient sends two: a gem past the 256th would be the wrong gem | Read two bytes when two are sent, one otherwise (both clients keep working); at most 600 revealed gems, as real Tibia |
| A7 | A failed reveal or upgrade can take the gold and keep the gem or fragments; every refusal is silent | Everything is checked before anything is taken; each refusal sends the player a short message |

### B. Canary's own wheel bugs

| # | Bug | The fix |
|---|---|---|
| B1 | Gift of Life never works again after its first time | It re-arms after its cooldown (30 / 20 / 10 hours by stage) |
| B2 | Its countdown also runs out of fights; agony damage can trigger it; the client is not told when the countdown pauses | Counts down only in a fight, outside protection zones; agony never triggers it; the client is told |
| B3 | Revelation mastery mods on gems count twice | Once |
| B4 | Every grade IV mod adds a point to every domain's revelation | Only the point to spend (real Tibia) |
| B5 | Combat Mastery's stage counts twice; Drain Body acts one stage high | The right stage |
| B6 | Dismantling a socketed gem keeps its bonus (Canary #4118); rotating one leaves a copy in the vessel | The vessel is emptied in both cases |
| B7 | A spell loses its grade I effect at grade II: Sap Strength its area, Divine Dazzle its extra target (Canary #4117) | Grade II keeps grade I's effect |
| B8 | Slice 3's neighbour list is wrong (slice 8 twice, slice 2 missing) | Slice 2 added |
| B9 | The 8 starter gems show only after the next login | They show at once |
| B10 | The last gem of a domain can be dismantled | Refused, as in real Tibia |
| B11 | A net weakness never adds damage taken (it shows in the lists only) | It does (real Tibia) |
| B12 | Battle Instinct's melee part never applies | It does |
| B13 | Monk capacity mods are worth 0 | 250 oz + 1% element, and 500 oz (real Tibia) |
| B14 | Sorcerers learn two druid spells (Eternal Winter, Wrath of Nature) through the focus spell list | Removed from the sorcerer's list |
| B15 | Runic Mastery fires about 15% of the time | 25% (real Tibia) |
| B16 | Small ones: points counted below level 50; an empty supreme list announced as 23; the Cyclopedia shows the wheel's dodge and cooldowns in the wrong units | Fixed (display only for the Cyclopedia) |

### C. Values brought to real Tibia's 15.11 (C++)

| # | Ours today | Real Tibia, 15.11 |
|---|---|---|
| C1 | The monk's spell pairs sit on the wrong slices (Flurry of Blows on 16 + 31, Sweeping Takedown on 6 + 21, Chained Penance on 13 + 29) | Flurry of Blows on 13 + 29, Sweeping Takedown on 16 + 31, Chained Penance on 6 + 21 (the Standard Client's own table) |
| C2 | Great Fire Wave I and Sweeping Takedown II add "+10" critical hit chance (applied as 0.10%, shown as +10%) | No critical hit chance (removed in 15.10); their critical extra damage stays |
| C3 | Chained Penance II: +1 target; Flurry of Blows II: +12% | Chained Penance II: +18% base damage (keeping I's extra target); Flurry II: +15% |
| C4 | No bonus for a gem matching its vessel | +1 damage and healing for a lesser gem in a vessel at I and a regular gem at II, +2 for a greater gem at III |
| C5 | No grade cap on a gem's mods | A mod on a gem is capped at the grade of the mods before it (real Tibia; the window marks a capped mod) |
| C6 | A supreme mod to grade III costs 12,000,000 gold | 12,500,000 |
| C7 | Focus Serenity's supreme mod: -300 s; Spirit Mend's: +6% at every grade | -150 s; 6 / 6 / 7 / 9% (whole numbers, see "left out") |
| C8 | The second basic mod can be mitigation and never plain death resistance | Resistances only, death included (new gems only) |
| C9 | The Way of the Monk's 10 points: monks only | Every vocation that finishes it (15.00; also needs a datapack change: the shrines start for anyone) |
| C10 | Drain Body: mana leech 2 / 3 / 4% | Mana leech 1 / 2 / 3% and life leech 3 / 4 / 5% |

### D. Datapack Lua (no C++; owner: "whatever the feature needs")

| # | Ours today | Real Tibia, 15.11 |
|---|---|---|
| D1 | Divine Grenade boosted twice: x1.69 / 2.56 / 4.00 by stage | x1.00 / 1.16 / 1.32 (its -2 s supreme mod then works too) |
| D2 | Sap Strength II: monsters deal -20% | -11% (the area kept by B7) |
| D3 | Magic Shield augment I: the whole shield x1.25 | The formula's factors rise (8.6 x level and 8 x magic level instead of 7.6 and 7) |
| D4 | Spiritual Outburst chains 6; Executioner's Throw may chain one too many | Checked in game first, then 7 and the real count |
| D5 | Fragments 46625 and 46626 have no item entry | Added |
| D6 | The gem drop loop stops at the first failed roll (fewer gems drop than the chances say) | **Your call:** fixing it means more gems drop. Recommended: fix it (it is what the numbers say) |

### E. Left out, with the reason

- **Exact decimals** (Groundshaker 12.5% instead of our 13%, supreme mods' 5.5%): the engine counts these in whole
  percents everywhere; changing the unit touches combat code far beyond the wheel. The window shows our real numbers.
- **The monk byte sent twice** in the wheel message: kept, the Standard Client expects it.
- **A wheel message after a level-up or a scroll**: not added (it would pop the Standard Client's window open); our
  window asks for it itself.

## 2. How our changes are kept

- `server/src` stays exactly v3.6.1, as released. Our changes are **diffs**: `deploy/canary/fixes/<name>.diff`, one per
  fix (A1, A2, ...), each with a PATCHES row, the same way the client keeps its `fixes/*.diff`.
- `deploy/canary/build-canary.ps1` copies `server/src` (and Canary's build files) into a stage inside our repo, applies
  every diff in name order (it stops when one no longer applies), builds, and checks the result.
- Canary #4117 and #4118 are taken as they are (both apply cleanly) as `upstream-4117.diff` and `upstream-4118.diff`.
- When we move to a newer Canary (D39), each diff is re-checked: one that upstream already fixed is deleted.

## 3. The build on this PC

- **Tools:** Visual Studio Build Tools 2022 at `C:\CrystalBuildTools` (MSVC 14.44, Windows SDK 10.0.26100, CMake 3.31,
  Ninja), from your side project, **used, never changed**: its `VsDevCmd.bat` sets up the shell for our build only.
- **Libraries:** Canary's own recipe (`server/vcpkg.json`, baseline cd61e1e). We use our own copy of vcpkg inside our
  repo (`tools\vcpkg`, not in git) at exactly that baseline, cloned from your side project's full copy on this PC
  (read only, so nothing is fetched for it), because Visual Studio's bundled vcpkg is older than Canary's baseline and
  Canary's guide warns against it.
- **Everything stays inside our repo:** the stage and build in `deploy\out\canary-build`, vcpkg's downloads, binary
  cache and registry cache in `tools\vcpkg-cache`; nothing is written to `C:\CrystalBuild`, `C:\CrystalBuildTools` or
  `%LOCALAPPDATA%`. The exe is written to the build folder (`TOGGLE_BIN_FOLDER`), never over the running server.
- **The official exe stays:** `server\canary.exe` is copied to `server\canary-official-3.6.1.exe` first; ours goes in
  after its tests, and `deploy\canary\use-official.ps1` puts the official one back. I tell you before every restart.
- **Risk:** Canary 3.6.1's own build used Visual Studio 2026 (compiler 14.51); we have 14.44. Canary only asks for
  14.32 or newer, so it should build; if it does not, I stop and ask (the fallback is Visual Studio 2026 Build Tools,
  a few GB, or building on Linux only).

## 4. Downloads to approve (official sources only)

| What | Source | Size |
|---|---|---|
| vcpkg's program at Canary's baseline (vcpkg-tool 2026-05-27) | github.com/microsoft/vcpkg-tool releases | about 7 MB |
| 7 library sources your side project does not have (curl 8.21, LuaJIT, magic_enum 0.9.8, pugixml 1.16, atomic_queue 1.9.2, fmt 12.2, mbedtls 3.6.5) | each project's GitHub release archive, checked by vcpkg's SHA-512 | about 14 MB |
| Tools vcpkg needs: PowerShell 7.5.3 (portable zip), 7-Zip 25.01, msys2's pkgconf, and CMake 3.30 only if vcpkg refuses Visual Studio's | github.com/PowerShell, 7-zip.org, repo.msys2.org, cmake.org (vcpkg's pinned hashes) | about 110 MB (150 MB with CMake) |
| (Not downloaded) 13 library sources your side project already has (abseil, protobuf, asio, spdlog, ...) | copied read only from `C:\CrystalBuild\vcpkg-full\downloads`, checked by SHA-512 | about 85 MB |

In all about 130-170 MB downloaded, kept in `tools\` (git-ignored). Disk: C: has 550 GB free.

## 5. The VPS (Linux)

`deploy/linux/install.sh` installs Canary's official Linux release today (pinned sha256), and only when no exe is
there yet. Our fixes need a Linux build of our own. WSL is not installed on this PC.
- **Recommended:** build on the VPS itself at deploy time (Ubuntu 24.04, Canary's documented packages, the same diffs,
  `-DTOGGLE_BIN_FOLDER=ON`): the exe then fits the VPS's processor (Canary builds with `-march=native`). `install.sh`
  gets a "build ours" step and replaces the exe when our build's checksum changed; the official release stays the
  fallback. This is planned now (tracker row), done in the hosting phase (Phase 6).
- **Alternative:** WSL with Ubuntu 24.04 on this PC (a Windows feature and a download of about 0.5-1 GB), only if you
  want the Linux build tested before the VPS exists.

## 6. Tests

- Every fix has a test: server Lua through `/test` where Lua can reach it (stages, spell grades, health, mana,
  capacity, item counts, gold), and the wheel suite (our client sets slices and gems, as players do) for the rest.
- A1, A2, A3 and A6 also get "attack" tests: crafted messages from a test client, checked to be refused.
- Then the usual checks: the storage check, a soak test, the Helper suite, the feasibility run; and the same character
  in the Standard Client shows the same totals.

## 7. The Exaltation Forge's engine fixes (D60, forge chat, 2026-10-04)

The owner widened the engine permission for the forge and the engine's stability (D60; the map
`deploy/FORGE-ENGINE-AUDIT.md`, its section "What each item became"). Same build, same rules: one diff per item in
`deploy/canary/fixes/`, made with `make-fix.ps1`, each with a PATCHES row and a test.
- **Canary's own fixes, ported** (named `00-upstream-<PR>.diff`, so they apply before ours): #4010 (a normal fusion
  destroyed an item), #4058 (paralysed players lost their speech), #4120's `player.cpp` half (transfers by
  classification, priced at the donor's tier), #4133's C++ half (empty proficiency heals, VIP sounds), #4143 (the
  password hash in the log).
- **Ours** (`e03` to `e15`, after the wheel's `a`-`d`): forge message values, the forge session (fusions and transfers
  only at the forge used), every check before the roll, the zone caches (heap corruption on Windows builds), conversions
  that keep their output, one balance update after items are added, no whole-message copy on every send, the
  Cyclopedia's transcendence, and the forge's rare-path hardening.
- **Built and installed** (49 diffs; the official exe kept); 0 startup warnings. Tests in `deploy/LAUNCH-PLAN.md`, Phase
  4 forge row. The VPS build (section 5) takes the same 49.

## 8. The wheel review (2026-10-04)

The owner asked for a thorough review of everything built for the wheel (the engine C++ with the security fixes first,
the datapack Lua, the client window and its data generator, the tests), with several independent reviewers per area
(correctness, security, stability, our server's and real Tibia's 15.11 values, phones and touch), every finding
adversarially verified, and only confirmed ones fixed. 15 reviewers found 54 points (48 after merging duplicates); 45
were confirmed, 3 refuted, none critical. The security reviewers found list A holding on every path for both clients.
The engine's share, one diff per item as before (PATCHES rows):
- **A3 (reworked):** a level change rebuilds the bonuses only when the wheel starts or stops being usable; a death's
  level loss does it too (the Standard Client's respawn keeps the same player).
- **A8 (new):** the wheel's gems, vessels, grades and scrolls go to the database with the player's save, in the same
  transaction as the items and gold (they waited for the server save).
- **B17 (new):** the supreme mods' momentum works without a tiered helmet (2.12 row 20).
- **C11 (new):** the eight free gems' first mod is an elemental resistance (2.12 row 16).
- The datapack: Magic Shield's and the potion's formula (equipment capacity, 0.4 x level, rounded up), the chain spells'
  pickers. The VPS build (section 5) takes the 52.

The rest of the confirmed points: the window (23: what is sent waits for its own answer, a draft finds its gems by the
gem, the window opens only when asked, protection-zone changes, a double click that paid twice, dialogs left after a
logout, preset names safe in the settings file, a paste that froze the client, the phone layouts beside the smallest
wheel, tooltips on phones, wrong texts) and the tests (15: the runners wait for the server half and give a verdict, the
character is put back whole, new checks for most fixes, 15.11 values typed in independently, two new server tests).
Commits cc36f715 (engine, datapack), ce7f578d (window), 6c8144b2 (tests). Tests after the fixes: the wheel suite VERDICT
PASS 65/65 and 30/30, the forge suite 52/52 and 39/39, the Helper suite 64/64 and 34/34, the feasibility run 42/42,
`p4_wheel_data` 32/32, `p4_wheel_codec` 45/45, `p4_wheel_engine` 6/6, `p4_wheel_shrines` 11/11, `p4_wheel_datapack`
14/14. What was left for later, with the reasons: `deploy/LAUNCH-PLAN.md`, Phase 4, "left for later from the wheel
review".
