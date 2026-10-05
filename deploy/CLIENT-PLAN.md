# Lunaris Client plan (client chat, 2026-10-02)

Goal (owner): the Lunaris Client becomes LunarisOT's **main client**, as good as RubinOT's client, **without bot
features** (D6). This file holds the comparison the client chat was asked for (`deploy/CLIENT-CHAT-PROMPT.md`), the
owner's picks and how each was built and tested. Tracker rows: `deploy/LAUNCH-PLAN.md` Phase 4.

## 1. What was looked at

- **RubinOT's client on this PC** (read only, never started): `C:\Program Files (x86)\RubinOT 2.0\` (settings,
  per-character data files, logs, launcher news) and the launcher's folders. Their program, art and texts are theirs;
  nothing of it is copied anywhere.
- **RubinOT's public pages** (rubinot.com.br, wiki.rubinot.com, rules, download page, changelog, press, reviews).
  Full notes with sources: section 9.
- **Download pages** of RubinOT, Aurera, Gunzodus and tibia.com, Microsoft's runtime pages.
- **Our client**: OTClient Redemption 4.1 as built by `deploy/ltc/build-ltc.ps1`, its modules and options, and
  the feasibility run (`deploy/ltc/feasibility/run.ps1`).

What RubinOT's client is: their own program (version 4.087, "RTC") behind a kernel anti-cheat launcher (EMAC), with
its art packed and encrypted. It draws with DirectX 11 (through ANGLE) and copies the official client's settings and
hotkeys file format. Its settings show a Helper with auto-targeting and a "magic shooter" (the Caster), a Battle Pass,
analysers, a quest tracker, a clip recorder, a whole-world minimap download and a hunt guide.

**Correction to what we thought:** RubinOT's client **does attack by itself**. Their rule 2H allows the Caster
(attack spells and runes at monsters) and auto-targeting while the player is at the keyboard. Only cavebots (walking)
are banned. It turns off in protection zones and when the player is idle. Our D6 is stricter: no attacking by itself.

## 2. The three clients, feature by feature

Legend: **Have** / **Part** / **No**. "How hard" assumes Lua, settings and pictures only (no C++, the owner's rule).

### 2.1 Install, updates, trust

| Feature | RubinOT (RTC) | Lunaris Client today | Official 15.11 (our package) | How hard for us | Licence risk | Worth it for players |
|---|---|---|---|---|---|---|
| Installer (Setup.exe, Start menu, uninstall) | Have (374 MB setup) | **Have** (client launch chat, 2026-10-04): a per-user Setup.exe (Inno Setup, no admin rights, Start menu, uninstall; test 17/17); the zip stays | No: a zip | Medium (Inno Setup, a free tool) | none | High: players expect it |
| Updates itself | Have (launcher) | **Have** (client launch chat, 2026-10-04): our own signed updater (every file by SHA-256, all or nothing, never back to an older version, Repair Files) and What's New once per release; update suite 28/28, Repair Files proven against the feed | No | Medium (our website answers the updater, HTTPS) | none | **Very high**: every fix reaches every player at once |
| Signed program (no "unknown publisher" warning) | Signed launcher (assumed) | Not yet: Microsoft Artifact Signing chosen (D72, $9.99 a month), the owner's set-up | No (our patch breaks CipSoft's signature) | Money: a code-signing certificate, $140-400 a year | none | High: Windows 11 Smart App Control blocks unsigned programs |
| Needs extra Windows downloads | not listed | **Nothing** (everything built in) | Visual C++ x64 runtime | - | - | Lunaris Client: install-free |
| Anti-cheat | Kernel driver (Windows 10/11 only; broke Mac/Linux players) | None: its scripts are plain files | BattlEye | C++ and money | - | Our answer stays server-side (D22) |
| Developer tools shown to players | No | **Yes**: a Lua terminal (Ctrl+T, runs any script), an interface editor | No | Easy: leave them out | none | Removing them closes an easy door to scripts |

### 2.2 Login screen and characters

| Feature | RubinOT (RTC) | Lunaris Client today | Official 15.11 | How hard | Licence risk | Worth it |
|---|---|---|---|---|---|---|
| News on the login screen | Have (launcher news) | No | Have (Compendium, fed by our website news) | Easy: read our login server's news | none | Medium |
| Hints (next events, tips) | - | 4 fixed hints | Have (our `/client/hints`) | Easy: read the same list | none | Medium |
| Players online, event calendar | Have | Have | Have | - | - | - |
| Boosted creature and boss | Have | **Part: the panel stays empty** | Have | Easy (Lua: wait for the game files) | none | Low-medium |
| Character list with outfits, sorting | Have | Have outfits; no sorting | Have | Easy | none | Low |
| Login art and logo | Have (painted key art, a big logo) | **Have** (wheel chat, 2026-10-03, D58): an AI painting in our theme (the knight, paladin, sorcerer, druid and monk facing a werewolf under the moon, our castle), the gold LunarisOT logo growing with the window, rising embers, the moon icons | Have (its own art) | done | none (`data/images/SOURCES.txt`) | - |

### 2.3 Game screen

| Feature | RubinOT (RTC) | Lunaris Client today | Official 15.11 | How hard | Licence risk | Worth it |
|---|---|---|---|---|---|---|
| Health/mana/XP bars across the top | Have | Have (top or bottom, 4 sizes) | Have | - | - | - |
| Health and mana arcs | Have | Have | Have | - | - | - |
| Action bars (9), hotkey presets | Have | Have | Have | - | - | - |
| Analysers (hunt, loot, supply, impact, XP, damage, party) | Have (+ spending) | Have (+ drop tracker, boss cooldowns, loot splitter) | Have | - | - | - |
| Trackers (quest, bestiary, bosstiary, prey, imbuements) | Have | Have | Have | - | - | - |
| Automatic screenshots | Have | Have (17 kinds) | Have | - | - | - |
| Minimap of the **whole world** + marks (temples, depots, NPCs) | Have (map download, marks) | No: only what you have seen | No (Cyclopedia map: whole world) | Medium: a tool draws our real map into the client's minimap file | none (our map) | **High**: new players get lost |
| Hunt guide (where to hunt by level, XP/profit per hour, route) | Have (Huntfinder) | No | No | Medium (from our Moon Hunts data) | none | High |
| Graphics: DirectX with OpenGL fallback | Have (DirectX 11 first) | OpenGL only | Have | Small: OTClient's own DirectX build (a 73 MB download) | none (MIT) | High on PCs with weak OpenGL drivers |
| Clip recorder (video of the last minutes) | Have | No | No | C++ only | - | Low (players use OBS) |
| Themes / skins | Have | No | No | Large (art) | - | Low-medium |
| Equipment presets (one key swaps gear) | Have | No | No | Medium; it is a macro (several moves per key) | - | Medium |
| Screen capture blocked (anti pixel-bot) | Have (streamers need an unlock) | No | No | - | - | Negative for streamers |

### 2.4 Game systems (server windows)

| Feature | RubinOT (RTC) | Lunaris Client today | Official 15.11 | How hard | Licence risk | Worth it |
|---|---|---|---|---|---|---|
| Store, market, prey, imbuing, forge, Cyclopedia, highscores, proficiency, quest log, daily reward, blessings, outfits, stash, NPC trade, party | Have | Have (feasibility run 34/35) | Have | - | - | - |
| Market offer amounts | Have | **Fixed today** (OTClient read 10 as 8; 19 made no offer) | Have | done | - | - |
| NPC keywords on the game screen | Have | **Fixed today** (267 of 2,456 NPC lines showed broken braces, 29 vanished) | Have | done | - | - |
| **Wheel of Destiny** | Have | **Have: our own window** (wheel chat, 2026-10-03, D52; OTClient's is under a licence that forbids sharing): our art, the real wheel's icons (D56), presets, help, phone layout | Have | done | none (ours) | **Essential** for a main client |
| Gem Atelier and Fragment Workshop (wheel gems and mods) | Have | **Have** (with the wheel) | Have | done | none (ours) | High |
| Cyclopedia > Character details | Have | Part: three lines show "?" | Have | Easy (Lua) | none | Low |
| Report a player (bot, name, insults) | Have (Ctrl+right-click "Report bot") | No (OTClient's report window is for staff only) | Part: its report window sends a message our server ignores (Blocked table); `!report` works | Easy: a right-click "Report" that sends `!report` (D22) | none | Medium |
| Battle Pass, Castle, roulette | Have (their server) | - | - | server systems (section 3) | - | - |

### 2.5 The Helper (D6 and D22)

| Helper part | RubinOT (RTC) | Lunaris Client (D33) | Lunaris Client, Helper 2 (2026-10-02) | Where it sat (D6; D43 moved the line) |
|---|---|---|---|---|
| Heal below a health % | 3 spells + 3 potions, with priorities, presets | 1 heal (spell or potion) | 6 slots, spells, potions (spirit too) or healing runes, checked from the top; items dragged onto the boxes (D48) | inside the line |
| Mana potion below a mana % | Have | Have | 2 slots (spirit potions too) | inside |
| Cures (paralysis, poison, burning, energy, bleeding, curse) | - | No | Have, the player's spell or rune (D48) | inside |
| Keep hasted | Have (safe cast) | Have | Have (outside protection zones) | inside |
| Keep magic shield up | - | No | Have (outside protection zones, D48) | inside |
| Keep a ring on | - | Have | Have (drag a ring; a worn ring counts too) | inside |
| Keep an amulet on | - | No | Have (D48) | inside |
| Eat food | Have | No | Have (when hungry: a chosen food, else the server's list, no souvenirs) | inside (uses an item on yourself) |
| Magic level training spell | Have | No | Have (out of fights; stops after 15 minutes away; D48) | near the line (owner's pick) |
| Presets, suggested setup, copy, share as text | Presets | No | Have (D48) | inside |
| Alerts: team check, low supplies, a player on screen | - | No | Have (they only tell; the player alarm is off at first; D48) | inside |
| Attack on/off key | - | No | Have (Alt+A, D48) | inside |
| Change gold (100 gold to platinum) | Have | No | Have (stacks of exactly 100 in backpacks you carry) | inside |
| Heal party members (exura sio, gran sio, potions on others) | Have (up to 2) | No | No (owner: not built) | **near the line** (acts on other players) |
| Exercise weapon training loop | Have (training is tolerated by their rules) | No | Have (the next weapon of the same kind) | **near the line** (away-from-keyboard skill gain; offline training exists) |
| Reconnect after a disconnect | Have | No | OTClient's own, never after the idle logout | **near the line** (helps idle play) |
| Skin / stake corpses | Have | No | Have (monsters you attacked, next to you) | **near the line** (gives loot items) |
| Auto-target monsters | Have | No | Have, only while you play (D43, D46) | **over the line** (attacks by itself, D6) |
| Caster: attack spells and runes at targets | Have | No | Have, only while you play; an area needs N monsters and no other player | **over the line** (D6) |

RubinOT's players praise the Helper as convenience that replaces paid bots, and criticise it as "the game plays
itself". Paid cavebots for their client are still sold.

### 2.6 Phones and other systems

| Feature | RubinOT (RTC) | Lunaris Client today | Official 15.11 | Notes |
|---|---|---|---|---|
| Android | **No** | **Have** (2 downloads) | No | our edge; phone test waits for the VPS |
| macOS / Linux | "Coming soon"; the 2026 launcher broke Wine/CrossOver | No (OTClient has a Linux build) | Unsupported | later |

## 3. Server and website: what RubinOT offers that we lack

| RubinOT has | What it is | Recommendation for LunarisOT |
|---|---|---|
| Battle Pass (80 steps, free + Deluxe) | Daily/weekly missions; Deluxe gives levels, XP and skill scrolls; points can be bought | **Cosmetic-only seasonal pass later** (after launch): missions, streak, gold-cost rerolls as a gold sink, no levels/XP/power (D21, pillar 3). Owner decides |
| Drop System (roulette), PIX prizes | Paid-coin slot machine with "never returns" items; real-money tickets from bosses | **Avoid** (gambling, legal risk in the US/EU, opposite of fair monetisation) |
| Castle (weekly 2-team PvP) | Level 400+, no death penalty, winners +3 skill/+5% XP for a week | **Opt-in team PvP event for Optional PvP**, cosmetic rewards only: hand to the Duelling Arenas chat (D38) |
| Prestige Arena (ranked 1v1) | Level/HP capped by division, seasons, spectators | **Same, with cosmetic/title rewards**: Duelling Arenas chat |
| Guild Ascension | Seasonal guild perks (damage, defence) for 50+ members | Later, cosmetic/QoL perks and a small member threshold |
| Linked Tasks | Chained kill tasks, first-clear rewards | We have Moon Hunts (D27); a chain is a later idea |
| Huntfinder | Hunt suggestions with XP/profit per hour and a route | **Yes**: a website page from our Moon Hunts and creature data first, then the client panel |
| Obelisk | Boss cooldowns reset after a confirmed server crash | **Yes, small**: plus a public compensation policy (they get complaints for having none) |
| Boss instances | Every boss fight instanced | Later (large) |
| World transfers, many worlds, merges | Paid transfers; ~20 worlds closed or merged | **Avoid** sprawl: one world until the numbers justify a second |
| VIP with +3% crit, loyalty skills bought monthly | Sells power | **Avoid**: say plainly, and checkably, that we sell no power |
| Character Bazaar | Characters auctioned for coins | No (D18 forbids selling characters) |
| Live Store (Twitch watch rewards) | Earn a currency by watching partner streams | Later, once we have creators |
| Website: public ban list, polls, kill statistics, changelog with weekly rhythm, event calendar, VIP page, beginner's guide | Trust and activity | Ban list exists (private reasons); **polls and a weekly changelog**: Phase 5 chat 2 |
| Sign in with Google/Discord, two-factor login | Account safety | **Two-factor login**: Phase 5 chat 2 |
| Download page | 3 OS cards, minimum/recommended boxes, feature list, test-server card; no size, version or checksum | **Ours goes further**: per-download requirements, what each is for, checksums, "If it does not start" help (built in this chat) |

What players complain about at RubinOT (our selling points): lag and crashes on event days without compensation,
tickets closed without review, pay-to-progress and gambling, "the game plays itself", world merges, Mac/Linux locked
out, 120-140 ms ping for US players.

## 4. What the Lunaris Client needs to be the main client

1. **Our own Wheel of Destiny window** (and the Gem Atelier): built in the wheel chat (2026-10-03, D52): our own
   window and art (the real wheel's icons by owner D56), our own exact parser of the wheel message, presets, the
   Fragment Workshop, and 35 fixes to Canary's own wheel code (D54, D55). The wheel suite tests it against the server
   (client 51/51, server 29/29). Still open: the owner's look, the phone test by touch.
2. **It updates itself** (OTClient's updater against our website), so a fix reaches every player at once. **Built**
   (client launch chat, 2026-10-04): our own signed updater in place of OTClient's (ee1c71b3, c69e2183); the first
   signed stable release goes up with the VPS.
3. **An installer** and, before launch, a **code-signing certificate** (owner). **The installer is built** (27a49fe0,
   test 17/17); the signing is D72, the owner's set-up.
4. **The small gaps closed**: developer tools out, boosted creature, Cyclopedia details, the report window, the login
   screen's news and hints, the font error, zip paths.
5. **Tested like the official client**: the feasibility run grows with every fix (market offer added today).
6. Then the website and D31 change: the Lunaris Client becomes "Recommended", the official client stays as a choice. **Done early by the owner (D59, 2026-10-03), with the wheel working and the self-update still to come: the Standard Client is the "Classic Experience".**

## 5. The owner's picks (2026-10-02, D43 and D44)

| Pick | Status | Commit | Test |
|---|---|---|---|
| Upstream fixes (11 OTClient commits, Lua half) | done | 9e839265 | feasibility run 34/35 + market offer of 19 pieces |
| Small gaps: developer tools out, boosted creature, Cyclopedia details, font error, zip paths, login news and hints, right-click Report | done | db9426b4, 2e69d50b (the Helpers button never showed) | feasibility run: 40 of 40 client checks, 0 client errors (`logs/otc-feasibility-20261002-163216`) |
| Event calendar on the login screen (owner: "check if the event calendar is showing everything correct") | done | eefda05f, 49ba3b95 | `p4_client_calendar` 25/25 |
| Login screen (owner: "make readability better and more pleasing"; then "make sure everything lines up properly and displays well") | done (owner's picks: Lato for titles and buttons; no Debug Info button) | 725f5237, c7dcfd43, 6c40d0ff (build guard fa5f66e4) | feasibility run 42 of 42 with `login_layout` and `debug_info`, 0 client errors (`logs/otc-feasibility-20261002-180010`); pictures at 1020 x 644, 1280 x 800, 1920 x 1080 and maximized (`deploy/ltc/login-shot.ps1`), the game's two longest names and five long events |
| Helper 2 (D43): heal slots with priorities, food, gold, pause key, training, reconnect, skin/stake, auto-target, Caster; off in protection zones and after 5 minutes idle; then D48: window key, drag and drop, cures, amulet, magic shield, mana training, setups, alerts, attack key | done; **signed off by the owner 2026-10-03** (more features may come later; rules D46, window and defaults D47, additions D48; the phone test open) | bd27689f, 6dbe5b57, e12083ff, d51e81a6, cbca3ba2, e07311c0, b291fbf4, e565be50, f780f9d5, 952ef446, 38d8f729, aec688ae; D48: c27311f4, 6c2b2517, 8d0d19cf, c569cefd | Helper suite client 64/64, server 34/34 (`logs/helper-suite-20261003-004548`); `p4_helper_data` 33/33; `p4_helper_syntax` 7/7; feasibility run 42/42, 0 client errors (`logs/otc-feasibility-20261003-005623`); `p4_android_apk.ps1` 26/26 each; overview `logs/helper2-d48/helper-d48-overview.png` |
| Wheel of Destiny and Gem Atelier (our own window and art) | done in the wheel chat (2026-10-03, D52 with D54-D57); owner's look and the phone test open (tracker Phase 4) | the `feat(wheel)`/`fix(wheel)` commits of 2026-10-03 (eec1ee84 to 7494a1e8), engine df18d611, d108e2b5, 3b786649, then the quality pass | wheel suite client 51/51, server 29/29 (`logs/wheel-suite-20261003-*`); `p4_wheel_data` 19/19, `p4_wheel_codec` 45/45, `p4_wheel_engine` 6/6; feasibility run's wheel step on the real window |
| Login screen art: the AI painting, the gold logo, embers, the moon icons (D52 parts 2 and 3, D58) | done in the wheel chat (2026-10-03, the owner's picks); the owner's look with Phase 4's sign-off | 24a4abd2 | login screen pictures at 1020x644, 1280x800, 1920x1080, maximized and the phone layout, 0 client errors each (`logs/ai-login/final-*.png`); feasibility run 42 of 42, 0 client log errors (`logs/otc-feasibility-20261003-193927`) |
| Updates itself (OTClient's updater, our website, HTTPS) | done in the client launch chat (2026-10-04) as our own signed updater (brief A, D74), with What's New and Repair Files; the first signed stable release with the VPS | ee1c71b3, 27a49fe0, c69e2183 | update suite 28/28 (with Repair Files against the feed), takeover-run 9/9, rsa-test, unicode-path |
| Installer (Inno Setup 6.7.3) | done (client launch chat, 2026-10-04: per user, no admin rights); the players' Setup is built with the stable release and signed once D72 is set up | 27a49fe0, c69e2183 | installer test 17/17 |
| Whole-world minimap with marks | todo | | |
| DirectX option (OTClient 4.1's DirectX build) | later, as an opt-in (D74) | | |
| Hunt guide | todo | | |
| Equipment presets | todo | | |
| Downloads page (requirements per download, what each is for, "If it does not start") | todo | | |
| Android: what phones miss + the phone test steps | paused (owner D66, 2026-10-04) | | |
| D31: "Recommended" moves to the Lunaris Client once the wheel and self-update pass | done (D59, 2026-10-03: the owner switched it once the wheel worked; the self-update stays a todo) | see git log | `p4_downloads_page` 30/30, page-check of /downloads at 1280 and 375 px |

**Also built in the client launch chat (2026-10-04):** our own game login key and real sessions with "Remember Me on
This Device" (b75a3278, 4273bf89); the launch screens, login screen and character list in LunarisOT's own look (D67,
D68: 888b15d5, 9534ac0a, c5e24bd5, 1997ad69, c9fe8ecc); English only (D69, b8ca2b3c); the Options window (D70, D71:
1ab5803d); our own exe (D73: C1-C7, OpenAL Soft as a DLL) and problem and crash reports (27a49fe0); the security
review's fixes (c69e2183). Details: the tracker's "Client launch and settings" row and PATCHES.

Not built (owner): party healing. For later chats (tracker rows): crash compensation, opt-in PvP events (Duelling
Arenas chat), website trust (two-factor login, polls, weekly changelog), a cosmetic-only seasonal pass.

## 6. Findings (not fixed on the spot)

1. `config.ini` asks for the removed Microsoft font `verdana-bold`: three errors at every start (the client falls back
   to a bitmap font). **Fixed** (db9426b4).
2. The Windows zip stores its paths with backslashes (PowerShell 5.1's zip writer); Windows Explorer copes, other
   unzip tools may not. **Fixed** (db9426b4: the build writes "/" paths).
3. Phones count 1 MB as 1,000,000 bytes: our APKs show as 158 MB and 254 MB on a phone, not 150 and 242.
4. Google's Android developer verification covers website APKs worldwide from 2027: registering costs $25 and an ID
   (owner).
5. A test bot left outside the temple after the feasibility run stayed in the game in a fight with a wolf (fixed
   today: the server helper brings it back; `deploy/tests/bots_home.lua`).
6. The official client package's `client.exe` has a broken CipSoft signature after our patch: Windows 11 Smart App
   Control blocks it. Signing it with our certificate would put our name on CipSoft's program (owner's call).
7. `build-ltc.ps1 -Out deploy\out\dev` (a relative path) built a client without any of our fixes and said nothing: git
   skipped them. **Fixed**: full path, a stop when the stage is inside a git repository, each diff checked to be in.
8. OTClient's word wrap can leave a line wider than its box, and the end is cut off ("Dragonking Zyrtarc"). **Fixed on
   the login screen** (its panels break their own lines); other wrapped texts in the game may lose a letter the same way
   (tracker finding).
9. The top bar has OTClient's "Debug Info" button (engine statistics) on the login screen and in the game: a developer
   tool like the ones removed, though support could ask for its numbers on a slow PC. **Owner (2026-10-02): no button,
   Ctrl+Alt+D still opens it** (done).
10. (Helper 2 chat) OTClient 4.1's `g_keyboard.isInUse` is broken, and an input event reaches only the first widget that
    takes it: the Helper watches the keyboard and mouse on the game panels itself. `PlayerStates.Hungry` is an old alias
    of Lesser Hex: hunger is the food timer. Handled in the Helper.
11. (Helper 2 chat) When a bag opens in the same window, OTClient opens the new container first and closes the old one
    after, with the same number: anything kept by container number is lost. **Fixed in the Helper** (kept on the
    container object).
12. (Helper 2 chat) 15.11 marks coins, potions, runes and exercise weapons as "use with" items; a plain use of coins is
    refused. Players changing coins by hand in the Lunaris Client pick "Use with ..." and click the coins; the Helper
    does that itself. `p4_helper_data` fails if the game files change this.
13. (Forge chat, 2026-10-04) **The client closed when an item picture in a window was clicked** (the owner's forge
    crash): OTClient 4.1 calls `lua_error` inside a C++ catch block, so any Lua-to-C++ call that throws (here
    `g_game.move` with no position) corrupts the heap on Windows. **Fixed in Lua** (`fixes/item-click-no-position.diff`,
    every such call guarded); the C++ flaw itself needs an OTClient build (left for later, tracker).
14. (Forge chat) **The Exaltation Forge window** is real Tibia's now (`fixes/forge-window.diff`, D62): the side button
    opens it anywhere for conversions and the history, fusion and transfer at a forge, the button gold at full dust, the
    exact prices above 2^31 (our server sends them through extended opcode 102), convergence that works, the server's
    refusals in its own box, history pages, the result texts, no HTML document left behind. Suite
    `deploy/ltc/feasibility/forge-run.ps1`.
15. (Forge chat) OTClient's HTML windows set inherited styles a frame later through a weakly held Lua function: a garbage
    collection in between dropped them (log errors, wrong fonts, overlapping texts). **Fixed**
    (`fixes/html-deferred-style.diff`, with OTClient's tables' own deferred styles on a destroyed table).
16. (Forge chat) OTClient's HTML forge window takes about 7 seconds to show 300 fusable pairs (it makes a few widgets with
    bindings for every entry of every list). Real inventories are far smaller; left as is (tracker finding).
17. (Forge chat) A window built in the same frame as the client window's resize lays its flex rows out for the old size
    (the forge's fusion panel overlapped); a moment later it is right. Players do not meet it; left as is.
18. (Forge chat, the phone test) **Phones never showed the forge, Cyclopedia, highscores, bosstiary or reward wall
    buttons**: the phone layout moves the control panel's buttons to the top bar one frame after game start, and those
    buttons are made at game start, after the move. **Fixed** (`fixes/mainpanel-late-buttons.diff`).
19. (Forge chat, the phone test) OTClient runs a module's `onGameStart` one frame late, after the login messages: a
    handler connected there misses what the server sends at login (the forge's data message: the window showed the
    default dust limit until a forge was used). **Fixed for the forge** (its data handler connects at module load);
    other modules that rely on login messages may have the same gap (none seen).
20. (Client launch chat, 2026-10-04) OTClient keeps one OpenSSL RSA object, and OpenSSL keeps the table of the first key
    it used: the update check's key in `g_crypt` made every later game login fail. **Fixed**: the update signature is
    checked in Lua (`client_launch/rsa.lua`; `feasibility/rsa-test.ps1`).
21. (Client launch chat) IX reports download progress on every pass, data or not, and OTClient passes it to Lua every
    100 ms: a watchdog for a quiet download must watch the percentage. **Fixed** (`client_launch/feed.lua`; the update
    suite's stall case).
22. (Client launch chat) vcpkg builds its libraries under the user folder, so our exe and OpenAL32.dll named the build
    PC's Windows account, and a player's minidump holds the player's. **Fixed** (build-otc writes "x" over it; the
    report module takes it out of the dump); cleaner later: vcpkg outside the user folder.
23. (Client launch chat) The options suite's check A needs a wall next to Bot Tester 9 and is skipped when the character
    was left in the open (tracker finding (31), open).

## 9. Sources

RubinOT: https://rubinot.com.br/download , /serverinfo , /vip , /legal/rules , /changelog , /events , /worlds ,
/highscores , /bans , https://wiki.rubinot.com/en (battle pass, castle, drop system, prestige arena, huntfinder,
obelisk, equipment preset, world transfer, live store), https://www.youtube.com/watch?v=KIEtngxUCP0 (client launch),
https://pclabs.com.br/rubinot-ot-server-tibia-sucesso/ , https://www.reclameaqui.com.br/empresa/d-fato-games/ ,
https://otland.net/threads/us-joining-rubiniot-ping-help.290213/ . Aurera: https://telaria.aurera-global.com/?view=downloads .
Gunzodus: https://www.gunzodus.net/custom/download_client . tibia.com: https://www.tibia.com/common/help.php?subtopic=tibiaclientrequirements .
OTClient: https://github.com/opentibiabr/otclient/releases/tag/4.1 . Microsoft: https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist ,
https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/smartscreen-reputation . Google:
https://developer.android.com/developer-verification/guides .
