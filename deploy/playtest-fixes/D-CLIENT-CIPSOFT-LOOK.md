# Prompt D: the Lunaris Client's windows as CipSoft draws them, and the Reward Wall's missed day

Written 2026-10-15 by playtest chat B at its end (CLAUDE.md section 2, owner D103), from its findings: the tracker's
Phase 4 row "Findings (B: Helper and Reward Wall)" (1)-(5) and lesson L76. The owner's playtest of 2026-10-14 found the
Reward Wall "still doesn't look like real tibia"; B3 rebuilt it to CipSoft's measure (3ef3865e, c0d84c52) and found
that no other window modelled on CipSoft's was ever compared with CipSoft's. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **high** effort. A client C++ change (a packet's byte kept and handed to Lua), a small
  datapack change (the state the server sends), and many careful picture comparisons; no money, items or accounts.
- **Order:** after playtest chat A ends or beside it (A works on NPC texts and the Quest Log: other files). It needs
  server 2 for a few short Reward Wall runs, agreed with the chat that holds server 2 (engine chat M on 2026-10-15).
- **Owner:** at the start for about 15 minutes: one round of questions, then pictures from the Standard Client on our
  server (the windows of part D2). Again at the end to look at the new client.
- **Estimated work:** about 8-12 h (D1 2-3 h, D2 5-8 h, D3 1 h).

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/D-CLIENT-CIPSOFT-LOOK.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the reading list, my questions in one round, then the Standard Client pictures while I'm here), then do parts D1 to D3 in order. Check every mapped fact against the code before you build on it, prove each bug with a test that fails on the old build, commit each fix with its test before the next, and book your server windows by message. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, client 15.11.
The **Lunaris Client** is the one client we ship and fix (owner D104): OTClient Redemption 4.1 built by
`deploy/ltc/build-ltc.ps1` from the upstream zips, `deploy/ltc/upstream/*.diff`, our `deploy/ltc/fixes/*.diff`, the
overlay `deploy/ltc/client/` and our own exe (`deploy/ltc/build-otc.ps1`, C++ fixes `deploy/ltc/cxx/c1-c14`). CipSoft's
**Standard Client** stays on this PC as the reference for looks and behaviour. Beta Sat 14 Nov, launch Sat 12 Dec 2026.
The rules for every chat are in `CLAUDE.md`: read it first and follow it. At every 🛑 ask the owner with
AskUserQuestion: recommended option first, plain words.

This chat:

- **D1.** The Reward Wall says what CipSoft's says after a missed day (finding (1)).
- **D2.** The other windows modelled on CipSoft's look like CipSoft's (finding (4)), with B3's method.
- **D3.** Three small client points (findings (2), (3), (5)).

## At the start

1. Title your session "LunarisOT D: CipSoft's look". Read out the owner's open to-dos briefly (`deploy/LAUNCH-PLAN.md`
   "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, add your row (files: the client modules of D2's windows and new fix diffs
   after the ones there, `deploy/ltc/cxx/` a new c15, `server/data/modules/scripts/daily_reward/daily_reward.lua` with
   its `deploy/server-overrides` copy, `deploy/ltc/feasibility/rewardwall_test/`, `deploy/tests/rw_wall_scene.lua`,
   `deploy/ltc/lookcheck/`; uses: server 2 for `rewardwall-run.ps1`, the exe build `C:\ltcb` (announce it: every
   chat's test clients copy that exe)), and message the busy chats whose areas touch yours.
3. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md`, then L76 (judged by our own words, never against the reference),
     L50 (a box measured with every text it can show), L58, L18;
   - memory `otclient-ltc` (whole: builds, fixes, C++ fixes, the HTML engine's traps, the Reward Wall note),
     `tibiaot-project-basics` (the PowerShell traps), `layout-readable-symmetrical`, `chat-prompt-kickoff`,
     `client-naming`;
   - `deploy/QUALITY-STANDARDS.md` 3.9; `deploy/PATCHES.md` "The Reward Wall as CipSoft draws it" (the method, the
     numbers, the differences left) and the c14 row (a client C++ fix with its test);
   - `deploy/ltc/lookcheck/README.md`: the probe and the comparison tools B3 used.
4. **🛑 One round of questions:**
   - **D1:** show CipSoft's two lines and the joker line exactly as CipSoft's client does (recommended), after
     checking what the byte means (below).
   - **D2:** which windows first. Recommended order: the Forge, Prey, the Store, the Cyclopedia, the Bosstiary and
     Bestiary, the Imbuing window; pixel for pixel where OTClient can, as B3 (the owner chose that for the Reward Wall);
     CipSoft's own pictures where OTClient lacks them, unpacked at each build like the wheel's and the Reward Wall's
     (D56, D111), only with the owner's yes per window.
   - **D3 (5):** move every button's words 1 px up to CipSoft's place (it changes every button in the client), or
     leave it.
5. **While the owner is here:** ask for a picture of each D2 window in the Standard Client on our server (nothing
   hovered, then one hovered state each), saved into `deploy\out\playtest-b\` (git-ignored), named by window.

## D1. The Reward Wall after a missed day (finding (1))

What playtest chat B found (2026-10-15, read in the code):

- The datapack sends a fixed 2 in the Reward Wall packet's byte after "taken = 0"
  (`daily_reward.lua` `Player.sendOpenRewardWall`, the `else` branch: `msg:addByte(0)`, `msg:addByte(2)`).
- OTClient's `ProtocolGame::parseOpenRewardWall` (`src/client/protocolgameparse.cpp`) reads it as "Unknown" and drops
  it; `g_game.onOpenRewardWall` never gets it.
- OTClient's own Lua had the texts for its states, commented out (`game_rewardwall.lua`,
  `onDailyRewardCollectionState`: "You did not claim your daily reward in time. If you don't claim your reward now,
  your streak will be reset."). The owner's picture of CipSoft's client shows those two lines under the bonuses (red
  "streak will be reset"), and the time-left hover adds "To prevent a reset of your reward streak, 1 Daily Reward
  Joker will be used." (`deploy\out\playtest-b\grab-std-rewardwall*.png`).
- Find what the byte's values mean (the protocol's sources: free ones only, never Firecrawl or other paid tools;
  OTClient's and Canary's history, TibiaWiki's "Daily Reward System") before you build on it.
- Then: the datapack sends the real state (`DailyReward.missedCycles` and the joker count are there); a client C++
  fix (c15, `make-cxx-fix.ps1`) keeps the byte and passes it to Lua as one more argument; `game_rewardwall.lua` shows
  CipSoft's lines and the joker line from it (a new fix diff after `rewardwall2-look.diff`).
- Test: `rw_wall_scene.lua` gets a missed-day state; `rewardwall_test.lua` checks the lines' words and places against
  CipSoft's picture (the status lines' letters from y 124 and 137, `rewardwall2-look.diff` placed them already);
  the old exe and the old datapack each fail it. The datapack change goes into both copies (L12).

## D2. The other windows as CipSoft draws them (finding (4))

- For each window, B3's method (`deploy/ltc/lookcheck/README.md`): a probe mod that opens it offline with made-up
  data, pictures at 1280 x 800 and 1020 x 644, the parts' places from the log, then CipSoft's picture beside ours, the
  heat map, and text boxes and colours measured. Every number goes into that window's suite as a layout check within
  1 px (B3's `checkLayout` in `rewardwall_test.lua` is the pattern), proven to fail on the old build.
- B3's traps (memory `otclient-ltc`): a positive `left` or `top` of an absolute HTML part is applied twice; OTUI's
  MiniPanel padding beats CSS; an HTML `<button>` sizes to its text (the OTUI `<Button>` tag with a fixed width does
  not); a widget's own text wraps at its width less its text offset, never its padding; a `title` attribute sets
  #c0c0c0; a window's `color` reaches its children after the load; box layouts centre the other axis; many CipSoft
  pictures are in OTClient's art already, byte for byte (check by hash first: `standard-client-resources\15.11` and
  `client\bin\graphics_resources.rcc` through `deploy/ltc/wheelart/cip-icons.php`).
- List every difference you leave, with its reason, in the window's PATCHES row (as B3's row does).

## D3. Three small points

- **(2)** OTClient's own spell list (`modules/gamelib/spells.lua`) lacks Lesser Ethereal Spear and Lesser Front Sweep
  (the Helper has their icons 159 and 160 itself since B1): find every window that reads that list (the action bar's
  spell choice, the spell list) and add them where they are missing.
- **(3)** OTClient's HTML engine applies a positive `left` or `top` of an absolute part twice: find the cause in
  `src/framework/html/` and the UI layout code; fix it in C++ only if a window needs it (D65), else record it
  upstream-ready (memory `upstream-github-posting` says how a report is posted: the owner's yes first).
- **(5)** The owner's answer from step 4: if yes, the client-wide `Button` style's `text-offset` (and its pressed
  states) to CipSoft's place, with a layout check in one suite; every window with buttons looked at once.

## Testing and the definition of done

- Every fix has a test that fails on the old build (old builds into a scratch `-Out`, never `deploy\out\LunarisClient`;
  L58) and passes on the new one, in a runner in the same commit. Never start a test twice on one scratch folder.
- The suites you touch pass; the build's own guards pass (`check-styles.ps1`, `check-lua.ps1`, the overlay's name
  check); the Canary log of each server window is clean from your start mark (L06).
- A C++ change: the c13/c14 way (rollback copy of `C:\ltcb\bin`, a PATCHES row, the old exe failing the test).
- Your own diff read line by line (CLAUDE.md 5).
- At the end: rebuild the owner's copy (`deploy\out\LunarisClient`, `-Exe C:\ltcb\bin\otclient_gl_x64.exe`) and the
  Downloads zip (`website\files\`), and the test builds the suites use, from your last commit; then show the owner
  each window beside CipSoft's.
- Records: PATCHES rows; the tracker (your chat's Phase 4 row, findings (1)-(5) of "Findings (B: Helper and Reward
  Wall)" marked fixed where they are, your own findings), an Owner to-do with what to look at, a lesson if something
  got through, `tools\php\php.exe tools\records-check.php` before and after, the session log, your board row to
  "Finished", and the next chats (CLAUDE.md section 2).
