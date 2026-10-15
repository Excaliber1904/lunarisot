# Look checks: a Lunaris Client window against a picture of CipSoft's

Playtest chat B's tools from part B3 (2026-10-14/15: the Reward Wall as CipSoft's 15.11 client draws it; the method and
the numbers are in `deploy/PATCHES.md`, "The Reward Wall as CipSoft draws it"; lesson L76). They need no server: a test
mod opens the window offline with made-up data, takes pictures at 1280 x 800 and 1020 x 644 and logs every part's
place, and the scripts compare those pictures with the owner's picture of the Standard Client, pixel by pixel. Output
goes to `deploy\out\lookcheck\<tag>\` (git-ignored). Windows PowerShell 5.1 and System.Drawing only.

- `rwprobe-run.ps1 -Client <build>\LunarisClient -Tag <tag>`: copies `rwprobe\` into the build's `mods\` for one run,
  starts the client, waits for `[RWPROBE] DONE`, takes the mod away and collects `client.log` and the pictures.
  `rwprobe\rwprobe.lua` is the Reward Wall's probe: the state of the owner's picture (day 1 open, streak 0, a joker,
  premium, 8:40 left), the hovers of CipSoft's pictures, the status lines; `dump()` logs each visible part's place,
  size, text, drawn text and text offset relative to the window. A probe for another window copies its pattern: stand
  in for `g_game.getLocalPlayer()` and the server's packets with `signalcall(g_game.on..., data)`, show the window,
  then resize, dump and `g_app.doScreenshot` step by step.
- `side.ps1 -Tag <tag> [-ZX x -ZY y -ZW w -ZH h]`: CipSoft's window beside ours (`side-<tag>-<size>.png`), or a 4x zoom
  of one area of both (`zoom-...png`).
- `diffmap.ps1 -Tag <tag>`: a heat map (red where the two differ by more than `-Threshold`) and the 10 px cells with
  the most differing pixels: where to look next.
- `textbox.ps1 -Image <png> -OX <x> -OY <y> -Rects 'name,x0,y0,x1,y1',...`: the box of the bright pixels (text) in each
  rectangle and each text line's rows: compares where words sit, to the pixel.
- `textcolor.ps1 -Tag <tag> -X0 .. -Y1 ..`: the brightest colours in a rectangle of both windows (text colours).
- `match.ps1 -Image <png> -Template <png> ...`: where a small picture (an icon) sits in a screenshot.
- `srcpix.ps1 -Image <png> -Art <png> -Points 'x,y',...`: where pixels of a screenshot come from in an art file (how
  CipSoft slices a border image).

Chat D's additions (2026-10-15, part D2: the Exaltation Forge; PATCHES "The Exaltation Forge as CipSoft draws it"):

- `rwprobe-run.ps1 -Probe <name>` runs another probe mod: `fgprobe\` opens the Forge offline (each tab, both sizes,
  the numbers changed after the window is open: step "rich", and a build without CipSoft's tab icons: "fallback");
  `pyprobe\` opens the Prey window (two slots choosing, one locked). Their log lines and pictures keep rwprobe's
  names, so `side.ps1`, `diffmap.ps1` and `textcolor.ps1` read a step with `-Step <name>` (`diffmap.ps1` then saves
  `diffmap-<tag>-<step>.png`).
- `edges.ps1` lists a window's long straight edges (frames, boxes, lines) in window coordinates; `edgediff.ps1` the
  edges one picture has and the other lacks; `grid.ps1` a zoom with a coordinate grid. Measure CipSoft's parts with
  these, never by eye.
- A probe is not enough (lesson L81): run the window's own suite with real numbers at every size before a commit.

The reference: `-Reference <png>` with the window's top left at `-RefX`, `-RefY` and its size `-Width`, `-Height`
(default: the owner's Reward Wall picture, `deploy\out\playtest-b\grab-std-rewardwall.png`, 538 x 522 at 11,12). The
owner's pictures are taken in the Standard Client on our server (it stays our reference, D104).

What B3 learned about OTClient's HTML engine and CipSoft's art is in memory `otclient-ltc` (the Reward Wall note) and
the PATCHES row.
