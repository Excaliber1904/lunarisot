# Prompt E: Prey and the Store as CipSoft draws them, and three small client points

Written 2026-10-15 by chat D at its end (CLAUDE.md section 2, owner D103). Chat D did D1, D3 and the first window of D2,
the Exaltation Forge (55222982, PATCHES "The Exaltation Forge as CipSoft draws it", lesson L81). The owner's D112 order
for D2 was the Forge, then Prey, then the Store; this chat does the other two with the method the Forge established, and
three small client points chat D recorded. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **high** effort. Two OTUI windows rebuilt to CipSoft's measure (careful picture work,
  no money, items or accounts), suites' layout checks, three small client fixes.
- **Order:** any time; beside other chats (only `game_prey`, `game_store`, `data/styles/10-buttons.otui` and new fix
  diffs). If the owner says yes to Hunting Tasks (prompt F), run F first or agree with F who owns `game_prey`: F adds a
  tab to the same window.
- **Owner:** not needed at the start (the pictures exist); at the end to look at both windows.
- **Estimated work:** about 8-10 h (Prey 4-5 h, the Store 3-4 h, the small points 1 h).

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/E-CLIENT-PREY-STORE-LOOK.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section, then do parts E1 to E3 in order. Measure every part on CipSoft's pictures (never by eye), run each window's own suite with real numbers before its commit (lesson L81), prove each bug with a test that fails on the old build, commit each window with its test before the next, and book your server windows by message. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, client 15.11.
The **Lunaris Client** is the one client we ship and fix (owner D104): OTClient Redemption 4.1 built by
`deploy/ltc/build-ltc.ps1` (upstream zips, `deploy/ltc/upstream/*.diff`, our `deploy/ltc/fixes/*.diff` in name order,
the overlay `deploy/ltc/client/`, our exe `C:\ltcb\bin` with C++ fixes `deploy/ltc/cxx/c1-c15`). CipSoft's **Standard
Client** is the reference for looks. Beta Sat 14 Nov, launch Sat 12 Dec 2026. The rules for every chat are in
`CLAUDE.md`: read it first and follow it. At every 🛑 ask the owner with AskUserQuestion: recommended option first.

This chat:

- **E1.** The Prey window as CipSoft draws it (D2, the owner's D112).
- **E2.** The Store as CipSoft draws it (D2).
- **E3.** Three small client points (chat D's findings (2), (4), (7)).

## At the start

1. Title your session "LunarisOT E: Prey and the Store". Read out the owner's open to-dos briefly (`deploy/LAUNCH-PLAN.md`
   "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, add your row (files: `game_prey`, `game_store` through new fix diffs,
   `data/styles/10-buttons.otui` through a new diff, the spells' ids (E3), `deploy/ltc/lookcheck/` (your probes),
   the suites you add checks to; uses: a server window for each suite run, agreed by message), and message the busy
   chats whose areas touch yours.
3. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md`, then **L81** (a window that matched offline broke in the real
     window), L76, L50, L58;
   - memory `otclient-ltc` (whole; its last two notes are chat D's: the HTML engine's traps, the 9-slice rule for
     CipSoft's grey art, the probe's limits), `tibiaot-project-basics`, `chat-prompt-kickoff`, `client-naming`;
   - `deploy/PATCHES.md` "The Exaltation Forge as CipSoft draws it" (the method, the numbers, the differences left)
     and "The Reward Wall as CipSoft draws it";
   - `deploy/ltc/lookcheck/README.md` (the probe runner, `-Step`, `edges.ps1`, `edgediff.ps1`, `grid.ps1`, `diffmap.ps1`
     heat maps, `textbox.ps1`, `textcolor.ps1`);
   - `deploy/ltc/feasibility/forge_suite.lua` `checkCip` (CipSoft's places held in a suite within 1 px).
4. The owner's pictures (git-ignored, taken 2026-10-15 in the Standard Client on our server, a character away from
   everything, no gold): `deploy\out\playtest-b\std-d2\prey-00.png` (Prey Creatures, two slots choosing, one locked),
   `prey-01..03` (hovers: a creature, the reroll, the unlock), `prey-04-tasks.png` and `-05`, `-06` (the Hunting Tasks
   tab and its hovers), `store-00.png` (the home page), `-01` (a hovered offer), `-02-boosts`, `-03-consumables`,
   `-04` (hovered), `-05-after-press`, and `button-pressed-history.png` (a pressed button's words). The pictures are
   2560 x 1369.

## E1. Prey (the Prey Creatures tab)

What chat D measured (2026-10-15; check it again before you build on it):

- **CipSoft's window** in `prey-00.png`: 698 x 563 with its top left at 931,403 (calibrated the way the Forge's 500 x 436
  at 1030,466 reads: the frame's light line is the window's first column). Its title "Prey". Under the title a tab bar
  16,29 to 681,65: two tabs about 331 wide, "Prey Creatures" (an icon at the left) and "Hunting Tasks" (an icon), the
  open one pressed. Three slot panels 217 wide, 8 apart (16, 240, 464), from 70 to about 399; in a choosing slot the
  title "Select your prey creature", a 3 x 3 creature grid in a box 23,92 to 226,296, under it three boxes (the list
  reroll card with "Free", the wildcard card, an empty round button) and their prices ("1,200" struck through, "0" and
  a coin; "5" and a wildcard). The locked slot: "Locked", the card with a question mark, the banner with stars, a bar,
  one blue button "Unlock permanently". The description box 16,404 to 681,505; a line across at 516/517; the footer at
  527: gold 16..145, wildcards 151..202, a Store button, Close 639..681. `edges.ps1 -Image prey-00.png -X 931 -Y 403
  -W 698 -H 563` lists the rest.
- **Ours** (`rwprobe-run.ps1 -Probe pyprobe -Tag e1-prey` on a scratch build; `pyprobe` opens the window offline in the
  picture's state): 688 x 520, title "Preys", no tab bar, slots 210 x 320 at 20,30, the titles "Select monster", the
  locked slot with a second button "Unlock temporarily", the reroll's price "Free". It is an OTUI window
  (`modules/game_prey/prey.otui`, 844 lines, `prey.lua`): OTUI anchors and sizes, not the HTML engine's traps.
- **Hunting Tasks:** OTClient 4.1 reads the server's hunting-task messages and drops them (`parseTaskHuntingData` in
  `src/client/protocolgameparse.cpp`), and has no sender for the server's 0xBA; our server has hunting tasks on. Prompt F
  builds the tab if the owner says yes (tracker, chat D's finding (10)). Until then: draw CipSoft's tab bar with
  "Prey Creatures" open; the "Hunting Tasks" tab as the owner decided in F's question (if F has not run: shown, with a
  tooltip saying the Lunaris Client does not have it yet, recorded "to confirm").

Do:

1. Rebuild the window to CipSoft's measure: size, title, tab bar, slots, every box, the words ("Select your prey
   creature", CipSoft's words on hover: read them in `client\bin\client.en.qm`, chat D's reader is in memory
   `otclient-ltc`), the locked slot's one button (find what "Unlock temporarily" sends and whether CipSoft has it at
   all; a 🛑 before removing a working purchase), the prices as CipSoft shows them (a struck-through old price), the
   footer. CipSoft's pictures where OTClient lacks them, unpacked at each build (`build-ltc.ps1` step 5c, D112).
2. Heat maps and edge maps at each step (`diffmap.ps1 -Step`, `edgediff.ps1`), until what differs is item art, the
   font (OTClient's bitmap font has no kerning: chat D's finding (9)) or a recorded reason.
3. The probe in two states at least (the picture's, and other numbers set after the window is open: L81), and the
   window at 1020 x 644.
4. **A suite check:** there is no Prey suite yet (`feasibility.lua` only opens the window). Add one the way
   `forge_suite.lua` does (`checkLayout` text checks and a `checkCip` of CipSoft's places within 1 px) to the runner
   that logs a character in (`deep-run.ps1`, or a small `prey-run.ps1` with a test character of its own, as
   `forge-run.ps1` uses Forge Tester; the server half gives it a known prey state). It fails on the build before your
   fix and passes on the new one. A PATCHES row with the numbers and every difference left (as the Forge's).

## E2. The Store

The same method on `modules/game_store` (OTUI: `game_store.otui`, `game_store.lua`, `style/`; the deep run touches it:
`deep_test/deep_game.lua`). CipSoft's pictures: `store-00` (home), `-02` (Boosts), `-03` (Consumables), `-01`, `-04`
(hovers), `-05` (after a press). Measure the window, its category list, the offer boxes, the banner, the coins, the
buttons; CipSoft's words from `client.en.qm`. A layout check in the deep run (or a store runner) that fails before and
passes after. Prices and what an offer gives are the server's (do not change them: report a difference as a finding).

## E3. Three small points (chat D's findings, tracker "Findings (D: CipSoft's look)")

- **(7) A pressed button's words:** CipSoft's move 1 px right and 1 px down from the button's own place
  (`std-d2/button-pressed-history.png`; measure it again); ours move right only (`Button` `$pressed`/`$on`/`$checked`
  `text-offset: 1 1` against the base's `0 1`). Set `1 2`, with a check in `rewardwall_test.lua` (it presses History)
  that fails before.
- **(2) Mud Attack and Magic Patch share the spell id 174** (TibiaWiki: Mud Attack 172): the server's and the client's
  list's ids together, as f005de03 did for the lesser spells (`spells-test.ps1` extended). A datapack change: both
  copies (L12), and the spell regression the quest lanes use if one casts it.
- **(4) The real mouse cursor over a test client moves its hover:** park the cursor in a screen corner at the start of
  every runner that uses `real-input.ps1`, and put it back at the end.

## Testing and the definition of done

- Every fix has a test that fails on the old build (old builds into a scratch `-Out`, never `deploy\out\LunarisClient`;
  L58) and passes on the new one, in a runner in the same commit; the window's own suite run with real numbers before
  the commit (L81). The build's guards pass (`check-styles.ps1`, `check-lua.ps1`); Canary's log of each server window
  is clean from your start mark (L06).
- Your own diff read line by line (CLAUDE.md 5).
- At the end: rebuild the owner's copy (`deploy\out\LunarisClient`, `-Exe C:\ltcb\bin\otclient_gl_x64.exe`; no `-Out`),
  copy its zip and `.sha256` into `website\files\` (the Downloads), and rebuild the test builds the suites use
  (`deploy\out\forge`, `rewardwall` with `-LoginUrl http://127.0.0.1:8188/login`, `helper2`, `wheel`), from your last
  commit; then show the owner each window beside CipSoft's.
- Records: PATCHES rows; the tracker (your Phase 4 row, chat D's findings marked fixed where they are, your own
  findings), an Owner to-do with what to look at, a lesson if something got through, `tools\php\php.exe
  tools\records-check.php` before and after, the session log, your board row to "Finished", and the next chats.

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings (B: Helper and Reward Wall)` (4): the other CipSoft-modelled windows were never compared with CipSoft's pictures (Medium).
- `Findings (D: CipSoft's look)` (5): a stray carriage-return byte in a PATCHES row (Low).
- `Findings (S2 Phase Regalia art, 2026-10-07: its adversarial review of step 1)` (7): `client\assets` keeps base appearances; two tools read the first file found (Low).
