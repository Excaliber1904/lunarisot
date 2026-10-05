# Presenting New Areas

The owner, 2026-10-05 (C2 Almanac map chat), on the Hall of Phases pictures: approved, but "it looks a bit empty ...
let's take inspiration on how Tibia and other successful OT servers present new map areas ... do some research to
figure it out and recommend". The research, with every source: `research/NEW-AREAS-PRESENTATION.txt`.

## What the Research Found

- **Our format is already right.** CipSoft's teaser shots are the plain 15 x 11 game view (480 x 352, no interface,
  a thin frame); Medivia's update slides are the same view at 2x (962 x 706). Ours are 960 x 704.
- **What makes ours look empty is what is in the frame.** Almost every CipSoft in-game teaser shot shows a character
  fighting several creatures, a spell or creature effect, the game's own dim light, often a creature's speech line.
  An empty, moody room appears at most once per post.
- **CipSoft's other pictures:** a creature card per new creature (a parchment card: name, battle cry, large art and a
  small in-game inset), painted concept sheets labelled as concept art, sometimes an unlabelled minimap shape, and a
  release-day "at a glance" graphic (title, rows of new creatures, bosses, items over a darkened area picture).
- **CipSoft's words:** a short story first (a diary, a letter, a scene), mechanics only hinted at in it; sometimes a
  short "Hard Facts" list (difficulty compared with known hunts, team size, rewards); every post ends with a line about
  the next one. A weekly numbered series starts 5-7 weeks before release; a trailer on release day. Solutions are
  never published; fan sites map new areas within a day.
- **OT servers:** RubinOT lives on short reels, swipe carousels and creator videos; Medivia gave a big update its own
  page with lore and slide galleries per creature family and dungeon; Ezodus explains areas with numbered maps (clear
  but they give the layout away); Kasteria's 1-minute launch trailer was a crowded screen of players and effects,
  and its published monster numbers were picked apart in public. Avoid borrowed or hot-linked art.

## The Rule for Every Picture of an Area (all future areas, not only the Almanac)

1. Life in the frame: players (proper outfits, addons, our name rules, never "Bot Tester") fighting or doing the
   area's thing, creatures with names and health bars, one spell or creature effect caught mid-animation. One quiet
   atmosphere shot per post at most.
2. The game's own light: torches, lamps, the players' light. No full-bright GM light in published pictures.
3. No GM or test traces: no invisible-GM sparkles, staff names, debug text. The interface only when it explains
   something (a quest log page, the Almanac's book window).
4. Sharp pixels: the 15 x 11 view at 1x (480 x 352) inline and 2x (960 x 704) behind a click, whole-number scaling
   only, PNG; a thin gold frame like the website's.
5. Never a solved puzzle, never the way a boss is beaten, nothing we have not measured (exp and loot numbers come from
   the test server, with the conditions stated).

Our tools already do most of it: the tour script (`deploy/maps/hall-of-phases/tour/`) places the camera, sets the
light and makes 1x/2x pictures; it can also log in a few test characters in chosen outfits and create creatures for
a staged shot. **GIFs need no download:** the client can take a picture every few hundred milliseconds and Windows'
own picture library writes an animated GIF.

## The Plan for the Almanac (recommended)

| When | What | Who |
|---|---|---|
| C3 (once the creatures and the boss's sprite exist) | **Staged pictures:** a party of 3-4 fighting a moonbound pack in the catacombs; a player turning a mirror with the moon's road crossing an unsolved chamber (and a 3-5 s GIF of the road turning); the boss in the binding circle with the team, her name, one signature effect (not how she is beaten); the lectern scene with a player | C3 with the tour script |
| W1 | **Creature cards** in CipSoft's card format (cheap: the sprite scaled up; painted: Weave, a quote and your OK per run), the **Hard Facts box** (level 130+, team of 2-5 at 200+ for the finale, where it starts, rewards, a difficulty comparison with a hunt players know), a **map page labelled with the six areas only** (from the editor overviews), the **catacombs hunting card** with measured numbers | W1 |
| Tue 10 Nov | Teaser 1/3: a story (an Almanac page or a note from Suhayla), the hunt picture, a creature card, "Upcoming next" | launch kit / news |
| Tue 24 Nov | Teaser 2/3: the moon's road still and GIF (never solved) | launch kit / news |
| Tue 8 Dec | Teaser 3/3: the binding circle, the boss half hidden | launch kit / news |
| Sat 12 Dec | The release post: an "at a glance" graphic (also the social preview), the hint page (D-QC12): Hard Facts, where to start, the hunting card, the labelled map, hints per chamber in three tiers, one tier opening each week | W1 |
| Sat 9 Jan 2027 | The full walkthrough (solutions, the boss's mechanics, the marked map) behind spoiler toggles | W1 |
| Optional | A 45-90 s clip (entrance, fight, the moon's road, the lectern, the boss) and a vertical cut for reels | owner decision |

Our own motifs (phases, mirrors, the Almanac, werehyaenas) stay in front: CipSoft's Summer Update 2026 was moon-themed
too, so ours should not look like a copy (an inference, not a finding).

## Decisions

1. **The plan and the picture rule: adopted** (owner, 2026-10-05: "Adopt the plan"; tracker D80).
2. **The beta** (Nov 14-30, D-L3): the catacombs open to every tester; the wings' puzzle and the boss only for invited
   testers marked by a GM (owner, 2026-10-05: "Catacombs open, puzzle invite-only"; design D-AL32, C3 adds the flag).
3. Open: creators. D-L6 says nothing extra for creators at the launch; a spoiler-free first look for 2-3 creators
   would change that (owner decision, later).
4. Painted cards and art through Weave: a quote and the owner's OK per run, as always.
