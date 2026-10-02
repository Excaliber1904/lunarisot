# OTClient Redemption 4.1 -> main: upstream inventory for the Lunaris Client (LTC)

Snapshot taken 2026-10-01. Range `4.1..main` of github.com/opentibiabr/otclient, main at `396f0b39` (2026-10-01,
#1839). 20 commits, main is strictly ahead of 4.1 (no divergence). Main was unchanged on 2026-10-02 (no new commit,
no release after 4.1).

**Applied 2026-10-02 (client chat): the Lua half of all eleven "port now" commits** (#1787, #1812, #1816, #1818,
#1819, #1824, #1826, #1827, #1828, #1829, #1835) as `deploy/ltc/upstream/*.diff`: each commit's own diff, only its
`modules/` files, applied by `build-ltc.ps1` with `git apply` (a patch that no longer fits stops the build, which is
the signal to delete it once an OTClient release has it). Applied in order onto 4.1, the files equal main's exactly,
except `uiminiwindow.lua` and `data_options.lua`, which keep 4.1's code where #1831 (sound QT, new C++) changed
them. Verified in the feasibility run `logs/otc-feasibility-20261002-154439` (34/35, the known Cyclopedia >
Character gap): a market buy offer of 19 pieces reached the server's `market_offers` with 19 (4.1's code reads "19"
as octal, which has no 9, so it makes no offer).

## How this was made

GitHub compare API, then a blobless clone (scratch folder `otclient/`) for per-commit files and diffs. Every Lua
port candidate was checked against the 4.1 C++ (the LTC exe stays the 4.1 release build): the functions the new Lua
calls exist in 4.1 (`math.cround`, `UIScrollBar:getIncrementValue`, `g_stats.pause/resume`,
`MessageSettings.othersStatus`, `OptionScaleScroll`, `GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_HIRELING`,
`g_resources.fileExists`, `debug.getinfo`). The anchors `deploy/ltc/build-ltc.ps1` patches were checked against
main: `init.lua`, `client_entergame/entergame.lua` + `.otui`, `game_store/game_store.lua`, `client_options/.../help.otui`
and `game_modaldialog/modaldialog.lua` still match exactly once (twice for help.otui), so a build from a later release
should not break on them; `init.lua`, topmenu, bottommenu, locales, modaldialog and `mods/client_mods` are unchanged.

## Counts

| Class | Meaning | Commits |
|---|---|---|
| L | Lua/OTUI/config only - can go into the deploy/ltc overlay now | 11 (1 not relevant: game_wheel; 1 already covered: https login) |
| L+C | Lua half portable now, C++ half next release | 2 (#1787 path resolver, #1824 stats) |
| C / C+L | needs a new OTClient exe | 5 (#1820, #1821, #1822, #1823, #1831 sound QT) |
| D | CI/build | 2 |

## Port now (Lua overlay), in priority order

1. **#1816 market amount (HIGH).** 4.1 `createMarketOffer` does `tonumber(n:gsub("%D", ""))` on the label
   "Amount: N": `gsub` returns the count of removed characters (8) as a second value, which `tonumber` takes as the
   base. Amounts are read in octal (10 -> 8, 100 -> 64) and an amount containing 8 or 9 creates nothing. Verified by
   reading the code; confirm with one market offer in LTC before and after.
2. **#1812 inventory race (HIGH).** The inventory panel can stay frozen for a whole session after login.
3. **#1787 UI path resolver (HIGH-medium).** One new file `modules/corelib/ui/uipathresolver.lua` (corelib loads
   `ui/*` itself). Fixes windows opened from callbacks that 4.1 may look for at the root (imbuing shrine, store
   change-name/transfer, outfit, VIP, stash, reward wall, extra battle lists). Not seen in our feasibility run - verify.
4. **#1835 store name change / hirelings (medium).** Pairs with our server fix (PATCHES row 24).
5. **#1818 forge timers (medium)**, **#1819 walking (medium)**.
6. Low: #1826 others' status messages option, #1827 combo boxes, #1828 per-character window layout, #1829 chat
   scrollback option, #1824 Lua half (stats paused when the debug window closes).

How: copy main's version of the file into `deploy/ltc/client/modules/...` only where main's file differs from 4.1 by
that one commit (inventory.lua, t_market.lua, game_forge.lua, walk.lua, textmessage.lua, uicombobox.lua,
console.lua, console.otui, game_store.lua, debug_info.lua, uipathresolver.lua). `corelib/ui/uiminiwindow.lua` and
`client_options/data_options.lua` also carry sound-QT changes (#1831 calls `addSound`, needs the new C++): apply only
the #1828 / #1829 hunks there (an `Edit-Text` patch in build-ltc.ps1). `game_store.lua` is already text-patched by
build-ltc.ps1 (WEBSITE_GETCOINS line, still matches in main's version). Then rebuild Windows + both APKs and run
`deploy/ltc/feasibility/run.ps1 -Ltc` plus a market offer and a name change by hand. One chat.

## Next OTClient release (C++)

#1823 null mount crash (medium), #1831 sound QT (medium, later: new options, item ambience, positional sounds; touches
client_options, gameinterface, statsbar, corelib - re-check our patches and the Android memory budget of D34), #1820,
#1821, #1822 UI fixes (low), #1787 C++ half (device/OS style names, mostly Android), #1824 C++ half (stats paused by
default). OTClient tags: 4.0 (2026-01-13), 4.1 (2026-08-15); no newer tag yet.

## Not relevant / already covered

- #1817 wheel conviction perks: LTC removes `modules/game_wheel` (proprietary JP CLIENT EULA) and ships our stub.
- #1825 force TLS for https login URLs: build-ltc.ps1 already sets `httpLogin = false` for an https:// login URL (the
  VPS). Porting it later only lets us drop that regex; keep an https login test in the VPS checklist.
- #1839 CI/Android build, `dda0520a` vcpkg baseline (no PR number).

## Full table

Legend - class as above; tags: BUG, CRASH, PERF, QoL, FEAT, UI, SECURITY. "Portable now" = can ship in deploy/ltc on
the 4.1 exe.

| # | sha | date | title | PR | files (areas) | class | tags | portable now? | relevant | priority | why |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 0d595668 | 2026-09-07 | fix: resolve module-relative UI paths when loaded from callbacks | #1787 | modules/corelib (1), src/framework (2), tests (1), tests/ui (3) | L+C | BUG (UI loading) | Lua half YES (new file modules/corelib/ui/uipathresolver.lua, corelib loads ui/* with dofiles, uses only debug.getinfo + g_resources.fileExists). C++ half (device/OS style names) next release | yes | **HIGH-medium** | 4.1 can resolve relative .otui paths against the root when a window is opened from a callback: imbuing shrine, store change-name/transfer, outfit, VIP dialogs, stash, reward wall, extra battle lists. Our feasibility run (33/34) did not hit it - verify, low-risk port. |
| 2 | dda0520a | 2026-09-09 | chore(vcpkg): update baseline to 2026.07.29 |  | `.github/workflows/reusable-build-macos.yml`, `vcpkg.json` | D | build (vcpkg baseline, no PR number) | n/a | no | **skip** | Build dependencies only. |
| 3 | edd217ec | 2026-09-09 | fix(game_inventory): register player events at controller init to dodge the callLuaField negative-cache race | #1812 | `modules/game_inventory/inventory.lua` | L | BUG | YES (modules/game_inventory/inventory.lua) | yes | **HIGH** | Login race can leave the inventory panel frozen for the whole session (stale slots, "Sorry, not possible" when dragging). |
| 4 | 0a934b6c | 2026-09-09 | fix(market): read create-offer amount from the scroll bar | #1816 | `modules/game_market/t_market.lua` | L | BUG (market) | YES (modules/game_market/t_market.lua) | yes | **HIGH** | 4.1 reads the "Amount: N" label with tonumber(text:gsub("%D","")): the gsub count (8) becomes the number base, so amounts are read in octal (10 -> 8, 100 -> 64) and amounts containing 8 or 9 do nothing. Verified by reading the 4.1 code, not yet in the client. |
| 5 | f33fd93e | 2026-09-09 | fix(wheel): read conviction perks by name in the summary | #1817 | `modules/game_wheel/classes/bonus.lua`, `modules/game_wheel/classes/wheelclass.lua` | L | BUG (wheel window) | no - we removed modules/game_wheel (proprietary JP CLIENT EULA) and ship our stub | no | **skip** | Not in LTC. |
| 6 | dccb34c7 | 2026-09-09 | fix(forge): cancel pending scheduled events on terminate | #1818 | `modules/game_forge/game_forge.lua` | L | BUG | YES (modules/game_forge/game_forge.lua) | yes | **medium** | Forge window timers kept running after the module terminated (Lua errors, stale callbacks on logout/reload). |
| 7 | 2149b32a | 2026-09-09 | fix(walk): queue same-direction key presses during walk cooldown | #1819 | `modules/game_walk/walk.lua` | L | QoL (walking) | YES (modules/game_walk/walk.lua) | yes | **medium** | Holding the same arrow key during the walk cooldown no longer loses the next step. |
| 8 | 3900d4d7 | 2026-09-09 | fix(ui): route keys to text edits under non-focusable parents | #1820 | `src/framework/ui/uitextedit.cpp` | C | BUG (UI) | next OTC release | yes | **low** | Keys reach text fields under non-focusable parents. |
| 9 | 5b18bf52 | 2026-09-09 | fix(ui): set the right unit in bottom/left/right setters | #1821 | `src/framework/ui/uiwidget.h` | C | BUG (UI) | next OTC release | low | **low** | HTML-style UI bottom/left/right setters used the wrong unit. |
| 10 | 9d2ce063 | 2026-09-09 | fix(ui): expose setOverflow to Lua so reactive *overflow works | #1822 | meta.lua (1), src/framework (4) | C | BUG (UI) | next OTC release (C++ binding + meta.lua) | low | **low** | setOverflow exposed to Lua. |
| 11 | ef423a1a | 2026-09-09 | fix(client): guard null mount thing type | #1823 | `src/client/creature.cpp` | C | CRASH | next OTC release | yes | **medium** | Null mount type (mount id missing from the assets) crashed the client while drawing. |
| 12 | 3fc8ae0c | 2026-09-09 | fix(stats): collect stats only while the debug window is open | #1824 | `modules/client_debug_info/debug_info.lua`, `src/framework/util/stats.h` | L+C | PERF | Lua half YES (g_stats.pause/resume exist in 4.1), full effect needs the C++ default (paused) | yes | **low** | Stats were collected all the time; with the Lua half only, collection stops after the debug window is closed once (could call g_stats.pause() at helper init - gain unmeasured). |
| 13 | f61fa9aa | 2026-09-09 | fix(entergame): force TLS when the login URL is https | #1825 | `modules/client_entergame/entergame.lua` | L | BUG/SECURITY (TLS) | already covered: build-ltc.ps1 sets httpLogin=false for https:// login URLs | yes (VPS uses https) | **done** | Port later only to drop our init.lua regex; keep the https test in the VPS checklist. |
| 14 | 119d1481 | 2026-09-09 | fix(textmessage): honour the "show others status messages" option | #1826 | `modules/game_textmessage/textmessage.lua` | L | BUG (option) | YES (modules/game_textmessage/textmessage.lua) | yes | **low** | "Show others' status messages" option was ignored. |
| 15 | 569e4d75 | 2026-09-09 | fix(corelib): stop forcing centered text on combo boxes | #1827 | `modules/corelib/ui/uicombobox.lua` | L | UI | YES (modules/corelib/ui/uicombobox.lua) | yes | **low** | Combo boxes no longer force centred text. |
| 16 | de7c3d45 | 2026-09-09 | fix(corelib): give new characters their own mini-window layout | #1828 | `modules/corelib/ui/uiminiwindow.lua` | L | UI | YES (modules/corelib/ui/uiminiwindow.lua) | yes | **low** | New characters get their own window layout instead of a copy of another character's. |
| 17 | d7b821fd | 2026-09-09 | feat(console): make chat scrollback length configurable | #1829 | `modules/client_options/data_options.lua`, `modules/client_options/styles/interface/console.otui`, `modules/game_console/console.lua` | L | FEAT (option) | YES (client_options data_options.lua + console.otui, game_console/console.lua) | yes | **low** | Chat scrollback length option (50-10000 lines). |
| 18 | cffd8792 | 2026-09-28 | feat: sound qt | #1831 | data/styles (3), modules/client (1), modules/client_options (7), modules/corelib (3), modules/game_healthcircle (1), modules/game_interface (3), modules/game_notifications (2), modules/game_soundDebug (3), modules/game_things (1), src (1), src/client (9), src/framework (16), vc18 (1) | C+L | FEAT (sound system "QT") | next OTC release (new C++ sound APIs) | yes | **medium (later)** | Mixer/ambience/positional sounds, Apply/Cancel options. Touches client_options, gameinterface, statsbar, corelib - re-check build-ltc patches and the Android memory budget (D34) when it ships. |
| 19 | eb262531 | 2026-09-28 | fix(game_store): resolve silent failure when purchasing hirelings | #1835 | `modules/game_store/game_store.lua` | L | BUG (store) | YES (modules/game_store/game_store.lua, which build-ltc.ps1 already patches on another line) | yes | **medium** | 4.1 sent a purchase before the name was typed and used the name-change type for hireling offers; pairs with our server fix (PATCHES row 24). Test Character/Hireling Name Change in LTC. |
| 20 | 396f0b39 | 2026-10-01 | ci: fix github actions builds | #1839 | .github/workflows (1), Dockerfile (1), android (1), overlay-ports (6) | D | CI/Android build | n/a | no | **skip** | CI, Dockerfile, libpng overlay port. |

## Appendix: files touched by each commit

### 1. `0d595668` fix: resolve module-relative UI paths when loaded from callbacks (#1787)

- A `modules/corelib/ui/uipathresolver.lua`
- M `src/framework/ui/uimanager.cpp`
- M `src/framework/ui/uimanager.h`
- M `tests/CMakeLists.txt`
- A `tests/ui/CMakeLists.txt`
- A `tests/ui/device_style_name_test.cpp`
- A `tests/ui/device_ui_name_test.cpp`

### 2. `dda0520a` chore(vcpkg): update baseline to 2026.07.29

- M `.github/workflows/reusable-build-macos.yml`
- M `vcpkg.json`

### 3. `edd217ec` fix(game_inventory): register player events at controller init to dodge the callLuaField negative-cache race (#1812)

- M `modules/game_inventory/inventory.lua`

### 4. `0a934b6c` fix(market): read create-offer amount from the scroll bar (#1816)

- M `modules/game_market/t_market.lua`

### 5. `f33fd93e` fix(wheel): read conviction perks by name in the summary (#1817)

- M `modules/game_wheel/classes/bonus.lua`
- M `modules/game_wheel/classes/wheelclass.lua`

### 6. `dccb34c7` fix(forge): cancel pending scheduled events on terminate (#1818)

- M `modules/game_forge/game_forge.lua`

### 7. `2149b32a` fix(walk): queue same-direction key presses during walk cooldown (#1819)

- M `modules/game_walk/walk.lua`

### 8. `3900d4d7` fix(ui): route keys to text edits under non-focusable parents (#1820)

- M `src/framework/ui/uitextedit.cpp`

### 9. `5b18bf52` fix(ui): set the right unit in bottom/left/right setters (#1821)

- M `src/framework/ui/uiwidget.h`

### 10. `9d2ce063` fix(ui): expose setOverflow to Lua so reactive *overflow works (#1822)

- M `meta.lua`
- M `src/framework/luafunctions.cpp`
- M `src/framework/ui/uiwidget.h`
- M `src/framework/ui/uiwidgetbasestyle.cpp`
- M `src/framework/ui/uiwidgethtml.cpp`

### 11. `ef423a1a` fix(client): guard null mount thing type (#1823)

- M `src/client/creature.cpp`

### 12. `3fc8ae0c` fix(stats): collect stats only while the debug window is open (#1824)

- M `modules/client_debug_info/debug_info.lua`
- M `src/framework/util/stats.h`

### 13. `f61fa9aa` fix(entergame): force TLS when the login URL is https (#1825)

- M `modules/client_entergame/entergame.lua`

### 14. `119d1481` fix(textmessage): honour the "show others status messages" option (#1826)

- M `modules/game_textmessage/textmessage.lua`

### 15. `569e4d75` fix(corelib): stop forcing centered text on combo boxes (#1827)

- M `modules/corelib/ui/uicombobox.lua`

### 16. `de7c3d45` fix(corelib): give new characters their own mini-window layout (#1828)

- M `modules/corelib/ui/uiminiwindow.lua`

### 17. `d7b821fd` feat(console): make chat scrollback length configurable (#1829)

- M `modules/client_options/data_options.lua`
- M `modules/client_options/styles/interface/console.otui`
- M `modules/game_console/console.lua`

### 18. `cffd8792` feat: sound qt (#1831)

- M `data/styles/10-buttons.otui`
- M `data/styles/10-windows.otui`
- M `data/styles/30-statsbar.otui`
- M `modules/client/client.lua`
- M `modules/client_options/data_options.lua`
- M `modules/client_options/options.lua`
- M `modules/client_options/options.otui`
- D `modules/client_options/styles/sound/audio.otui`
- A `modules/client_options/styles/sound/battleSounds.otui`
- A `modules/client_options/styles/sound/sound.otui`
- A `modules/client_options/styles/sound/uiSounds.otui`
- M `modules/corelib/const.lua`
- M `modules/corelib/ui/uibutton.lua`
- M `modules/corelib/ui/uiminiwindow.lua`
- M `modules/game_healthcircle/game_healthcircle.lua`
- M `modules/game_interface/gameinterface.lua`
- M `modules/game_interface/interface.otmod`
- M `modules/game_interface/widgets/statsbar.lua`
- M `modules/game_notifications/controllers/screenshot.lua`
- M `modules/game_notifications/templates/screenshot.otui`
- A `modules/game_soundDebug/sounddebug.lua`
- A `modules/game_soundDebug/sounddebug.otmod`
- A `modules/game_soundDebug/sounddebug.otui`
- M `modules/game_things/things.lua`
- M `src/CMakeLists.txt`
- M `src/client/creature.cpp`
- M `src/client/game.cpp`
- M `src/client/luafunctions.cpp`
- M `src/client/luavaluecasts_client.cpp`
- M `src/client/luavaluecasts_client.h`
- M `src/client/map.cpp`
- M `src/client/protocolgameparse.cpp`
- M `src/client/uimap.cpp`
- M `src/client/uimap.h`
- M `src/framework/luafunctions.cpp`
- M `src/framework/sound/combinedsoundsource.cpp`
- M `src/framework/sound/soundchannel.cpp`
- M `src/framework/sound/soundmanager.cpp`
- M `src/framework/sound/soundmanager.h`
- A `src/framework/sound/soundmanager_debug.cpp`
- A `src/framework/sound/soundmanager_itemambience.cpp`
- A `src/framework/sound/soundmanager_protocol.cpp`
- A `src/framework/sound/soundmanager_types.h`
- M `src/framework/sound/soundsource.cpp`
- M `src/framework/sound/soundsource.h`
- M `src/framework/sound/streamsoundsource.cpp`
- M `src/framework/sound/streamsoundsource.h`
- M `src/framework/ui/uiwidget.cpp`
- M `src/framework/ui/uiwidget.h`
- M `src/framework/ui/uiwidgetbasestyle.cpp`
- M `vc18/otclient.vcxproj`

### 19. `eb262531` fix(game_store): resolve silent failure when purchasing hirelings (#1835)

- M `modules/game_store/game_store.lua`

### 20. `396f0b39` ci: fix github actions builds (#1839)

- M `.github/workflows/reusable-build-android-apk.yml`
- M `Dockerfile`
- M `android/app/build.gradle.kts`
- A `overlay-ports/libpng/cmake.patch`
- A `overlay-ports/libpng/libpng-config.cmake`
- A `overlay-ports/libpng/portfile.cmake`
- A `overlay-ports/libpng/usage`
- A `overlay-ports/libpng/vcpkg-cmake-wrapper.cmake`
- A `overlay-ports/libpng/vcpkg.json`

