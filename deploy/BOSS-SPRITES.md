# Boss sprites and new objects: from a brief to both clients

Written 2026-10-07 by the S1 chat (`deploy/quest-chats/S1-BOSS-SPRITES.md`, owner D-QC27). The research behind every
rule here: `deploy/content-research/S1-boss-research.md`. The tool: `tools/boss-sprites` (Go, offline, nothing
downloaded). This covers bosses (an outfit with a Bosstiary race), items (animated objects with Market data, forge
classification and light; S2 uses it for the Phase Regalia) and spell effects.

**The owner's choices (2026-10-07, S1 phase 1):**

- **The route:** AI drafts plus our scripts.
- **The pixel tool:** PixelLab, one month.
- **The Standard Client:** a new package, plus a login check that stops an outdated Standard Client.
- **Downloads:** none.

## 1. The rules every new object follows (measured from the 15.11 client)

- **Frames:**
  - A creature frame is 64 x 64 pixels; its own square is the bottom-right 32 x 32. A boss may fill the whole 64 x 64
    (2 x 2 squares).
  - An item frame is 32 x 32. Effects are 32 x 32 or 64 x 64.
- **Outfits:**
  - 4 directions (N, E, S, W).
  - Standing frames: 1, or 8 at 100-150 ms for a creature that should feel alive.
  - Walking: 8 frames (listed at 300 ms each; the client paces them by speed).
  - One layer: fixed colours, no outfit colours.
- **Projection:** upright figures lean up-left, by how tall they are (measured 2026-10-07, research section 3):
  - player-sized figures (about 32 pixels tall) lean about 35 degrees: `art lean -k 0.7`;
  - tall figures (39-62 pixels: the lich, the vampire lords, Sir Leonard) mostly lean k 0.35-0.5 and are wider (23-40
    pixels); a few lean more (the werelion up to 0.84). A k of 0.7 makes a tall figure look like a falling plank.
    Antirra starts at `-k 0.45`, then each direction is judged by eye beside real bosses.
  - Draw upright, lean, then clean up. The lean shears at 8x through an edge-aware scaler (S1d, `art lean`); never
    shift finished pixel rows (lesson L42, section 8).
- **Outline:** 1 pixel, near-black (no channel above 40) around the outside. It may be tinted dark on parts, as
  Bloodback's dark red.
- **Light:** from the top left; `art check` warns when the bottom-right half is brighter.
- **Pixels:** fully drawn or fully transparent only, never half-transparent, never pure magenta. In the sheet files a
  transparent pixel is magenta **with alpha 0**: CipSoft's client reads the alpha; an opaque magenta showed as a
  magenta square. The tool writes this; you never handle it by hand.
- **Colours:** about 40-200 a frame for a drawn boss (the lich 40, Feroxa 197), one palette for all frames
  (`art palette`).
- **Reads as a boss:**
  - about 55-64 pixels tall against a player's 33;
  - a broken, spiky silhouette;
  - one bright accent that shows on both black marble and grey stone (check with `render`).
- **Ours, not someone else's:**
  - never CipSoft's, TibiaWiki's or another server's art as a reference or a base;
  - not CipSoft's 15.30 look (icy silver-white and gold, "radiant" light, moonsilver; light colour 213);
  - not RubinOT's Nocturnia (pale lilac and white with a crescent, cosmic stardust);
  - mirrors and floor marks drawn as ours (moon-phase mirrors, the almanac's sigils), not The Pale Count's mirror or
    Soul War's white tiles.

## 2. The id ranges (LunarisOT's own)

| Kind | Ours | Never | Notes |
|---|---|---|---|
| Items (objects) | 64000-64998 | 64999 (the test item) | 15.11 ends at 51,950; the clients keep ids below 65,536 |
| Outfits | 4000-4998 | 4999 (the test outfit) | 15.11 ends at 1,875 |
| Magic effects | 1000-1098 | 1099 (the test effect) | 15.11 ends at 303; 16-bit in the protocol |
| Races (Bosstiary, Bestiary) | 10000-10998 | 10999 (the test race) | 15.11 ends at 2,694; Antirra Grayhound is 10001 (C3) |
| Sprite ids | 400,000 and up | | given by the tool in build order; CipSoft ends at 279,764 |
| Missiles | none yet | | 8-bit in Canary: 200-254 if ever needed |

Take the next free id from this table and from `deploy/assets/lunaris/*/object.json` right before you build, and add
your object to the table below.

| Id | Kind | Object | Chat |
|---|---|---|---|
| 4000 | outfit | Antirra Grayhound (frames made 2026-10-07, `deploy/assets/lunaris/antirra-grayhound/`; wait for the owner's approval, not installed) | S1, S1b |
| 10001 | race | Antirra Grayhound (C3's monster file uses it; S1 adds it to the clients' staticdata) | C3, S1 |
| 1000 | effect | Antirra's moon mark (source drafted 2026-10-07, `deploy/assets/lunaris/antirra-moon-mark/`; not approved yet) | S1 |
| 64000-64014 | object | The Phase Regalia's armor: zenith helm, plate, greaves (64000-64002); ascendant coif, mail, leggings (64003-64005); moonless cowl, robe, leggings (64006-64008); waning circlet, mantle, sarong (64009-64011); meridian mengu, tanko, hakama (64012-64014). Installed 2026-10-07 as placeholders (`deploy/assets/lunaris/regalia-*/`); the final art replaces them under the same ids. **The approved art installed 2026-10-07** (d265999f: 15 animated frames each, the owner's D-S2.5 to D-S2.7) | S2 |
| 64015-64025 | object | The Phase Regalia's weapons: zenith blade, longsword, hatchet, greataxe, mace, warhammer (64015-64020); ascendant bow, crossbow (64021-64022); moonless wand (64023); waning rod (64024); meridian claws (64025). Installed 2026-10-07 as placeholders, as above | S2 |

## 3. Making the next boss, step by step

1. **The brief** (one page with renders):
   - who it is, what must read at 1x in a crowded fight;
   - size on the grid, silhouette, palette, frames, the signature effect;
   - its Bosstiary name, class and stars.
   - Owner approval (🛑).
2. **The concept:** Weave (Nano Banana Pro) through the Figma MCP. Follow the AI rules in section 5. The owner picks a
   design (🛑).
3. **Pixel drafts:**
   - PixelLab, from the approved concept: 64 x 64, 4 directions, standing and an 8-frame walk, a black outline, our
     palette. Each run is quoted to the owner first.
   - Save every draft and its settings in the object's `drafts/` folder with `SOURCES.txt`.
4. **Clean-up to frames:**
   - `art lean` (drafts drawn upright), `art palette` (one palette for all frames), `art outline`, then fixes frame by
     frame (scripted, reviewable);
   - `art check frames/` must show no warnings that matter;
   - put the frames in `deploy/assets/lunaris/<name>/frames/`.
5. **Build and look:**
   - `boss-sprites build`: it builds in `<out>.tmp`, verifies, and only then replaces `<out>` (a build that fails
     verification stays in `<out>.failed`); 0 failed is required;
   - `boss-sprites render -assets "deploy\out\boss-sprites\build;client\assets" -kind outfit -id <id> -out deploy\out\boss-sprites\renders\<name>`;
   - show the owner the 1x and 2x pictures beside real bosses and on the area's floor. The owner approves the
     finished sprite (🛑).
6. **Into the game** (announce first):
   - message every busy chat on server 1 (a restart);
   - message the client chat (`client\assets` changes, and with it every Lunaris Client build: `build-ltc.ps1` copies
     `client\assets` into the package's `data\things\1511`, so install into `client`, never into a package);
   - then: `boss-sprites install -out deploy\out\boss-sprites\build -server server\data\items\appearances.dat,deploy\server-overrides\data\items\appearances.dat`
     (both datapack copies, L12; the override copy does not exist before the first install, and uninstall removes it
     again);
   - restart server 1 (Canary reads appearances.dat only at start-up; `server2\data\items` is a link to the same
     folder, so server 2 needs a restart too before it sees the new looks);
   - the monster file: `lookType = <id>`, its `raceId` and the `bosstiary` block (both datapack copies).
7. **Checks:**
   - The server starts with 0 new warnings: an unknown look would be refused with "blocked to prevent client crash".
   - The Lunaris Client: the boss in game in all 4 directions, the Bosstiary card (name and sprite, not blank), its
     effect.
   - The Standard Client: the owner logs in once and checks the same.
   - `boss-sprites diff` between the old and the new appearances file: only our ids added.
   - `boss-sprites verify -installed client`.
8. **Commit, one change per commit:**
   - the sources (`deploy/assets/lunaris/<name>/`);
   - both copies of the server's `appearances.dat`;
   - the monster file;
   - a PATCHES row.
   - `client\` is not in git: the client files are rebuilt from the sources exactly (the build is deterministic) by
     `boss-sprites build` + `install`.
9. **Players:**
   - the Lunaris Client gets the new files in its next update (its update feed sends only changed files);
   - ~~the Standard Client in a new package (`deploy/build-bundle.ps1` zips the `client` folder), with the login check
     on (phase 3 of S1 builds it).~~ (2026-10-14, playtest chat B: no longer; the owner's D104 makes the Lunaris Client
     the only client we offer, and the bundle builds no Standard Client zip.)

## 4. The source format (`deploy/assets/lunaris/<name>/`)

`object.json`:

```json
{
  "kind": "outfit",
  "id": 4000,
  "size": 64,
  "idle": { "durations": [120, 120, 120, 120, 120, 120, 120, 120] },
  "walk": { "durations": [300, 300, 300, 300, 300, 300, 300, 300] },
  "race": { "id": 10001, "name": "Antirra Grayhound", "boss": true },
  "note": "the boss of The Almanac of the Dark Orders"
}
```

- **Outfits:**
  - frames are `frames/idle-<n|e|s|w>-<phase>.png` and `frames/walk-<n|e|s|w>-<phase>.png`;
  - without `idle` there is one standing frame; without `walk`, 8 walking frames at 300 ms;
  - `race` adds the Bosstiary entry (`"boss": false` puts it in the Bestiary list instead).
- **Items:**
  - `"kind": "object"` with a client `name` (lower case, as CipSoft's), `"size": 32`;
  - `"frames": {"durations": [2000, 100, ...]}` (one picture per phase: `frames/0.png`, `frames/1.png`, ...);
  - `"copyFlagsFrom": <a real item of the same kind>` copies that item's flags, then `flags` sets ours: `slot`,
    `market` (`category`), `classification`, `imbuementSlots`, `vocations` (1 knight, 2 paladin, 3 sorcerer, 4 druid,
    5 monk), `minLevel`, `weaponType`, `proficiency`, `light` (`level`, `color`), `take`, `cyclopedia`,
    `dualWielding`, `noMarket` (drops the Market row: section 7);
  - the Market and Cyclopedia rows always point at our own id; NPC sale data is never copied.
  - *(S1d, 2026-10-07: except a `market.tradeAs` or `showAs` that names another object: the build refuses it unless
    `market.why` gives the reason (S2's review, L4). Canary reads only tradeAs, as the item's ware id: its Market then
    counts the item as that object but an offer takes only the real one (the sale fails, and real units it already
    took are lost), and the Supply Stash refuses the item. showAs only changes how both clients show it in the
    Market. verify and install check every source's flags as the build does.)*
- **Effects:** `"kind": "effect"`, `"frames": {"durations": [...], "loop": "once"}`, optional `flags.light`.
- **Folders:** a name starting with `_` is skipped. `SOURCES.txt` beside the art records the tool, model, date, prompt
  and terms of every AI step.
- **A hold** (S1d, 2026-10-07, after S2's review of the install): `"hold": "<the reason: a decision, or why it
  waits>"` keeps an object that waits for the owner's approval out of every build that does not name it
  (`build -with-held <folder or kind:id,...>`, for review pictures; its manifest then lists them and `verify` loads
  exactly those). `install` never puts a held object in, whatever `-src` is (it reads the holds of
  `deploy\assets\lunaris` too), and refuses a hold on an object the client has installed (the next build would drop
  it). The hold comes off in the object's install commit, once the owner approved it. Antirra Grayhound's two folders
  are held since 2026-10-07 (D-S1.14).
- **No Market trading on the server** (S2, 2026-10-07, the owner's R12): `"serverMarket": false` on an item keeps
  its whole Market row in both clients and leaves only the row's trade id (`trade_as_object_id`) out of the server's
  `appearances.dat`. Canary takes an item's type from the row's category and its ware id from the trade id
  (`items.cpp`), so the item keeps its type (a weapon's skill lines, its sounds) and gets ware id 0: no Market offer,
  sale or Supply Stash. (The first version left the whole row out and lost the type with it: the install's
  adversarial review.) The build writes a second appearances, the server's copy (the manifest's
  `files.serverAppearances` and `serverMarketOff`; the clients' with exactly those trade ids left out, every record,
  id and flag kept), and `install` writes it to the server files and never into the client. Why: until the
  outdated-client check (D-S1.3) is live, one Market offer for a classified item puts its price into every login's
  price list, and every client without our objects then fails at login. Market offers, history and Supply Stash rows
  from before must be gone too (Canary builds the login's price list from them, whatever the ware id): count them for
  the ids **after both servers have restarted** with the new file (Canary reads `appearances.dat` only at start-up, and
  `/reload items` keeps what it read; until the restart an offer can still be made). **It fails closed:** a classified
  item with a Market trade id must state `"serverMarket"` (true or false) or the build refuses it, and
  `"serverMarket": null` is refused (the second adversarial review: a missing key meant trading on, so a new piece, a
  key lost by mistake, or a fresh client folder whose manifest no longer remembers opened the Market). **Once off,
  trading comes back on only when named:** an install that gives an object its trade id back is refused unless
  `-allow-server-market <kind:id,...|all>` names it. The Phase Regalia's 26 objects carry `false`; their trade ids go
  back (the key set to true, a build and an install with `-allow-server-market`) before a GM turns on
  `/regalia clientcheck` (C4b's plan, section 16). What a player sees meanwhile: both clients list the pieces in the
  Market; a browse gets no answer and an offer is refused with an error in Canary's log and no message to the player
  (finding (9) in the tracker's row "Findings (S2 Phase Regalia art)").

## 5. AI runs (memory `ai-art-weave`)

- A quote and the owner's OK before every paid run, reruns too: Weave and PixelLab.
- Only our own pictures as references: never CipSoft's, TibiaWiki's or another server's sprites.
- Never "Tibia", a server's name or an artist's name in a prompt.
- `SOURCES.txt` beside the art: tool, model, date, prompt, references, terms. AI-made parts are not protected by
  copyright; our hand changes are, so keep the working files.

## 6. The tool (`tools/boss-sprites`)

Build it once (offline):

```
cd tools\boss-sprites
$env:GOPROXY='off'; $env:GOTOOLCHAIN='local'; $env:GOFLAGS='-mod=mod'
..\go\bin\go.exe build -o boss-sprites.exe .
```

| Command | What it does |
|---|---|
| `build [-client client] [-src deploy\assets\lunaris] [-out ...] [-test] [-with-held <names>]` | the new appearances, staticdata, sheets, catalog, assets.json and a manifest, from CipSoft's base, then verifies them. `-out` must be a new folder or a build folder of ours, never inside the client. Held sources are left out (and named) unless `-with-held` names them; such a build is for review pictures only |
| `verify [-src ...] [-out ...]` / `verify -installed <client folder>` | the checks: CipSoft's bytes untouched; ours in range and sorted; every frame, record and race exactly what the sources give now (the held sources the manifest lists, no others); the catalog and assets.json consistent |
| `install -out <build> [-client client] [-src ...] [-server a,b] [-allow-test] [-allow-remove kind:id,...]` | into a client folder and the server file(s), all or nothing (details below) |
| `uninstall [-client client] -allow-remove kind:id,...\|all` | back to CipSoft's files, byte for byte (tested); the server files are the ones the install recorded; it removes every installed object, so it names them |
| `recover [-client client]` | after an install or uninstall cut off by a crash or a power cut: every file back as it was before that run |
| `diff <a> <b>` | two appearances files, record by record |
| `render -assets "<build>;client\assets" -kind -id -out` | every frame on the binding circle's floors, a scene with a citizen for scale, GIFs |
| `art lean / outline / palette / check` | the clean-up helpers of step 4; `check` also reports an outfit's base, mass and walk steps per direction and warns when the base reaches into the next square, a direction shrinks under 80% or the walk pauses or lurches (S1b, lesson L37), and how cleanly each direction is drawn (S1d, section 8) |
| `art quality [-frames <folder>] [-outfits <ids>] [-csv <file>]` | the quality measures of section 8 per direction, standing and walking: for our frames, or for CipSoft's outfits read from `client\assets` (the reference set, measured only) |
| `release` / `release-check` | the release copy of the client files from the release list, and the check that stops a package holding anything held: section 9 (the release build chat, 2026-10-08) |

- **What install does, in order:**
  1. refuses a test build without `-allow-test`, and a build with a held object (one it took with `-with-held`, or one
     a sources folder holds: `-src` and always `deploy\assets\lunaris`); takes the lock `assets\lunaris-install.lock`
     (one install, uninstall or recover at a time per client; `build` and `verify` refuse while it exists);
  1a. refuses when an installed object is held in the sources, and when the build lacks an installed object or its
     race that `-allow-remove` does not name by kind:id (an item id gone from the server is gone from every player who
     owns one; a name that removes nothing is refused too, and `all` is for uninstall only). The holds of
     `deploy\assets\lunaris` are found from the tool's own place (`tools\boss-sprites`), whatever the working folder;
     a tool run from outside the repository refuses. It also refuses a build that turns Market trading back on for an
     object the installed server copy keeps off, unless `-allow-server-market` names it (section 4, R12);
  2. checks the build again against the client's CURRENT base and against the sources (every frame, record and race);
  3. composes the catalog and assets.json from the client's text as it is now, so an entry another chat added after
     the build stays;
  4. writes a server file only if it holds CipSoft's base file or our previous build, and never one inside the client
     folder. The manifest names it relative to the client folder and records the client folder's identity, so a copy
     of an installed client (a scratch copy, a package) never touches the real server files, and no absolute path
     (with this PC's user name) ships in a package. A server file gets the build's server copy when it has one
     (section 4, `serverMarket`; known later by the SHA-256 in its name, as the copy is never kept in the client; a
     server file holding our clients' appearances, as a git checkout of a tracked one may put back, counts as ours);
  5. copies every file it will change to a new folder under `backups\client-assets\` (`-backup` to change it), with a
     `journal.json` of the run (each file, its hash before and after), and prints that folder before the first write;
  6. writes our new files, the catalog and assets.json, then the server files (the clients know a look first), the
     manifest last. Each file is written only if it still holds what was read at the start: an edit another chat makes
     meanwhile stops the run instead of being lost. Any failure puts everything back; a file someone changed after
     our write is reported, never overwritten.
- **What uninstall does:** checks the recorded server files hold our file (our clients' appearances or our server copy)
  or CipSoft's (anything else is refused);
  puts them back first (a server must never know looks its clients lack), then the catalog, assets.json and the
  manifest, as one run with the same backup, journal and checks (a failure puts everything back); then deletes our
  files.
- **A run cut off by a crash or a power cut** leaves its lock: every command then refuses and names
  `boss-sprites recover`, which puts each file back as it was before the run (only files that hold what the run
  wrote; anything changed since is reported and left, and the lock stays until it is put right by hand).
- **Its tests:** `go test ./...` in `tools\boss-sprites` (offline, a few seconds, with the build's environment lines
  above). They cover the sheet format (the alpha-0 rule included), byte-exact fixtures from CipSoft's own records,
  the catalog edits, a build-install-rebuild-uninstall round trip back to the original bytes, every refusal and
  rollback above (with real write failures part-way, from read-only files), the source checks, and `art check`'s
  outfit checks (`art_test.go`, S1b), and the quality measures (`art_quality_test.go`, S1d), and the holds and removal
  guards (`stage_test.go`, S1d), and the server's copy (`server_test.go`, S2). Run them after any change to the tool
  (54 tests on 2026-10-07, 62 since S1d's quality check and clean lean, 72 since the holds and removal guards, 85
  since the server's copy, 87 with the Market id's reason).
- **Its mutation check:** `tools\php\php.exe tools\boss-sprites\mutation-check.php` breaks each safety check on
  purpose, one at a time, in a temp copy, and its test must then fail (46 of 46 on 2026-10-07, then 50 of 50 with the
  art check's four (S1b), then 67 of 67 with the quality measures and the clean lean (S1d), then 87 of 87 with the holds
  and removal guards (S1d), then 133 of 133 with the server's copy (S2: each of its checks has a test case where it
  alone fails; five tests passed for the wrong reason before they were tightened, and in S2's first version two
  checks repeated each other and three mutations were caught by another check, found by its first adversarial review; its second found three more untested ones).
  Then 142 of 142 with the Market id's reason (S1d). Run it after changing a check or its test.
- **Build folders** carry `boss-sprites-build.txt`; `build` replaces an existing `-out` only if it holds that marker
  and nothing its manifest does not list, and never when `-out` is the client folder, inside it or around it, under
  any spelling (junctions included).
- **The test objects** (`build -test`): outfit 4999 with race 10999, item 64999, effect 1099, drawn by the tool
  itself. They prove the path end to end on scratch copies only: `install` refuses a test build anywhere, client or
  server, without `-allow-test`.
- **The files the tool keeps beside the assets:** `lunaris-assets.json` (the manifest: what our install added, so a
  rebuild starts from CipSoft's base; never edit it by hand), `lunaris-install.lock` (only while a run works, or left
  by a crash: then `recover`), `lunaris-orphans.txt` (our old files that could not be deleted, e.g. held open by a
  running client: delete them by hand once no client runs, then the list). The journals stay in the backup folders,
  outside the client.

## 7. Pitfalls found so far

- **Magenta and alpha:** CipSoft's client draws an opaque magenta pixel as magenta. Transparent pixels must be
  magenta with alpha 0. OTClient hides the mistake, so test the Standard Client too.
- **The server must know every new look and effect:** `warnUnsafeScripts = true` refuses looks and effects missing
  from `server/data/items/appearances.dat`. The tool writes the server's copy with the same bytes as the clients'.
  *(Correction, S2, 2026-10-07: except the Market trade ids of items with `"serverMarket": false`, left out of the
  server's copy only, the owner's R12: section 4.)*
- **Ids:** the Lunaris Client stores appearance ids as 16-bit numbers. Stay inside the ranges of section 2.
- **Shared files:**
  - `client\assets\catalog-content.json` is shared with the client chat (the minimap files): the tool only appends
    and removes its own entries, composes them into the client's current text at install time, and refuses only
    when CipSoft's base files changed since the build (then build again);
  - `server\data\items` is shared by both test servers (server 2's folder is a link to it);
  - announce every install.
- **An install or uninstall cut off by a crash or a power cut:** run `boss-sprites recover -client <folder>` (section
  6). A catalog that lists our sprite ids without a manifest (one deleted by hand) is refused: put the client's texts
  back from the newest backup folder (its `journal.json` lists every file), then `verify -installed`.
- **The Supply Stash and the Market go together:** Canary lets a player stow an item exactly when it can be listed on
  the Market (`Item::isStowable`: its Market row names the item itself, no tier), and the stash, like a Market sale,
  keeps only the id and a count, so an item's own text (a finder's line) does not survive either. `"noMarket": true`
  takes an item off both; use it only where an item must never be sold on the Market. The Phase Regalia keep their
  Market row (the owner's R3: tradeable on the Market; R9 accepts that a sale starts a piece fresh; C4, 2026-10-07).
  *(Added by S2, 2026-10-07: in both clients; on the server their Market trade id is off until the outdated-client
  check is live, the owner's R12, so no Market sale and no Supply Stash for them until then: section 4.)*
- **The packages:** the client folder also holds files a player's package does not need (CipSoft's base appearances
  and staticdata, no longer named by the catalog, and the three `lunaris-*` files). Handed to the client and bundle
  chats (S1 finding, 2026-10-07): leave them out of the packages and the update feed.
- **Shell trap:** in PowerShell, a Lua variable named `rd` in a command is read as `Remove-Item` by the safety check;
  name it `race`.
- **CipSoft reuses its own shapes** (Goshnar's Megalomania is a recoloured lich), but a custom server is judged
  harder: never a recolour of a real creature.
- **PixelLab and the clean-up, what Antirra taught (S1b, 2026-10-07; every run in her `SOURCES.txt`, 35 generations;
  two independent art reviews):**
  - **Stand on your own square.** Real tall bosses stand on a base about 22-28 px wide inside the bottom-right square
    (the lich: x 39-60). Her first set stood on 32-40 px from x 23, across the line into the next square, and looked
    off-grid once it was compared. Draw the figure slim (a narrow hem, the feet close together) and place the base's
    centre near x 50. A boss reads big by height and silhouette, not by spreading over squares.
  - **The canvas shapes the figure:** text-to-image (pixen, 1 generation) on a narrow canvas (32 x 60, 36 x 60) gives a
    tall, slim, straight-on figure with room for Tibia's lean; on 64 x 64 it drew her 57 px wide and turned.
  - **One lean for every direction** (k 0.40 for her). Different k per direction made her posture jump when she
    turned.
  - **Rotation:** v3 (1 generation) and Pro Flash (1) keep the style but may hide what must read (her skull behind
    the mane in profile; a back view of only mane). Draw a missing view directly (pixen with the direction), mirror a
    profile for the other side, and check that the back view still has a head.
  - **Walks:** v3 animation can grow the figure 5% mid-cycle or change colours frame to frame. PixMiniMax
    (`mode: "pixminimax"`) keeps the size and colours. At 8 frames it paused twice a cycle (step changes 15-76%; the
    lich 38-54%); at 16 frames (also 1 generation at 64 px) every other frame steps evenly. Measure the box and the
    change of every step before you use a walk.
  - **Outline:** after the lean, blacken only pixels the lean newly exposed (a thin staff stays wood), then add
    near-black outside every light edge pixel (100%, the lich 99%).
  - **Palette lock:** guard the glow ramps (only teal, strongly saturated or bright colours), or a blue-grey mane
    turns into the mirror's blue.
  - **An independent art review before the owner sees it:** a reviewer subagent comparing the frames with real
    bosses (base, mass, steps, outline, light, the views' consistency) found what looked fine by eye.
  - PixelLab's own links (`https://api.pixellab.ai/mcp/images/<job>/download`, the character zip
    `.../mcp/characters/<id>/download`) work as references and downloads: no large base64 in a tool call (it hit the
    output limit once). The account is shared with Codex: count your runs, not the balance.
  - `make_frames.php` in her drafts does the whole clean-up and is the template for the next boss.
- ~~**Build from every installed source, never a subset (S2, 2026-10-07; its adversarial review):** `install` removes whatever an installed build had and the new build lacks, without asking (a removed item id is lost from every player who owns one: Canary skips unknown items at load). Since S2's step 1 the installed set is the Phase Regalia's 26 objects (`regalia-*`) only; Antirra's folders beside them wait for the owner (D-S1.14). Until her install, build and verify with `-src` = a folder holding only `deploy/assets/lunaris/regalia-*` (S2: `deploy\out\s2\src`); `verify -installed client` with the default `-src` then fails on her three records, as expected: never "fix" it by installing her. Her install builds from everything (the default `-src`) and its `diff` shows 2 added and the 26 regalia records changed (their sprite ids only move). S1d is adding both guards to the tool (agreed 2026-10-07, not built yet): a "hold" field that keeps her specs out of the default set until her install, and `install` refusing a build that drops installed ids unless they are named.~~ Fixed by S1d in 220a0111 (2026-10-07): `install` never removes an installed object that `-allow-remove` does not name by kind:id, `uninstall` names every object it removes, and Antirra's two folders are held, so the default `-src` builds and verifies the installed set (`verify -installed client`: 428 checks, 0 failed); tests `TestInstallRefusesDroppingInstalledObjects`, `TestUninstallNeedsAllowRemove`, `TestInstallRefusesHeldObjects`.

## 8. The quality standard: drawn like CipSoft's own (S1d, 2026-10-07)

The owner found Antirra's outline "more pixelated" than the game's own sprites. Measured against 51 of CipSoft's
outlined, drawn bosses (`deploy/content-research/S1-boss-research.md` section 10), her front and back were outside their
range on five silhouette measures, and our own clean-up caused it: the drafts were inside the range until S1b's lean
shifted finished pixel rows and an outline was added around every bump. The owner chose the clean slant plus hand
finishing (D-S1.15).

- **The check:** `art check` measures each direction's standing and walking frames (`tools/boss-sprites/art_quality.go`):
  - zigzag (a ragged 1-px edge), sharp outline turns, 1-px spike tips, 1-px notches, 1-px thin parts, stray noise pixels,
    doubled outline corners;
  - the limits are the 95th percentile of CipSoft's drawn bosses. One measure over is a note (22% of their own
    directions pass one: spiky crowns, fur); two or more in one direction is a warning (10% of theirs: Shadowpelt, the
    Ancient Spawn of Morgathla, the Dread Maiden). A new boss should have none;
  - `art quality -frames <folder>` prints the numbers; `art quality -outfits <ids>` measures real outfits the same way.
- **The route for the next boss** (`deploy/assets/drafts/antirra-grayhound/make_frames.php` version 3, every step a
  function you can reuse):
  1. **Give the lean before the pixels are final.** Never shift finished pixel rows (S1b's `art lean` on a finished
     frame doubled the ragged edge). The clean slant (`shearClean`): an edge-aware 8x upscale (EPX three times), the
     shear at that resolution, each pixel sampled back at its centre (the RotSprite method). Pick one sub-pixel offset
     per direction by the silhouette's roughness, and use it for all of that direction's frames.
  2. **Complete the outline inside the silhouette** (`outlineInside`): a light edge pixel of a part 3 px or wider turns
     near-black itself; a part 1-2 px wide (a staff) keeps its colour and gets the outline on its open sides. Never add
     near-black outside every edge pixel.
  3. **Fewer, clearer tones per material** (`posterize`): the brief's own ramp steps (four), not mixes between them.
  4. **Light hard materials by where they face** (`reshadeBone`): flat lit, middle and shadow tones, light from the top
     left; dark details (sockets, gaps) stay.
  5. **Large hair or fur:** locks along the slant (`maneLocks`), lit on their left edge, broken every few rows, not a
     flat mass or noise.
  6. **Hand-finish the faces and the accents** of the standing views as text maps (`hand/<dir>-<part>.txt`; `..` erases
     a pixel, `__` keeps it). Every map is carried into the walking frames at the offset where its part matches; a
     rigid map (a hand on the staff, the book) is pasted whole.
  7. **Seal each frame after the maps** (`dropSpecks`, `outlineInside`, `fillCracks`): no edge pixel without its
     outline, no specks of 1-2 px (the glow and the glass excepted), no 1-px cracks between dark parts. A pass that
     runs after the outline leaves the near-black pixels on the silhouette's edge alone: they are the outline, and
     recolouring them (hair locks, robe folds) opened gaps in it.
  8. **Then** `art check` with no warnings, the build, the renders beside real bosses, two independent art reviews told
     which shapes are approved (below), and the owner.
- **What did not work** (tried on her front frame, `SOURCES.txt` section 6): automatic noise removal erased her eyes and
  teeth; PixelLab's `correct_pixelart` left every pixel slightly off-palette; PixelLab's redraws from our frame
  (pixflux, init strength 180-300) gave the cleanest lines but drifted from her design; PixelLab's oblique view leans
  0.56-0.83 (tall bosses lean 0.35-0.5) and takes no reference picture.
- **Keep the approved design** (the owner, 2026-10-07; lesson L53). A quality pass changes how the approved shapes are
  drawn: the outline, the slant, the tones, the light, stray pixels. It never changes the shapes: the silhouette, the
  head and face, the proportions, the parts. A shape change, even one an art reviewer asks for, goes to the owner first,
  beside the approved original at the same zoom, before it goes into the set. Her face redrawn from the first review's
  notes went back to the original on the owner's word: "I like the design of the original ... let's not deviate from
  that."
- **Walking frames** (her approved set, 4bab5132; `SOURCES.txt` section 7a):
  - one vertical shift for all of a direction's frames: the standing feet on row 62 in every direction, a stepping foot
    below it raised onto it;
  - what is drawn per frame (hair locks, folds) follows the walk's bob, with offsets kept per direction and reset for
    each one;
  - a west view mirrored from the east one is mirrored along the slant (both lean up-left: x_w = C(y) - x_e, C growing
    0.8 px a row downwards at a lean of 0.40), but small parts (a book, a hand) are written for each side: mirrored,
    they come out skewed.

## 9. The release: what reaches players (the release build chat, 2026-10-08; the owner's D93, D99, D100, D101)

Installed objects stay in `client\assets`, both test servers and both datapack copies (D93: nothing is deleted). What
reaches players is built apart, from one list, and a check stops any build that lets something held through.

- **The list:** `deploy/release/release-list.json`. `stage` is `beta` or `launch`. `launch` entries name what of ours
  ships (`sources` from `deploy\assets\lunaris`, custom `maps`, `questLog` modules, `achievements`); `held` entries
  name what stays out, each with its decision (`sources`, `objects` as `kind:id`, `items`, `files`, exact `lines`,
  `creatures`, `globals`, `talkactions`, `achievements`). Anything of ours (objects 64000+, outfits 4000+, effects
  1000+, races 10000+, Quest Log modules 100-124, achievements 4000+, custom maps) that no launch entry names counts as
  held. `minimap` rows of `deploy\ltc\minimap\hidden-areas.tsv` stay hidden until the stage is `launch` (D101 (2)).
  The tool refuses a list with unknown keys, a launched source that is held or paused, or a source launched twice.
- **The commands:**

| Command | What it does |
|---|---|
| `boss-sprites release -list <list> -client client -src deploy\assets\lunaris -out <new folder>` | a copy of the client folder with CipSoft's base files plus only the launched sources (built and verified on the base; none today: the copy is CipSoft's files byte for byte), and `server\appearances.dat` to go with it; the client is only read (a junction is followed); personal files are left out |
| `boss-sprites release-check -list <list> -src ... -server <appearances.dat> -assets "a;b" -files "a;b"` | stops (exit 1) on an id of ours the list does not launch in any package's appearances or staticdata or the server's appearances, our sprite sheets while nothing is launched, a server object a package lacks (S2's M5), an install tool's file (`lunaris-*`, `*.s1tmp`) |
| `php deploy\release\release-datapack.php build --out <new> --server-appearances <file> [--source git:HEAD]` | the server files from the commit without the held files, lines and `items.xml` entries, with the release's server appearances, then its `check` (held content anywhere: names, globals, talkactions, achievements, Quest Log modules, custom maps, ids of ours in any Lua or XML file) |
| `powershell -File deploy\build-bundle.ps1 [-Domain <domain>]` | all of it, in order, from the list as the commit has it: the release copy, the minimap's areas, the server files, the creature pictures, both checks before the bundle is packed; with `-Domain`, ~~the Standard Client (checked before its zip),~~ (none since D104, 2026-10-14) the Lunaris Client (`build-ltc.ps1 -ReleaseList`, checked before its zip, a stamp beside it), the signed stable release and `deploy\out\update-upload` (only that release's objects: the one to upload). The earlier build's files at the upload names go into `build-<time>\previous` first |

- **Only through the check:** a stable (players') Lunaris Client is built only with `-ReleaseList`
  (`build-ltc.ps1` refuses otherwise); `release-update.ps1 -Channel stable` and a release Setup (`make-installer.ps1`)
  refuse a client without the check's stamp (`<client>.release-check.json`, `deploy\ltc\release-stamp.ps1`) or whose
  game files changed since.
- **On the VPS:** `install.sh` (its block "the release's server files") moves out a held file an earlier bundle shipped
  (the bundle's `release-held.txt`, into `backups/held-<time>/`), copies the release's server files, renames
  OTServBR's own `world/custom/otservbr-custom*` to `#...` and leaves `toggleMapCustom` on, so the Hall of Phases loads.
  `items.xml` entries for ids the server's `appearances.dat` lacks are skipped by Canary without a word (proven on the
  release server, 2026-10-08): the list strips them anyway.
- **When the owner approves something** (a boss's sprite, an item set): its source loses its `hold`; a `launch` entry
  names it (`sources`, and its achievements, Quest Log module or map); the matching `held` entry, or the part of it,
  goes; its server code is no longer listed. `release-check` and the datapack check then let exactly that through.
- **When the owner pauses something:** a `held` entry with the decision: its sources or `kind:id`s, its files and exact
  lines, its creatures, globals, talkactions, achievements. Run `deploy\tests\release-suite.ps1 -Quick`; a list that no
  longer fits the files (a held line changed, a held file renamed) stops the build and names the entry.
- **When it comes back:** the reverse; nothing was deleted, so the repo, `client\assets` and the test servers still
  carry it.
- **The tests:** `deploy\tests\release-suite.ps1` (the Go tests, `release_datapack_test.php`, `install-release-check`,
  `release-stamp-check`, `release-build-run.ps1`: the whole bundle and both packages from scratch copies that carry all
  our content, which must reach no artifact; `-Live`: the release server and a release client hunting in the Hall of
  Phases). Mutation checks: `tools\boss-sprites\mutation-check.php` and `deploy\release\mutation-check.php`.
