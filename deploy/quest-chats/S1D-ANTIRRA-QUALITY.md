# Prompt S1d: Antirra Grayhound's sprite to CipSoft's quality

Written 2026-10-07 by the S1b chat at the owner's request, after the owner looked at S1b's finished sprite: "Antirras
outline looks more pixelated that other regular sprites in the game, makes her look low quality. I would like to see
some enhancements to meet a higher standard of quality." Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort: open research (how CipSoft's sprites are built, measured), then a
  route chosen with the owner, then careful pixel work.
- **Owner:** three short approvals (each 🛑 below): the route after the study, a new PixelLab budget if the route needs
  more than the 25 generations left of S1b's 60 (quote first), the enhanced sprite. Stay for the first 🛑 if you can:
  it decides how she is remade.
- **Order:** desk work first (study, tools, drafts, clean-up). Beside it, the chat S1c
  (`deploy/quest-chats/S1C-ANTIRRA-INTO-GAME.md`, started the morning of 2026-10-07 with the owner at the PC) reviewed
  S1b's sprite with the owner. **The owner's answers there** (2026-10-07, about 08:50-08:58, relayed by S1c, which
  records them in the tracker's D-S1 row; check it there):
  - D-S1.9 to D-S1.11: "OK as she is". Her slim, tall build is kept: don't bulk her up.
  - D-S1.12 (the Moon's Mark) and D-S1.13 (the card): "Both OK".
  - **"Wait for S1d's frames":** nothing is installed today, so this chat's phase 3 is her first install.
  - The east side's light (lit from the right): "Leave it to S1d", so it is in this chat's scope.
  - The card and the staged boss shot go to W1 after this chat's frames.

  The Standard Client login is always the owner's.
- **Estimated work:** 8-14 h (study 3-4 h, enhancement 4-8 h, reviews and records 1-2 h).

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/S1D-ANTIRRA-QUALITY.md in full and follow it exactly: everything below the "---" line is your prompt. Antirra Grayhound's sprite exists but looks lower quality than CipSoft's own sprites (her outline looks more pixelated). Start with its "At the start" section (my open to-dos, ListAgents, the reading list), then do the quality study and show me the findings and the routes at the first 🛑. Quality over speed: she must look like she was drawn by the game's own artists, while staying our design.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), a Tibia 15.11 server (Canary) with its own client
(the Lunaris Client, OTClient 4.1 based) beside CipSoft's Standard Client. **This chat brings Antirra Grayhound's
sprite (outfit 4000, the finale boss of "The Almanac of the Dark Orders") up to the quality of CipSoft's own boss
sprites.** Her design stays: the approved brief and concept (a hyena-skull lich priestess, ash-grey mane, oxblood robe
with bronze, a staff with a moon mirror). What changes is how well she is drawn.

The owner's words:

- 2026-10-07, after seeing her: "Antirras outline looks more pixelated that other regular sprites in the game, makes
  her look low quality. I would like to see some enhancements to meet a higher standard of quality."
- 2026-10-07, before: "Let's make sure we have good high quality working sprites please. Make sure they meet the tibia
  boss standard. They should be a natural fit in the game."
- The S1 brief: "she must look like a real Tibia boss while being clearly ours."

At every 🛑 ask the owner with AskUserQuestion: the recommended option first, plain words, pictures where a picture
decides (side by side with real bosses, at 1x and 2x).

## At the start

1. Briefly list the owner's open to-dos (memory: owner-reminders).
2. `ListAgents`. Read `deploy/TEAM-BOARD.md`. Add your row "LunarisOT S1d Antirra quality": the files you will change,
   the outfit renderer on port 7390, and any client window you will open. Message the chats your work touches:
   - **the S1c chat ("LunarisOT S1c Antirra into the game")** first, if it is open: it holds S1's scratch client
     copies (`deploy\out\s1-test\`), S1b's scratch folders (`deploy\out\s1b\`, `deploy\out\boss-sprites\`), the outfit
     renderer on port 7390, the install into `client\` and the server, and the records D-S1.9 to D-S1.13. Agree in
     writing who uses what and when; two chats never install into `client\` or use the scratch copies at once. Ask
     whether her current frames are installed (then your phase 3 is a re-install) and what the owner said at its
     review;
   - the client chats before any client window opens: their real-input tests take focus;
   - quest lane 1 (P0-D, server 1) only when the owner is ready for her install.
3. Check that the PixelLab tools are here (`mcp__pixellab__*`), and check the balance. The account is shared with Codex:
   count your own runs, not the balance.
4. Read:
   - `deploy/BOSS-SPRITES.md` (all of it; section 7 has what S1b learned: the base on her own square, one lean,
     16-frame walks, the outline steps, the palette guard, the art review);
   - `deploy/quest-chats/S1B-ANTIRRA-SPRITE.md`, `deploy/quest-chats/S1B-STEP3.md`;
   - `deploy/assets/drafts/antirra-grayhound/SOURCES.txt` (every draft and run so far) and `make_frames.php` (the
     current clean-up: alignment, palette lock, the lean, the outline, placement, the glow pulse, the ears);
   - the brief `deploy/assets/briefs/antirra-grayhound.md`, concept 1 `deploy/assets/drafts/antirra-grayhound/concept-1.png`;
   - `deploy/content-research/S1-boss-research.md` sections 1-3 (the measured standard, the projection);
   - `deploy/LESSONS.md`: the index, and L37 (the first set passed our checks and still failed an art review);
   - the tracker `deploy/LAUNCH-PLAN.md`: the D-S1 row (D-S1.9 to D-S1.13 wait for the owner), the rows "Findings (S1b
     Antirra's sprite)" and "Custom boss sprites pipeline";
   - memory: MEMORY.md, then boss-sprites-pipeline, custom-creature-looks, pixellab-codex, ai-art-weave,
     no-implicit-downloads, use-existing-resources, offer-ways-not-limits, tibiaot-project-basics.
5. Look at her yourself before anything else: `deploy/out/s1b/antirra-final-lineup-2x.png` and `-1x.png`,
   `deploy/out/s1b/outline-compare-4x.png` (her front beside the lich, Megalomania, Vladrukh and Feroxa at 4x),
   `deploy/out/s1b/antirra-final-close-5x.png`.

## What exists (2026-10-07)

- **Her sprite** (S1b, 84e1bd89; not installed): `deploy/assets/lunaris/antirra-grayhound/frames/` (64 frames: 8
  standing frames with the moon glow pulsed at 120 ms, 8 walking at 300 ms, 4 directions), `object.json` (outfit 4000,
  race 10001 "Antirra Grayhound", boss). The drafts and their runs: `deploy/assets/drafts/antirra-grayhound/`.
- **Her Moon's Mark** (effect 1000, 12 frames, redrawn after S1b's review): `deploy/assets/lunaris/antirra-moon-mark/`
  (`make.php` draws it). **Her card's draft:** `deploy/marketing/cards/antirra-grayhound/` (`make-card.ps1`).
- **The tool:** `tools/boss-sprites` (build, verify, install, uninstall, recover, diff, render, art lean/outline/
  palette/check). Since 35f593b9, `art check` also warns about the base, mass and walk steps (L37). Build it as
  `deploy/BOSS-SPRITES.md` section 6 says. After any change to it: `go test ./...` and
  `tools\php\php.exe tools\boss-sprites\mutation-check.php` (50 of 50 on 2026-10-07).
- **S1b's study scripts** (scratch, `deploy/out/s1b/`, not in git; move what you keep into the tool or `tools/`):
  - `quality.php`: the quality metrics below, for our frames or real outfits;
  - `compare.php`: side by side at a whole-number zoom;
  - `lineup.php`: a game-like line-up on the binding circle's floor;
  - `realbox.php`, `base.php`, `stepdiff.php`, `lightdir.php`, `glowmap.php`, `charmap.php`, `leanprev.php`;
  - `fetch.ps1`, `fetchurl.ps1`, `fromzip.ps1`: PixelLab downloads without large base64 (PixelLab's own links: see
    BOSS-SPRITES.md section 7).
- **The outfit renderer** (`tools\npc-audit-bin\outfitserver.exe`, port 7390, S1's): it renders CipSoft's 15.11 sprites
  for measuring and comparing only. Stop it at your end if no chat uses it.
- **Scratch copies of both clients** with her build installed: `deploy\out\s1-test\` (S1's helpers in its `tools\`).

## What S1b measured (2026-10-07, `quality.php`, standing frame, facing south unless noted)

| Measure | Antirra S / E / N / W | Real sprites |
|---|---|---|
| Ragged silhouette: 1-px back-and-forth steps in the outline, per step | **17.2 / 9.8 / 16.7 / 8.0%** | 0-14%, mostly 4-10% (lich 10.0, Megalomania 10.0, Vladrukh 5.8, Goshnar's Cruelty 4.3, werelion 0.0) |
| Local contrast: mean brightness difference between neighbours | **47.9 / 41.5 / 33.2 / 40.6** | lich 62-64, Megalomania 55, Cruelty 52, werelion 53 (Vladrukh 35, Feroxa 38) |
| Single-pixel specks (a pixel unlike all its neighbours) | **35.4%** (front), 24-28% (others) | lich 28.6, Megalomania 26.9, Cruelty 19.0 (Feroxa 43.7 and The Pale Count 42.1: older, rendered sprites) |
| Mean same-colour cluster size | 1.8 / 2.2 / 2.3 / 2.3 | 1.6-2.5 |
| Doubled outline (2 x 2 black corners) | 0-1.6% | 0% |
| Colours per frame | 27-38 | 20-60 for drawn bosses (the lich 36, Megalomania 47) |

**S1b's reading (hypotheses for you to test, not settled facts):**

1. **The lean is applied after drawing.** `art lean` shears finished pixel art (each row shifted by
   `round(k * height)`), so every clean vertical line becomes an irregular staircase with 1-px jogs every 2-3 rows. The
   ragged silhouette (17% on the front and back) and the jagged inner lines come from that. CipSoft's figures are
   drawn in the projection: their folds, staffs and edges run along the slant as clean lines.
2. **The AI drafts are noisy and soft:** single-pixel specks and close values (contrast 33-48 against the lich's 62),
   so at 1x she reads blurred next to crisp sprites. The palette lock to the brief's ramps kept the values close.
3. **Thin features:** 1-px mane spikes, claws and staff each get their own outline, which adds black noise around the
   silhouette.
4. **The outline is plain near-black everywhere** (`make_frames.php` blackens newly exposed pixels, then adds black
   outside every light edge). Check how CipSoft colours, thickens or breaks its outline on hair, cloth, bone and glow.

## Phase 1: the quality study (measure first, nothing changed yet)

a. **A reference set of real sprites, measured:**
   - at least 20 outfits, chosen from the renderer: tall robed and humanoid bosses first (the lich,
     Megalomania, the vampire lords, The Pale Count, the necromancers, Count Vlarkorth's and Sir Leonard's looks), then
     recent CipSoft work (Goshnar's set, Bakragore, Vladrukh, Rotrender) and her relatives (werehyaena, werelion,
     Feroxa);
   - every direction, the standing frame and the walk;
   - S1b's metrics, plus what you need to explain the gap: line regularity (the run lengths of each edge's steps:
     clean pixel lines step in even or slowly changing runs such as 3-3-2-2-1); the outline's colours and thickness on
     each material; inner lines; anti-aliasing pixels at the edges; the number of values per material and the gap
     between them; where the highlights sit; how thin parts are drawn (the narrowest width); how cloth and hair are
     drawn along the slant.
b. **The same for Antirra:** every direction and phase, and the same numbers for her drafts before the lean (does the
   lean cause the raggedness, or was it already in the drafts?).
c. **A repeatable measure:** move the metrics that decide quality into the tool (`boss-sprites art check` or a new
   `art quality`) with tests and mutation entries, so the next boss is measured the same way (CLAUDE.md section 6: the
   strongest prevention is a check). Thresholds come from the reference set, not from Antirra.
d. **The routes, each tried on one frame (her front standing frame) before any full set:**
   1. **Draw in the projection instead of shearing finished pixels.** For example: shear a larger, smooth source (the
      concept's view, or a 2-4x draft) and only then turn it into pixel art at 64 x 64 (PixelLab `image_to_pixelart`,
      pixflux or pixen with an init image), so pixels are placed along the slant. Or test PixelLab's `oblique` view
      (standard mode, 4 directions, 1 generation: its projection was not documented on 2026-10-07).
   2. **A scripted pixel-art clean-up on the current frames:** even out the stair-step runs, remove specks and orphan
      pixels, widen 1-px features to 2 px or drop them, raise the contrast with clearer ramps (hue-shifted shadows and
      highlights), and a selective outline (a darker shade of the neighbouring colour where CipSoft does that). Every
      step scripted and reviewable.
   3. **PixelLab's own clean-up and editing tools:** `pixelart_workbench` (free: `lint`, `score`, `repair`,
      `clean-lines`, `selout`, `shade`), `correct_pixelart` (0.1 generation a call), `edit_image` / `inpaint_image`
      (20-40 generations), `create_image_pro` (20-40 generations for up to 16 candidates at 85 px or less). Ask
      `search_help` how each works first.
   4. **Hand finishing** of the frames that decide the look (the standing frames; the walks may follow by script). A
      pixel editor such as LibreSprite (free, GPL-2.0, about 30 MB) or Aseprite (paid) needs the owner's OK before any
      download (memory no-implicit-downloads). Scripted pixel edits are the fallback.
   5. For completeness: a hired pixel artist working from her frames (cost, time, rights; the owner chose AI drafts plus
      our scripts in S1, D-S1.1).
   For each route: a picture of the trial frame beside the current one and the real bosses (1x, 2x, 4x), its numbers
   against the reference set, the cost (generations, hours), and the risks.

🛑 **Show the owner:** the reference set's numbers next to hers (one table), the side-by-side pictures, the trial frames,
the recommended route and the PixelLab budget it needs (S1b used 35 of the 60 approved; quote anything beyond the 25
left). The owner picks the route, or asks for another trial.

## Phase 2: the enhanced sprite

- **Keep:**
  - the ids (outfit 4000, race 10001, effect 1000) and the design, with her slim, tall build (the owner, 2026-10-07:
    "OK as she is"). The quality work changes how she is drawn, not her size or shape;
  - fix her east side's light (from the right today; the west side, its mirror, is lit correctly): the owner left it
    to this chat;
  - the 64 x 64 frames, 4 directions, 8 standing frames with the glow pulse at 120 ms, 8 walking frames at 300 ms;
  - L37's rules: her base on her own square, one size in every direction, an even walk, one lean;
  - the brief's palette, unless the study shows the ramps themselves limit the quality: then propose the change to
    the owner with pictures, since the palette was approved ("keep it").
- **Make every step scripted and reviewable:**
  - drafts and working files in `deploy/assets/drafts/antirra-grayhound/` (a new section in `SOURCES.txt` with
    every run: date, tool, settings, our references only, generations);
  - the frames in `deploy/assets/lunaris/antirra-grayhound/frames/`. Rewrite `make_frames.php` or add a version 3:
    S1b's versions stay in git.
- **The quality gate, all of it before the owner sees her:**
  - her numbers inside the reference set's range in every direction (the thresholds from phase 1);
  - `boss-sprites art check` with no warnings that matter;
  - `boss-sprites build` 0 failed, and `render` beside the real bosses;
  - an independent adversarial art review (a reviewer subagent, read-only, given the rules and the reference
    numbers, asked to find what is still below CipSoft's standard). Fix what it finds and run a second pass, as S1b
    did;
  - pictures at 1x and 2x in game-like scenes on the binding circle's floor (`lineup.php`, the tool's `render`);
  - a close-up at 4-5x beside the lich, Megalomania and Vladrukh;
  - her walks as strips and GIFs.
- **The Moon's Mark and the card:** check the mark against the reference set's effects with the same eye, and remake
  the card (`make-card.ps1`) from the new frames.

🛑 **The owner approves the enhanced sprite** (or asks for changes). Record it as a D number in the D-S1 row.

## Phase 3: into the game (only with the owner at the PC)

First ask S1c (or read its as-built notes in the tracker and `deploy/quest-chats/S1C-ANTIRRA-INTO-GAME.md`) where her
install stands. The owner chose on 2026-10-07 to wait for this chat's frames, so expect the second case below (a first
install). S1c also planned the Standard Client's login capture with the owner that day: use what it learned.

- **If S1c installed S1b's frames:** a re-install replaces them. `boss-sprites build`, then `boss-sprites install` with
  the same `-client` and `-server` files: our manifest marks the previous build as ours, so it is replaced, not
  stacked. Check `verify -installed client` and `boss-sprites diff` (only our records changed). Then restart server 1
  (announced: quest lane 1, the client chats, server 2's chat), check both clients, have the owner log in once in the
  Standard Client, and run the Almanac regression. The datapack lines (`lookType = 4000`, the mark) stay as S1c set
  them. Commit both server copies of `appearances.dat` with a `deploy/PATCHES.md` row.
- **If nothing is installed yet:** follow S1c's plan or `deploy/quest-chats/S1B-STEP3.md` exactly, with the approved
  frames:
  - the announcements;
  - the install into `client\` and both server copies of `appearances.dat`;
  - her look lines and the mark in the datapack, with the prepared tests (al7b fail first, al5c);
  - the Almanac regression, both clients, the Standard Client login by the owner, the commits and PATCHES row.
- **Players:** S1c's Standard Client login check stops an outdated Standard Client, so a changed asset set means a new
  expected value. Tell the chat that holds that check, with the new `assets.json.sha256`.

If the owner is not at the PC, stop after phase 2 and leave phase 3 ready. Nothing changes in `client\`, the server's
`appearances.dat` or C3's monster files before the owner has approved her new frames.

## Rules

- `CLAUDE.md` (all of it): the team rules (the board, messages, add don't overwrite, the shared git index), testing,
  the definition of done, lessons.
- **Art:**
  - never CipSoft's, TibiaWiki's or another server's sprites as a reference, a base or a trace. Measuring and
    comparing real sprites is fine; copying their pixels is not;
  - never a game's, a server's or an artist's name in a prompt;
  - only our own pictures as AI references (her drafts, frames, concept);
  - `SOURCES.txt` beside every AI step.
- **Paid runs:** PixelLab generations within the owner's approved budget, counted per run. Weave or anything else: a
  quote and the owner's OK first.
- **Downloads:** none without the owner's OK (source, files, size).
- **Screens:** agree every client window with the client chats first.
- **Records:** S1b's D-S1.9 to D-S1.13 (and anything S1c records about them) are other chats' records. Don't rewrite
  them. Add your own entries in the D-S1 row (the next free D-S1 number, taken right before staging;
  `tools\php\php.exe tools\records-check.php` before and after), and once the owner approves the enhanced sprite, add
  a dated line saying it replaces D-S1.11's frames (add, don't overwrite).

## At the end

- **The tracker** (`deploy/LAUNCH-PLAN.md`): your D numbers, the findings you leave, a session-log row, and the
  pipeline row's state with your commits.
- **The owner's to-do:** replace S1b's "Antirra Grayhound's look" item with what is left (add a dated line; don't
  delete it without the owner).
- **Lessons:** a lesson in `deploy/LESSONS.md` if the study shows a mistake in how we made her (S1b's hypothesis: the
  lean applied after drawing); the stronger check in the tool.
- **Docs and memory:** `deploy/BOSS-SPRITES.md` (the quality standard and the route for the next boss);
  `deploy/quest-chats/README.md` (S1d's status); memory boss-sprites-pipeline and custom-creature-looks (add, don't
  overwrite).
- **Wrap-up:** stop the outfit renderer (port 7390) if no chat uses it; move your board row to "Finished"; a short
  summary in plain words with her before and after pictures (1x, 2x and close-up, beside real bosses) and the card.
