# Prompt S1b: Antirra Grayhound's sprite (S1 phase 3, from the PixelLab drafts on)

Written 2026-10-07 by the S1 chat (`deploy/quest-chats/S1-BOSS-SPRITES.md`). The owner chose PixelLab for the pixel
drafts, and it was added to Claude Code after the S1 chat started; the desktop app cannot load new tools into a
running chat, so the owner asked for a new chat. This chat takes over S1's phase 3 (steps 2-5) and its end tasks for
phase 3; the S1 chat finishes the records of phases 1-2 and then ends. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: the brief, the concept, the budget and the tool
  exist). Switch to max for one risky step if needed (the model picker keeps the context).
- **Owner:** the approvals at each 🛑 below: the draft to develop, the finished sprite, the card. The PixelLab budget
  is already approved (up to 60 generations). Stay for the first drafts if you want to pick at once.
- **Order:** the drafts and the clean-up are desk work and can start now. Server 1 is busy until about 04:40
  (2026-10-07: C4, quest lane 1, then client chat 2); the in-game check comes after them, with the owner at the PC.
- **The owner is asleep (2026-10-07, about 03:00) and approved in advance:** "you may go with the best recommendation
  i approve in advance". At each 🛑 take the recommended option yourself (memory delegated-decisions), record it in
  the tracker as "to confirm", and show the owner in the morning. **The overnight limit (the safe option):** steps 1
  and 2, the offline checks on the scratch copies, the card's draft, and step 3's changes prepared but not applied.
  Nothing changes in `client\`, in the server's `appearances.dat` or in C3's monster files until the owner has seen
  her; the real install and the in-game check need the owner anyway (the Standard Client login).

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/S1B-ANTIRRA-SPRITE.md in full and follow it exactly: everything below the "---" line is your prompt. You take over S1's phase 3, Antirra Grayhound's sprite, from the S1 chat. Start with its "At the start" section (my open to-dos, ListAgents, the reading list), then make the PixelLab drafts I already approved (up to 60 generations) and work through the steps in order. I'm going to sleep as soon as I start this chat and won't be around to approve anything: I approve in advance. At each 🛑 make your best educated recommendation and go with it, record it as "to confirm" for me to check in the morning, and keep to the file's overnight limit. Quality over speed: she must look like a real Tibia boss while being clearly ours.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), a Tibia 15.11 server (Canary) with its own client
(the Lunaris Client, OTClient 4.1 based; the owner: "our main and most functional client") beside CipSoft's Standard
Client. **This chat gives Antirra Grayhound, the finale boss of "The Almanac of the Dark Orders", her own sprite at
real Tibia boss standard, and puts her into both clients and the game.** The pipeline to do it exists and is tested;
the brief and the concept are approved. Follow `deploy/quest-chats/S1-BOSS-SPRITES.md` (its phase 3, Rules and "At
the end") for everything this file does not change. At every 🛑 ask the owner with AskUserQuestion: the recommended
option first, plain words, pictures where a picture decides.

## At the start

1. Briefly list the owner's open to-dos (memory: owner-reminders).
2. `ListAgents`. The S1 chat may still be open (finishing its records): don't duplicate its work. Read
   `deploy/TEAM-BOARD.md`, add your row "LunarisOT S1b Antirra's sprite", and message the chats your work touches:
   client chat 2 (it owns `deploy/ltc`; `client\assets` feeds every Lunaris Client build), the chats on server 1 before
   any restart, the Astra 04 verify chat before anything in `deploy/login-server-overrides/` (it holds that folder).
3. Check that the PixelLab tools are here (`mcp__pixellab__*`). If not, stop and tell the owner.
4. Read:
   - `deploy/BOSS-SPRITES.md` (all of it: the rules measured from 15.11, the id ranges, the steps, the tool, the
     pitfalls);
   - the brief `deploy/assets/briefs/antirra-grayhound.md` and `deploy/assets/drafts/antirra-grayhound/SOURCES.txt`;
   - `deploy/content-research/S1-boss-research.md` sections 1-3 and 5 (the standard, the lean, both clients);
   - `deploy/quest-chats/S1-BOSS-SPRITES.md` (phase 3, Rules, At the end);
   - memory: MEMORY.md, then ai-art-weave, custom-creature-looks, otclient-ltc, canary-engine-pitfalls,
     lettering-straight-serious, layout-readable-symmetrical, tibiaot-project-basics;
   - `deploy/marketing/PRESENTING-NEW-AREAS.md` (D80: the boss card and the boss shot).

## What exists (2026-10-07)

- **The tool:** `tools/boss-sprites` (41b5e48a, 34dea9f7): build, verify, install, uninstall, recover, render, diff and
  the art helpers (lean, outline, palette, check). Build the exe as `deploy/BOSS-SPRITES.md` section 6 says; run its
  tests after any change; never install a `-test` build outside the scratch copies.
- **Antirra's sources:** the brief, concept 1 and its four views cut at 96 and 60 px
  (`deploy/assets/drafts/antirra-grayhound/cut-*.png`, our own picture: the only references PixelLab may get), the
  moon-mark effect 1000 (`deploy/assets/lunaris/antirra-moon-mark/`, a draft for the owner's approval with the
  finished sprite) (9ed5f8e0).
- **Her ids:** outfit 4000, race 10001 (C3's monster file already uses it), effect 1000.
- **Scratch copies of both clients** with a test build installed: `deploy\out\s1-test\` (the Lunaris Client copy uses
  its own settings name `lunarisclient-s1`; the Standard Client copy is pointed at a stand-in web service on
  127.0.0.1:7392). Helpers in `deploy\out\s1-test\tools\`: `std-start.ps1` (starts the Standard Client copy offline,
  takes a picture of its window, prints its log), `fakeweb\router.php` (the stand-in web service: start it with
  `tools\php\php.exe -S 127.0.0.1:7392 router.php` in that folder; it logs each request's fields with passwords
  masked), `ltc-probe.lua` (the Lunaris Client probe for `deploy\ltc\login-shot.ps1`), `leank.php` (measures the
  lean of real figures through the outfit renderer on port 7390).
- **The owner's decisions so far (2026-10-07):** route: AI drafts plus our scripts; PixelLab Tier 1; downloads: none;
  the Standard Client: a new package plus a login check that stops an outdated Standard Client; the brief: "A, the
  hyaena lich", the brief's own palette ("keep it"), 58-62 px tall on 2 x 2 squares, a moon-sigil mark as her
  signature effect; the Weave concept run (11 credits) and concept 1; PixelLab: "the full draft set", up to 60
  generations.

## Step 1: the pixel drafts (PixelLab)

- Check the balance first; record every run in `SOURCES.txt` (date, tool, settings, the reference used, generations
  before and after). Stay within the 60 approved; anything more is a new quote.
- Only our own pictures as references (the cuts of concept 1); never a game's, a server's or an artist's name in a
  prompt; never CipSoft's sprites as a reference.
- Aim at the brief and the standard (`deploy/BOSS-SPRITES.md` section 1): a 64 x 64 frame filled by a 58-62 px tall
  figure on 2 x 2 squares, 4 directions, a black outline, light from the top left, the brief's palette; a walk of 8
  frames (300 ms) and one standing pose per direction. The brief's standing animation (8 frames at 120 ms) is that one
  pose with the moon glow pulsed by our script, so PixelLab needs no standing animation. Draw her upright: our
  `art lean` gives Tibia's lean afterwards (tall figures: k about 0.35-0.5, judged per direction beside real bosses;
  0.7 made her cut look like a falling plank).
- Save every result in `deploy/assets/drafts/antirra-grayhound/` (keep the working files).
- 🛑 Show the drafts at 1x and 2x beside real bosses (the tool's `render`, or the outfit renderer) and on the binding
  circle's floor; the owner picks one or asks for another round.

## Step 2: clean-up to finished pixel art

- `art lean`, `art palette` (the brief's palette), `art outline`, then fixes frame by frame (scripted and reviewable),
  the standing frames' glow pulse (the brief), `art check` with no warnings that matter.
- The frames into `deploy/assets/lunaris/antirra-grayhound/frames/` (`idle-<n|e|s|w>-<phase>.png`,
  `walk-<n|e|s|w>-<phase>.png`) with `object.json`: `"kind": "outfit"`, `"id": 4000`, `"size": 64`, the durations,
  `"race": {"id": 10001, "name": "Antirra Grayhound", "boss": true}`.
- `boss-sprites build` (0 failed), `render` at 1x and 2x beside the real bosses of the research and in a game-like
  scene on the binding circle's floor, the moon mark too.
- 🛑 The owner approves the finished sprite and the moon mark.

## Step 3: into the game

- Follow `deploy/BOSS-SPRITES.md` section 3, steps 6-9 (announce first; install into `client\` with both server copies,
  `server\data\items\appearances.dat` and `deploy\server-overrides\data\items\appearances.dat`; restart server 1, and
  tell server 2's chat: it shares the folder; commit both server copies with a `deploy/PATCHES.md` row).
- Her monster files are C3's, and C3 is finished: change only her look lines (`lookType = 4000` in
  `monster/quests/almanac/antirra_grayhound.lua` and, if the design wants the same look, `antirras_echo.lua`) and her
  mark (`lib/quests/almanac_fight.lua` sends CONST_ME_ICETORNADO twice and a MORTAREA burst for the Moon's Mark: effect
  1000 replaces the mark's effect, the burst stays), both datapack copies, with a test and the Almanac regression
  (`deploy/tests/quest-regression.ps1 -Only al`); record what changed for C3's playtest.
- **The check in both clients:** her look in all 4 directions, the Bosstiary card (name and sprite, not blank), the
  mark, no crash, nothing else changed (`boss-sprites diff`), `verify -installed client`, and the server log clean.
  The Lunaris Client: through client chat 2's build (`build-ltc.ps1` copies `client\assets`). The Standard Client:
  the owner logs in once (only the owner types into CipSoft's client).
- **The Standard Client's login check** (the owner's route): first learn what the Standard Client sends at login (the
  stand-in web service logs the fields: the owner types any login into the scratch copy), then send the Astra 04
  verify chat (or whoever holds `deploy/login-server-overrides/`) the exact proposal: the field, the expected value
  (from the installed package's `assets.json.sha256`), the message an outdated client gets, the test. S1 told that
  chat it would come; don't edit their folder while they hold it.
- **The packaging point** (S1 sent it to client chat 2 on 2026-10-07): the client folder now also holds files players
  don't need (CipSoft's base appearances and staticdata, the `lunaris-*` files). Check that the Lunaris Client build
  and the Standard Client package leave them out before anything ships.

## Step 4: her card and shot (D80)

The boss card in CipSoft's card format (her name in our straight, serious lettering) and the staged boss shot for W1,
or the exact files C3 and W1 need for them.

## At the end

- The tracker (`deploy/LAUNCH-PLAN.md`): the pipeline row's phase 3 part done (with commits), D numbers for the
  owner's phase 3 decisions (the draft, the finished sprite), findings; C3's handover (what changed in her files, what
  to retest); W1's (the card, the shot); a session-log row. Take numbers right before staging and run
  `tools\php\php.exe tools\records-check.php` before and after.
- `deploy/quest-chats/README.md`: S1's status (phase 3 done).
- Memory: custom-creature-looks updated with Antirra's look; the pipeline reference memory if the S1 chat has not
  written it.
- A short summary in plain words, with the finished sprite and the card attached; stop the outfit renderer (port
  7390) if no chat uses it; move your board row to "Finished".
