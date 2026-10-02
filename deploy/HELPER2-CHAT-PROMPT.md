# Prompt for the Helper 2 chat (Phase 4: the Lunaris Client's Helper, D43)

Written 2026-10-02 in the client chat for the owner to paste into a new chat (Opus 5.5, max effort). Everything below
the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). This chat has one job: build **Helper 2**, the new
Helper of the **Lunaris Client** (our branded OTClient Redemption 4.1 for PC and Android), as decided in **D43** and
**D44**: designed with me first, then built and tested to the standard of the rest of the client.

**Read first:** `deploy/LAUNCH-PLAN.md` (decisions D6, D22, D33, D43, D44; the Phase 4 rows, above all "Client
improvements" and the two client findings), `deploy/CLIENT-PLAN.md` (section 2.5 "The Helper": RubinOT's Helper part
by part; section 5, the owner's picks; section 6, findings), `deploy/PATCHES.md` (section "Lunaris Client") and the
memory notes otclient-ltc, quest-bot-testing, ingame-text-style and website-capitalization. At every 🛑 ask me with
AskUserQuestion, recommended option first, in plain words. One commit per change, every change tested, quality over
speed.

## What exists today

- **The Helper today (D33):** `deploy/ltc/client/modules/game_lunaris_helpers/` (`helpers.lua`, `helpers.otui`,
  `helpers.otmod`). A top-bar button "Helpers"; heal (spell words or a potion's item id) below a health %, a mana
  potion below a mana %, haste outside protection zones, keep a chosen ring on. All off until turned on; one action
  every 1.1 seconds, rings every 2 seconds; saved per character (`g_settings` node `lunaris_helpers`). The tests use
  its `set(key, values)`, `get()`, `show()`, `hide()` and `debugLog`. Keep settings saved by the old Helper working
  (move them over, don't reset them).
- **The build:** `deploy/ltc/build-ltc.ps1` = OTClient 4.1 as released + `deploy/ltc/upstream/*.diff` (OTClient's
  later fixes) + `deploy/ltc/fixes/*.diff` (ours) + the overlay `deploy/ltc/client/` + checked text patches. Our own
  module lives in the overlay and needs no diff; a change to one of OTClient's own files goes into a fix diff
  (`deploy/ltc/make-fix.ps1`, see its header).
- **The look:** shared styles in `deploy/ltc/client/data/styles/40-lunaris.otui` (our panel, panel titles, gold and
  dark buttons; Lato Bold for titles and buttons, the owner's pick). The Helper window should look like our login
  screen (same panel, buttons and colours), not like OTClient's grey windows.
- **Tests and pictures:** `deploy/ltc/feasibility/run.ps1 -Client <folder>` (42 of 42 on 2026-10-02,
  `logs/otc-feasibility-20261002-180010`; its steps `helpers_heal`, `helpers_haste`, `helpers_mana` and
  `helpers_ring` drive the Helper with `set()`), the server helper `deploy/tests/p4_otc_helper.lua`,
  `deploy/tests/bots_home.lua` (brings Bot Tester 1 back to the temple). Pictures without logging in:
  `deploy/ltc/login-shot.ps1 -Lua "modules.game_lunaris_helpers.show()"` (`-Width -Height -Inner` for a size,
  `-Maximized`; its header says more).

## What to build (decided: D43 and the owner's picks, 2026-10-02)

Every part is off until the player turns it on (as in D33). The server stays the authority (D22).

1. **Healing with priorities:** several heal slots (RubinOT has 3 spells and 3 potions), each a spell's words or a
   potion, a health % and on/off, checked in the player's order; mana potions below a mana %. Haste and the ring stay.
2. **Eat food** when the character is hungry (the client's Hungry state): the first food the server knows
   (`server/data/scripts/actions/items/foods.lua`) that is in the backpacks.
3. **Change gold:** use a stack of exactly 100 gold coins (it becomes 1 platinum coin) and of 100 platinum coins (1
   crystal coin), as `server/data/scripts/actions/items/change_gold.lua` does. Never use a smaller stack: that changes
   a coin back down into 100 smaller ones.
4. **A pause key** that stops and restarts the whole Helper, and shows clearly which it is.
5. **Exercise training:** use an exercise weapon on a training dummy, and start the next weapon of the same kind when
   the server says "Your training weapon has disappeared."
   (`server/data/scripts/actions/items/exercise_training_weapons.lua`; the dummies are the items of type "dummy" in
   `server/data/items/items.xml`; the store's weapons: `server/data/modules/scripts/gamestore/catalog/
   consumables_exercise_weapons.lua`).
6. **Reconnect** after a disconnect: OTClient already has it (`modules/client_entergame/characterlist.lua`, setting
   `autoReconnect`). Use that one, show it in the Helper window; don't build a second one.
7. **Skin and stake corpses:** use the obsidian knife (5908) or the blessed wooden stake (5942) on the corpses that
   `server/data-otservbr-global/scripts/actions/tools/skinning.lua` lists for each tool.
8. **Auto-target monsters (D43):** only monsters, never players, NPCs or summons; only while the player is at the
   keyboard: off in protection zones and after **5 minutes without keyboard or mouse** (owner). It never walks: the
   game's own chase setting works as when attacking by hand.
9. **Caster (D43):** attack spells and runes at the monster being attacked, under the same limits.

Not built (owner): party healing. Still banned (D6): cavebots (walking), third-party bots and scripts. Write our own
code: nothing from OTClient's removed bot (vBot) and nothing of RubinOT's.

## 🛑 Ask me first (each with your recommendation)

1. **The Helper window's design:** show me pictures (from Windows, with login-shot.ps1) before building it. Ideas to
   weigh: tabs (Healing, Supplies, Training, Attack, Settings), one line per slot, labels in Title Case, a clear on/off
   state, the pause state on the top-bar button.
2. **What stops after 5 minutes without keyboard or mouse:** D43 says the attacking (auto-target and Caster). What
   about healing, mana, haste, the ring and food? Training and reconnect exist for time away from the keyboard (offline
   training already raises skills without the player). Recommend and let me decide.
3. **How auto-target picks a monster** (the nearest, the one attacking you, the lowest health; an ignore list; leave a
   monster another player is fighting?) and **the Caster's limits** (only at the attacked monster; area spells only
   when a set number of monsters are next to you; a minimum mana %).
4. **Where it must never act:** PvP arenas (the Duelling Arenas, D38, `deploy/ARENA-CHAT-PROMPT.md`) and anywhere a
   player could be hit. Find out how the client can tell (a state, a server message, positions) and propose a way.
5. **Defaults and limits** for each part (D33 used 10-90 % and 1.1 seconds between actions).

## Technical notes

- Client Lua, OTML and pictures only: no C++, OTClient 4.1's program stays as released. Our modules need
  `autoload-priority: 1200` (with 999 the module loaded before the game interface and the Helpers button never
  showed). OTML comments start with `//`. `tr()` runs `string.format`: a "%" in a text breaks it (hints say "+50%").
- OTClient's word wrap can cut off a line's last word: keep labels short, or break lines yourself as the login
  screen does (`wrapWords` in `deploy/ltc/fixes/login-screen-look.diff`, bottommenu.lua). `image-border` repeats a
  picture's middle, so 9-slice art needs a flat middle. `g_keyboard.isInUse` is unreliable: tell "at the keyboard"
  from the root widget's key and mouse events.
- Timing: follow the server's own cooldown messages (`onSpellCooldown`, `onSpellGroupCooldown`, seen in the
  feasibility run) instead of guessing, and never send more than the game allows. A refused spell ("Sorry, not
  possible.": the Optional PvP rule for a player standing on your square, finding A1) means back off, not retry
  every tick.
- Data from the server, never typed by hand: generate the client's lists (foods, exercise weapons, dummies, skinning
  tools and their corpses) from the datapack files above with a script, and add a test that fails when the client's
  lists and the server's no longer match.
- D22 stays as it is: the hunting tracker, `!report` and the GM presence check (`/botcheck`: a player who keeps
  killing without answering `!here` is flagged). With attacking off after 5 minutes away, an absent player stops
  killing. The Helper must never answer `!here` for the player.
- Android: the same module ships in both APKs; the window must work on a phone (touch, small screen). The APK test is
  `deploy/tests/p4_android_apk.ps1`.
- RubinOT's client is installed on this PC (`C:\Program Files (x86)\RubinOT 2.0\`, read only): its settings files show
  which Helper options they offer. Look, never copy; never log in to their servers.
- Another chat may be working in `deploy/ltc` at the same time (the client chat: Wheel of Destiny, self-update,
  installer). Build your test client into your own folder (`build-ltc.ps1 -Out deploy\out\helper2 -SettingsName
  lunarisclient-helper2`), keep edits to shared files (`build-ltc.ps1`, `feasibility.lua`, `p4_otc_helper.lua`)
  small, and commit often.

## Tests

- **A Helper suite of its own** (the main run already takes 6 minutes): a client timeline (like
  `deploy/ltc/feasibility/feasibility.lua`) and a server helper (like `deploy/tests/p4_otc_helper.lua`) that sets up
  each case and checks the result on the server: heal slots in order, a mana potion, food when hungry, 100 gold
  changed, a training round and its next weapon, a corpse skinned, a monster targeted and killed, the Caster's spell
  and rune, nothing in a protection zone, nothing in an arena, attacking off after the time away (make it settable for
  tests, for example 20 seconds), the pause key, reconnect, settings kept per character and the old D33 settings
  moved over.
- The main feasibility run still passes (42 checks), and `p4_client_calendar`, `p4_npc_screen_text` and the APK test.
- Pictures of every tab at 1280 x 800 and in the smallest window (1020 x 644).

## Texts to change

D43 says the rules, the Downloads page, Discord's rules and the GM handbook say what the Helper may do. They still say
auto-targeting is banned:
- the website's rules: `setup/trust-pages.php`;
- the Downloads page: `website/plugins/lunaris-client/pages/downloads.php` (the cards' helper lines, "Good to Know");
- Discord: `deploy/DISCORD.md` (screening rules 1 and 2, the #rules text, the note under it);
- the GM handbook: `deploy/GM-HANDBOOK.md` (what the Helper may do, how to judge a "bot" report about our Helper);
- the client's own hint about the helpers (`build-ltc.ps1`, `default_info`) and the website's hints
  (`website/plugins/lunaris-client/lib/Hints.php`).
Plain words; Title Case for headings, labels and buttons; in-game texts in the in-game style.

## Hard rules (as always)

No engine C++, no 15.13+ packets, no .otbm edits. 🛑 before downloading anything: tell me the source, files and size;
keep binaries out of git unless I agree. Use the test accounts in `setup/` and never print passwords (nor list process
command lines that hold them). Bot tests one per `deploy/tests/run.ps1` call; never pipe or redirect `run.ps1` or
`login-shot.ps1` (Start-Process with output files: cutting their output skips their clean-up). Pick our canary.exe
by path (`server\canary.exe`; the other canary.exe on this PC is my own project: leave it alone). Rebuild my copy
`deploy\out\LunarisClient` only when no client of it is running. Commit with `git commit -F` and a BOM-less UTF-8
message file, staging only your own files. Anything not fixed on the spot goes into the tracker as a finding.

## At the end

- Rebuild my copy and the downloads: `website/files/` (the Windows zip and both APKs, Android version code +1: read
  the current one from the APK as the APK test does). The website's files are still the 2026-10-01 build, so this
  rebuild also brings the client chat's fixes of 2026-10-02 to players.
- Tracker rows (Phase 4; D43's row), PATCHES rows (section "Lunaris Client"), the Helper 2 row in
  `deploy/CLIENT-PLAN.md` section 5, memory, and a short plain summary: done, tested, blocked, my decisions still
  waiting.
