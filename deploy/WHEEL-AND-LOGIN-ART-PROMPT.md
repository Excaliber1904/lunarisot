# Prompt for the Wheel of Destiny and login art chat (Phase 4, D52)

Written 2026-10-03 in the Helper 2 chat for the owner to paste into a new chat (Opus 5.5, max effort). Everything
below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). This chat has three jobs for the **Lunaris
Client** (our branded OTClient Redemption 4.1 for PC and Android, "our official client"), in this order (D52):

1. **The Wheel of Destiny**, with its **Gem Atelier**, **Fragment Workshop** and **presets**, fully working in the
   Lunaris Client as it does in real Tibia and on RubinOT: the same rules, the numbers our server really uses, the
   same results on the server.
   - It must look good and be **player friendly**: a new player understands it without a guide.
   - It must be a **quality, stable** implementation: no crash, no lost packet, no wrong number.
2. **A new login background** in the theme and quality of our website. My brief: "a sorcerer, knight, druid and
   paladin getting ready to fiercely face off against a werewolf creature with a big moon in the background and
   detailed castle nearby. environment should be dark but not too dark, should be some mist, i want a lot of detail
   here and options".
   - **Two options:** one drawn by our own script, the way the website's art is drawn, and one AI-generated that
     looks like Tibia client art.
3. **The LunarisOT wordmark** on the login screen, as good as on the website.

Quality over speed: designs are shown to me first, one commit per change, every change tested, and nothing is called
done until it has been seen working.

**Read first:**
- **The research for this chat** (verify before relying on it):
  - `deploy/WHEEL-RESEARCH.md`: our server's wheel code, packets, data and bugs; OTClient's Lua API and its bugs;
    the Standard Client, RubinOT, Aurera and Gunzodus; the lessons.
  - `deploy/LOGIN-ART-RESEARCH.md`: the website's art pipeline, how the client shows the background, safe areas,
    brightness targets, the figures, the AI tools, the wordmark.
- **The tracker, `deploy/LAUNCH-PLAN.md`:**
  - decisions D6, D31, D32 (naming), D38 (no promotion scrolls until Bakragore's taint), D44, D49 (the website's
    look), D52, D53 (tools) and D54 (engine changes for the wheel);
  - the Phase 4 rows and its findings: the wheel packet over-read, the unused wheel art, Canary's wheel bugs,
    OTClient's touch and tooltip quirks, the old icons.
- **The other plans:** `deploy/CLIENT-PLAN.md` (sections 2-5) and `deploy/PATCHES.md` (section "Lunaris Client").
- **The memory notes:** otclient-ltc, client-naming, website-page-design, website-capitalization,
  ingame-text-style, use-existing-resources, quest-bot-testing, rankings-and-player-text.

At every 🛑 ask me with AskUserQuestion: recommended option first, in plain words, with pictures for anything visual.

## Part 1: the Wheel of Destiny

### What exists
- **Server:** Canary v3.6.1. Its source is in `server/src`. Engine changes are allowed for the wheel only (D54,
  with the plan shown to me first).
  - The wheel lives in `server/src/creatures/players/components/wheel/`; its settings are in `server/config.lua`
    248-264.
  - It saves to `player_wheeldata` and the KV keys `player.<guid>.wheel-of-destiny.*`.
  - **The server sends only state.** Our window must carry all the data itself: slices, perks, mods, costs and
    texts. The Standard Client keeps all of that inside its exe.
- **Client:** OTClient 4.1's exe already reads and sends every wheel packet (`g_game.onDestinyWheel`, `openWheel`,
  `sendApplyWheelPoints`, `gemAction`, the resource balances, the Cyclopedia wheel stats; WHEEL-RESEARCH section 3).
  - Our stub `deploy/ltc/client/modules/game_wheel/` (`wheel.lua`, `wheel.otmod`) becomes the real window.
  - **Keep the module name and `toggle()`:** the Cyclopedia's character page and the build depend on them.
- **The reference:** the Standard Client (CipSoft 15.11, `client\bin\client.exe`) shows the real wheel on our server.
  - Log in with a test account in `setup/`, on a character at level 51 or higher and promoted. Set one up with a
    test script if needed, and put it back after.
  - Use it to compare look, behaviour and numbers.
  - **Look only:** its pictures, icons and texts are CipSoft's. We write and draw our own.
- **RubinOT's client** (`C:\Program Files (x86)\RubinOT 2.0\`): read only, never run it, never log in. It has its own
  wheel window in their OTClient fork, with presets and reworked menus.

### Never use
- **OTClient's own wheel module.** It is `modules/game_wheel` in the release, also on disk at
  `otclient\4.1\win\modules\game_wheel`, under the proprietary "JP CLIENT EULA". Never open, read or copy it, not even
  to see how it was done.
- **The art and data that came with it.** Remove these from the build (`build-ltc.ps1` step 2) as your first
  commit:
  - `data/images/game/wheel/*` (607 files);
  - `data/images/options/button_skillwheeldialog.png`;
  - `data/json/SkillwheelStringsJsonLibrary.json`.
- **CipSoft's** images, icons or texts from the Standard Client.
- **RubinOT's** files.
- **Kylh's planner's code** (LGPL). Reading it only to learn a code format is fine; the code we write is our own.
- **OTClient's removed bot (vBot).**

### What to build
1. **Our own parser for the wheel packet (0x5F), first.** It fixes the over-read finding, which affects the stub
   today too.
   - Register it with `ProtocolGame.registerOpcode(0x5F)`.
   - Read the exact layout in WHEEL-RESEARCH 2.1.
   - Run the UI in `addEvent`, outside the parse.
   - Keep `g_game.onDestinyWheel` firing for other modules.
   - Test that a message sent right after a 0x5F still arrives.
2. **A prototype first, on PC and the Android emulator** (WHEEL-RESEARCH section 3, "Building the window in OTClient
   4.1"), before building it all.
   - **Prove the emulator works first.** It has never been booted:
     1. Start `LunarisPhone` (the first boot takes a few minutes).
     2. Install the current APK.
     3. `adb reverse` the ports.
     4. Log in with a test account and take a picture.
     If Android refuses plain HTTP to the login server, report it with a recommended fix.

   Then check:
   - which way rotation turns, and its pivot;
   - how late image changes show without a repaint;
   - long press and slow drag on Android;
   - how soft the phone's 1.5x scale looks;
   - the frame time (Ctrl+Alt+D).

   Then build it as the research recommends:
   - a base picture;
   - 36 slice sprites coloured by state;
   - rotated ring sprites for partly filled slices;
   - edge and icon layers;
   - one hit layer that works out the slice from the angle and radius;
   - real widgets for the vessels and the centre.

   The art comes in 2-3 sizes drawn 1:1 (about 523, 431 and 361 px), with a phone layout in `wheel.mobile.otui`.
3. **The wheel's data, generated from our server's source,** like `helper_data.lua`, never typed by hand, for all five
   vocations, the monk too. The values sit in C++ tables (`io_wheel.cpp`, `wheel_gems.cpp`, `player_wheel.cpp`), so
   the generator reads that source text, and its test proves every value was found. It covers:
   - slices, maximum points, the server's own neighbour lists and minimum totals;
   - per-point values per vocation, full-slice perks, spell pairs and their two grades, the 200-slices' perks;
   - revelation stages and effects, the vessel slices;
   - basic and supreme mods with values per vocation, grade multipliers, costs;
   - gem and fragment item ids, scroll names.
   A `run.ps1` test fails when the client's data and the server's source no longer match.
4. **The Wheel tab.**
   - **Layout:** the wheel with its four coloured domains, and beside it:
     - the selected slice: its name, points out of its maximum, what each point gives this vocation, its perk, and
       why it is locked if it is;
     - **points by source** (level, scrolls, monk quest, grade IV mods), spent and unused;
     - the summary: dedication totals, conviction perks with their grades, each domain's revelation stage with the
       points to the next, vessel resonance and the gem bonuses that are active.
   - **Fast input:** the Standard Client's controls (WHEEL-RESEARCH section 4; check them in that client):
     - left click selects, and adds nothing;
     - right click fills or empties;
     - +1/−1/+Max/−Max with hold-to-repeat;
     - Alt 1, Shift 10, Ctrl 100, Ctrl+Shift 1,000.

     On touch:
     - tap selects;
     - a visible step choice (1 / 10 / 100 / Max) and big buttons, which always work;
     - a 0.5 s long-press as the right click only if the prototype shows it works reliably (OTClient's Android long
       press is shaky).

     Plus what no planner has:
     - **search** by spell, perk or stat, highlighting slices, gems and mods;
     - **"fill the path to here"**, with its point cost and the level that gives it;
     - **a spell's two slices** highlighted together, saying that either slice gives bonus I and both give II.
   - **Domains told apart without colour:** a position name and a glyph each, neighbours of clearly different
     lightness, and a colour-blind palette option. Stages and active states are always written in words too.
   - **Easy to find:**
     - a menu entry;
     - a default key;
     - a badge on the button while points are unspent;
     - a three-step first-time tour;
     - "?" help on each tab;
     - a read-only **Preview** for a character who can't use the wheel yet.
   - The whole first-release list in WHEEL-RESEARCH section 4 ("Lessons for ours") is part of this job.
   - **Saving:**
     - Changes wait for **Apply**, with "unspent X of Y" and a list of the pending changes always in view. Reset and
       Undo are there too. Leaving with unsaved changes asks first.
     - After Apply the window shows **the server's result**. If the server refused part of it, say what and why.
   - **Real Tibia's rule:** outside a temple a player may only **add** new points (the server's `options` byte says
     which; the server doesn't enforce it, so we do). Moving or removing points needs a temple, and the window says
     so plainly.
   - **The server says almost nothing when it refuses** (WHEEL-RESEARCH 2.9), so the window explains every lock:
     - below level 51;
     - not promoted;
     - not in a temple;
     - not enough points;
     - a slice not connected yet.
   - **A wheel over its limit** (after a level was lost; server bug 13) is shown, with how to fix it.
5. **The Gem Atelier tab.**
   - **What it shows:**
     - the gems still to reveal, by quality: carried only (the stash doesn't count; say so);
     - gold: the bank and carried;
     - the revealed gems as cards: quality, domain, each mod with its value at its current grade and whether it
       works now, and locked or not;
     - the four vessels: each with its resonance stage (Sealed, Dormant, Awakened, Radiant) and what it switches on.
   - **Actions:**
     - **Reveal:** choose the quality; the cost is shown and confirmed.
     - **Socket:** drag a gem onto its vessel or click it. Only its own domain fits, and it is saved with Apply,
       because the vessels travel in the save packet.
     - **Rotate** (Switch Domain): the cost is on the button. As in the Standard Client, a socketed gem is taken out
       first (it also avoids server bug 8).
     - **Lock or unlock.**
     - **Dismantle:** shows the fragments it gives, and it is the only action that asks first.
     - Rotate and Dismantle need the gem unlocked, not in a vessel, and not the last gem of its domain. Say so before
       the player tries.
   - **Filters** by domain (named by position), quality, mod and locked. Clicking a vessel filters by its domain.
   - **A gem counter.** The real limit is 600 (since 13.40). Our server has no limit, but its actions reach only the
     first 256 gems: show "x of 600" and warn before 256.
   - **Check everything before sending** (gold, gems, fragments, lock), because the server fails silently and can
     take the gold first (bug 15).
6. **The Fragment Workshop tab.**
   - The vocation's 46 basic and 23 supreme mods, with their grade shown as I-IV (Canary counts 0-3).
   - Each mod's value now and at the next grade, and the cost (gold plus fragments).
   - The fragments owned (inventory plus stash).
   - How many of the player's gems carry each mod, and how many of those sit in vessels.
   - Filters: all, basic, supreme, grade, in a vessel.
   - Upgrade with a confirmation. Say that grade IV gives one more point.
   - Real Tibia caps a mod on a gem at the grade of the mods before it; **our server doesn't**. Show what our server
     does, and ask me whether to match real Tibia (WHEEL-RESEARCH 2.12).
   - **Send only mod ids that came in the server's grade lists** (security bug 1).
7. **Presets.**
   - Saved per character in `g_settings`, like the Helper.
   - New, copy, rename, delete (never the last one).
   - The list shows each preset's points.
   - **Codes in the official format,** decoded and tested in WHEEL-RESEARCH section 4, "Build codes":
     `<vocation letter>0<base64url(raw deflate of 48 bytes)>`, where the 36 slice bytes come in our server's slot
     order and 12 gem-mod bytes follow.
     - Import v0 codes, legacy 2023 codes and tibia.com planner links; export v0 codes and a planner link.
     - Write our own small Lua inflate and deflate: OTClient gives Lua no zlib. Never reuse CipSoft's compiled codec.
     - Its tests use the known codes listed there and compare the decoded bytes.
   - **Check imported codes:**
     - the vocation;
     - all 48 bytes;
     - each slice's capacity;
     - reachability **with our server's own neighbour lists**: it is stricter than the official planner at slot 3;
     - mod ids our server knows.
     - Then match each vessel's mods to a revealed gem the player owns.
     tibia.com's planner shows today's perk values, which differ from our 15.11-era server. Show what doesn't fit,
     never fail silently.
   - Loading a preset fills the editor; Apply and the temple rule still apply.
8. **Help for new players.**
   - A short "How It Works" for the first open, which can be opened again with "?". In plain words with small
     pictures, it covers:
     - where points come from;
     - filling from the centre outwards;
     - the three kinds of perks;
     - gems and vessels;
     - temples and Apply.
   - Labels and buttons in Title Case. In-game messages follow the in-game text style.
   - Include the tooltip players miss elsewhere: resistances stack by multiplying.
9. **Entry points.**
   - A top-bar button, and a key in the client's key bindings (changeable).
   - The Cyclopedia's wheel button.
   - "Show Wheel" in Inspect only for your own character (the server refuses others).
   - Ask the server again (0x61) when the level or the gold changes, or after a scroll is used, while the window is
     open: the server never pushes these.
10. **Phone and small windows.**
   - It works by touch:
     - one panel at a time;
     - targets of 44-48 px;
     - a quadrant zoom or a list view for the thin rim slices;
     - details in a panel, never on hover alone.
   - It fits the phone layout (1600x720 at the default 1.5x scale) and the smallest PC window (1020x644).
11. **Stability.**
    - Dense arrays and 65535 for "no gem" when calling `sendApplyWheelPoints`.
    - A save at least 1 s after any other UI action, and gem actions 250 ms apart. On "You are exhausted.", ask for
      the wheel again.
    - Treat gem indexes as positions that change after every reveal or dismantle.
    - Never call `g_game.reportRuleViolation` (it sends 0xE7, which our server reads as a gem action).
    - **Act on `onMouseRelease`,** with your own record of the press: Android's long press can leave the pressed
      widget set and fire `onClick` twice.
    - **Use our own tooltip cards:** the corelib tooltip shows text only and runs off the screen at a HUD scale over 1.
    - **End each batch of image changes with a setter that repaints** (opacity, icon or rotation): image setters
      don't repaint.
    - **Anchor widgets only to their parent:** two widgets anchored to each other crash the client.
    - Handle 256+ gems: actions only reach the first 256, so say so.
    - Keep OTClient's crash pitfalls in mind (memory otclient-ltc).

**The look:**
- **Our own art, drawn by script** (like `deploy/ltc/make-helper-art.ps1`, or SVG drawn by Edge as in `tools/moonart`):
  - the four domain colours;
  - our navy and gold;
  - the moon;
  - clear states: empty, partly filled, full, locked and selectable.
- Spell icons may come from OTClient's own `spell-icons-32x32` sheet, as the Helper's do. Other perks get our own
  simple glyphs.
- The window matches the Helper and the login screen: our panel, gold and dark buttons, Lato Bold for titles and
  buttons.

### 🛑 Ask me first (recommendation first)
1. **The design.** Show pictures of two or three looks for the wheel tab, the Gem Atelier and the Fragment Workshop,
   at 1280x800, 1020x644 and the phone layout, before building.
2. **Where our server differs from real Tibia** (WHEEL-RESEARCH 2.10 and 2.12).
   - **(a) The datapack's spell scripts (Lua):** Divine Grenade's damage (×4 against real ×1.32 at stage 3), Sap
     Strength II, Chained Penance II, Drain Body's leech, Magic Shield's augment. Bring them to real Tibia's values in
     this chat (I said: whatever the feature needs), as `deploy/server-overrides` changes with tests. Check the "still
     to check" items in game first.
   - **(b) The C++ ones are decided (D54):** "Whatever we need to do to get this feature to function properly, do
     it", and for the engine: "Yes, for the wheel". Fix them in Canary's C++ with tests:
     - the security bug (1) first;
     - Gift of Life firing only once;
     - Great Fire Wave's crit chance (0.1% instead of 10%);
     - Combat Mastery;
     - the revelation counting;
     - the missing vessel bonus and grade cap;
     - monk gem values and costs;
     - the rest of WHEEL-RESEARCH 2.10 and 2.12.

     **First show me the list and the build plan:**
     - **How our changes are kept:** diffs against v3.6.1's `server/src`, applied by a build script, each with a
       PATCHES row, like the client's `fixes/*.diff`.
     - **The toolchain:** Visual Studio Build Tools 2022 at `C:\CrystalBuildTools`, from my side project. Use it
       without changing it, and keep all build output inside our repo.
       - It has MSVC 14.44, CMake, Ninja and vcpkg (`VC\vcpkg\vcpkg.exe`), with `Common7\Tools\VsDevCmd.bat` for the
         environment.
       - Canary's build is defined in `server/CMakePresets.json` (the `windows-release` preset) and
         `server/vcpkg.json`.
       - `server/AGENTS.md` is Canary upstream's guide for their own contributors. Its build notes help; its git and
         branch rules are theirs, not ours.
     - **Downloads**, such as the C++ libraries: source, files and size first.
     - **The official `canary.exe`** stays as a backup.
     - **The VPS:** `deploy/linux/install.sh` installs Canary's official Linux release, pinned by sha256, so we need a
       Linux build of ours (for example in WSL with Ubuntu 24.04, or on the VPS). Plan it and add a tracker row.
     - **Canary #4117 and #4118:** upstream already fixed two of the bugs; take their changes where they fit.
     - "No engine C++" still holds for anything that isn't the wheel.
3. **Promotion scrolls.** Nothing drops them until Bakragore's taint exists (D38), so players can only earn level
   points (and the monk quest's 10). Keep it so, or another source? For comparison, RubinOT hands them out through
   its drop and roulette system and event bosses (WHEEL-RESEARCH 1.1). Real Tibia gives The Way of the Monk quest's 10
   points to every vocation, and our server to monks only: that one is a C++ fix under D54.
4. **The temple rule:** real Tibia's (add anywhere; move, remove, switch presets, Gem Atelier and Fragment Workshop
   only in a temple), or any protection zone? Any protection zone is the most requested change, on tibia.com and at
   Gunzodus: some cities have no temple, and people set the wheel once and never touch it again. Note that the
   server's own check (`options`) only knows its temple rule, and doesn't enforce even that.
5. **Presets:** how many (the Standard Client's maximum is still unknown: check it there).
6. **Anything where real Tibia, RubinOT and our server differ.** Show it and recommend.

### Tests
- **A wheel suite of its own**, like the Helper suite (`deploy/ltc/feasibility/helper-run.ps1`): a client timeline
  plus a server helper.
  - The test character's database rows are copied before and put back after.
  - Its gems live in KV, which can't be put back while the server runs, so use a dedicated test character.
  - The server's Lua can read stages and spell grades but can't set points: the client sets them, which is what we
    test (WHEEL-RESEARCH 2.11).

  It checks:
  - the window opens and its numbers match the server;
  - canUse 0 below level 51 or unpromoted, with the right explanation;
  - Apply saves exactly what the client shows (the server's slices equal the client's);
  - a wrong allocation is impossible in the client;
  - add-only outside a temple, full edit in one;
  - presets save, load, import and export;
  - reveal, socket, rotate, lock and dismantle, with gold, gems and fragments taken or given;
  - an upgrade, with its cost, grade and the extra point at grade IV;
  - max health, mana and capacity change as the dedication says;
  - the Cyclopedia's wheel stats;
  - Gift of Life's cooldown shown;
  - **a message right after a 0x5F still arrives**;
  - everything is the same after a reconnect.
- **A layout check of every tab:** no text wider than its box, under another widget or past the window's edge, as
  the Helper suite's `layout_text_fits` does. The build's style guard (`check-styles.ps1`) passes.
- **Compare with the Standard Client:** the same character with the same wheel shows the same totals and perks.
- **The rest still passes:**
  - the feasibility run (42 checks; its "wheel" step now checks the real window);
  - the Helper suite;
  - `p4_android_apk.ps1` (its stub check changes) and `p4_downloads_page`.
- **Pictures** of every tab at 1280x800, 1020x644 and the phone layout.
- **On the Android emulator** (`LunarisPhone`, D53): the wheel by touch, plus the Helper's touch and drag test that is
  still open. Pictures and `adb logcat` with no errors.

## Part 2: the login background (two options)

**The brief** is my words in the intro. All the facts are in `deploy/LOGIN-ART-RESEARCH.md`:
- the safe areas the UI never covers;
- brightness targets for "dark but not too dark";
- a layout that works at every window size;
- how to make the figures recognisable;
- the AI tools and their terms.

**Option A: our own script**, the way the website's art is made.
- **Where:** `tools/moonart`, a new `login.php` and a `render.ps1` step. Reuse its mountains, fog, clouds, rims,
  castle, banner, pines and fireflies, and a larger moon.
- **Who:** the four heroes on the left and the werewolf on the right in front of the moon, drawn as detailed SVG with
  moonlit rims, spell light, fur and cloth.
- **Output:** drawn by headless Edge into `deploy/ltc/client/data/images/background.png` (2560x1440, PNG, about 3 MB
  or less).
- **Check it:**
  - with a preview that shows the UI's rectangles;
  - with `deploy/ltc/login-shot.ps1` at 1020x644, 1280x800, 1920x1080, maximized and the phone layout;
  - against the brightness numbers.

**Option B: AI-generated**, in the style of Tibia's client art (painterly, heroic, warm spell light against cool
moonlight).
- **🛑 Before any outside service:** I approve the tool and each paid run.
  - Canva works now.
  - Figma Weave needs me to link my account.
  - SpriteCook needs my sign-in.
- **Rules:**
  - Only our own pictures as references (Option A's block-in, the website's share picture). Never CipSoft's or
    RubinOT's.
  - Never "Tibia" or an artist's name in the prompt.
- **Finish it locally:** crop to the safe areas, adjust levels to the brightness targets, and optionally put our own
  moon over the AI's.
- **Record it:** a `SOURCES.txt` beside it (tool, model, date, prompt, terms), `LICENSES.txt` and PATCHES.
- **Tell me plainly:** AI-only art can't be copyrighted, so others could reuse it.

**Show me both** at several window sizes and let me choose. "Options" may also mean keeping more than one; ask
whether the client should rotate between them or let players pick.

**Also:**
- Retune the login particles (fireflies or pale mist) if it suits the new art.
- Make the client's window icon and the Android launcher icons from the website's new moon (tracker finding).

## Part 3: the wordmark

- Make "LunarisOT" look as it does on the website:
  - our moon beside it;
  - Uncial Antiqua in #f8f0d8 with the website's soft glow and shadows;
  - a thin gold rule;
  - the tagline in Marcellus SC #f0d68a.
- Render it from the website's own CSS with headless Edge, as a sharp transparent PNG (LOGIN-ART-RESEARCH section 7).
- Fit the logo widget to it (`login-screen-look.diff`).
- Add Marcellus SC to `LICENSES.txt` if the tagline is used.

## Tools on this PC (D53, owner-approved)

- **`deploy/ltc/check-lua.ps1`** (luacheck, `tools\luacheck`): every client build runs it (step 4d), next to the
  style guard (`check-styles.ps1`, step 4c). It stops on a name nothing defines, which is how a function used above
  its later `local function` fails. Run it alone while working.
- **`tools\oxipng\oxipng.exe`:** shrinks PNG art without loss. Use it on the new background and the wheel's art (the
  phone app loads all art into memory).
- **The Android emulator** (`tools\android-sdk`, test phone `LunarisPhone`, Android 14), since I have no Android
  phone. It runs our ARM64 app through the image's translation. Windows Hypervisor Platform is on (2026-10-03:
  `tools\android-sdk\emulator\emulator.exe -accel-check` says WHPX is usable).
  - Start it with `emulator.exe -avd LunarisPhone`, setting `ANDROID_AVD_HOME=tools\android-sdk\avd` and
    `ANDROID_SDK_ROOT=tools\android-sdk`.
  - Then use `tools\android-sdk\platform-tools\adb.exe`:
    - `adb install -r <apk>`, and `adb logcat` for crashes;
    - `adb reverse tcp:8088 tcp:8088`, and the same for 7171, 7172 and 8080: the phone's 127.0.0.1 then reaches this
      PC's servers.
  - Android may refuse plain HTTP to the login server; if it does, report it and recommend a fix.
  - The same adb steps work for a real phone over USB.
- **Already here, not downloaded:** Visual Studio Build Tools 2022 (`C:\CrystalBuildTools`, from my side project),
  for the wheel's engine fixes (D54), after showing me the build plan.
- **AI image tools:** Canva works now. Figma Weave needs me to link my account; SpriteCook needs my sign-in.
- **Missing a tool?** Tell me the source, files and size (official sources only), and I approve before you download.

## Texts to change when the wheel ships

- **`deploy/ltc/build-ltc.ps1`:**
  - `default_info`, the login hint "Wheel of Destiny" (today: "not in the Lunaris Client");
  - step 2 (remove the art and data above).
- **`deploy/ltc/LICENSES.txt`:** the wheel line, and the art lines for any AI picture.
- **`deploy/ltc/ANDROID.md`.**
- **The tests:** `deploy/ltc/feasibility/feasibility.lua` (its wheel step) and `deploy/tests/p4_android_apk.ps1` (its
  stub check).
- **`deploy/CLIENT-PLAN.md`:** rows 77-78, section 4 item 1, section 5.
- **The website's Downloads page** (`website/plugins/lunaris-client/pages/downloads.php` 91 and 98; the website chat
  owns it: message it).
- **"Recommended" on the Downloads page** moves to the Lunaris Client once the wheel and the self-update pass (D31,
  D44). The self-update isn't built yet: ask me.
- **Naming:** the Lunaris Client is "our official client" and CipSoft's 15.11 client is the "Standard Client"
  (memory client-naming).

## Hard rules (as always)

- **Limits:** no engine C++ except the wheel's (D54: with the plan shown to me first), no 15.13+ packets, no .otbm
  edits.
- **🛑 Before downloading anything,** tell me the source, files and size. Keep binaries out of git unless I agree.
- **Accounts:** use the test accounts in `setup/`, and never print passwords (nor list process command lines that hold
  them).
- **Server tests:**
  - Bot tests one per `deploy/tests/run.ps1` call.
  - Never pipe or redirect `run.ps1` or `login-shot.ps1` (use Start-Process with output files: cutting their output
    skips their clean-up).
  - Never start a `run.ps1` while a suite runs.
- **Processes:**
  - Pick our canary.exe by path (`server\canary.exe`; the other canary.exe on this PC is my own project: leave it
    alone).
  - I may be playing on the local server: tell me before restarting it.
- **Builds:**
  - Rebuild my copy `deploy\out\LunarisClient` only when no client of it is running.
  - Build your test client into your own folder (`build-ltc.ps1 -Out <full path>\deploy\out\wheel -SettingsName
    lunarisclient-wheel`).
- **Other chats:** another chat may be working (the website chat). Message it before rebuilding `deploy/out` or
  `website/files`, and when you change files it owns.
- **Commits:** `git commit -F` with a BOM-less UTF-8 message file, staging only your own files.
- **Findings:** anything not fixed on the spot goes into the tracker as a finding.
- **Our own code and art only:**
  - nothing of vBot's, RubinOT's or OTClient's proprietary wheel;
  - no CipSoft art;
  - no "Tibia" in our names.

## At the end

- **Rebuild my copy and the downloads:** the Windows zip and both APKs, with the Android version code +1 (it is 3
  now; read it from the APK as the APK test does). Copy them to `website/files` and run the APK and Downloads page
  tests.
- **If the engine changed:** our `canary.exe` is in place (the official one kept), its diffs and build script are
  committed, and the Linux build for the VPS is planned in a tracker row.
- **Update** the tracker rows (D52, D54, Phase 4, the findings), PATCHES, CLIENT-PLAN, `LICENSES.txt` and memory.
- **Give me a short plain summary:** what is done, what is tested, what is blocked, and my decisions still waiting.
