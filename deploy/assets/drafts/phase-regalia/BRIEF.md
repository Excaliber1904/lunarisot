# The Phase Regalia's art brief (S2 step 2)

Written 2026-10-07 by S2 (`deploy/quest-chats/S2-PHASE-REGALIA-ART.md`). **Approved by the owner as written, the same
day (D-S2.1):** the weapons' light 2 and zenith's colour 214 below are decided; and pictures not yet approved stay
out of every tester and player package (D-S2.2).
The plan: `deploy/quests/phase-regalia.md` sections 5 and 12 (D84, D-QC28). The pictures that go with this page (on
this PC, not in git: they show CipSoft's own pieces) are in `deploy\out\s2\brief\`: `palette.png`, `emblems-8x.png`
and `neighbours-<set>.png`. The emblems and ramps are ours: `emblems.php` in this folder draws them.

## 1. The whole regalia

**The story:** the Dark Orders' moon-priests kept a regalia for each face of the moon and wore it in the Hall of
Phases. When Antirra bound the moon, the regalia were bound with it.

**The look, in one line:** night-blue metal and moon-cloth, gold trim, a pale moonlight glow, and on every piece its
set's moon phase as an emblem.

- **LunarisOT's colours** (the website's own, `lunaris.css`): night blue `#070b1d` to `#31458c` for metal and cloth,
  gold `#5a4316` to `#f0d68a` for trim, cream `#f6ecd0` to white for moonlight. `palette.png` has the ramps, with each
  set's accent ramp.
- **Not these:** silver or icy silver-white (CipSoft's 2026 Moonsilver), the Soul set's black-grey smoke, the
  Sanguine set's blood red, the Falcon set's white feathers, RubinOT's pale lilac.
- **The emblem:** a 5 x 5 pixel moon phase inside a near-black edge (`emblems-8x.png`), placed where a player looks
  first: the brow of a helmet, the chest of an armor, the belt or knee of legs, the guard, pommel or head of a weapon.
  It must read at 1x in a backpack: each emblem keeps one bright pixel cluster against a dark ring.
- **Shapes:** one clear silhouette per piece that reads at 1x. Our pieces must not look like their neighbours
  (`neighbours-<set>.png` shows each piece's 15.11 neighbours at 1x and 4x): round, smooth moon shapes where the Soul,
  inferniarch and Sanguine pieces have horns, thorns, spikes and flames.
- **CipSoft's rules, measured on those 91 pieces:**
  - the piece fills 22-32 pixels of the 32 x 32 square (helmets about 22-26 wide, armors 26-32, legs 23-28, weapons
    corner to corner);
  - a near-black outline all round (100% of the edge on most pieces);
  - light from the top left (the top-left half brighter);
  - weapons lie diagonally, the grip bottom left and the head top right;
  - about 15-120 colours a picture (inferniarch 10-17, Soul 24-118); one palette per set.
- **Light** (the item's own glow; a whole set's Attunement already gives light 3 in the set's colour):
  - the five body armors: light 2 in the set's colour (C4's recommendation, built);
  - **weapons: light 2 in the set's colour (recommended)**, so a weapon never shines as brightly as a whole set; the
    Soul and Sanguine weapons use 2-3;
  - helmets and legs: none.
- **The set colours** (the client's 216-colour light index, the same for the item and for Attunement in C4's
  `PhaseRegalia.SETS`): zenith 213, ascendant 137, moonless 125, waning 64, meridian 179. **To decide:** zenith's
  213 (pale yellow-white) is CipSoft's Moonsilver light (S1's research, 4.3). **Recommended: 214** (pale warm
  white), changed in both places (the next C4 chat changes `PhaseRegalia.SETS`, S2 the objects).
- **The animation (step 4, one script for all 26):** CipSoft's measured pattern: one still frame of 2,000 ms, then
  12-16 frames of 100 ms in which a pale moonlight gleam runs over the piece from the top left (about every 3.5
  seconds) and the emblem brightens; the robe, the mantle and the tanko may move all the time, as the Soul robes do.
  One layer, looping forever.

## 2. The five sets

| Set (vocation) | The idea | Accent and emblem |
|---|---|---|
| **zenith** (knight) | the full moon at its height: the wall that never breaks; heavy plate, round shapes | one full white-gold disc |
| **ascendant** (paladin) | the waxing crescent, like a drawn bow; lighter scale and leather | a pale blue crescent sweeping upward |
| **moonless** (sorcerer) | the moonless night: deep violet-black cloth with a few starlight pinpoints | the dark ring of the new moon with a star |
| **waning** (druid) | the tide going out: night-blue cloth with sea-teal light that fades east | a waning moon, lit west, fading east |
| **meridian** (monk) | balance: every piece split down the middle | one half lit white-gold, one half night-blue shadow |

### zenith (knight)

- **zenith helm:** a closed great helm, rounded, with a full-moon disc standing behind the crown like a halo; a
  narrow lit visor slit; a gold rim. Smooth and round, where its neighbours have horns and thorns.
- **zenith plate:** broad plate with round pauldrons; the full-moon disc on the chest; gold along the edges. Dark blue
  and round with one bright disc, where the falcon plate is white with wings.
- **zenith greaves:** plate legs with round knee cops (two small discs) and gold bands at the hips.
- **zenith blade:** a straight one-handed sword: night-blue steel with a pale edge, a round disc guard holding the
  emblem.
- **zenith longsword:** a long two-handed sword with a wider blade; the emblem in a round pommel and a disc guard.
- **zenith hatchet:** a one-handed axe whose head is a half disc; the emblem on the socket.
- **zenith greataxe:** a two-handed axe with one broad crescent blade, the full-moon disc set into the blade by the
  haft. Not round like the souleater's double head.
- **zenith mace:** a one-handed mace with a round moon-orb head and a gold collar.
- **zenith warhammer:** a two-handed hammer with a disc-faced head; the emblem on both faces.

### ascendant (paladin)

- **ascendant coif:** a hooded coif with a crescent crest that sweeps up from the brow; a pale blue edge light.
- **ascendant mail:** scale mail with a pale blue crescent across the chest from shoulder to hip, like a drawn bow.
- **ascendant leggings:** scaled legs with crescent knee guards.
- **ascendant bow:** the bow is the crescent itself: two pale blue limbs rising to fine gold tips, a night-blue grip.
- **ascendant crossbow:** a crossbow whose prod is a crescent; the emblem at the tip of a night-blue stock.

### moonless (sorcerer)

- **moonless cowl:** a deep hood with a dark face and two starlight points; the ring emblem on the brow.
- **moonless robe:** a long robe like a night sky: violet-black with a few star pinpoints; the new-moon ring on the
  chest. Clean dark with stars, never the soulmantle's grey smoke.
- **moonless leggings:** dark trousers with a starry hem.
- **moonless wand:** a slim black wand with an open ring head and a star inside the ring.

### waning (druid)

- **waning circlet:** a thin circlet with a teal waning moon on the brow, its light fading east.
- **waning mantle:** a flowing mantle: the left side lit sea-teal, fading to night blue on the right.
- **waning sarong:** a wrapped skirt with a wave-shaped hem, its teal fading east.
- **waning rod:** a pale driftwood rod with a teal waning moon at its head.

### meridian (monk)

- **meridian mengu:** a face mask: the left half lit, the right half in shadow.
- **meridian tanko:** a monk's breastplate split down the middle, light and shadow, the half-moon emblem at the
  centre.
- **meridian hakama:** wide trousers, one leg lit and one in shadow.
- **meridian claws:** a pair of claws, one lit and one in shadow, joined by the emblem.

## 3. What comes after the approval

- **Step 3, the drafts:** by the route S1d sets for Antirra (the owner's D-S1.15: a clean draft, then hand
  finishing), with PixelLab drafts quoted to the owner before every run; only our own pictures as references (these
  emblems and ramps, the placeholders' shapes are CipSoft's and are never a reference); a `SOURCES.txt` entry for each
  run. The owner picks a draft per set.
- **Step 4:** the clean-up to 32 x 32 (CipSoft's outline, light from the top left, one palette per set, `art check`
  and S1d's `art quality`), the animation script, GIFs at 1x and 4x beside a Soul piece; the owner approves each set,
  the armor sets first.
