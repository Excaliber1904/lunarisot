# Style brief: Antirra Grayhound (S1 phase 3, step 1)

Written 2026-10-07 by the S1 chat. Sources: the design `deploy/quests/almanac-of-the-dark-orders.md` (2.2, 8.6,
D-AL30), the measured standard `deploy/content-research/S1-boss-research.md`, the pipeline `deploy/BOSS-SPRITES.md`.
Pictures (study renders, not in git): `deploy/out/s1-brief/antirra-size-2x.png`, `antirra-palette.png`.

## Who she is (the design, unchanged)

- **Dark Priestess of the House of Howls:** the Dark Order of Drefia that studied the living, "blood, bone and
  beast".
- **A lich:** she became one before Drefia fell, and never stopped working.
- **"Hyaena":** the Brotherhood called its second rank Hyaena, and "Antirra took it as an instruction". She binds
  werehyaenas at the hour when "the man sleeps and the beast is masterless".
- **Her tools:**
  - the almanac of the moon's phases;
  - four wall mirrors that pour moonlight on her;
  - the moon's marks on the floor.
  - The players' tool against her is the sun-blessed lion ring.

## The look (recommended: A)

| | A. The hyaena lich (recommended) | B. The moonbound matriarch | C. The robed necromancer |
|---|---|---|---|
| What | a tall, gaunt lich priestess who made herself part hyaena: a hyaena skull as her head (moon-teal light in the eyes), a ragged grey mane (Grayhound) over the shoulders, a hunched, forward-leaning walk, House of Howls robes in oxblood, worn bronze clasps, a staff crowned with a small round mirror showing a moon phase, almanac pages chained at her belt | a werehyaena in priestess regalia | a hooded lich holding the almanac |
| Why | her lore in one picture (the lich, "Hyaena" taken literally, the moon and the mirrors); a silhouette no Tibia creature has; clearly a boss next to her pack | reads as one more of her own werehyaenas (the moonbound pack already wears that look) | reads as a recoloured lich: the reskin complaint, and CipSoft's own Megalomania is already one |

## What must read at a glance (1x, a crowded fight)

- **The silhouette:** a tall, hunched figure with a long skull-snout pointing forward, the mane's spikes, and the
  staff's mirror above her head.
- **One accent:** the moon-teal light (eyes, mirror, sigils) shows on black marble; the oxblood robe and the dark
  outline show on grey stone.
- **Bigger than everything near her:** her pack is about 45 pixels, players 33; she is **58-62 pixels** tall in a
  64 x 64 frame (2 x 2 squares, as the lich and Megalomania measure), centred so the circle's middle stays hers.
- **Upright, like Tibia's figures:** she leans about 35 degrees up-left (drawn upright, then `art lean`).

## Palette (her own; swatches on both floors in `antirra-palette.png`)

| Part | Ramp (light to dark) |
|---|---|
| Outline | #0b0908 (near-black, warm) |
| Bone (skull, hands) | #efe3c8 #cdbb94 #9a8662 #5e4f38 |
| Grey mane | #c9c6bd #9a968c #6d6a62 #43413c |
| Oxblood robe (the House of Howls) | #a84a36 #7a2e22 #4f1b15 #2c0f0c |
| Worn bronze (Drefian metal) | #c08a4a #8c5e2c #5a3a1a |
| Moon glow (her binding light) | #e6fff8 #9ff0dc #4fbfaa #23766a |
| Mirror glass | #bfe6ef #6aa9bd #2e5a6e |

- **On purpose not:**
  - silver-white with gold (CipSoft's 15.30 radiant moon and moonsilver);
  - lilac and violet with stars (RubinOT's Nocturnia);
  - the lich's green and gold (her stand-in).
- **Ties to the area:** the moon glow matches the Hall of Phases' moonlight (the ice-blue road effects) and her pack's
  moon-blue.
- **Size of the palette:** about 25 colours, with mixes about 40-80 a frame (the lich has 40, Feroxa 197).

## Frames (the standard of real bosses)

- **4 directions.**
- **Walk:** 8 frames, 300 ms each (CipSoft's pacing).
- **Standing:** 8 frames at 120 ms. The drawn pose stays still; our script pulses the moon glow (eyes, mirror,
  sigils), so she feels alive the way the spirit bosses do, without 32 more hand-drawn frames.
- **One layer:** fixed colours; outline and light as section 1 of `deploy/BOSS-SPRITES.md`.

## Her signature effect (for the fight and D80's boss shot)

- **"The Moon's Mark":** a moon-phase sigil drawn on the marked square, 64 x 64.
  - It fills from a thin crescent to a full disc in 12 frames of 250 ms, exactly the design's 3-second warning.
  - Today C3's script shows the mark with Tibia's ice tornado, sent twice; the new effect, sent once, replaces it. The
    burst stays Tibia's death effect (`CONST_ME_MORTAREA`), and the message and timing stay as built.
  - It is the readable "step away" signal real bosses use, in her colours. New effect id 1000.
- **The mirrors' beams** stay as built (D-AL31, the existing effects).

## In the Bosstiary and the game (the design's numbers, unchanged)

- **Name:** Antirra Grayhound. **Race:** 10001, an **Archfoe** (kills 5 / 20 / 60 for Prowess / Expertise /
  Mastery; boss points 10 / 30 / 60).
- **No difficulty stars:** a Bosstiary card shows progress stars only, not difficulty. Her card shows her sprite and
  name in both clients once her staticdata entry ships.
- **Ids:** outfit 4000 (the first LunarisOT outfit), effect 1000.
- **Her echo** in mission 5 wears the same outfit (design 8.6).

## How the drafts get made (the route you chose)

1. **Concept:** one Weave run (Nano Banana Pro, about 23 credits, quoted first) paints direction A from front, side
   and back on a plain background. You pick, or ask for another round.
2. **Pixel drafts:** PixelLab from the chosen concept: 64 x 64, 4 directions, an 8-frame walk, a black outline, this
   palette. Each run quoted to you first.
3. **Clean-up:** our scripts (lean, palette lock, outline, light check) and fixes frame by frame. Then renders at 1x
   and 2x beside the real bosses and on the circle's floor, for your approval.
