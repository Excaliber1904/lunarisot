# The Almanac of the Dark Orders: playtest guide

How to play LunarisOT's flagship quest with your own character, step by step (built by the C3 chat, 2026-10-05).
The design, with every line and decision: `deploy/quests/almanac-of-the-dark-orders.md` (decisions D-AL1..D-AL32).
The crypt's map: `world/custom/lunaris-hall-of-phases.otbm` and `deploy/quests/almanac-map-notes.md`.
The lines we wrote that still need your OK are listed at the end.

## Before you start

- **Play with a normal character, not GOD.** Staff walk through the quest's gates and never get kill credit.
- **What the quest needs:**
  - An Ancient Feud done (Domizian's reward taken).
  - Level 130 to start (Domizian checks it).
  - Level 200 for the boss, with a team of 2-5. A second character of yours works.
  - A shovel and a rope (mission 3).
  - A night on the Wyrm Hills (mission 4: the world clock, 18:00-6:00).
- **The beta gate (D-AL32).** Until the launch, the Gate of Phases, the Door of Phases and the boss lever open only
  for invited testers. Invite yourself and your partner with GOD: `/almanac invite <name>`.
  - `/almanac status` shows the gate and who is invited.
  - `/almanac uninvite <name>` takes an invite back.
  - `/almanac gate off` opens the gate for everyone; `/almanac gate auto` goes back to "on until the launch".
  - `/almanac moon full|normal|auto` sets Antirra's moon for testing (two hours, then the date again).
- **The Quest Log** ("The Almanac of the Dark Orders") always says what to do next. Each finished mission stays
  in it, marked "(completed)".
- **GOD shortcuts:** `/goto <name>`, `/c <name>`, `/pos x, y, z`. Jump to any step with `/setstorage`: the table
  at the end of this guide.

## Mission 1: Ashes and Ink

1. **Domizian**, in his house in Darashia (33262,32463,6): `hi`, `mission`, `yes`.
   - Below level 130 he says you are not ready.
   - `suhayla` tells you about the stargazer (also before the quest).
2. **The bone shrine's ashes** in the Hyaena Lairs, by the dragon skeleton (33200,32440,11): the shrine An Ancient
   Feud burnt.
   - Use the ashes: the **scorched page**.
   - Lost it? Use the ashes again.

## Mission 2: Borrowed Eyes

3. **Suhayla**, the stargazer in the study at the top of the caliph's palace in Darashia (33221,32400,5).
   - With the page in your bag she greets you differently.
   - `page` (or `mission`): her reading, six messages. She keeps the page and gives you her **star key**.
   - Her telescope on the gallery (33223,32396,5) has a few lines for the curious.
   - Lost the key? `lost star key`.

## Mission 3: Where the Dead Keep Their Books

4. **Antaly's scroll** in the star study of the Necromancer Halls, Drefia (33019,32352,10).
   - Use it while you carry the star key: the chart is cut out; you get a **slip of parchment** signed "A. G.".
5. **Antirra's treatise**: the first bookcase of Omrabas' old library, one floor down (32992,32443,11).
   - The way in: the loose stones at 32995,32449,10. Dig with a shovel, then rope back up.
   - Use the bookcase while you carry the star key: the treatise's empty binding.
   - Without the key both objects work as they always did.

## Mission 4: Night Hunters

6. **The Darashia Wyrm Hills at night**: north hill around 33244,32267,5, south hill around 33256,32325,6.
   - At night, each hilltop has a werehyaena and a **werehyaena shaman**; by day, wyrms (as in real Tibia since 12.40).
   - Kill each hill's shaman: a **torn piece of a chart** from each hill (one per hill; a party sharing experience counts).
   - The Quest Log ticks off the two libraries and the two hills.

## The story turn

7. **Suhayla**: `mission`.
   - Missing something? She names the first thing still missing.
   - With the slip, both pieces and the treatise found: the reveal (four messages). The author is Antirra Grayhound,
     a lich. She joins the pieces into **Antaly's chart**.
   - Lost the chart before you enter the crypt? `lost chart`.

## Mission 5: The Hall of Phases

8. **The four fires**: the ritual room south of the star study (33016-33029 x 32357-32368, z10).
   - Use one of the four blazing basins while you carry the chart: they flare north, east, south, west, and the
     floor takes you down to the **vestibule** of the crypt.
   - From then on the fires remember you: no chart needed.
   - **Antaly's shade** stands in the vestibule (33013,33054,11). Try `mission`, `gate`, `antirra`.
9. **The moonlight** in the vestibule (33024,33048,11) carries you past the catacombs to the **Gate of Phases**.
   - The catacombs are the new hunting ground: moonbound werehyaenas, moonbound shamans, phase keepers, moonwailers.
10. **The Gate of Phases** (33098,33098,12).
    - Stand on one of its five stones and use the gate: your team goes into a free wing for 15 minutes.
    - Three wings exist; when all three are taken, the gate is cold and you wait.
11. **The moon's road** (the signature puzzle). Moonlight leaves the moon phase statue and bounces off the standing
    mirrors (use a mirror to turn it).
    - The road must cross the four reliefs in the moon's order: full, waning, new, waxing.
    - Each relief lit in order is announced; out of order, the relief flickers and says so.
    - When the light reaches the seal, the reliefs blaze, and four seconds later the seal of the inner hall slides
      aside with Antirra's voice.
    - **The solution (spoiler)**, wing 1, from the start: turn the mirrors at 33022,33155; 33027,33155;
      33027,33158; 33029,33158; 33029,33163; 33031,33163; 33020,33165; 33020,33167, once each.
      Wings 2 and 3 are the same, 33 and 66 squares further east.
    - **Look at the light:** an ice glint flows along the road about once a second, never on a square someone
      stands on. This is D-AL31, the hero picture.
12. **Through the open seal**, the passage's moonlight takes you into the **inner hall**.
    - From now on the Door of Phases (33089,33105,12, in the gate hall's west wall) lets you in directly: "The
      moon's road remembers you."
13. **The lectern** (33081,33100,12): the almanac lies in chains of frost.
    - **Antirra's echo** appears, speaks two lines and fades after five seconds.
    - The echo looks like a lich for now: Antirra's temporary stand-in until her own sprite (D-QC27).

## Mission 6: Sun Guides, Moon Guards

14. **Domizian**: `mission` (or `almanac`, `antirra`, `lich`): his warning, four messages. Only sunlight breaks a ward of moonlight.
15. **Heliodor**, the werelions' king, in the lower Lion Sanctum (33135,32326,12; An Ancient Feud's shortcut).
    - `almanac` (or `domizian`, `curse`, `antirra`): his four-part answer.
16. **The altar of the sun and the moon** (the Lion Sanctum, z11): stand on the 2x2 mosaic before it
    (33096-33097 x 32267-32268).
    - With the **lion ring on your finger**, say in normal chat: `The sun guides our hearts. The moon guards our dreams.`
    - The sun half of the mosaic glows; the ring's look now reads "It is warm to the touch...".
    - Without the ring on the finger: "Nothing happens. Perhaps the ring Domizian gave you should be on your finger."

## Mission 7: The Binding Night

17. **The lever** in the inner hall (33074,33110,12) and its five skull slabs (33075-33079,33110).
    - A team of 2-5, everyone level 200+, on this step or later, and invited while the beta runs.
    - The one beside the lever pulls. A player below the step: "The lever does not move for you..." (the puller is
      told too).
    - The cooldown is 20 hours. The fight lasts at most 20 minutes, and you have 60 seconds to leave after the kill.
18. **Antirra Grayhound** in the binding circle: 170,000 health, an archfoe in the Bosstiary.
    - **The four mirrors:** each lit one takes 15% off the damage she receives. With three or more lit she heals
      every 10 seconds.
    - **Clouding a mirror:** wear the blessed lion ring and use a lit mirror. Each player's ring works once every
      20 seconds, and every 30 seconds she lights them all again ("Rise again, little moons.").
    - **The bound pack:** at 80/60/40/20% she calls two bound werehyaenas from the kennels. Clouding a mirror frees
      every one within 2 squares; freeing them all, killing none, gives "Off the Leash".
    - **Moon's Mark:** from half health, red text "Moonlight gathers under your feet!". Step off the square within
      3 seconds.
    - **The full moon:** days 12-14 by the server save, as the Full Moon event. She has 200,000 health, spells
      x1.25, three per call, relights every 20 s and marks every 9 s. Each player gets one extra roll of her
      equipment and "Once in a Full Moon".
    - To meet the full moon on another day: `/almanac moon full` (GOD) before the lever, for the next two hours;
      `/almanac moon normal` for the normal moon; `/almanac moon auto` goes back to the date at once.
19. **After the kill:** the reward chest (every participant). Players on this step move on, including anyone inside
    the circle at the kill.
    - The lectern now gives the **almanac of the Dark Orders** ("The frost is gone..."); again only when lost.
20. **Suhayla**: `almanac`. Her last reading:
    - She takes the almanac.
    - She puts the **almanac of the moon** in your Store inbox: bound, a house keepsake that also tells when the moon
      is full.
    - **25 Moon Marks** and the achievement **"Bound to Fail"**.
21. **Domizian**: `mission` (or `news`, `king`, `heliodor`): the epilogue. The quest is complete.
    - The first character to get here gets the Hall of Fame "first to complete The Almanac of the Dark Orders".
    - Beta records are emptied at the launch.

**Moon Hunts:** once you have entered the crypt, Orion offers the "Hall of Phases" hunt (list 4: level 200, 700
kills of the four catacomb creatures).

## GM shortcuts

All paths start with `Storage.LunarisOT.Almanac.`
Example: `/setstorage Storage.LunarisOT.Almanac.Questline, 9, Yourname`

| Key | Number | What it means |
|---|---|---|
| `Questline` | 80000 | 1 search the ashes, 2 page found, 3 the libraries and the hills, 4 the chart, 5 the road walked, 6 the lectern, 7 tell Heliodor, 8 the altar, 9 the ring blessed: the boss, 10 Antirra destroyed, 11 Suhayla's copy, 12 done |
| `Library` | 80001 | bits: 1 the slip (Antaly's chart found), 2 Antirra's treatise found (3 = both) |
| `Hills` | 80002 | bits: 1 north piece, 2 south piece (the Quest Log only; Suhayla checks the pieces you carry) |
| `Seal` | 80003 | 1 entered the crypt (the fires let you in), 2 walked the moon's road (the Door of Phases) |
| `Ring` | 80004 | 1 the lion ring was blessed |
| `BetaInvite` | 80005 | 1 invited for the beta (`/almanac invite` sets it) |

An Ancient Feud must be done first: its keys are in its own guide (`deploy/LION-SANCTUM-PLAYTEST.md`).

## What to look at closely

- The moon's road light (D-AL31): does it read like the hero picture? Is it calm enough with three teams at once?
- Antirra's fight with two players: does clouding mirrors feel like the key to the fight, without being a chore?
- Suhayla's and Antaly's voices, Domizian's and Heliodor's new lines (the voice the owner approved, D-AL20).
- The creatures' looks in the catacombs (D-AL30) and the temporary lich look on Antirra and her echo.

## Lines of ours to confirm

Lines the design left open, written by the C3 chat in the design's voice (also in `deploy/LAUNCH-PLAN.md`):

- The beta: "During the beta this part of the Hall of Phases is open only to invited testers."
- The gate, off its stones: "Stand on one of the five stones before the gate."
- A seal used by hand: "The seal does not move."
- Every relief lit in order (the design wrote it for the full moon): "Moonlight falls on the relief of the <phase> moon.
  The carving begins to glow."
- The lever, to the one who pulled when a teammate is below the step: "The lever does not move. One of your team
  carries no sunlight."
- Orion, the Hall of Phases hunt before you entered the crypt: "You have not found the Hall of Phases yet."
