# The Almanac of the Dark Orders - design (C1)

Written 2026-10-05 by the C1 design chat (`deploy/quest-chats/C1-ALMANAC-DESIGN.md`), with the owner present for the
premise check. This file is the whole design: the map chat (C2) and the build chat (C3) work from it. Shape and rules
as `deploy/LION-SANCTUM-DESIGN.md` (An Ancient Feud) and the six quest designs in `deploy/quests/`.

**Owner's answers at the start (2026-10-05):** the premise stays "The Almanac of the Dark Orders" (D-QC9 confirmed);
the scholar is **a new Darashian stargazer** (not Milos); the finale is **a team boss for 2-5 players at level 200+**;
**no engine diff for a title: achievements only** (D-QC10 answered "achievement only").

**Owner's approval round (2026-10-05, after the independent review):** **keep the boss fight** as designed (the mirrors,
the ring, the bound pack, the marks; 170,000 health); **the book is the keepsake** (no separate house decoration);
**keep Suhayla** as written (the caliph's former astrologer, Shalmar's teacher); **the voice is approved** (every line
of 14.2; single lines may still change at the owner's playtest). Every other D-AL decision stands as recommended.

**How to read it.** Facts from CipSoft or TibiaWiki carry their page name. Everything written for LunarisOT is marked
*ours*. Every NPC line in this design is ours (no source has them); CipSoft's lines of existing NPCs are untouched.
Choices made for the owner are **D-ALn** (section 14), each "to confirm" until the owner answers.

**Fixed by other chats (2026-10-05):** storage keys `Storage.LunarisOT.Almanac.*` in the block 80000-80099 (the Q0
chat, 62366da3: `Storage.LunarisOT` at the end of `data-otservbr-global/lib/core/storages.lua`); KV scope
`player:kv():scoped("lunaris-almanac")`; Quest Log catalog module **100**, mission ids **63101-63107** (rule
59000 + (100 - 59) x 100 + n); action ids **41100-41149** (checked free by Q0 against every map, script and startup
table; 41152 is a quest door, so the block never grows past 41151).

---

## 1. Summary card

| | |
|---|---|
| **Name** | The Almanac of the Dark Orders |
| **Legend (R1)** | In the ruins of Drefia, the dead are finishing an almanac of the moon: a calendar of the nights when a cursed beast can be bound. |
| **Type** | Mission chain, 7 missions in the Quest Log; LunarisOT exclusive; sequel to An Ancient Feud |
| **Level** | 130 to start; the finale 200+ (the whole chain fits 130-250) |
| **Team** | Missions 1-6 alone (friends may come along); mission 7 a team of 2 to 5, each level 200+ |
| **Length** | About 4-6 hours for a first run (estimate); mission 4 needs one night (real minutes :45 to :15 of any hour) |
| **Region** | Darama: Darashia (Domizian, the new stargazer Suhayla), the Hyaena Lairs, Drefia's libraries, the Darashia Wyrm Hills, the Lion Sanctum, and a new crypt reached from Drefia: **the Hall of Phases** |
| **Rewards** | three achievements; the readable *almanac of the moon* (bound: a keepsake for the house that tells when the moon is full); 25 Moon Marks; Hall of Fame firsts (the quest, the boss); the boss's reward chest every 20 hours; the Hall of Phases as a hunting ground with a Moon Hunts entry |
| **Needs** | An Ancient Feud completed (Domizian's reward taken, `GrimvaleQuest.AncientFeud.Questline` = 13) and level 130 |
| **Unlocks** | The Hall of Phases (hunting ground, boss), its shortcut from Drefia, the Moon Hunts hunt "Hall of Phases" (list 4) |
| **New things** | 2 NPCs (Suhayla; the shade of Antaly of Drefia), 4 creatures and 1 boss on existing looks (no new Bestiary/Bosstiary race ids, D-QC7), 1 custom map file (`world/custom/lunaris-hall-of-phases.otbm`), no new sprites |
| **Spoiler date (R12, D-QC12)** | Hint page at release; the full walkthrough four weeks later |

---

## 2. Lore basis

### 2.1 Canon facts used

| Fact | Source (TibiaWiki page) | How the Almanac uses it |
|---|---|---|
| Drefia was a Thaian colony, rich and green, corrupted by the necromancers of the Brotherhood of Bones; the green djinns sank it into sand; the necromancers fled downstairs | [Drefia], [Brotherhood of Bones], [Fertile Darashia (Book)]; Kazzan's lines (s2ward) | The setting; Antaly remembers his green city |
| The Brotherhood's ranks are **Maggot, Hyaena, Death Dealer, Dread Lord** | [Brotherhood of Bones] | Antaly's dry line: Antirra took the rank "Hyaena" as an instruction |
| Drefia's books speak of "the different **Dark Orders**" and of **Houses** (the House of Howls, the House of Winter) and ranks such as Dark Priestess, His Dark Excellency, Dark Brother, Arch Priestess | [Houses, Ascendants and Phases of the Moon in the Different Dark Orders (Book)], [Triamon Has Passed (Book)] (Antrurios, head vivisection and anatomy teacher "in the House of Howls"), [Tarberi Pledges His Services (Book)] (House of Winter), [Natural Toxins and Venoms in the Darashian Desert (Book)] (Dark Priestess Hyllissa Wolfsbane), [Runes and Sigils in the Necromantic Arts (Book)] (His Dark Excellency Grurion Nighthound) | The Dark Orders and the **House of Howls** (anatomy, vivisection: the order that studied the living) |
| Two Drefian moon books exist **only as titles**: *Phases of the Moon and Their Influences on Living Organisms* by **Dark Priestess Antirra Grayhound** (Omrabas' Old Library, first bookcase) and *Houses, Ascendants, Phases of the Moon in the different Dark Orders. A comparative Chart Analysis* by **Antaly of Drefia** (a scroll north of the main library) | [Drefia Library], the two book pages | The two halves of the Almanac; their pages are "cut out", which is why canon shows only the titles. Antaly's scroll is on our map (item 639 at 33019,32352,10, canon text); Antirra's book is not (section 7.1) |
| *Tableau of the constellations* is "a long spreadsheet ... with numbers and unfamiliar names"; *Star Constellations over the Centuries* lies beside Antaly's scroll | [Tableau of the Constellations (Book)], [Drefia Library] | Drefia read the stars; Suhayla's "star-writing" |
| Astrology is canon: astral patterns wax and wane like tides; powerful rituals need the right timing | [Suns and Stars I (Book)], [Suns and Stars II (Book)] | Antirra's premise: the right hour of the right night |
| The necromancers of Drefia make "technical undead", among them "undead beasts of the animal persuasion" | [The Nature of the Undead II (Book)] | The Dark Orders wanted beasts as servants |
| Werehyaenas: "Forbidden books also tell about methods that allow to turn somebody into a were-creature with the help of dark rites"; the shamans "use simple bone talismans to cast spells that could somehow be connected to undead powers" | [Werehyaena], [Werehyaena Shaman] (bestiary texts) | The Almanac is such a forbidden book; its binding works through the shamans' runes |
| An Ancient Feud: the shamans paint runes "seen just once before ... on an artefact from Drefia"; a pact with Drefia's undead; a talking skull overheard the werehyaena leader and **a lich**; Rhargu got talismans "but no food"; the bone shrine burnt with blessed fire broke the pact | [Grimvale Quest/Spoiler], Domizian's transcript (s2ward), our build | The lich is Antirra; the sequel starts in the ashes of that shrine |
| The curse has existed in the Darama desert "since a long time but only few know about it" | Domizian (s2ward) | The House of Howls studied desert werehyaenas centuries ago |
| Werehyaenas roam the **Darashia Wyrm Hills only at night**, one werehyaena and one shaman on top of each hill | [Darashia Wyrm Hills], [Werehyaena] | Mission 4 (the night hunt) |
| The werelions control the curse ("the Gift"); passphrase "The sun guides our hearts. The moon guards our dreams."; a mosaic of a sun and a moon in their sanctum; Heliodor exiled Domizian and "will consider" pardoning him | [Werelion], [Grimvale Quest/Spoiler], Domizian/Heliodor transcripts | Mission 6; the feud moves one step, never settled |
| A moon curse is reversed by a **sun artefact** | Milos (The Curse Spreads, [Golden Symbol of Suon]) | The lion ring is blessed with the sun at the werelions' altar |
| The moon's phases are **full, waning, new, waxing** (the Moon Compass's four answers) | [Moon Compass] | The four chambers and their order |
| The **Moon Phase Statue** (13.20) depicts the moon's phases | [Moon Phase Statue] (items 43495, 43496) | The crypt's light source |
| Drefia had astronomers: the hall north of the great library holds a huge telescope, an astro clock, an armillary sphere, celestial maps and the star books; the huge telescope is "the ideal tool for astronomers" | our map (7.1); [Huge Telescope] | Antaly's scroll lies there; Suhayla has a huge telescope of her own on the palace gallery |
| The Moonshadow Temple carried moonlight "through crevices and by wisely arranged mirrors"; black granite and white marble | [The Moonshadow Temple (Book)] | The mirror idea and the tile set; we never say who built either temple |
| Full moon from server save of the 12th to server save of the 15th; night = Tibian 18:00-06:00 = real :45 to :15 | [Grimvale Mini World Change], [Night]; `GrimvaleMoon`, `AncientFeud.isNight` | The finale's full-moon variant; mission 4 |
| Darashia: caliph Kazzan says Drefia's necromancers "fell under the wrath of the djinns once" and would "lose more than a city" if they challenged Darashia again; **Shalmar** is "the caliph's magician and astrologer" and teaches in the palace | Kazzan, Shalmar transcripts (s2ward), [Shalmar] | Suhayla is the old court astrologer and Shalmar's teacher, living in the study at the top of the caliph's palace. *Ours:* the lucky night she once chose for young Kazzan's sortie against Drefia's dead |
| Omrabas is a comic necromancer (a talking skull) who lost his old library | [The Gravedigger of Drefia Quest/Spoiler], [Omrabas] | An optional cameo line (secret for the curious) |

### 2.2 What is ours (PROPOSAL / OUR LORE)

- **The House of Howls** (a canon name) was the Dark Order that studied the living: blood, bone and beast. Its Dark
  Priestess **Antirra Grayhound** believed that the moon rules the tides of a living body as surely as the tides of
  the sea, and that a were-beast has, on every night, an hour in which "the man sleeps and the beast is masterless".
  At that hour the right words and the right light make the beast obey the one who calls it. (Presented in game as her
  doctrine. Nobody claims she was right about anything but werehyaenas.)
- **Antaly of Drefia** belonged to no house: an astrologer and archivist who compared the calendars of all the Dark
  Orders (their houses, their ascendants, their phases). Antirra used his chart to work out the binding hours and, when
  he objected, bound his shade to her crypt "so that the chart's author would always be at hand".
- **The Hall of Phases**: the House of Howls' crypt for the binding rite, four chambers for the four faces of the moon
  around an inner hall. Its light source is a moon phase statue that "has drunk more full moons than any well in
  Darama" (Antaly), so the crypt needs no night sky. The djinns' sand sealed it with the rest of Drefia.
- **Antirra became a lich** before the city fell (the goal of every necromancer: [Lich] bestiary text) and never
  stopped working. She is the lich the talking skull overheard. While her pact with Rhargu held, she cut her own
  treatise and Antaly's chart out of Drefia's libraries, gave pieces to the shamans to copy the signs (the runes of An
  Ancient Feud; a page of it lay in their bone shrine) and took the rest to her crypt to bind anew. When An Ancient
  Feud broke the pact, she went on without consent; she keeps the almanac chained in moonlight.
- **The Almanac of the Dark Orders** = her treatise joined to Antaly's chart: for every night, the hour of binding.
  Suhayla's fair copy keeps the honest tables of the moon and burns the rites.
- **Left open on purpose:** why the Dark Orders wanted bound beasts (Antaly: "living soldiers for a dead city";
  Suhayla: "against the djinns, I expect"; neither knows); whether the almanac would work on werelions ("not yet, their
  will holds even at the dark of the moon. Leave them. For now." - the almanac's own words); whether Antirra is gone
  for good (she returns every night: the boss's 20-hour cooldown in lore).

### 2.3 Canon-safety check (C-lore 2.10)

| Rule | This design |
|---|---|
| 1. No moon creation myth; a culture's belief only | Nobody explains the moon. Antirra's doctrine is hers; Suhayla calls the moon "a lamp for the night and a clock for those who can read it". No god of the moon is named (Amati stays out). |
| 2. Werecurse mechanics kept (bite/scratch, full-moon onset, nightshade, silver, sun counters moon, werelions in control) | Nothing changes them. The binding is an exploit of the curse, not its cause; the sun-blessed ring counters the moonlight (rule 2's "sun artefacts counter moon curses"); the werelions' creed protects them. |
| 3. Never the curse's origin or the Moonshadow builders | The Dark Orders did not make the curse ("We did not make the curse. We only learnt when to listen to it." - Antaly). The Moonshadow Temple is never mentioned in speech; its tile style is only borrowed. |
| 4. Full moon on the 12th-15th; night on real :45-:15 | The finale's full-moon variant uses `GrimvaleMoon.isFull()` (server-save days 12-14); mission 4 uses `AncientFeud.isNight()`. |
| 5. Nothing from 15.30 (moonsilver, Thalassara, the broken moon, Radiant) | None. No "moon orb" (15.30 has a Lunar Ascension Orb): the light source is the canon moon phase statue. No line claims that nothing ever fell from the sky. |
| 6. Name collisions | Checked on TibiaWiki (search API, 2026-10-05): Suhayla, Antaly (only the book), Antirra (only the book), "House of Howls" (only Triamon's certificate), moonbound, phase keeper, moonwailer, "Hall of Phases", the three achievement names (not among the 583 canon achievements) - no collisions. "Grayhound" is canon's spelling (Captain Greyhound in Carlin is a different name). "Almanac" exists in other canon items (the Spatial Warp Almanac, Almanac of Magic): ours is always "almanac of the Dark Orders". |
| Other | Shalmar keeps his canon role (the caliph's astrologer); Suhayla is his old teacher, a new person. Drefia's real quests (The Gravedigger of Drefia, the Medusa Shield, Necropharus' halls) are not touched; Omrabas gets one optional line. |

---

## 3. The story, mission by mission

### 3.1 Overview

Stage = `Storage.LunarisOT.Almanac.Questline` (80000). R4 verbs in order: search, talk, investigate + kill (side by
side), puzzle, talk/ritual, boss: no two missions in a row share a verb.

| # | Mission (Quest Log) | Verb | Where | Who | Stage |
|---|---|---|---|---|---|
| 1 | Ashes and Ink | search | Darashia, the Hyaena Lairs | Domizian | 1 -> 2 |
| 2 | Borrowed Eyes | talk / decipher | Darashia, the top floor of the caliph's palace | Suhayla | 2 -> 3 |
| 3 | Where the Dead Keep Their Books | investigate | Drefia: the Necromancer Halls' star books, Omrabas' old library | Suhayla's star key | 3 -> 4 (with 4) |
| 4 | Night Hunters | kill (at night) | the Darashia Wyrm Hills | the werehyaena shamans | 3 -> 4 (with 3) |
| 5 | The Hall of Phases | puzzle (the signature moment) | the crypt below Drefia | Antaly's shade | 4 -> 7 |
| 6 | Sun Guides, Moon Guards | talk / ritual | Darashia, the Lion Sanctum | Domizian, Heliodor | 7 -> 9 |
| 7 | The Binding Night | boss (team) | the binding circle of the Hall of Phases | Antirra Grayhound; then Suhayla, Domizian | 9 -> 12 |

Missions 3 and 4 run side by side (both start at stage 3, both end at 4): the player chooses the order, and goes
back to Suhayla once for both (R13).

### 3.2 Mission 1: Ashes and Ink

- **Goal:** find out what the dead paid the werehyaenas for. **Where:** Domizian's house (Darashia), the bone shrine
  in the Hyaena Lairs (33200-33201,32440-32441,11, by the dragon skeleton). **Who:** Domizian. **Verb:** search.
- **Start:** Domizian, An Ancient Feud done (its stage 13), level 130+: "mission" -> his three-part offer and the
  question (4.3). "yes" -> stage 1. Below level 130 he answers in the world's words and sets nothing. Anything but
  "yes" -> his decline line.
- **What the player does:** goes down into the Hyaena Lairs to the shrine they burnt in An Ancient Feud and uses its
  stones or the skull (any of the five shrine items: aid 41100, set at startup). On stage 1: message *ours* "You sift
  through the cold ashes of the bone shrine. Beneath the soot lies a page, scorched at the edges." + the **scorched
  page** (section 6) -> stage 2. Other times, once the player has burnt the shrine (An Ancient Feud stage 7+): "You find
  nothing in the ashes but splinters of bone." (*ours*); before that the stones behave as they always did.
- **Can go wrong / restart (R9, R20):** the page lost -> the shrine gives it again on stage 2 when the player holds
  none ("lost" by the world, no NPC needed). The burnt torch of An Ancient Feud is not needed.
- **Optional (R26):** Rhargu, asked about the "dead one" or "lich", says the lich came back after the fire, sniffed the
  ashes and left angry (4.5). A Skull at night adds that the lich's voice was "like frost on a grave" and that **she**
  asked about the moon (the first hint that the lich is a woman).
- **Quest Log (stage 1):** "Domizian fears that the dead of Drefia have not given up on the werehyaenas. Something was
  paid for with the shamans' talismans. / Search the ashes of the bone shrine you burnt in the Hyaena Lairs, by the
  dragon skeleton. Domizian asked you to take anything written to Suhayla, the old stargazer at the top of the
  caliph's palace in Darashia."
- **Quest Log (done, 2+):** "You found a scorched page in the ashes of the bone shrine."
- **Test:** `al1_ashes` (section 11).

### 3.3 Mission 2: Borrowed Eyes

- **Goal:** have the page read. **Where:** the study at the top of the caliph's palace (exact square: 7.1).
  **Who:** Suhayla (new NPC, 4.1). **Verb:** talk.
- **What the player does:** "page" (or "mission", "domizian", "almanac") with the scorched page -> her six-part reading
  (4.1): the star-writing of Drefia, Antirra Grayhound's treatise, Antaly's chart in the margin, "someone is binding
  these into one book", **the ink in the margin is new**, where to look (Drefia's libraries; the shamans she watches
  through her telescope on the Wyrm Hills at night). She keeps the page and gives the **star key** -> stage 3.
  Without the page: "Bring me the page first. My eyes are old, but they cannot read what is not here." (*ours*).
- **Restart:** "lost star key" -> a new key (4.1).
- **Quest Log (stage 2):** "You found a scorched page in the ashes of the bone shrine. / Bring it to Suhayla, the old
  stargazer. She lives in the study at the top of the caliph's palace in Darashia."
- **Quest Log (done):** "Suhayla read the scorched page: a page of 'Phases of the Moon and Their Influences on Living
  Organisms' by the Dark Priestess Antirra Grayhound, with signs from Antaly of Drefia's chart in the margin. Someone
  is joining them into one almanac, and the ink is new."
- **Test:** `al2_reading`.

### 3.4 Mission 3: Where the Dead Keep Their Books

- **Goal:** find the two works. **Where:** Drefia's Necromancer Halls (z10): the star study north of the great
  library, an astronomers' hall with a huge telescope and an armillary sphere (Antaly's scroll, item 639 at
  33019,32352,10, read from the aisle at 33020,32352); and Omrabas' old library on the floor below, beside the
  star-shaped room (Antirra's treatise: the first bookcase, 32992,32443,11; the way in is a loose stone pile at
  32995,32449,10 that a shovel opens, and a rope leads back up). **Who:** the star key. **Verb:** investigate.
- **What the player does:** uses Antaly's scroll and the treatise's bookcase **while carrying the star key** (anywhere
  in the backpack; the key is a plain paper that cannot be "used with" anything, so the objects check for it, as An
  Ancient Feud's column checks for the worn ring). Both objects get aid 41101/41102 at startup; whenever the
  conditions below do not hold, the handler returns false and the object behaves as always (the scroll shows its
  canon text, the bookcase opens).
  - Antaly's scroll, stage 3, carrying the key: "You hold the star key against the scroll. The signs along its edge
    match the key, but the chart itself is gone: someone has cut it out with a fine blade. Tucked into the binding is
    a slip of parchment." + the **slip of parchment** (section 6); flag `Library` bit 1. Again: "The chart has been cut out
    of this scroll." (all *ours*)
  - The treatise's bookcase, stage 3, carrying the key: "Among the dusty volumes you find a binding with star-signs
    on its spine: 'Phases of the Moon and Their Influences on Living Organisms'. Its pages have been cut out, not long
    ago." Flag `Library` bit 2. Again: "Antirra's treatise is an empty binding."
- **The slip** (readable with the key, 5.4): "Cut for the pack, to be copied. The rest to the Hall of Phases, to be
  bound anew. - A. G." The player now knows two names Suhayla will explain.
- **Guards:** Antaly's scroll can be picked up and the bookcase pushed or rotated; a move or rotate guard keeps every
  map object with an Almanac aid in place (10.4, as Child of Destiny does).
- **Fair secrecy (R7):** Suhayla tells where both works stood ("the star books north of the great library" and "a
  small library walled up beside the hall of the five altars, one floor below: dig down to it from above, where the
  stones lie loose"), to carry her key, and to bring a shovel and a rope ("the dead bury their libraries too"); the
  Quest Log repeats it. No wiki needed.
- **Restart / lost:** the slip lost -> Antaly's scroll gives it again while the player holds none (stage 3).
- **Quest Log (stage 3):** "Find Antirra Grayhound's treatise and Antaly of Drefia's chart in the libraries below
  Drefia, and look at them while you carry Suhayla's star key. / Antaly's chart lay with the star books north of the
  great library of the Necromancer Halls. Antirra's treatise is in a small library walled up beside the hall of the
  five altars, one floor further down: dig down to it from the floor above, where the stones lie loose, and bring a
  rope. / Antaly's chart: found / not yet / Antirra's treatise: found / not yet"
  (+ when both: "Bring the slip to Suhayla, with what the shamans carry.")
- **Quest Log (done, 4+):** "Both works were cut out of their bindings. A slip in Antaly's scroll read: 'Cut for the
  pack, to be copied. The rest to the Hall of Phases, to be bound anew. - A. G.'"
- **Test:** `al3_library`.

### 3.5 Mission 4: Night Hunters

- **Goal:** take the chart pieces the shamans copied their runes from. **Where:** the tops of the two Darashia Wyrm
  Hills north of Darashia: the **north hill** (its top floor, z5, 33239-33248 x 32263-32274) and the **south hill**
  (z6, 33252-33258 x 32323-32327); both are reached by levitating (or a stack of parcels), as in real Tibia (7.1).
  **Who:** the werehyaena shamans of the night. **Verb:** kill.
- **The night spawn (real Tibia, missing on our server):** TibiaWiki: since 12.40 one werehyaena and one werehyaena
  shaman spawn on top of each hill **at night, instead of the wyrms**. Our spawn file has only the four wyrms. C3 adds
  the swap (10.7: a small day/night spawner for these four squares, so no monster type changes globally: wyrms also
  live on the surface near Port Hope and in Zao, where nothing must change).
- **What the player does:** at night (Tibian 18:00-06:00, real :45 to :15, a half-hour window every hour: R14),
  kills the shaman on a hilltop. Every player the Moon Hunts rule credits (the damage map, a summon's damage for its
  master, a party sharing experience; staff never) who is on stage 3 and holds no piece from that hill gets it at once:
  "Clutched in the shaman's paw you find a torn piece of a chart, painted over with runes." (*ours*) + **torn piece of
  a chart** (marked north/south by a custom attribute); flag `Hills` bit 1 (north) or 2 (south).
- **R10/R11/R15:** two kills in all; guaranteed for every credited player; a party shares it; a kill by someone else
  only costs the 90-second respawn.
- **Restart / lost:** a lost piece comes back from the next shaman on that hill (the drop checks the pieces held, not
  the flag).
- **Day feedback (R8):** the hilltops hold wyrms by day; the Quest Log says the shamans come out at night, and Suhayla
  says so too.
- **Quest Log (stage 3):** "Suhayla sees werehyaena shamans on the tops of the two Wyrm Hills north of Darashia at
  night. Whatever they copied their runes from, they carry it still. / They come out only at night: from 18:00 to
  6:00 by the world's clock. / North hill: piece found / not yet / South hill: piece found / not yet" (+ both:
  "Bring both pieces to Suhayla.")
- **Quest Log (done):** "You took two torn pieces of a chart from the shamans of the Wyrm Hills."
- **Test:** `al4_hills` (+ `al4b_night_spawner`).

### 3.6 Back to Suhayla: the story turn (R5)

With the slip and both pieces, and Antirra's empty binding found (`Library` bit 2): "mission" (or "chart", "slip",
"pieces") -> her four-part reveal (4.1). She joins the pieces into **Antaly's chart** (section 6) and reads the slip: "A. G."
is Antirra Grayhound, and it is the same hand as the new ink in the margin. "Either the Dark Priestess had a very
patient copyist, or she is not as dead as a woman of her age ought to be." The chart's four moons are the key to the
Hall of Phases; she says where its seal is (the four fires of the ritual room south of the star study: 7.1). She keeps
the slip and the pieces. -> stage 4. Something missing: she names the first missing thing (four lines, 4.1, *ours*).

### 3.7 Mission 5: The Hall of Phases

- **Goal:** get into Antirra's inner hall. **Where:** the seal in Drefia (the ritual room south of the star study: four
  altar fires in a cross around an empty floor, 7.1) and the new crypt. **Who:** Antaly's shade (4.2). **Verb:** puzzle.
- **The seal:** any of the four fires (aid 41104) used **while carrying Antaly's chart**, stage 4+: "You hold
  Antaly's chart up between the four fires. One after another they flare - north, east, south, west - and the floor
  between them gives way to light." (`CONST_ME_HOLYAREA` on each basin in that order, the moon's order around the
  chart's edge) -> the crypt's vestibule, `Seal` = 1 (the crypt knows the player). Without the chart: "The fire burns
  with an ordinary, unhelpful light." From then on (`Seal` 1+) any player may simply use a fire: "The four fires lean
  towards you, as if they remembered your chart." (all *ours*). Players before stage 4 without `Seal` get the
  ordinary light line too (the basins are plain scenery to everyone else).
- **Inside:** the vestibule with Antaly's shade (hints: mirrors, seal, the new moon) and its way back to the ritual
  room (aid 41131); the vestibule's moonlight takes every player with `Seal` 1+ straight to the gate hall (aid 41106,
  and back: 41130), so the catacombs (a hunting ground of moonbound werehyaenas, shamans, phase keepers and
  moonwailers for levels 200-300) are never in a level-130 player's way. The gate hall's **Gate of Phases** sends the
  team that stands on its five stones into a free **wing**: four chambers around the moon's road (three identical
  wings, so up to three teams play at once: 7.3). Each wing's seal opens into a passage that ends in the shared inner
  hall.
- **The signature moment (R3), in detail: 3.8.** Solved -> stage 5 and `Seal` = 2 (for good: the shortcut).
- **The inner hall:** the almanac lies on a lectern, chained in moonlight. Using the lectern (aid 41110): "As you reach
  for the almanac, the moonlight around it hardens like frost. You cannot touch it." Then Antirra's echo (a lich image
  that appears with an effect and fades after five seconds, monster speech): "So the reader has come to read." / "Read
  on, little reader. The next binding night is tonight. And tomorrow night. And every night after." -> stage 6.
- **Back to Domizian (story beat):** "mission" (or "almanac", "antirra", "lich") -> his four-part answer (4.3) ->
  stage 7.
- **Quest Log (stage 4):** "Suhayla joined the pieces into Antaly's chart. Its four moons are the key to the Hall of
  Phases, a crypt of the House of Howls below Drefia. / Carry the chart to the ritual room south of the star study in
  the Necromancer Halls and use one of its four fires."
- **Quest Log (stage 4, inside the crypt; the text checks the place):** "Antaly of Drefia's shade haunts the Hall of
  Phases. / Walk the moon's road: turn the mirrors so that the light of the moon statue crosses the four chambers in
  the moon's order - full, waning, new, waxing - and reaches the seal of the inner hall."
- **Quest Log (stage 5):** "The seal of the inner hall is open. / See what Antirra keeps there."
- **Quest Log (stage 6):** "Antirra Grayhound's almanac lies in the inner hall, chained in moonlight. She is a lich,
  and she means to bind the werehyaenas on one of the coming nights. / Tell Domizian."
- **Quest Log (done, 7+):** "You saw the almanac of the Dark Orders in its chains of moonlight. Domizian sent you to
  his king for the light of the sun."
- **Tests:** `al5_seal`, `al5b_moon_road`, `al5c_inner_hall`.

### 3.8 The signature moment: the moon's road

**What the player sees.** Each wing is a square of four chambers, 9 x 9 inside, with the moon phase statue in the
first. A pale beam of light leaves the statue and runs along the floor; standing mirrors on the chamber floors turn
it at right angles; narrow slits in the walls between the chambers let it through. In each chamber a floor relief of
one phase of the moon lies on the light's proper path. The chamber of the new moon has no light of its own: in the
dark, only the beam shows where it runs.

The wing, square by square (wing coordinates: x east 0-20, y south 0-20; one character per square; C2 maps it 1:1
and may mirror or rotate the whole wing as long as the table below is updated with it):

```
          x 0         1         2
            012345678901234567890
       y  0 #####################
          1 #.........#.........#      FULL (north-west)     WANING (north-east)
          2 #.SS......#..l...m..#
          3 #.SS..F.a.#.........#      S  moon phase statue (item at (3,3), picture 2x2): light leaves at (4,3), east
          4 #.........#.........#      F W N X  the reliefs of the full, waning, new and waxing moon (floor)
          5 #....c..b.>..d......#      a..m  turnable standing mirrors (c, l, m = decoys)
          6 #.........#.........#      > v <  light slits in the walls (light passes, players do not)
          7 #.........#..W......#      @  the seal of the inner hall (the inner hall lies west of it)
          8 #.........#..e.f....#      #  wall (doors for players: 7.3)
          9 #.........#.........#
         10 #####v#########v#v###
         11 #.........#.........#      WAXING (south-west)   NEW (south-east, unlit)
         12 #.........#.........#
         13 #.........#....g.h..#
         14 #.........#.........#
         15 #.....j...<...N..i..#
         16 #.........#.........#
         17 @..X..k...#.........#
         18 #.........#.........#
         19 #.........#.........#
         20 #####################
```

The right path, square by square: (4,3) east - F (6,3) - a (8,3) south - b (8,5) east - slit (10,5) - d (13,5) south -
W (13,7) - e (13,8) east - f (15,8) south - slit (15,10) - g (15,13) east - h (17,13) south - i (17,15) west - N (14,15)
- slit (10,15) - j (6,15) south - k (6,17) west - X (3,17) - the seal (0,17).

Exact squares (the same coordinates):

| Chamber | Light enters | Mirrors (right setting) | Relief on the path | Light leaves |
|---|---|---|---|---|
| FULL (north-west) | the statue (item at (3,3), its picture over (2,2)-(3,3)), beam starts at (4,3) going east | a (8,3) "\\"; b (8,5) "\\"; c (5,5) decoy | full moon (6,3) | slit (10,5) east |
| WANING (north-east) | (11,5) going east | d (13,5) "\\"; e (13,8) "\\"; f (15,8) "\\"; l (13,2) and m (17,2) decoys | waning moon (13,7) | slit (15,10) south (the decoy slit (17,10) skips the waning relief) |
| NEW (south-east) | (15,11) going south | g (15,13) "\\"; h (17,13) "\\"; i (17,15) "/" | new moon (14,15) | slit (10,15) west |
| WAXING (south-west) | (9,15) going west | j (6,15) "/"; k (6,17) "/" | waxing moon (3,17) | the seal (0,17) |

The wrong order, in two places: in FULL, b "/" sends the light west to the decoy c; c "/" sends it south through the
slit (5,10) into WAXING before WANING and NEW; c "\\" sends it north into the wall. In WANING, d "/" sends it north
to the decoy l, which (on "/") turns it east to the decoy m, which (on "\\") turns it south through the slit (17,10)
into NEW without passing the waning relief. Both are the "out of order" case below.

Mirror rules: "/" turns east to north, north to east, west to south, south to west; "\\" turns east to south, south to
east, west to north, north to west. A mirror always turns the light (it never lets it through). Walls stop it; slits
let it pass; players and creatures never block it. Every wrong setting ends at a wall, early or after an "out of
order" chamber. **Checked by a tracer over all 8,192 settings (2026-10-05):** exactly one path reaches the seal, and
it lights the reliefs in the moon's order; 256 settings enter NEW out of order, 1,024 enter WAXING out of order; no
beam ever crosses a player door (7.3). C3's unit test repeats this. The standing mirror's two sprites (2453, 2454;
real Tibia's "standing mirror", map-only furniture) are the two settings; C2 decides which sprite reads as "/" in the
editor and notes it.

**Every action and its feedback (R8), all *ours*:**

| Moment | Message / effect |
|---|---|
| Using a mirror (or the client's "Rotate" on it: the rotate guard sends it to the same handler) | the mirror turns (2453 <-> 2454) + "You turn the mirror." The beam is drawn again at once. |
| The beam (always, while the wing is in use) | every 2 seconds a distance effect along every straight run (`CONST_ANI_SMALLICE`, pale blue; C3 may pick a whiter one) and a small effect where it ends (`CONST_ME_ICEAREA` at the wall); **and (D-AL31, owner 2026-10-05) an ice effect on every square of the road, as in the website's hero picture**, so players see the whole path at once |
| The beam crosses a relief in the right order | the relief glows (`CONST_ME_MAGIC_BLUE` on its square every 2 s) and, the first time per attempt: "Moonlight falls on the relief of the waning moon. The carving begins to glow." (one line per phase) |
| The beam ends at a wall | "The moonlight spills against the wall and fades." (at most once per mirror turn) |
| The beam enters a chamber out of order | that chamber's relief flickers dark (`CONST_ME_POFF`) + one of: "The relief of the waxing moon flickers and goes dark. The moon cannot wax before she has waned." / "The relief of the new moon flickers and goes dark. The moon must wane before she is new." |
| The beam reaches the seal | the success sequence below (only the right path reaches it, so all four reliefs are lit in order) |

**Success sequence (the click).** "The light runs along the moon's road. One after another the reliefs blaze: the full
moon, the waning moon, the new moon, the waxing moon." (the four reliefs flash in order, 0.5 s apart, then the statue,
`CONST_ME_HOLYAREA`). Two seconds later: "Silver light floods the seal of the inner hall. With a sound like a held
breath let go, the stone slides aside." (the seal transforms to its open state; behind it a short passage ends in a
one-way forcefield into the shared inner hall). Antirra's voice from beyond the seal (monster speech, no creature):
"Who walks the moon's road in my house?" Every player in the wing on stage 4 moves to stage 5, and every player in the
wing gets `Seal` = 2.

**How it works for a team.** The whole wing belongs to the team the gate sent in (one to five players): anyone can
turn any mirror; everyone sees the same beam; everyone inside gets the stage. Nobody else can enter that wing while it
is in use (R28: no one blocks another team; the other two wings stay free). The inner hall behind the wings is one
shared room without monsters, so teams meet there as they do before any lever boss.

**How it resets (R9).** A failed attempt needs no reset: turn the mirror the light went wrong at. The wing resets
(mirrors back to their start settings, reliefs dark, seal closed) when its team leaves, after 15 minutes ("The
moonlight fades. The hall sends you back to its gate." and the team is moved to the gate), or when the server starts.
Start settings: every mirror on the wrong setting except a and i (so the first chamber already shows the light moving),
and the decoys c "\\", l "/", m "\\" (so the first light ends at FULL's north wall, not in an "out of order" chamber);
C3 keeps them in the lib's table.

**Players who solved it before** (`Seal` = 2, the shortcut): the **Door of Phases** in the gate hall (a quest door
for `Seal` = 2) leads straight into the inner hall, so later boss runs skip the wings ("The moon's road remembers
you." the first time it opens for them). A team that mixes solvers and newcomers takes a wing together; the solvers
may simply help turn mirrors.

### 3.9 Mission 6: Sun Guides, Moon Guards

- **Goal:** the light of the sun for the fight. **Where:** Domizian's house; the lower Lion Sanctum (Heliodor, through
  the shortcut of An Ancient Feud); the altar of the sun and the moon (33097,32266,11, the north-east mosaic square in
  front of it: 33097,32267,11). **Who:** Domizian, Heliodor. **Verb:** talk + ritual.
- **What the player does:** Domizian (stage 6 -> 7, 4.3) sends the player to his king. Heliodor, "almanac" (or
  "domizian", "curse", "antirra"), stage 7 -> his four-part answer (4.4) -> stage 8. Then, **wearing the lion ring**
  (the ring Domizian gave in An Ancient Feud, 34080) on the mosaic square in front of the altar, the player says the
  werelions' words in normal chat: "The sun guides our hearts. The moon guards our dreams." (An Ancient Feud's phrase
  listener, `AF.normalize`, gets a second place: the altar.) -> "The sun of the mosaic begins to glow. Warmth flows
  into your lion ring." (*ours*), `CONST_ME_HOLYAREA`, the ring gets the description "It is warm to the touch, as if it
  held a little of the sun." (*ours*), `Ring` = 1 -> stage 9.
- **Can go wrong:** not wearing the ring: "Nothing happens. Perhaps the ring Domizian gave you should be on your
  finger." (*ours*, only on stage 8 and only next to the altar). A lost ring: Domizian's "lost lion ring" (An Ancient
  Feud) gives a new one; on stage 8+ the altar blesses the new ring the same way (`Ring` stays 1, the description is
  set again).
- **The feud moves a step (R5):** Heliodor admits "a king may be wrong once. Twice is a habit". After the finale he
  sends Domizian a messenger and a question about his mane (4.3). Never a pardon.
- **Quest Log (stage 7):** "Only sunlight breaks a ward of moonlight. Domizian asked you to tell Heliodor, the
  werelions' king, what you saw. / Heliodor is in the lower part of the Lion Sanctum."
- **Quest Log (stage 8):** "Heliodor lets the pride's sun answer you. / Wear the lion ring, stand on the mosaic before
  the altar of the sun and the moon in the sanctum and speak the werelions' words: 'The sun guides our hearts. The moon
  guards our dreams.'"
- **Quest Log (done, 9+):** "The sun answered at the altar. Your lion ring holds its warmth."
- **Tests:** `al6_heliodor`, `al6b_altar` (the phrase through GOD's client, as `af4_ritual`).

### 3.10 Mission 7: The Binding Night (the finale)

- **Goal:** stop the binding. **Where:** the inner hall's lever (five squares) and the binding circle behind it (one
  BossLever room, as every lever boss has). **Who:** Antirra Grayhound (8.6), a team of 2-5, each level 200+ and on
  stage 9+ (helpers who finished may come and get loot: R15, D-QC13).
- **Any night:** the fight is open every day of the month (no waiting gate, R14). **Under the full moon** (the
  server-save days 12, 13 and 14, as the Full Moon event) she is stronger and every participant gets an extra reward
  roll and the chance of the achievement "Once in a Full Moon" (8.6, 9). The lever says so before the fight: "The full
  moon looks down the shafts of the binding circle." (*ours*)
- **After the kill:** the reward chest (every participant, R15); players on stage 9 -> 10 (those the chest rewards,
  and any stage-9 player inside the circle at the kill, so a player who only clouded mirrors is not left out). The lectern in the inner
  hall now gives each such player the **almanac of the Dark Orders** once: "The frost is gone. You take the almanac of
  the Dark Orders." (*ours*) (`lost almanac`: the lectern gives it again on stage 10 while the player holds none).
  Antaly (stage 10+): his dry thanks (4.2).
- **Suhayla, "almanac" with the almanac (stage 10 -> 11):** her last reading (4.1): she burns the rites, keeps the
  bound book and gives the **almanac of the moon** (her fair copy, bound; it tells when the moon is full) + 25 Moon
  Marks + the achievement "Bound to Fail".
- **Domizian, stage 11 -> 12 (the epilogue):** the king's messenger and the question about his mane (4.3); the quest
  is complete, and the first character to get here gets the Hall of Fame "first to complete The Almanac of the Dark
  Orders".
- **Quest Log (stage 9):** "Antirra Grayhound draws her strength from the moonlight of four mirrors and from the
  werehyaenas she binds. Wear your lion ring and touch her lit mirrors: its sunlight clouds them and frees any bound
  werehyaena standing near. / Face her in the binding circle behind the inner hall: a team of two to five, everyone
  level 200 or higher. Under the full moon, from the 12th to the 15th, she is stronger."
- **Quest Log (stage 10):** "Antirra Grayhound is destroyed, for tonight. / Take the almanac of the Dark Orders from
  the lectern in the inner hall and bring it to Suhayla."
- **Quest Log (stage 11):** "Suhayla burnt the binding rites and gave you a fair copy of the almanac's tables. /
  Domizian may have news."
- **Quest Log (done, 12):** "The werehyaenas of Darama howl only at the moon again. Heliodor sent Domizian a messenger:
  not a pardon, not yet, but a question about his mane."
- **Tests:** `al7_lever`, `al7b_mechanics`, `al7c_reward_rule`, `al7d_end`, `al_full` (section 11).

### 3.11 The checklist items in the story

- **Story turns (R5):** the ink in the margin is new (mission 2); the slip is signed A. G. and the author is the lich
  (3.6); Antaly is her prisoner, not her partner (mission 5); Heliodor admits he was wrong (mission 6).
- **Dry humour (R6):** Antaly ("some of the dust was the last visitor"; "a masterpiece of tidiness"; the rank Hyaena);
  Suhayla (the stairs, Shalmar, the academy that never answered her letter); Omrabas' borrowed book; Domizian ("Do not
  tell him that"); Rhargu wanting food again; the achievement "Off the Leash".
- **Fair secrecy (R7, R12):** every required place is named in game: the shrine (Domizian), the two works (Suhayla,
  Quest Log), the hills (Suhayla, Quest Log), the seal (Suhayla), the puzzle's order (the chart's text, Antaly, Quest
  Log), the ring and the words (Heliodor, Quest Log), the boss mechanics (Quest Log, Antaly).
- **Feedback for every action (R8):** every use, mirror, seal, lectern, altar, lever and kill step has a message
  (sections 3 and 5).
- **"lost <item>" (R20):** star key (Suhayla), almanac (the lectern), ring (Domizian, An Ancient Feud); the page,
  slip and pieces come back from where they were found.
- **Shortcut after the finale (R20):** the four fires let everyone who has entered once (`Seal` 1+) in without the
  chart; the vestibule's moonlight takes them past the catacombs to the gate hall (and back); the Door of Phases takes
  those who walked the moon's road (`Seal` 2) straight into the inner hall; the vestibule's way out leads back to the
  ritual room.

---

## 4. NPCs

Conventions (D-quest-design section 3): keywords the NPC answers are in {braces}, one to three per message; long
answers are split into messages ending in " ..."; yes/no questions end with "?" and decline on anything but "yes";
**unknown words get silence**; farewell and walk-away differ; "mission" repeats the current step. British spelling, no
modern words, no "LunarisOT". "Tibia" only as the world's name (D-QC11). **Every line below is ours** (D-AL20).
Quest lines are state tables keyed by `Storage.LunarisOT.Almanac.Questline` (stage) unless said otherwise. Inside the
tables the NPC tags are written with escaped pipes (`\|PLAYERNAME\|`, `\|TIME\|`); in the Lua files they are the usual
`|PLAYERNAME|` and `|TIME|`.

### 4.1 Suhayla, the stargazer (new)

- **Who:** an old Darashian woman, once the caliph's astrologer and Shalmar's teacher, still living in the old
  astrologers' study at the top of the caliph's palace, with a huge telescope on its gallery. **Archetype:** the dry,
  devout old scholar: measured, kind, never in a hurry, quietly proud; she calls younger people "child". Distinct from
  Domizian (the earnest exile) and from Antaly (the pedant).
- **Place:** the study on the top floor of the caliph's palace, 33221,32400,5 (7.1); a huge telescope (750) created
  at startup at 33223,32396 by the railing of the gallery (the palace has none today). `walkRadius` 1.
- **Look:** Oriental (lookType 150, female), head 0 (white veil), body 88 (deep blue), legs 0 (white), feet 114
  (dark), addons 1. Drawn with `tools/creatureimages` (2026-10-05); C3 shows the owner the picture before the build.

**Greeting, farewell, walk-away**

| When | Line |
|---|---|
| Greeting | "Daraman's blessings, \|PLAYERNAME\|. Catch your breath; the stairs are the price of the view. Have you come for the {stars}, or for an old woman's {advice}?" |
| Greeting while stage 2 and holding the scorched page | "Daraman's blessings, \|PLAYERNAME\|. You smell of smoke and old ink. Domizian sent you, didn't he? Show me that {page}." |
| Farewell | "May your nights be clear, \|PLAYERNAME\|." |
| Walk-away | "Gone, like a shooting star. They never say goodbye either." |

**Plain topics (any stage)**

| Keyword(s) | Answer |
|---|---|
| name | "Suhayla. My father named me after a star of the south. I have spent seventy years trying to deserve it." |
| job | "I am a stargazer. I chart the moon, the stars and the two {suns}, and I keep the {almanac} of their courses. I did it for the {caliph} once. Now I do it for the sky, which pays less and complains less." |
| time | "It is \|TIME\|. By the stars, that is; the stars are never late." (C3: the world-time tag or `getFormattedWorldTime()`) |
| advice | "Look up more often. Most people walk through their whole lives with their eyes on the road, and then wonder why the road is all they know." |
| stars, sky, heavens | "The stars are Daraman's mirror: the soul can be read in them, if one is patient. Daraman taught us to look inward to rise. I have always found it easier to look upward first." |
| moon | "The moon is a lamp for the night and a clock for those who can read it. Full, waning, new and waxing: the four {phases}, and she changes them every few nights. Some say the faces mean more. Some of those people are dangerous." |
| phases, phase | "A child can learn the phases in an evening. A fool can spend his whole life looking for secrets in them. Drefia was full of such fools, and some of them were not fools at all. That was the trouble." |
| suns, sun, fafnar, suon | "Fafnar and Suon, the two suns. Suon chases Fafnar across the sky, and so we have day and night. I prefer the night. It is better lit for my purposes." |
| almanac (whenever no quest line below answers it) | "Every stargazer keeps an almanac: the courses of the moon and the suns, written down night after night, so that those who come after need not climb these stairs." |
| telescope | "Careful. That lens came all the way from Venore and cost more than this room. Look through it if you like, but do not touch it." |
| caliph, kazzan | "Caliph Kazzan, may Daraman guide him. In his youth he asked me for a lucky night to ride against the dead of Drefia. I gave him one. He has trusted my eyes ever since, though now he lets {Shalmar} use his." |
| shalmar | "Shalmar was my pupil. He reads the stars well enough now to be the caliph's astrologer, and well enough to know that he should not argue with me." |
| palace, study | "The caliph's grandfather built these rooms for his astrologers, nearer the sky than the throne. Shalmar teaches downstairs now; I kept the stairs. Nobody else wanted them." |
| kasmir, muhaydin | "Kasmir keeps the Muhaydin and the souls that climb it. I keep the stars above us all. We get along very well, because we rarely meet." |
| mazarius | "Mazarius studies ascension in a cellar. A man who wants to reach the heavens should at least live above the ground." |
| domizian (stage 0) | "The scholar by the harbour? Polite, learned, and awake at the strangest hours. On nights of the full moon his lamp burns until dawn. I have never asked him why. A woman who spends her nights on a roof should not ask others about their sleep." |
| domizian (stage 1+) | "He sent you? Then he trusts you. He trusts very few people, and he is right to." |
| daraman | "Daraman taught that every soul may ascend. He never said anything against looking at the stars while one waits." |
| gods | "The gods made the stars, the priests say. I only count them." |
| drefia | "A Thaian colony once, green and full of strangers with new ideas, if the old books are true. Then the Brotherhood of Bones came with older ideas, and the djinns came with sand." |
| necromancer, necromancers, brotherhood | "They read the stars in Drefia too. Not to see the heavens, but to know when the heavens were not looking." |
| hyaena, hyaenas, werehyaena, werehyaenas | "In my youth I thought the hyaenas of the desert were only beasts. My grandmother said the moon makes some men forget they are men. I called it a fairy tale. I have been wrong about very few things in my life; that was one of them." |
| darashia | "The finest sky in the world, and the dust to prove it." |
| thais | "A noisy city under a smoky sky. They say you cannot count three stars above Thais on a clear night, and I believe it." |
| edron | "Edron's academy has fine telescopes at the top of its towers. I once wrote to ask what they look at. They have not answered in thirty years." |
| ankrahmun | "The pharaoh's priests watch the stars as well, but only to learn when to wake their dead. A poor use of a good sky." |
| venore | "The Venoreans sell lenses, maps and promises. Two of the three are worth buying." |
| carlin | "The druids of Carlin read the weather in the leaves, I hear. I read it in the sky. The sky does not fall off the trees in autumn." |
| tibia, world | "The world is small when you look at it from up here. Smaller still from the stars, I imagine." |
| excalibug | "A sword made from a fallen star, they say. Every few years someone climbs these stairs to ask me where it fell. I tell them all the same: I only count the ones that stay up." |
| ferumbras | "Some men want to rise to the heavens. Ferumbras wants to own them. The stars, I am glad to say, are not for sale." |
| antirra, grayhound (stage 3+) | "Antirra Grayhound, Dark Priestess of the House of Howls. She wrote a book about the moon and the living, and then she stopped being one of them." |
| antaly (stage 3+) | "Antaly of Drefia made the tidiest charts I have ever seen, and I have seen my own." |
| howls, house (stage 3+) | "One of the Dark Orders of Drefia. The House of Howls studied the living: blood, bone and beast. An unpleasant house. I am glad it fell down." |

**Quest topics by stage**

| Stage / condition | Keyword(s) | Answer | Changes |
|---|---|---|---|
| 0, or An Ancient Feud not done | mission, quest | "Unless you can carry the moon up these stairs, I have no task for you." | - |
| 1 | mission | "Domizian's errand? Then go and search those ashes. I will be here. I am always here; that is the advantage of old knees and a long staircase." | - |
| 2, without the page | page, mission | "Bring me the page first. My eyes are old, but they cannot read what is not here." | - |
| 2, with the scorched page | page, mission, domizian, almanac | **The reading** (six messages, below) | page taken; + star key; stage 3 |
| 3, not all found | mission, almanac | "Antirra's treatise and Antaly's chart are in the libraries below Drefia: with the star books north of the great library, and in a small library walled up beside the hall of the five altars, one floor further down. Dig down to it from the floor above, where the stones lie loose. Carry my {star key} when you look at them, and take a shovel and a rope. And bring me whatever the shamans on the Wyrm Hills carry at night." | - |
| 3 | star key, key | "My key to the star-writing of old Drefia. Carry it, and you will know the signs when you see them, even if you cannot read them as I do." | - |
| 3-4, holding no star key | lost star key, lost key | "Lost it already? Here. I drew a second one while you were climbing; I know adventurers." | + star key |
| 3, the slip and both pieces held and the treatise found | mission, chart, slip, pieces | **The reveal** (four messages, below) | slip and pieces taken; + Antaly's chart; stage 4 |
| 3, something missing (she names the first that applies) | mission, chart, slip, pieces | neither slip nor pieces: "You bring me neither the slip nor the pieces. The libraries and the hills are waiting." / the treatise not found: "And Antirra's treatise? Look at its binding before you tell me it is empty." / no slip: "I see the pieces, but not the slip from Antaly's scroll." / not both pieces: "I see the slip, but not both pieces of the chart." | - |
| 4 | mission | "Carry Antaly's chart to the four fires south of the star books and hold it up between them. And mind what waits beyond them." | - |
| 5 | mission | "So the seal opened for you. Then go and see what she keeps behind it." | - |
| 4+, holding no chart, `Seal` = 0 | lost chart | "Lost? I made a copy, of course. I make copies of everything; it is a habit of old women and good archivists." | + Antaly's chart |
| 6-9 | mission | "Domizian will know what to do about her moonlight, or whom to ask. I only know how to read it." | - |
| 10, with the almanac of the Dark Orders | almanac, mission | **The last reading** (five messages, below) | almanac taken; + almanac of the moon (bound, Store inbox); 25 Moon Marks; achievement "Bound to Fail"; stage 11 |
| 10, the Store inbox cannot take the book | almanac, mission | "Your hands are too full for an old woman's gifts. Make some room, child, and ask me again." | nothing yet |
| 10, without it | almanac, mission | "Bring me her almanac, child. I want to see what kept a dead woman busy for so long." | - |
| 11+ | almanac, mission | "Keep my copy well. And if anyone offers to buy the other one from you, tell them it burnt. It did." | - |

**The reading** (stage 2 -> 3):
1. "Let me see that page. Hm. Scorched, and older than both of us together. This is not the shamans' scrawl, child: it is star-writing, the old notation of Drefia's astrologers. ..."
2. "Here, at the head of the page, what the fire left of a title: '...of Living Organisms', by the Dark Priestess Antirra Grayhound. That is 'Phases of the Moon and Their Influences on Living Organisms', a treatise of the House of Howls. The old catalogues say it stood in Drefia's libraries. ..."
3. "The page counts the nights of the moon and marks, for each night, the hour when 'the man sleeps and the beast is masterless'. And in the margin someone has added signs from another work: houses, ascendants, phases. That is Antaly of Drefia's comparative chart; nobody else was ever that tidy. ..."
4. "Someone is joining the two into one book: an almanac of the nights on which a cursed beast can be bound. And this ink in the margin, child, is not old. By the standards of a library it is barely dry. ..."
5. "Find the rest. Antaly's chart lay with the star books north of Drefia's great library, and Antirra's treatise in a small library walled up beside the hall of the five altars, one floor below, if the catalogues are right. Dig down to it from above, where the stones lie loose, and take a rope; the dead bury their libraries too. ..."
6. "And the shamans: I see them from up here through my telescope, on the two Wyrm Hills north of the city, every night - one on each hill, as still as sentries. Whatever they copied their signs from, they carry it still. Take my {star key}, carry it when you look at their books, and do not lose it."

**The reveal** (stage 3 -> 4):
1. "The slip and both pieces. Give them here. ... Yes. The pieces fit, and the gaps are only rows of moons; I can draw those in my sleep. This is Antaly's chart again, or most of it. ..."
2. "And the slip: 'Cut for the pack, to be copied. The rest to the Hall of Phases, to be bound anew. A. G.' Antirra Grayhound signed her treatise just so. And it is the same hand as the new ink in the margin of your page. ..."
3. "Either the Dark Priestess had a very patient copyist, or she is not as dead as a woman of her age ought to be. I know which I believe, and so do you. ..."
4. "Look at the chart's edge: four moons, full, waning, new and waxing. That is a key, not a decoration. South of the star books, where you found Antaly's scroll, four fires burn around an empty floor; the old catalogues call that room the seal of the Hall of Phases. Hold the chart up between the fires."

**The last reading** (stage 10 -> 11):
1. "So this is the almanac of the Dark Orders. Heavier than it looks, and colder. Let me read. ..."
2. "Tables of the moon, night after night, as good as any I have made. And between them the rites: the words, the signs, the hour of binding for every night of the year. This is not knowledge, child. It is a leash. ..."
3. "<tears out page after page and holds each to the candle flame> There. The rites are ash, and the stars will not miss them. The tables I have copied fairly into a book of my own. Take it; it belongs to the one who brought it out of the dark. ..."
4. "The rest I will lock away, where no living hand will find it and no dead one will want it. ..."
5. "Open it whenever you like; it will tell you when the moon is full, and when she will be full again. Keep it where you can see it from your bed. And look up more often. Now go and tell Domizian; I suspect he has news of his own."

### 4.2 The shade of Antaly of Drefia (new)

- **Who:** the ghost of the astrologer and archivist who made the comparative chart, bound to the Hall of Phases by
  Antirra. **Archetype:** the mad (well, dead) scholar: pedantic, condescending, morbid and very funny about it,
  bitter about his chart, quietly sorry about his arithmetic. **Place:** the vestibule of the Hall of Phases (7.3),
  `walkRadius` 0. **Look:** the white shade of Drefia (lookType 560, as Zarifan), no colours. The client shows his name
  as "Antaly of Drefia".

| When | Line |
|---|---|
| Greeting | "A visitor! And a living one, by the smell. Come in, come in. Mind the dust; some of it was the last visitor." |
| Farewell | "Go, then. And take your heartbeat with you; it echoes terribly in here." |
| Walk-away | "Leaving without a word. The living have no manners. The dead have nothing else." |

| Keyword(s) | Answer |
|---|---|
| name | "Antaly of Drefia. Astrologer, archivist, keeper of the comparative {chart}, and for some centuries now, part of the furniture." |
| job | "I compared the calendars of the Dark {Orders}: their houses, their ascendants, their phases. It was my life's work. It is now my afterlife's regret." |
| time | "Time? Down here it is always the same hour: too late." |
| chart | "My comparative chart analysis. A masterpiece of tidiness. She cut it to pieces and fed it to hyaenas. One does not forgive that sort of thing, even after death. Especially after death." |
| orders, dark orders | "The Brotherhood of Bones and the houses that served it. Each kept its own reckoning of the heavens, and each believed its own was the right one. I wrote all of them down, so that they could quarrel more precisely." |
| howls, house, houses | "The House of Howls studied the living: blood, bone and beast. Where the others in Drefia wanted servants that would not breathe, Antirra wanted servants that would not stop." |
| antirra, grayhound, lich | "Antirra Grayhound. She asked me for my chart very politely, the way a cat asks a mouse for a moment of its time. Then she bound my shade to her hall, so that the chart's author would always be at hand. She is very thorough. ..." / "Dead? Antirra? She became a lich before the djinns buried the city. The dead are patient, and she has an almanac's worth of nights." |
| hyaena, hyaenas, werehyaena | "The Brotherhood called its second rank Hyaena. Everyone took it for a figure of speech. Antirra took it as an instruction." |
| curse, were | "We did not make the curse. We only learnt when to listen to it." |
| moon, phases | "The moon walks a road: full, then waning, then new, then waxing. Every night she stands on a different stone of it. Antirra believed that a beast's will walks the same road, and stumbles on certain stones." |
| road | "The four chambers beyond the gate. The light must walk them as the moon walks her nights: full, waning, new, waxing. Ask me about the {mirrors} and the {seal}, if you must." |
| mirror, mirrors | "Every mirror here has two minds: it sends the light to one side or to the other. Turn it until the light goes where you want. If the light strikes a wall, it has made its own decision, and it was wrong." |
| seal | "The seal of the inner hall opens only for light that has walked the moon's whole road, in the moon's own order. Skip a phase, or take one too early, and the seal will think you a fool. It thinks most people fools. So did I." |
| new, dark | "The chamber of the new moon is dark, as it should be. Watch the relief on the floor, not your feet. The light you bring is the only lamp it has ever had." |
| light, statue | "Do not ask me where the light comes from. The statue in the chamber of the full moon has drunk more full moons than any well in Darama has drunk rain. Antirra never liked to wait for the sky." |
| almanac, binding | "The almanac tells, for every night, the hour at which a cursed beast forgets that it was ever a man. At that hour the right words and the right light make it yours. I calculated the hours. I am not proud of it. I am a little proud of the arithmetic." |
| why, purpose | "Why the Dark Orders wanted bound beasts? Living soldiers for a dead city, I always thought. The djinns were at the gates, and the dead were slow. Then the sand came, and nobody needed soldiers any more." |
| drefia | "My city. Green once, with a fountain in every square. Then the Brotherhood found other uses for the fountains, and the djinns filled them with sand." |
| djinn, djinns | "The green djinns drowned Drefia in sand. Some say it was revenge for an alliance with their enemies. I say they simply disliked our architecture." |
| omrabas | "Omrabas? Still trying to get his body back? He never could finish anything. He borrowed my ink once. I am still waiting." |
| suhayla | "A stargazer of Darashia? In my day the Darashians read the heavens to know when to pray. We read them to know when to do the opposite." |
| lion, lions, werelion, domizian, heliodor | "The lions of the desert? Their will does not sleep, even at the dark of the moon; Antirra's almanac says so itself. Then again, it also says 'for now'." |
| sun, sunlight | "Only sunlight breaks a ward of moonlight. Every child in Drefia knew that, which is why we kept our wards below ground." |
| gate | (`Seal` < 2) "The Gate of Phases is in the hall below. Step into the moonlight beside me and it will take you down. Stand on the gate's stones with your friends, and it will give you a wing of the hall to yourselves." / (`Seal` = 2) "The gate knows you now; you have walked the moon's road. The door beside it will open for you and spare you the walk." |

| Stage / condition | Keyword(s) | Answer | Changes |
|---|---|---|---|
| 4 | mission, quest | "Mission? I am a shade, not a quartermaster. But if you wish to reach Antirra's inner hall, the gate will send you along the moon's {road}. Try not to fall over anything sacred." | - |
| 5-6 | mission | "You have seen the inner hall, then. And her. Only sunlight breaks a ward of moonlight; the lions of the desert are said to keep some in their blood." | - |
| 7-8 | mission | "The lions, yes. Go on. I am not going anywhere." | - |
| 9 | mission | "Is that sunlight in your ring? Then go and use it. The binding circle is behind the inner hall. Bring friends; she does." | - |
| 10+ | mission, antirra | "She is gone? For tonight, at least. The dead are patient, and she will try again tomorrow. ..." / "But tonight the hall is quiet, and that is your doing. Come back whenever you wish to destroy her again. I find that I enjoy it." | - |

### 4.3 Domizian (existing: new topics only)

His An Ancient Feud lines, trade and N3 topics stay as they are. Today his `DONE_WORDS` (curse, king, sanctum, mission,
lion, were) all give "My king will consider to pardon me! Thank you again!" after An Ancient Feud; the Almanac takes
over "mission" (and from stage 11 "king"); the other words keep the CipSoft thanks.

| Almanac stage / condition | Keyword(s) | Answer | Changes |
|---|---|---|---|
| 0, An Ancient Feud done, level 130+ | mission | "You helped Darashia once, and my pride too, though my king would not put it that way. I have no right to ask you for more. And yet. ..." / "The pact is broken, the shrine is ash. But I do not sleep well. The undead do not give talismans for nothing, and liches do not visit hyaenas for the conversation. Something was paid for, and I would like to know what. ..." / "Fire is good at bones. It is not so good at ink. Would you search the ashes of the bone shrine in the Hyaena Lairs for anything that survived the fire?" | topic 1 |
| topic 1 | yes | "Thank you. If you find anything written, do not bring it to me: I can read the hearts of lions, not the script of the dead. Take it to {Suhayla}, the old stargazer at the top of the caliph's palace. She reads older things than I do, and she is older than most of them." | stage 1 |
| topic 1 | anything else | "I understand. Some fires are better left cold." | topic 0 |
| 0, An Ancient Feud done, level < 130 | mission | "You have the heart for this, but not yet the strength. The dead of Drefia are less forgiving than I am. Come back when you are stronger." | - |
| any | suhayla | "The old stargazer at the top of the palace. She has looked at the sky so long that I believe the sky has started to look back. She knows I do not sleep on nights of the full moon. She has never asked why. I like her very much." | - |
| 1 | mission | "Search the ashes of the bone shrine in the Hyaena Lairs, and take whatever you find to Suhayla at the top of the caliph's palace." | - |
| 2-5 | mission | "Suhayla is the one to help you now. I am only a scholar of lions." | - |
| 6 | mission, almanac, antirra, lich | "A lich who binds cursed beasts by the moon, and an almanac that tells her when. I feared something like this when I first saw the shamans' runes, but I hoped to be wrong. ..." / "Listen. We werelions control the curse because our will holds on every night of the moon. But a will can be tired. If her almanac can bind a werehyaena on the right night, who says it cannot bind one of us on a worse one? ..." / "A moon's work is broken by a sun's light. My pride keeps the sun in its sanctum, and only my king can wake it. He will not do it for me; I am still the impudent exile. But he might do it for you, if you tell him what you have seen. ..." / "Go to Heliodor in the lower sanctum. And tell him... tell him I was right twice. No. Do not tell him that. Tell him the truth, and let him count for himself." | stage 7 |
| 7-8 | mission | "Go to my king in the lower sanctum and tell him about the almanac. Your ring will take you down." | - |
| 9 | mission | "The sun is in your ring now. Go, and end what she began." | - |
| 10 | mission | "Take her book to Suhayla. She will know what to keep and what to burn." | - |
| 11 | mission, king, heliodor, news | "You are back, and Darashia's nights are quieter. I heard the hyaenas last night: only hyaenas, laughing at nothing. It was the most beautiful sound. ..." / "And there is news. A messenger came from the sanctum, a white lioness who would not give her name. My king thanks the human who carried my warning to him. ..." / "And he asks whether I still wear my mane short, in the fashion of the city. My king does not ask idle questions." | stage 12 (the quest is complete; the Hall of Fame's quest entry) |
| 12 | mission, king, heliodor | "My king asked about my mane. I have not cut it since." | - |

### 4.4 Heliodor (existing: new topics only)

His An Ancient Feud "curse" (the story and Drama in Darama) stays for An Ancient Feud's stages; on Almanac stages 7-12
the Almanac answers first.

| Almanac stage | Keyword(s) | Answer | Changes |
|---|---|---|---|
| 7 | mission, almanac, domizian, curse, antirra | "You again, human. The pride does not forget a face that brought it the truth. So the priestess of the dead has an almanac of the moon, and in it the hour when every cursed beast forgets itself. ..." / "We werelions do not sleep through the moon. Our will holds; that is the Gift. But I have lived long enough to know that every will can be tired, and every king can be wrong. ..." / "Domizian warned me of Drefia's dead, and I called it impudence. Now he warns me again, through you. A king may be wrong once. Twice is a habit, and I do not keep habits I dislike. ..." / "Go up to the altar of the sun and the moon. Wear the ring Domizian gave you, stand before the altar and speak our words. If the pride accepts you, the sun will answer." | stage 8 |
| 8 | almanac, mission, altar, words | "Wear the ring, stand before the altar of the sun and the moon above, and speak our words: 'The sun guides our hearts. The moon guards our dreams.'" | - |
| 9-10 | almanac, mission | "Then go, and end what that priestess began. A werelion would come with you, if a werelion were permitted to care about humans." | - |
| 11+ | domizian | "I have sent word to him. Whether he understands it is his own affair." | - |

### 4.5 Optional lines for the curious (R26)

Small touches for existing NPCs. Each is optional for C3 (build them in this order; skip the last ones if time runs
short). None changes a CipSoft line or keyword.

| NPC | When | Keyword(s) | Answer |
|---|---|---|---|
| Rhargu | Almanac stage 1-9 | dead, lich | "Grr. The dead one came back. After the fire. Sniffed the ashes. Took nothing. Left angry. Good." |
| Rhargu | stage 10+ | dead, lich | "Grr. The cold one is quiet now. My shamans sleep without dreams. Bring food next time." |
| a Skull (both; night only, as today) | after An Ancient Feud | lich | "The lich? Her voice was like frost on a grave. She asked the hyaena about the moon. Always the moon." |
| Omrabas (Gravedigger of Drefia) | any | antirra | "Antirra? That Grayhound woman from the House of Howls? She borrowed my copy of 'The Nature of the Undead' three hundred years ago and never gave it back! If you see her, tell her Omrabas wants his book. With interest." |
| Omrabas | any | almanac | "An almanac? Bah. The Howlers were forever counting the moon. I count bones. Bones do not wax." |
| Shalmar | any | suhayla | "My teacher. She taught me to read the stars, and she has never quite forgiven me for using it to teach spells." |
| Kazzan | any | suhayla | "Suhayla read the heavens for my father and for me. Now she reads them for herself, in the rooms at the top of my palace, and I am wise enough to let her." |

Notes: Rhargu's "undead" (An Ancient Feud) is not "dead": `MsgContains` matches whole words. Omrabas' CipSoft keywords
(mission, scroll, lost, give, ready, blood, proceed, bone, parchment, candles, restore, chalk, problem, undertake,
yes...) do not collide; the Gravedigger batch (P2-B1) gets a note in the tracker. Shalmar's and Kazzan's files are
OTServBR's hand-written keyword handlers (no N3 JSON covers them; checked 2026-10-05): one
`keywordHandler:addKeyword({ "suhayla" }, StdModule.say, ...)` each, marked `-- LunarisOT (Almanac)`. Kazzan's file
holds his Tibia Tales mission ("To Appease the Mighty"): the keyword goes before it, and "suhayla" collides with none
of his words (CipSoft: mission, caliph, daraman, drefia, brotherhood, enemy...).

---

## 5. Books and texts

All texts are ours (D-AL20) and written in the voice of Drefia's library (titles in sentence case, authors with ranks,
fragments, dry humour) or of Suhayla. Book windows wrap by themselves; the 30-letter rule is for our pop-up windows only.

### 5.1 The scorched page (used: a text window)

> (The page is scorched at the edges. Rows of small signs cover it: circles, half circles, crescents and stars. At the
> head of the page, in plain letters, what the fire left of a title:)
>
> ...of Living Organisms, by the Dark Priestess Antirra Grayhound
>
> (Over the signs someone has painted crude runes in a reddish-brown paint. In the margin, in a smaller and newer
> hand, more signs have been added.)

### 5.2 The star key

> A Key to the Star-Writing of Old Drefia
> by Suhayla of Darashia, for young eyes and old patience
>
> A circle: the full moon.
> A circle, its right half dark: the waning moon.
> A black circle: the new moon.
> A circle, its left half dark: the waxing moon.
> A star above a moon: a house.
> A star below a moon: an ascendant.
> A crescent under a crossed star: the hour of binding.
>
> Hold this key against anything written in these signs, and you will at least know what you are looking at.

### 5.3 Antaly's scroll and Antirra's treatise (canon)

Antaly's scroll keeps its canon text ("Houses, Ascendants, Phases of the Moon in the different Dark Orders. A
comparative Chart Analysis by Antaly of Drefia"). Antirra's treatise is not on our map: the bookcase gives only the
star key's message (3.4). Nothing canon is rewritten.

### 5.4 The slip of parchment

> (Small star-signs fill the slip. Held against Suhayla's key, they read:)
>
> Cut for the pack, to be copied.
> The rest to the Hall of Phases, to be bound anew.
>
> - A. G.

Without the star key: "(Small star-signs fill the slip. You cannot read them.)"

### 5.5 Antaly's chart (after Suhayla joined it)

> Houses, Ascendants, Phases of the Moon in the different Dark Orders
> (joined from two torn pieces; the gaps drawn in by Suhayla of Darashia)
>
> Around the edge, four moons, in this order:
> the full moon - the waning moon - the new moon - the waxing moon.
>
> In the margin, in Suhayla's hand:
> "This is the order of the moon's road. A seal of the Dark Orders opens for nothing else. - S."

### 5.6 The almanac of the Dark Orders

> (The writing seems to crawl away from your eyes. Here and there a line holds still long enough to be read:)
>
> ...the third night of the waning: the hyaena forgets its name in the second hour after midnight...
>
> ...of the lions of the desert: their will does not sleep, even at the dark of the moon. Leave them. For now...
>
> ...the light of four faces upon one circle, and the beast belongs to the circle...

### 5.7 The almanac of the moon (the reward book)

> An Almanac of the Moon
> after the Dark Orders of Drefia,
> copied fairly by Suhayla of Darashia
>
> The moon walks a road of four stones: full, waning, new and waxing. She stands on each for some nights, and no two
> months are quite alike.
>
> She is fullest from the twelfth to the fifteenth day of each month. On those nights the cursed of the land change,
> and some of them do not change back.
>
> The Dark Orders believed that a cursed beast forgets it was a man at a certain hour of each night, and they wrote
> those hours down. I have burnt those pages. The hours are not lost; they are simply nobody's business.
>
> What remains are the tables of the moon, as honest as any I have made, and three pieces of advice:
> Look up more often.
> Do not trust a book that is colder than the room.
> If a dead woman signs her name, she is not finished.
>
> - S.

**The tables at work** (ours): when the book is used, the text window ends with one more line, computed from
`GrimvaleMoon.isFull()` (the server-save days 12, 13 and 14, canon's full moon of the 12th to the 15th):

- during the full moon: "The tables say: the moon is full now, until the fifteenth."
- otherwise: "The tables say: the next full moon begins on the twelfth."

Nothing else is computed: canon names four phases (the Moon Compass) but no calendar for them, so the book does not
invent one.

### 5.8 Look texts (descriptions set at startup or in the map file; all ours)

| Object | Look text (after the name) |
|---|---|
| The four fires of the ritual room in Drefia (the seal; their names stay "blazing altar basin") | "The fire burns low and steady. A moon is scratched into the rim of the basin." |
| The moon phase statues of the wings (name "moon phase statue") | "Its rings turn so slowly that you only notice they have moved when you look away." |
| Relief of the full / waning / new / waxing moon (names "relief of the full moon" etc.) | "It shows the full moon." / "...the waning moon." / "...the new moon. It is barely visible in the dark." / "...the waxing moon." |
| Light slit | "A narrow slit. Moonlight could pass through it. You could not." |
| Standing mirror in the wings | "It turns on an iron pin." |
| The seal of the inner hall (closed) | "A door of black granite with four moons carved around a fifth. The fifth is a hole." |
| The lectern | "A heavy lectern of black granite. Pale light gathers around it." (the same for everyone; what each player finds there depends on their own stage: 3.7, 3.10) |
| Suhayla's telescope (use, aid 41129) | at night under the full moon: "The full moon fills the whole lens. No wonder she climbs these stairs." / at night: "Through the lens the stars look close enough to count." / by day: "In daylight the lens shows you nothing but sky." (night and full moon as everywhere in this quest: `AncientFeud.isNight()`, `GrimvaleMoon.isFull()`) |
| The binding circle (boss room floor) | "Lines of silver run through the stone and gather at its centre." |
| Boss-room mirrors | "Moonlight pours out of it." / dimmed: "Its glass is clouded, as if by breath." |
| The Gate of Phases | "Five worn stones before a wall of black granite. Four moons are carved above them." |
| Scorched page / star key / slip / torn piece / chart / almanacs | in section 6 |

### 5.9 Server and boss messages

Every message of the quest is listed in sections 3 and 6; this table adds the boss room. Server messages are white
event text (`MESSAGE_EVENT_ADVANCE`) unless said otherwise; Antirra speaks in orange monster speech.

| Moment | Text |
|---|---|
| The vestibule's moonlight (41106) / the gate hall's (41130) / the way out (41131) | "The moonlight carries you down to the Gate of Phases." / "The moonlight carries you back up to the vestibule." / "The pale light carries you back to the four fires of Drefia." |
| The lever, full moon | "The full moon looks down the shafts of the binding circle." |
| The lever, a player below stage 9 who has not finished the quest | "The lever does not move for you. Antirra's circle is no place for one who carries no sunlight." |
| Antirra, the fight starts | "You have walked my road, reader. Now walk my circle." |
| Antirra, full moon start | "The moon is full. My hour is come." |
| Antirra lights the mirrors again | "Rise again, little moons." |
| Antirra calls the bound pack | "Come, my moonbound! Come to the circle!" |
| Antirra at half health | "The moon wanes. And so do you." |
| A bound werehyaena is freed | Antirra: "Ungrateful animal!" |
| Antirra, now and then | "Every night is a binding night." / "Your will is tired. I can hear it." / "Howl for me." |
| Antirra dies | "The moon... will rise... again..." |
| A lit mirror used while wearing the blessed ring | "Sunlight flares in your lion ring. The mirror clouds over." |
| ... and a bound werehyaena stands within 2 squares of it (one line per freed beast) | "The werehyaena shakes off the binding and flees into the dark." |
| A lit mirror used again within 20 seconds | "Your lion ring is still cool. Wait a moment." |
| A clouded mirror used | "The glass is already clouded." |
| A lit mirror used without the ring worn | "The moonlight pours out of the glass. Your bare hands can do nothing against it." |
| A lit mirror used with the ring not yet blessed (`Ring` 0) | "Your lion ring stays cold." |
| Moon's Mark on a square (to the marked player) | "Moonlight gathers under your feet!" (red warning text, `MESSAGE_GAME_HIGHLIGHT`, the only red text: it is danger) |
| Time limit | BossLever's own: the team is moved out after 20 minutes (no message, as the library does) |

### 5.10 Achievements (ids and points: section 9)

| Name | Grade / points | Text |
|---|---|---|
| Bound to Fail | 2 / 5 | "You followed an almanac of the dead from a scorched page to a crypt below Drefia and broke the binding of the Dark Orders. Antirra Grayhound's work was bound to fail - you made sure of it." |
| Once in a Full Moon | 2 / 4 | "Under the full moon, when her almanac shines brightest, you faced Antirra Grayhound in her binding circle - and she fell all the same. Some nights are worth staying up for." |
| Off the Leash | 1 / 2 | "Every werehyaena Antirra Grayhound bound before your eyes left her circle free and alive. They did not thank you. Hyaenas never do." |

---

## 6. Items

All base objects are existing client ids with **no Market category and no NPC buyer** (checked 2026-10-05 against
the client's own trade data, F-balance's `cache-appearances.json`), so a quest item can never be sold or show
CipSoft's name in the Market. Our name, description and text are set on the instance (`ITEM_ATTRIBUTE_NAME`,
`ITEM_ATTRIBUTE_DESCRIPTION`, `ITEM_ATTRIBUTE_TEXT`) and every quest item carries an action id from 41120-41129, so
scripts recognise our items by the action id, never by the base id. Using such an item shows its text through the
action (writeable bases can therefore not be edited). Sprites are reused from other objects, as CipSoft does
(TibiaWiki notes the same practice for many quest papers).

| Item (our name) | Base id (client name) | Weight | Obtained | Lost, how to get it again | Bound / aid | Look text (ours) |
|---|---|---|---|---|---|---|
| scorched page | 28461 (page from a mystic book) | 2.00 oz | M1: the bone shrine | the shrine again on stage 2 while none is held | quest item, aid 41120 | "Its edges are blackened. Small star-signs run across it, painted over with crude runes." (text 5.1) |
| star key | 2820 (sheet of paper) | 0.50 oz | M2: Suhayla | "lost star key" (Suhayla, stage 3-4) | aid 41121 | "Rows of small signs, each with its meaning written beside it in a careful hand." (text 5.2) |
| slip of parchment | 639 (scroll: the same picture as Antaly's scroll it was tucked into) | 0.50 oz | M3: Antaly's scroll | the scroll again on stage 3 while none is held | aid 41122 | "A narrow slip, covered in small star-signs." (text 5.4) |
| torn piece of a chart (two) | 24946 (part of an old map) | 1.00 oz | M4: a shaman on each Wyrm Hill at night | the next shaman on that hill | aid 41123, custom attribute `hill` = north / south | "Painted over with crude runes. Beneath the paint you see rows of tiny moons." |
| Antaly's chart | 22705 (ancient map) | 3.30 oz | Suhayla's reveal | "lost chart" (Suhayla, stage 4+, while the crypt is not yet known) | aid 41124 | "Two torn pieces joined by a careful hand. Four moons are drawn around its edge." (text 5.5) |
| almanac of the Dark Orders | 28702 (the True Book of Death) | 13.00 oz | M7: the lectern after the kill | the lectern again on stage 10 while none is held | aid 41125 | "Bound in grey leather and cold iron. The pages feel like frost." (text 5.6) |
| almanac of the moon | 23985 (old tome) | 20.00 oz | M7: Suhayla's last reading | - (it is bound and stays with its owner) | **bound**: delivered with `addItemStoreInboxEx(item, false)` (Moon Hunts' method: cannot be traded or sold; it may stand in its owner's house and goes back to the inbox with the rest when the house changes hands); aid 41126 so it can be read anywhere | "A fair copy by Suhayla of Darashia, without the pages that were burnt." Using it shows text 5.7 and then one line from the tables (5.7): whether the moon is full, or the day she will next be full |
| lion ring (sun-blessed) | 34080 (lion ring, from An Ancient Feud) | 0.40 oz | M6: blessed at the altar | Domizian's "lost lion ring", then the altar again (stage 8+) | the player's flag `Ring` = 1 decides, not the item | description added: "It is warm to the touch, as if it held a little of the sun." |
**Base flags checked in the client's own item data (2026-10-05, `appearances.dat`):** every quest item above is
pickupable ("take"), has no Market flag and no NPC sale data. (The first pick for the slip, 27921, turned out to be a
fixed map scroll that cannot be picked up: replaced by 639.)

**Why no telescope (D-AL14).** Suhayla's old telescope was the first idea for a house decoration. It cannot work
with existing objects: the huge telescope (750) is an immovable map object without CipSoft's "wrap" flag, so the
client offers no Wrap for it and a house could never give it back. Making it wrappable on the server alone would
also turn the telescope that real Tibia maps inside the **Low Waters Observatory** (a house east of Ankrahmun; the
telescope at 33335,32752,5) into a free kit for every owner who leaves that house (`House::transferToDepot` wraps
every wrappable item it finds), and `!buyhouse` would refuse the house. The other candidates fail on the rules: the small furniture telescope is sold
by NPCs as a kit; the moon, star and night-sky carpets are coin items in our Store; the bejeweled ship's telescope,
the artefact carpets and the armillary sphere (a fansite award) belong to others. So the almanac of the moon is the
keepsake: a bound book that stands in the player's house and tells the full moon. If the owner wants a real
decoration later, the way is a small engine change for our build (a wrappable huge telescope in our items data and
our own client's flags, with the Observatory's telescope excluded): see D-AL14.

**Two client objects need names (C3, `items.xml`, both copies):** 43495 and 43496 have no name in `items.xml` or the
client: add `article="a" name="moon phase statue"` (TibiaWiki's actualname) for both, so the wings' statues show
their name on look. The statue is one picture over two floors: the base 43496 on the floor and the top 43495 on the
floor above, at the same x,y (Oskayaat Undercity: 33029,32905,10 and ,9): that is why it is scenery in the crypt and
not the house decoration (a house item cannot span two floors).

**Not used, on purpose:** the Moon Compass (43739, Paradise Lost's), the Threatened Dreams moon mirrors (25729,
25730, 25975: their scripts react to them), the celestial chart (39136: Within the Tides; Black Bert sells it), the
orb of Light Undying (21805: Twenty Miles Beneath the Sea), the pocket sundial (43738: Paradise Lost), the sun mosaic
(36549-36554, 36915-36917: a Kilmaresh reward), the volcanic mirror (36626-36629: a Store decoration), the werehyaena
trophy as a quest reward (12,000 gold at Grizzly Adams).

---

## 7. The crypt and the places (for C2)

### 7.1 Places on the real map (checked with `tools/mapaudit`, 2026-10-05)

| Place | Squares | Notes |
|---|---|---|
| Domizian | 33262,32463,6 | as built for An Ancient Feud |
| **Suhayla** | spawn **33221,32400,5**: the study on the top floor of the caliph's palace (33220-33223 x 32395-32403: bookcases on the west wall x = 33219, a reading table with a lit candelabrum at 33222,32398-32399, the open east side closed by a white stone railing along x = 33224: the "gallery") | protection zone, no house tile, no NPC (ours or CipSoft's) within 12 squares; the way up from the ground floor: doors 33230,32412,7, 33230,32406,7, 33236,32398,7; stairs 33241,32396,7 and 33237,32395,6; doors 33236,32393,5, 33224,32391,5, 33221,32394,5 (all ordinary closed doors without action ids). Kazzan's throne room is the floor below; Shalmar teaches on the ground floor (33220,32409,7). The Muhaydin was checked first: its roof (z0) has no way up and its floors are stair rooms and Kasmir's shrine, so the palace study is used. |
| Suhayla's telescope | **33223,32396,5**: plain marble floor beside the white stone railing that closes the study's open east side (x = 33224), clear of the door at 33221,32394 and of Suhayla's square; `DUMPBOX` 2026-10-05 (33223,32402 holds a small table) | huge telescope 750 created at startup ("Several may be found in the highest rooms of the Ivory Towers" - TibiaWiki; Drefia's star study has one too) |
| The bone shrine (mission 1) | 33200-33201,32440-32441,11: stones 1783-1786, skull 10876 | aid 41100 on the five items at startup; it lies inside An Ancient Feud's "Stonepile" place |
| **The star study** (mission 3: "the star books north of the great library") | 33013-33031 x 32340-32356, z10: an astronomers' hall with a huge telescope (750), an astro clock (751), an armillary sphere (850), celestial maps (754/755), blackboards ("Everything revolves. - Meradetos of Drefia") | **Antaly's scroll** (639, canon text) at 33019,32352 on the west desk; players reach it from the aisle (33020,32352). Aid 41101 at startup. 62 steps from the Necromancer Halls' arrival stairs (33003,32412,10), no doors |
| **Antirra's treatise** (mission 3: "a small library beside the hall of the five altars") | Omrabas' old library, z11 (32993-33002 x 32438-32450): the first bookcase, 6367 at **32992,32443,11** | aid 41102 at startup. The Gravedigger's bookcase (2435 at 32994,32442, aid 4669) stays untouched. The way in: the loose stone pile at 32995,32449,10 (a shovel opens it) to the rope spot 32995,32449,11; a rope leads back up |
| **The seal of the Hall of Phases** (Drefia) | the ritual room south of the star study (33016-33029 x 32357-32368, z10): four blazing altar basins (19092-19095, 2x2 each) in a cross: north 33022-33023,32358-32359, east 33027-33028,32363-32364, south 33022-33023,32368-32369, west 33017-33018,32363-32364 | aid 41104 on the 16 basin items at startup; no Lua position or action id in the room today. The four fires stand for the four moons; nothing is added to the real map |
| The Wyrm Hills (mission 4) | **north hill**: top floor z5 (80 squares, 33239-33248 x 32263-32274), today's wyrms at 33244,32267,5 and 33243,32271,5; levitate up from 33249,32268,6 facing west. **South hill** (TibiaWiki's 33256,32325): top floor z6 (21 squares, 33252-33258 x 32323-32327), wyrms at 33256,32325,6 and 33253,32327,6; levitate up from 33254,32328,7 facing north | 33249,32267-32268,6 and 33250,32268,6 carry Threatened Dreams' aid 25028 (step-in squares): left alone |
| The altar of the sun and the moon (mission 6) | the Lion Sanctum, z11: the 2x2 mosaic 34000-34003 (a golden sun on the west half, a pale crescent moon on the east half) at 33096-33097 x 32267-32268; the ritual square = **33097,32267** (`AF.POS.altar`, piece 34001) | the phrase is spoken there (An Ancient Feud's petals use the same square) |
| Heliodor | 33135,32326,12 | as built |

### 7.2 Tile sets (ids found on our map)

| Use | Ids (names) | Where they come from |
|---|---|---|
| Walls, pillars, arches | tomb walls 11902, 11903, 11905, 11910, 12157, 12190-12192; pillars 11890, 11868; broken limestone wall 9270/9271, limestone pillar 9280, limestone wall 9293/9295; archways 1485, 1528 | Drefia's library (z10) and Vampire Crypts (z12) |
| Floors | black marble floor 410, white marble floor 409 (the "black granite and white marble" of the Moonshadow book), sandstone 923, terracotta 17544-17547; borders: cobblestone 17469-17480, debris 6373-6385 | the same |
| Moonshadow pieces | wall mirrors 8667 / 8689 (clear) and 8753 / 8754 (cracked: our "clouded"), stone floors 9849-9857, stone walls 8201-8206 / 8210 / 8220, buttresses 7143 / 7144 / 1637, broken stone tiles 573-587, torch bearers 2940-2943 | Grimvale's Moonshadow Temple (z11, 33414-33494 x 31528-31605) |
| The astronomers' furniture | huge telescope 750, astro clock 751, armillary sphere 850, celestial maps 752-755, blackboards 2597 / 2602, chalk boards 853 / 854, papyrus scrolls 11961 / 11967 | Drefia's star study |
| Grave and light decoration | wall lamps 2907-2910, dripping candles 19035-19040, large candelabrum 8523, black candles 9098, blood basins 8525, sarcophagi 205 / 206, skeletons 212-217, niches 214 / 215 / 218 / 219, golden ornaments 8398-8403 | Vampire Crypts |
| **The moon phase statue** | base **43496** on the floor and top **43495** on the floor above, at the same x,y (as at Oskayaat: 33029,32905,10 and 33029,32905,9) | the top shows only where nothing covers the view: open the ceiling over the statue as CipSoft does there, and check it in both clients |
| The wings' mirrors | standing mirror 2453 / 2454 (its two settings) | real Tibia's map-only furniture (the Explorer Society, Vengoth) |
| The binding circle's centre | the moon half of the Lion Sanctum's mosaic (34001 / 34003: a pale crescent) amid silver-grey stone | a reminder that the House of Howls studied the werelions' creed too |
| The reliefs | C2 picks one floor mosaic per phase that reads as that moon (a full disc, a waning crescent, a dark disc, a waxing crescent) from the client's floor decorations; the name and description come from startup (5.8) | - |

### 7.3 The crypt: `world/custom/lunaris-hall-of-phases.otbm` (site G11)

**Site G11, 33000,33032 - 33159,33191** (the research pick): no tile on any floor 8-15 inside it or within 16 squares,
on the main map, the custom maps and all 30 runtime maps (checked 2026-10-05); on z11 nothing exists within 300
squares. It lies south of the world's sea edge under empty void: the crypt is reached only by its seal, as many
crypts of real Tibia are. Floors: **z11** for the vestibule, the catacombs and the gate hall; **z12** for the wings,
the inner hall and the binding circle. Map files carry no houses (they do not work there).

```
 z11  (about x 33012-33150, y 33040-33150)
 +---------------------+------------------------------------------+
 | VESTIBULE (15x13)   | CATACOMBS (hunting ground, ~70 x 60):     |
 | arrival from the    |  burial corridors, niche halls, the       |
 | four fires, and the |  kennels of the bound pack (cages), the   |
 | way out (41131);    |  dissection hall of the House of Howls,   |
 | Antaly's shade;     |  a mural of the four moons; about 60      |
 | Antirra's star      |  spawn squares                            |
 | study (telescope,   |                                           |
 | armillary sphere,   |                     GATE HALL, upper      |
 | celestial maps);    |                     (15x9): the hunters'  |
 | the moonlight down  |                     way from the          |
 | to the Gate of      |                     catacombs, stairs     |
 | Phases (41106,      |                     down to z12           |
 | Seal 1+)            |                                           |
 +---------------------+------------------------------------------+

 z12  (about x 33012-33110, y 33100-33190)
   GATE HALL (below): the Gate of Phases (five stones, aid 41105), where the vestibule's
                      moonlight arrives; the moonlight back up to the vestibule (41130)
                      the Door of Phases (opens for Seal = 2) ---------------+
   WING 1  [ 21 x 21, the grid of 3.8 ]  seal (0,17) -> passage -> one-way -----+|
   WING 2  [ 21 x 21 ]                   seal -> passage -> one-way ------------+|
   WING 3  [ 21 x 21 ]                   seal -> passage -> one-way ------------+|
                                                                                 v
   INNER HALL (15 x 15, shared, no monsters): the lectern (41110), the lever (41111)
       and its five player squares, an exit forcefield to the gate hall (41114)
   BINDING CIRCLE (17 x 17, the boss room, BossLever): the circle in the centre, four wall
       mirrors (41115-41118), four kennel gates in the corners, the exit forcefield
```

- **Wings** (three copies of the grid of 3.8, mapped once and copied): the team arrives in FULL (e.g. wing square 2,8);
  doors for players between the chambers at (10,9) FULL-WANING, (18,10) WANING-NEW, (10,12) NEW-WAXING, (8,10)
  WAXING-FULL, never on a light path (the tracer checked every setting); behind the seal (0,17) a short passage ends
  in a one-way forcefield into the inner hall.
- **Objects that must not move:** every relief, slit, seal, gate stone, lectern and wall mirror is an object with
  the client's "unmove" flag (C2 checks each pick); the standing mirrors (2453/2454) and Drefia's scroll and bookcase
  can be moved, picked up or rotated by players, so C3's guards (10.4) keep every map object with an Almanac aid in
  place and turn "Rotate" on a wing mirror into the mirror's own turn.
- **The inner hall** is shared (one room for everyone, like the antechamber of any lever boss): the lectern with the
  almanac (a book on a reading desk, e.g. large book 11440), the lever and its five squares, Antirra's echo appears
  here. **The Door of Phases** (a quest door, `Storage.LunarisOT.Almanac.Seal` = 2) lets players who have walked
  the moon's road once come straight from the gate hall.
- **The binding circle** (one room, as every lever boss has one; about three fights an hour at the 20-minute limit,
  more when fights are quick): the circle of silver lines with the boss's spawn at its centre; four wall mirrors
  (8667 / 8689, clouded 8753 / 8754), lit from behind. Tibia hangs wall objects only on the walls the camera sees
  (north and west), so C2 places two on each, or shapes the room so that all four face the circle; C2 checks in
  both clients that "Use" is offered on the chosen sprites. Four kennel gates in the corners (the adds appear in
  front of them); BossLever's exit forcefield back to the inner hall.
- **The statue's top needs an open sky:** the moon phase statue stands at wing square (3,3) with its base 43496 on z12
  and its top 43495 on z11 at the same x,y (7.2). When a player stands under open sky, the client draws the whole
  floor above within its view, so keep z11 empty (no ground, no walls, no creatures) over each wing's FULL chamber
  **and about 10 squares around it**: the catacombs and the gate hall must lie well away. CipSoft leaves the floor
  above open at Oskayaat the same way; check the view in both clients from every square of the chamber.
- **Lights:** FULL bright and white (the statue gives no light in the client data: C2 sets white wall lamps or
  candelabra around it so the room reads as lit by the statue); WANING dimmer (two wall lamps); NEW
  without any light source (the beam and the players' own light only); WAXING dim (one lamp); the inner hall pale blue
  (candelabra); the binding circle dark except behind the mirrors (blue light).
- **The vestibule** is a protection zone (Antaly's shade, a safe arrival); the gate hall too. Everything else is open.
- **As built (C2 map chat, 2026-10-05):** every room, square, object and action id is in
  `deploy/quests/almanac-map-notes.md` (sections 3-7: outlines, passages, stairs, the 112 action-id items, arrival
  squares, BossLever's squares, light per room, the 60 spawn squares, what C3 needs). In short: z11 = the vestibule
  33010-33026 x 33046-33060 and the catacombs east of it to the upper gate hall 33091-33107 x 33097-33109 (stairs
  down at 33104-33105,33099); z12 = the gate hall 33089-33107 x 33098-33112, the inner hall 33073-33089 x
  33097-33113, the binding circle 33045-33063 x 33097-33115, the wings with origins 33014,33150 / 33047,33150 /
  33080,33150. Over the wings z11 is open (no tiles at all; the catacombs end 32 squares north), so the statue's top
  shows. The map lies wholly inside G11 on floors 11 and 12 (15,460 squares). The four reliefs are one medallion
  (ornamented floor 543): the client has no floor picture of a moon phase (notes 6).

### 7.4 Action ids (41100-41149; never past 41151)

| Aid | On | Does |
|---|---|---|
| 41100 | the five shrine items (Hyaena Lairs) | mission 1: the ashes. Before An Ancient Feud's stage 7 (`AF.STAGE.SHRINE_BURNT`: the shrine not yet burnt for that player) the handler returns false; An Ancient Feud's torch is used *with* the shrine, so the torch's own action runs and the aid never interferes |
| 41101 | Antaly's scroll (Drefia star study) | used while carrying the star key (otherwise it reads as always) |
| 41102 | the treatise's bookcase (Omrabas' old library) | used while carrying the star key (otherwise it opens as always) |
| 41103 | spare (was: the main library's bookcases; dropped) | - |
| 41104 | the 16 basin items of the ritual room | the seal of the Hall of Phases: used while carrying the chart, or with `Seal` 1+ |
| 41105 | the Gate of Phases (z12) | the team on the five stones to a free wing |
| 41106 | the vestibule's moonlight (a pale forcefield) | `Seal` 1+: to the gate hall |
| 41107 | the moon phase statues (wings) | look only (name set at startup) |
| 41108 | the standing mirrors (all wings; the position tells wing and letter) | turn (Use, or the client's Rotate through the guard) |
| 41109 | the seals of the inner hall (wings) | look; opened by the script |
| 41110 | the lectern | mission 5 (frost, the echo) and mission 7 (the almanac) |
| 41111 | the lever | BossLever |
| 41112 | the wings' one-way forcefields | into the inner hall |
| 41113 | the Door of Phases | quest door (storage key and value 2: a small check in the door script or `door_quest.lua` with a value) |
| 41114 | the inner hall's exit | to the gate hall |
| 41115-41118 | the binding circle's four mirrors | used while wearing the blessed ring: clouds it and frees the bound werehyaenas near it |
| 41119 | the kennel gates | look only |
| 41120-41126 | the quest items of section 6 | read, use |
| 41127 | the reliefs | look (name, description) |
| 41128 | the light slits | look |
| 41129 | Suhayla's telescope (palace gallery) | look; use: one line (5.8) |
| 41130 | the gate hall's moonlight | back to the vestibule |
| 41131 | the vestibule's way out | to the ritual room in Drefia, beside the four fires |
| 41132 | the binding circle's way out (C2, 2026-10-05) | to the gate hall (after the fight, or to leave) |
| 41133 | a wing's way back (C2: one in each FULL, wing square 1,9) | to the gate hall (gives up the attempt; the wing's lock ends when its team is out) |
| 41134-41149 | spare | - |

**Guards** (C3, as `child_of_destiny_places.lua` does): `playerOnMoveItem` refuses moving any map item with an aid of
41100-41133; `playerOnRotateItem` on aid 41108 calls the mirror's turn and returns false, and refuses the others.

### 7.5 Zones and spawns

- Zones: `almanac.wing1` to `almanac.wing3` (each wing and its passage), `almanac.vestibule` and `almanac.gatehall`
  (login checks: a player found in a wing without a lock goes to the vestibule), the binding circle (BossLever's own
  `boss.antirra-grayhound`).
- Spawns (C3 fills the custom map's `-monster.xml` once the creatures exist; C2 leaves the planned squares in its
  notes): about 60 squares in the catacombs, roughly 40% moonbound werehyaenas, 25% moonbound shamans, 20% phase
  keepers, 15% moonwailers, 90-120 s respawn; none in the vestibule, the gate hall, the wings, the inner hall or the
  circle. The density is tuned in the beta to 80-100% of the best real spot at levels 200-300 (F-balance 6.2: at most
  2.0M raw experience and 600k NPC gold an hour), measured with two testers and the hunt analyser.

### 7.6 The shortcut (after the finale)

The four fires let in every player with `Seal` 1+ without the chart; the vestibule's moonlight takes them past the
catacombs to the gate hall (and back); the Door of Phases takes `Seal` 2 players into the inner hall: a repeat fight
is three steps from the ritual room, and the vestibule's way out is one step back to Drefia.

---

## 8. Creatures and the boss

**Changed since the approval: D-AL30 (owner, 2026-10-05; to confirm).** The phase keeper's and the moonwailer's
looks below must change, and Antirra Grayhound gets her own sprite, a race id and Bosstiary data. Read D-AL30 first.

Rules (D-QC7, F-balance 6.1-6.3): existing looks, new names in CipSoft's lower-case style, **no `raceId`, no Bestiary
and no Bosstiary block** (a new race id shows blank in the Standard Client), loot only from existing item ids with known
NPC prices (CipSoft's trade data: `npcbuy` = what an NPC pays). The numbers sit next to the band's limits.

### 8.1 moonbound werehyaena (band 1.5k-3k experience)

A werehyaena of the pack, bound by Antirra's rite: no fear (it never flees), a little tougher, hollow-eyed.

| Field | Value | Band limit (F-balance 6.1) |
|---|---|---|
| Look | werehyaena, lookType 1300, head 0, body 19, legs 86, feet 86 (pale grey and moon-blue; drawn 2026-10-05) | - |
| Health / experience | 3,100 / 2,500 (0.81 per health point) | health 2.0k-3.4k; at most 0.92 |
| Speed / armor | 125 / 36, mitigation 0.9 | band median 139 / 40 |
| Melee | 0-330 physical | typical 300, ceiling 500 |
| Spells | earth berserk radius 3, 175-260 (17%); death on target, radius 1, range 5, 300-370 (15%); death beam length 3, 225-280 (13%); haste (15%) | typical 300, ceiling 500 |
| Elements | physical 0, energy 0, earth +40, fire +40, ice -15, holy -20, death +25 | - |
| Immunities, behaviour | paralyze, invisible, outfit, bleed; `runHealth` 0 (it never flees); voices "Snarl!", "Hrrrr..." | - |

| Loot (id) | Chance | Count | NPC value per kill |
|---|---|---|---|
| platinum coin (3035) | 100% | 1-2 | 150 |
| great health potion (239) | 45% | 1-3 | 0 |
| werehyaena nose (33943) | 12% | 1 | 26 |
| small enchanted amethyst (678) | 8% | 1-3 | 32 |
| red gem (3039) | 4% | 1 | 40 |
| yellow gem (3037) | 4% | 1 | 40 |
| halberd (3269) | 10% | 1 | 40 |
| red crystal fragment (16126) | 8% | 1 | 64 |
| green crystal fragment (16127) | 5% | 1 | 40 |
| dark rosary (10303) | 10% | 1 | 5 |
| ratana (17812) | 4% | 1 | 20 |
| werehyaena talisman (33944) | 1% | 1 | 4 |
| moonlight crystals (22083) | 1.5% | 1 | 0 (Market only) |
| skull staff (3324) | 0.5% | 1 | 30 |
| werehyaena trophy (34219) | 0.15% | 1 | 18 |
| **Total** | | | **about 509 gold = 203 per 1,000 experience** (target 267, hard cap 350); coins 29% (limit 30%) |

### 8.2 moonbound shaman (band 1.5k-3k)

| Field | Value | Band limit |
|---|---|---|
| Look | werehyaena, lookType 1300, head 0, body 19, legs 105, feet 86 | - |
| Health / experience | 2,800 / 2,450 (0.875) | 2.0k-3.4k; at most 0.92 |
| Speed / armor | 115 / 38 | - |
| Melee | 0-260 | ceiling 500 |
| Spells | earth ball on target, radius 4, range 5, 280-315 (17%); death on target, radius 1, range 5, 370-430 (15%); death beam length 3, 280-325 (13%); death around itself, radius 3, 280-325 (10%); haste (15%) | ceiling 500 |
| Elements | physical 0, energy 0, earth +40, fire +25, ice -20, holy -15, death +25 | - |
| Immunities | paralyze, invisible, outfit, bleed; `runHealth` 0 | - |

| Loot (id) | Chance | Count | NPC value per kill |
|---|---|---|---|
| platinum coin (3035) | 100% | 1-2 | 150 |
| great mana potion (238) | 25% | 1-2 | 0 |
| werehyaena nose (33943) | 15% | 1 | 33 |
| small amethyst (3033) | 10% | 1-2 | 30 |
| green crystal splinter (16122) | 9% | 1 | 36 |
| brown crystal splinter (16123) | 5% | 1 | 20 |
| wand of starstorm (8092) | 4% | 1 | 144 |
| hailstorm rod (3067) | 4% | 1 | 120 |
| small enchanted emerald (677) | 4% | 1-3 | 20 |
| black shield (3429) | 2.5% | 1 | 20 |
| dark rosary (10303) | 10% | 1 | 5 |
| werehyaena talisman (33944) | 1% | 1 | 4 |
| moonlight crystals (22083) | 1% | 1 | 0 |
| werehyaena trophy (34219) | 0.1% | 1 | 12 |
| **Total** | | | **about 594 gold = 242 per 1,000 experience** (target 267, cap 350); coins 25% |

### 8.3 phase keeper (band 3k-5k)

An undead astrologer of the House of Howls who tends the hall's mirrors.

| Field | Value | Band limit |
|---|---|---|
| Look | lich, lookType 99 | - |
| Health / experience | 4,400 / 3,600 (0.82) | 3.8k-5.9k; at most 0.95 |
| Speed / armor | 105 / 50, mitigation 1.5 | - |
| Melee | 0-200 | typical 400, ceiling 500 |
| Spells | ice beam length 6, 300-450 (15%); life drain on target, range 7, 250-400 (20%); ice on target, radius 2, 200-300 (10%); paralyze on target (10%, 15 s); heals itself 150-250 (10%). No summons. | typical 450, ceiling 890 |
| Elements | physical 0, energy +20, earth +80, fire 0, ice +30, holy -25, death +80, life drain and mana drain immune, drown immune | - |
| Immunities | paralyze, invisible, outfit; voices "The moon is a clock. Yours has stopped.", "Mind the mirrors." | - |

| Loot (id) | Chance | Count | NPC value per kill |
|---|---|---|---|
| platinum coin (3035) | 95% | 1-3 | 190 |
| strong mana potion (237) | 30% | 1-2 | 0 |
| black pearl (3027) | 10% | 1-2 | 42 |
| small topaz (9057) | 10% | 1-2 | 30 |
| book of necromantic rituals (10320) | 15% | 1 | 27 |
| mind stone (3062) | 5% | 1 | 9 |
| yellow gem (3037) | 3% | 1 | 30 |
| strange helmet (3373) | 2% | 1 | 10 |
| ring of healing (3098) | 3% | 1 | 3 |
| skull staff (3324) | 2.5% | 1 | 150 |
| lunar staff (7424) | 1.5% | 1 | 75 |
| gold ingot (9058) | 0.8% | 1 | 40 |
| blue gem (3041) | 0.6% | 1 | 30 |
| spellbook of warding (8073) | 0.5% | 1 | 40 |
| castle shield (3435) | 0.5% | 1 | 25 |
| platinum amulet (3055) | 0.6% | 1 | 15 |
| blue robe (3567) | 0.5% | 1 | 50 |
| lightning boots (820) | 0.5% | 1 | 13 |
| moonlight crystals (22083) | 3% | 1 | 0 |
| **Total** | | | **about 779 gold = 216 per 1,000 experience** (target 284, cap 390); coins 24% (limit 25%) |

### 8.4 moonwailer (band 1.5k-3k)

A banshee of the House of Howls whose dirge keeps the bound beasts asleep in themselves.

| Field | Value | Band limit |
|---|---|---|
| Look | banshee, lookType 78 | - |
| Health / experience | 2,400 / 2,000 (0.83) | 2.0k-3.4k; at most 0.92 |
| Speed / armor | 110 / 25 | - |
| Melee | 0-150 | ceiling 500 |
| Spells | life drain around itself, radius 3, 150-250 (15%); death on target, range 7, 150-330 (15%); paralyze on target (10%); heals itself 120-190 (15%) | ceiling 500 |
| Elements | physical 0, energy 0, ice 0, holy -25; earth, fire, death, life drain and drown immune (the banshee's) | - |
| Voices | "Sleep, little wolf. Sleep inside yourself.", "Hush now.", "Mmmmmm..." | - |

| Loot (id) | Chance | Count | NPC value per kill |
|---|---|---|---|
| platinum coin (3035) | 100% | 0-2 | 100 |
| hair of a banshee (11446) | 10% | 1 | 35 |
| petrified scream (10420) | 10% | 1 | 25 |
| black pearl (3027) | 6% | 1 | 17 |
| white pearl (3026) | 6% | 1 | 10 |
| silver brooch (3017) | 4% | 1 | 6 |
| silver amulet (3054) | 5% | 1 | 3 |
| strong mana potion (237) | 15% | 1 | 0 |
| candlestick (2917) | 10% | 1 | 0 |
| stone skin amulet (3081) | 1% | 1 | 5 |
| ring of healing (3098) | 2% | 1 | 2 |
| crystal ring (3007) | 0.8% | 1 | 2 |
| life crystal (3061) | 1% | 1 | 1 |
| green gem (3038) | 0.6% | 1 | 30 |
| violet gem (3036) | 0.4% | 1 | 40 |
| blue robe (3567) | 0.6% | 1 | 60 |
| terra mantle (811) | 0.3% | 1 | 33 |
| moonlight crystals (22083) | 1% | 1 | 0 |
| **Total** | | | **about 369 gold = 184 per 1,000 experience** (target 267, cap 350); coins 27% |

### 8.5 bound werehyaena (the boss's adds)

The moonbound werehyaena's look, health and attacks; **experience 0, no loot** (the binding circle is no hunting
ground). Freed when a mirror within 2 squares of it is clouded, it is removed with `CONST_ME_HOLYAREA` and the message
in 5.9.

### 8.6 Antirra Grayhound (the boss)

| Field | Value | Limit (F-balance 6.3, lever boss) |
|---|---|---|
| Look | lich, lookType 99 (her echo in mission 5 has the same look) | - |
| Health | **170,000**; under the full moon **200,000** (a duo of level 200 needs about 8-12 minutes, five players about 2-3) | 30k-300k; archfoe median 150k at lever level 250 |
| Experience | **75,000** (both) | about 0.5 x health, at most 75k |
| Speed / armor | 120 / 60, mitigation 2.0 | - |
| Melee | 0-350 | - |
| Spells (full moon: damage x1.25) | ice beam length 7, 350-600 (440-750); death around herself, radius 3, 250-400 (310-500); life drain on target, range 7, 250-380 (310-475); paralyze on target (10%) | archfoe median max spell 950 |
| Moon's Mark (from 50% health) | every 12 s (9 s under the full moon) the square of a random participant who is not paralysed; 3 s later a 3x3 burst of death, 600-900 in both variants. Avoidable: step off the marked square. | within the 950 spell limit; below a level-200 mage's health |
| Elements | physical 0, energy -10, earth +30, fire 0, ice +20, holy -20, death +40; life drain, mana drain and drown immune | - |
| Immunities | paralyze, invisible, outfit, drunk, bleed | - |
| Flags | `rewardBoss = true`; **Bosstiary race 10001, an archfoe** (the owner, 2026-10-05, C3: boostable like every archfoe; her Bosstiary and boosted-boss entries show blank in the Standard Client until her sprite ships); no Bestiary entry. Both her types (the full moon's too) share the race; one monster file makes the normal type first, so the Bosstiary names it | - |
| Level, team | 200; 2 to 5 players (BossLever `requiredLevel` 200, `minPlayers` 2, five player squares) | lever level usually 250; 200 fits the quest band |
| Cooldown | **20 hours**, BossLever's own (`timeToFightAgain`), once its raceless key is fixed (10.4) | 20 h |
| Time limit | 20 minutes (BossLever's `timeToDefeat` default); 60 s after the kill to leave | - |

**The fight in plain words.**
1. **The four mirrors.** Four wall mirrors around the binding circle pour moonlight on Antirra (a beam effect every 2
   seconds). Every lit mirror takes **15% off the damage she receives** (all four lit: 60%) and, while three or more
   are lit, she heals 1,500-2,500 every 10 seconds. A player **wearing the sun-blessed lion ring uses a lit mirror**
   (as in An Ancient Feud: wear the ring, touch the column) and it clouds over until she lights the mirrors again (the
   mirror turns into its cracked sprite and its beam stops). Each player's ring works **once every 20 seconds**, and
   every 30 seconds (20 under the full moon) Antirra lights all four again ("Rise again, little moons."): so each
   player darkens about one mirror per round. Two players leave the circle half lit (30% off, no healing once both
   rings are used); four keep it dark; a fifth has a ring to spare for the bound pack. The team size changes the
   fight, not only its length.
2. **The bound pack.** At 80, 60, 40 and 20% health she calls two bound werehyaenas (three under the full moon) from
   two of the four kennel gates in the corners. They hit as hard as their free cousins. Clouding a mirror frees every
   bound werehyaena within 2 squares of it (it flees, no fight): lure them to a lit mirror first. Killing them works
   too. Freeing every one of them in a fight, killing none, gives "Off the Leash" (9).
3. **The waning.** From half health she marks the ground under one player at a time (red warning text, 3 seconds):
   step away or take a heavy burst. Spread out; do not crowd the marked player.
4. **Positioning.** Her ice beam is long and straight (stand diagonal), her death ring punishes standing next to her,
   the marks punish standing together, the mirrors punish standing still.

**Under the full moon** (decided when the lever is pulled: `GrimvaleMoon.isFull()`, the server-save days 12, 13 and
14): 200,000 health, her spells' damage x1.25 (the marks stay 600-900), three adds per call, mirrors relit every 20
seconds, marks every 9 seconds; and
**the extra reward**: every participant's reward gets one more roll of her equipment lines (the reward chest hook,
10.6) and the achievement "Once in a Full Moon".

**Reward chest** (one table roll per participant, scaled by the chest's own maths: 2 players create about 2.8 tables in
all, 5 players about 4.6; with her race id (C3, the owner's choice) the boosted-boss and Bosstiary-slot bonus rolls
apply as for every archfoe):

| Loot (id) | Chance | Count | NPC value per table |
|---|---|---|---|
| platinum coin (3035) | 100% | 10-40 | 2,500 |
| ultimate health potion (7643) | 100% | 2-5 | 0 |
| great spirit potion (7642) | 60% | 2-5 | 0 |
| great mana potion (238) | 60% | 2-5 | 0 |
| moonlight crystals (22083) | 30% | 1-3 | 0 (Market only) |
| werehyaena nose (33943) | 35% | 1-3 | 154 |
| werehyaena talisman (33944) | 25% | 1-2 | 131 |
| small enchanted amethyst (678) | 25% | 1-4 | 125 |
| black pearl (3027) | 20% | 1-3 | 112 |
| white pearl (3026) | 20% | 1-3 | 64 |
| dark rosary (10303) | 25% | 1-2 | 18 |
| gold ingot (9058) | 15% | 1 | 750 |
| violet gem (3036) | 4% | 1 | 400 |
| blue gem (3041) | 4% | 1 | 200 |
| skull staff (3324) | 2% | 1 | 120 |
| werewolf amulet (22060) | 2% | 1 | 60 |
| fur armor (22085) | 2% | 1 | 100 |
| badger boots (22086) | 1.5% | 1 | 113 |
| wereboar loincloth (22087) | 2% | 1 | 30 |
| lunar staff (7424) | 2% | 1 | 100 |
| skull helmet (5741) | 1% | 1 | 400 |
| pair of nightmare boots (32619) | 0.8% | 1 | 0 (no NPC buyer) |
| werehyaena trophy (34219) | 0.5% | 1 | 60 |
| **werewolf helmet (22062): the signature** | **0.25%** | 1 | 0 (no NPC buyer) |
| **Total** | 24 lines, 9 equipment lines, each at most 2% (F-balance: equipment at 0.05-2%) | | **about 5,450 gold per table** (archfoe median 17k, max 55k): about 15,300 for a team of two, 25,100 for five |

**Sizing the rare drop.** The werewolf helmet (a werewolf-set helmet below the level-200 ceiling; today only one boss
drops it, and no NPC buys it) at 0.25% is found about 1.2% of the time per five-player kill. At an estimated 100-150
fights a week in the first months, that is one or two helmets a week on the whole server (F-balance 6.3: "no more than
about once or twice a week at launch population"). Re-check after a month with the reward-chest logs.

**Her rarest reward: a Phase Regalia piece** (owner, 2026-10-05/06; D-AL33, D-QC28): not a line in this table. After
the chest has rolled, our own code rolls for each participant with at least half the expected share of the fight (no
boosted-boss, Bosstiary or event multiplier): a personal chance of 0.2%, growing by 0.01% with every fight without a
piece (at most 3%), back to 0.2% after one, doubled under the full moon (the owner's R4). A piece is any of the 26
animated level-300 pieces (helmet, armor and legs per vocation, and every vocation's weapon types), each with a perk;
tradeable, its Look naming who found it. Suhayla tells each player their chance. The whole plan, the numbers and the
build (C4 and S2): `deploy/quests/phase-regalia.md`. C4 adds one hook line to `reward_chest.lua`; this table stays as
it is.

**Team rules (R15).** Everyone who takes part (the boss's target list, as the chest decides) gets a reward container,
the Quest Log step (if on stage 9) and the Hall of Fame team entry. Helpers who already finished get loot and the
cooldown, nothing else. The lever refuses a player below level 200 or on cooldown with BossLever's own messages ("All
players need to be level 200 or higher." / "You have to wait %s to face ... again!") and a player below stage 9 with
ours (5.9). **BossLever lowercases the boss's name** in its messages (`name = boss.name:lower()`: "to face antirra
grayhound again", "The antirra grayhound has been defeated."): C3 keeps a display name for the messages (a small
change in `boss_lever.lua` and `boss_lever_death.lua` that every proper-named lever boss benefits from; finding 10.9).

---

## 9. Rewards

| Reward | When | Economy check (plan 5.5, F-balance 6.4) |
|---|---|---|
| Achievement **"Bound to Fail"** (grade 2, 5 points) | Suhayla's last reading (stage 11) | safe: prestige only |
| Achievement **"Once in a Full Moon"** (grade 2, 4 points) | a kill under the full moon, every participant | safe |
| Achievement **"Off the Leash"** (grade 1, 2 points) | a kill in which every bound werehyaena was freed with a ring and none was killed, every participant | safe |
| **almanac of the moon**: the house keepsake (a readable book, bound, that also tells when the moon is full) | Suhayla, stage 11 | safe: no NPC price, no Market entry, bound through the Store inbox; a pickupable book moves with its owner like any house item (section 6) |
| A separate house decoration: **none** (D-AL14) | - | no existing object fits safely: the huge telescope and the moon phase statue are fixed map objects that the client cannot wrap; the moon, star and night-sky carpets are coin items in our Store; the furniture telescope is sold by NPCs; the other telescopes and the artefact carpets are other quests' rewards (section 6, "Why no telescope") |
| **25 Moon Marks** | Suhayla, stage 11 (once per character) | safe: the capped Moon Hunts currency (a week of hunts for a level-150 player: TASK-SYSTEM "How fast players earn") |
| **Hall of Fame** | the first character to complete the quest; the first team to defeat Antirra Grayhound | safe: recognition only |
| **The reward chest** every 20 hours | every fight | about 5,450 NPC gold per table, about a third of a typical lever boss; one signature item below the level-200 ceiling at 0.25% |
| **A Phase Regalia piece** (D-AL33, D-QC28): one of 26 animated level-300 pieces, each with a perk | her reward chest, rolled by our code after it (a personal chance from 0.2%, growing each fight without one, at most 3%) | the owner's exceptions to "existing item ids only" and to D-QC8's "tradeable gear one step below the ceiling": numbers between the level-300 and level-400 pieces, never above the 400 pieces; tradeable, never in the Store; no NPC price; sized in `deploy/quests/phase-regalia.md` section 10 |
| **The Hall of Phases** as a hunting ground + Moon Hunts "Hall of Phases" (list 4, 700 kills, 4 Moon Marks) | from the first entry (`Seal` 1+) | within F-balance 6.2: aim for 80-100% of the best real spot at 200-300 (2.0M raw experience an hour, 0.3 gold per raw point); measured in the beta |
| **No quest gold, no experience reward** | - | D-AL13: the boss and the hunting ground are the income; gold per level is 8-64 times scarcer here than in real Tibia (F-balance 0) |

**Never given:** no coin-only Store cosmetic, no real quest's reward (the sun mosaic is Kilmaresh's, the moon mirrors
Threatened Dreams'), no forge resources, prey cards or experience boosts, no title (the owner's answer to D-QC10).

---

## 10. Systems and code plan (for C3)

Every datapack file in both `server/` and `deploy/server-overrides/` (same path), one `deploy/PATCHES.md` row per
step, one commit per step. Model: An Ancient Feud (`lib/quests/ancient_feud.lua`, `scripts/quests/grimvale/`).

### 10.1 Storages (`Storage.LunarisOT.Almanac`, block 80000-80099, Q0 62366da3)

| Key | Number | Values |
|---|---|---|
| `Questline` | 80000 | stage 1-12 (section 3) |
| `Library` | 80001 | bits: 1 Antaly's chart found (slip given), 2 Antirra's treatise found |
| `Hills` | 80002 | bits: 1 north hill piece, 2 south hill piece (Quest Log only; the drop checks the pieces held) |
| `Seal` | 80003 | 1 = has entered the crypt (from then on the four fires let the player in without the chart), 2 = has walked the moon's road (the shortcut) |
| `Ring` | 80004 | 1 = the lion ring was blessed (the ring's description is cosmetic; this decides) |

80005-80099 stay free. Bits are read with arithmetic (`math.floor(v / bit) % 2`), as The Curse Spreads does.
`tools/storage-check.php` must say 0 missing. Every key also goes into the test helper's reset list (`al_lib.KEYS`).

### 10.2 KV (`player:kv():scoped("lunaris-almanac")`)

| Key | What |
|---|---|
| `kills`, `fullmoon-kills` | counters for the website and the tests |
| `wing` | the wing the player is in (cleared on leaving; a login inside a wing without a lock moves the player to the vestibule) |

Server-wide state (the wing locks, the mirrors' settings, the boss fight's state) lives in Lua tables of the lib and is
rebuilt at startup: nothing of it needs to survive a restart (a restart empties the wings and the circles anyway).

### 10.3 Quest Log (`lib/core/quests/catalog/100_almanac_of_the_dark_orders.lua`, listed in `catalog/init.lua`)

```lua
local AS = Storage.LunarisOT.Almanac
local function mission(n, name, id, from, to)
	return { name = name, storageId = AS.Questline, missionId = id, startValue = from, endValue = to,
		ignoreendvalue = true, description = function(player) return Almanac.questLog(player, n) end }
end
return {
	name = "The Almanac of the Dark Orders",
	startStorageId = AS.Questline, startStorageValue = 1,
	endStorageId = AS.Questline, endStorageValue = 12,
	missions = {
		[1] = mission(1, "Ashes and Ink", 63101, 1, 2),
		[2] = mission(2, "Borrowed Eyes", 63102, 2, 3),
		[3] = mission(3, "Where the Dead Keep Their Books", 63103, 3, 4),
		[4] = mission(4, "Night Hunters", 63104, 3, 4),
		[5] = mission(5, "The Hall of Phases", 63105, 4, 7),
		[6] = mission(6, "Sun Guides, Moon Guards", 63106, 7, 9),
		[7] = mission(7, "The Binding Night", 63107, 9, 12),
	},
}
```

`ignoreendvalue` keeps finished missions in the log, marked "(completed)" by `missionIsCompleted` (value >= endValue);
`Almanac.questLog(player, n)` returns the texts of section 3 (the step's text, or the done text once the stage passed
the mission's end). Flags that are not the Questline (Library, Hills) refresh the tracker by setting the stage again
(`Almanac.refresh`, as `AncientFeud.refresh`).

### 10.4 Engine limits met, and the Lua way around each

| Limit (checked in our code, 2026-10-05) | Workaround |
|---|---|
| **Every boss cooldown is keyed `boss.cooldown.<raceId>`** (`bossKVScope` in `data/libs/functions/player.lua:706-736`, used by `Player:get/setBossCooldown` and so by BossLever and some 20 quest scripts): every boss without a race id shares `boss.cooldown.0`. **BossLever writes that key for every participant even with `disableCooldown`** (`lever:setCooldownAllPlayers` and `setLastEncounterTime`, boss_lever.lua:144 and :250), so a private cooldown would not help: the Almanac's fight would overwrite, and could shorten, another raceless boss's cooldown (finding 10.9) | **C3 step 1 fixes the key first, datapack only:** `bossKVScope` returns `"boss.cooldown." .. toKey(mType:getName())` when the race id is 0 (race ids stay as they are; a name key never looks like a number). Then the Almanac's lever uses BossLever's own cooldown (`timeToFightAgain = 20 * 3600`) and its own messages, and every raceless boss gets its own cooldown, as in real Tibia. C3 first checks whether a Track A chat has made the fix already (the tracker finding); a small test proves two raceless bosses keep separate cooldowns |
| **Custom achievements**: for a non-secret achievement the server sends only its id, and the client looks the name up in its own data (`ProtocolGame::sendCyclopediaCharacterAchievements`, protocolgame.cpp:3948): a new id would show blank in the Standard Client | register our three with `secret = true`, so the server sends name, description and grade; ids **4001-4003** (far above CipSoft's 570, so no client-known id is reused); `Game.registerAchievement` takes any id (`pairs` loop) |
| **Hall of Fame boss kills need a race id with a Bosstiary class** (`hall_of_fame.lua:578-582, 638-651`) | **Built (C3): not needed.** With her race 10001 (the owner, 2026-10-05) the Hall of Fame lists her like every Bosstiary boss. The plan before that decision was a small addition: `HallOfFame.customBosses = { [990001] = { name = "Antirra Grayhound", class = "archfoe", reward = true } }` merged into `HOF.bosses` at startup (and into `lunaris_monster_races`, so the website lists the boss before its first kill), and `onBossKill` falls back to the boss's name when the race id is 0. The website already shows a kill whose race is unknown, by the name stored with the kill (`HallOfFame.php:114`) |
| **Moon Marks have no "add" function** (only `MH.claim` and `gmMarks`) | `MoonHunts.addMarks(player, amount, reason)`: raises `marks` and `earned`, saves, logs (`MH.log`), checks the rank-up: a few lines, one test |
| **"Use with" needs CipSoft's multi-use flag** (`Game::playerUseItemEx`, game.cpp:4380; both clients offer "Use with ..." only for such items): the star key (2820), the chart (22705) and the lion ring (34080) have none | the player uses the target **while carrying or wearing** the item: `Almanac.carries(player, aid)` searches the backpack for our aid, the ring is checked in the ring slot (as An Ancient Feud's column checks the worn ring). A handler whose conditions fail returns false, so the object behaves as always (`Actions::internalUseItem` falls through to reading or opening) |
| **Map objects can be picked up, pushed or rotated** (Antaly's scroll 639 has "take"; the standing mirrors 2453/2454 and the bookcase 6367 have "rotate" and no "unmove") | guards as in `child_of_destiny_places.lua:34-56`: `playerOnMoveItem` refuses moving any map item with an aid of 41100-41131; `playerOnRotateItem` on aid 41108 runs `Almanac.onMirror` and returns false, and refuses the other aids |
| **Objects 43495/43496 have no name** | `items.xml` entries (both copies): `moon phase statue` |
| **The standing mirror has only two sprites** (2453 <-> 2454 through `rotateTo`) | the two settings of each mirror ("/" and "\\"); the use action transforms it (same item type family: keep the aid; re-set it if the transform drops it, memory canary-engine-pitfalls) |
| **Map items cannot carry a custom name in the .otbm** | the reliefs, slits, seal, lectern and statue get name/description at startup from the lib's table (`ITEM_ATTRIBUTE_NAME` / `_DESCRIPTION`), with the action ids |
| **Werehyaenas on the Wyrm Hills at night are missing** (no script, the four hilltop spawns are wyrms; no monster type uses `respawnType`) | a small day/night spawner for the four hilltop squares (10.7); the four wyrm entries leave the spawn file (both copies) and the spawner creates wyrms by day and a werehyaena + a werehyaena shaman by night, 90 s respawn, as TibiaWiki. Not `respawnType` on the wyrm type: wyrms also live on the surface near Port Hope and in Zao (32402,32728,2 ... 32699,31196,6), which must not change |
| **The Tibian clock** runs up to about 5 minutes late before the 06:00 restart (memory) | everything night-bound uses `AncientFeud.isNight()` (the world time players see on their clock), so the spawner and the client agree; the Quest Log says "18:00 to 6:00 by the world's clock" |
| **Full moon by server-save day** | `GrimvaleMoon.isFull()`, read once when the lever is pulled; the fight keeps its variant to the end |
| **Position actions on walkable squares break carried items** (memory quest-bot-testing) | only action ids on objects (41100-41149), never position actions |
| **`Item(uid)` needs a loaded tile** | no unique ids; handlers take the used item; tests take items from `Tile(pos)` |
| **A focused NPC hears only private messages; keywords are matched before the default callback; `MsgContains` matches whole words** | Suhayla's and Antaly's quest keywords through `CALLBACK_MESSAGE_DEFAULT`, plain topics through N3 keywords that do not overlap the quest words; multi-word keywords ("lost star key") checked first |

### 10.5 Files

| File | What |
|---|---|
| `data-otservbr-global/lib/quests/almanac.lua` (new, global `Almanac`) | `STAGE`, `STORAGE`, `ITEM`, `AID` (41100-41149), `POS` (every position of sections 3 and 7), `MSG` (every message), `LINES` (the NPC speeches, so NPC files and tests share one copy), `stage`/`setStage`/`refresh`, `questLog(player, n)`, `isNight()` (AF's), `isFullMoon()` (GrimvaleMoon's), the item makers (`makePage`, `makeKey`... with name, description, text and aid), `onAshes`, `onStarKey`, `onSlipRead`, `onHillShamanDeath`, `onSeal`, `onGate`, `wingLock/wingRelease/wingReset`, the beam tracer `trace(wing)` (pure function: settings in, segments and reliefs out; unit-tested), `onMirror`, `onLectern`, `onAltarPhrase`, the boss functions (`bossStart`, `onBossThink`, `onBossHealthChange`, `onRing`, `onBossDeath`), `onBossReward(monsterType, player, loot)` (the full-moon extra roll), the rewards |
| `lib/quests/quest.lua` | `dofile(DATA_DIRECTORY .. "/lib/quests/almanac.lua")` after `curse_spreads.lua` |
| `lib/core/storages.lua` | the keys of 10.1 inside `Storage.LunarisOT.Almanac` |
| `lib/core/quests/catalog/100_almanac_of_the_dark_orders.lua` + `init.lua` | 10.3 |
| `scripts/quests/almanac/almanac_items.lua` (Actions only, safe for `t.capture`) | the aids of 7.4: ashes, star key targets, the readable items (the almanac of the moon with its full-moon line, 5.7), the four fires, the gate, mirrors, lectern, lever, ring (by item id 34080: acts only in the binding circle or on the altar step; elsewhere it returns false) |
| `scripts/quests/almanac/almanac_places.lua` | Zones: the wings (`almanac.wing1..3`, afterLeave releases), the binding circle (BossLever's own), the vestibule; the startup GlobalEvent: aid 41104 and the look text on the 16 basin items of Drefia's ritual room, Suhayla's telescope (750, aid 41129) at 33223,32396,5 if missing, aids 41100-41102 on the shrine items, the scroll and the bookcase, aids 41130-41131 on the crypt's moonlight and way out, names/descriptions/aids on the crypt's objects, the wing reset; a login event that moves a player found inside a wing without a lock to the vestibule; the move and rotate guards (10.4) |
| `scripts/quests/almanac/almanac_boss.lua` | the BossLever config (one lever, one binding circle), the boss's events (`AlmanacAntirraThink`, `AlmanacAntirraHealthChange`, `AlmanacAntirraDeath`), registered from the monster file's `monster.events` |
| `scripts/quests/almanac/almanac_hills.lua` | the Wyrm Hills day/night spawner (10.7) and the shaman death event |
| `scripts/quests/grimvale/ancient_feud_events.lua` (or the phrase listener's file) | the phrase also counts on the altar square on Almanac stage 8+ (one call to `Almanac.onAltarPhrase`) |
| `data/libs/functions/player.lua` | `bossKVScope`: raceless bosses keyed by name (10.4), unless a Track A chat did it first |
| `data/scripts/systems/reward_chest.lua` | one line after the Curse Spreads hook: `if Almanac then pcall(Almanac.onBossReward, monsterType, player, playerLoot) end` |
| `data/libs/systems/hall_of_fame.lua` | the custom-boss entry and the name fallback (10.4); the quest subject `{ key = "almanac", title = "The Almanac of the Dark Orders", storage = Storage.LunarisOT.Almanac.Questline, value = 12, done = "complete The Almanac of the Dark Orders" }` (12: the Quest Log's own completion, Domizian's epilogue) |
| `data/libs/systems/moon_hunts.lua` | `MoonHunts.addMarks`; the hunt `{ id = "hall-of-phases", list = 4, name = "Hall of Phases", kills = 700, creatures = { "moonbound werehyaena", "moonbound shaman", "phase keeper", "moonwailer" }, requires = function(player) return Almanac.hasEntered(player) end }`: a small optional `requires` field, so Orion lists the hunt only to players with `Seal` 1+ (nobody takes a hunt whose ground they cannot reach) |
| `data/scripts/lib/register_achievements.lua` | ids 4001-4003 (section 9), `secret = true` |
| `data/items/items.xml` | names for 43495 and 43496 |
| `monster/quests/almanac/*.lua` (new) | moonbound werehyaena, moonbound shaman, phase keeper, moonwailer, bound werehyaena, Antirra Grayhound (section 8) |
| `npc/suhayla.lua`, `npc/antaly_of_drefia.lua` (new); N3 JSON for their plain topics (`deploy/n3/almanac.json`) | section 4 |
| `npc/domizian.lua`, `npc/heliodor.lua`, `npc/rhargu.lua`, `npc/a_skull.lua`, `npc/omrabas.lua`, `npc/shalmar.lua`, `npc/kazzan.lua` | the new topics (section 4; Shalmar and Kazzan one keyword each, 4.5) |
| `world/otservbr-npc.xml` | Suhayla's spawn (the crypt's NPC Antaly goes in the custom map's `-npc.xml`, C2) |
| `world/otservbr-monster.xml` | the four Wyrm Hills wyrm entries out (the spawner takes over) |
| `startup/README.md` | the reservation "41100-41149: The Almanac of the Dark Orders" |
| `deploy/tests/al*.lua`, `al_lib.lua` | section 11 |

### 10.6 The reward chest hook and the full-moon roll

`Almanac.onBossReward(monsterType, player, loot)`: only for "antirra grayhound"; when the fight was a full-moon fight,
it adds one roll of the boss's equipment lines with the same chances (`monsterType:getBossReward(factor, false, true,
loot, player)`, the chest's own "equipment only" roll); it also sets stage 10 for a participant on stage 9 (the
lectern's almanac) and grants "Once in a Full Moon" / "Off the Leash". `player` may be an offline player object:
storages set before the chest saves it persist (The Curse Spreads relies on the same).

Build notes from the review (C3):
- **The fight's flags live in the lib**, not on the creature: the hook gets neither the boss creature nor its
  `lootFactor`, so the lever stores the fight (full moon yes/no, adds freed and killed) in `Almanac.fight` and the
  hook reads it; the chest's own `lootFactor` for the extra roll is recomputed the way `reward_chest.lua` does.
- **The chest rewards only players with a score above 0.** The death event therefore also sets stage 10 for every
  stage-9 player inside the circle's zone at the kill (3.10).
- **The full-moon variant needs `boss.createFunction`** (it creates the boss with 200,000 health). BossLever then does
  not register "BossLeverOnDeath", so the 60-second exit after the kill never starts: `createFunction` registers it on
  the monster itself, and `al7b_mechanics` checks the exit.
- **`BossLever:kvScope()`** (boss_lever.lua:113) builds the same race-id key as `bossKVScope`: change it with the key
  fix of 10.4 (or delete it if nothing calls it).

### 10.7 The Wyrm Hills day/night spawner

A GlobalEvent (every 10 s) with four slots: north hill 33244,32267,5 and 33243,32271,5; south hill 33256,32325,6
and 33253,32327,6 (today's wyrm squares). By day each slot keeps a wyrm; by night (`isNight()`) the first
slot of each hill keeps a werehyaena, the second a werehyaena shaman (TibiaWiki: one of each per hill). A killed slot
respawns after 90 s; at the change of period the other period's creature is removed (as the engine does for
`respawnType`); if a player stands on the slot's square, the creature appears on the nearest free square of the same
hilltop instead (so nobody can hold a spawn shut, R28). The shamans it creates carry the hill's name, so
their death event knows which piece to give (3.5). Moon Hunts, the Bestiary and An Ancient Feud's kill counter count
them as usual (their death events attach to the types).

### 10.8 Zones and wings

Each wing is a Zone (`almanac.wing1`..`3`) over its 21 x 21 chambers and its passage. The gate (aid 41105) checks the
five player squares, takes a free wing (none free: "The Gate of Phases is cold. Others walk the moon's road now.
Come back in a little while."), resets it, moves the team in and starts a 15-minute timer. `afterLeave` of the last
player releases the wing; the timer moves anyone left to the gate. The wings are puzzle rooms only: every team ends
in the one shared inner hall, and there is **one lever and one binding circle**, as every lever boss has. BossLever
keys its zone by the boss's name (`Zone("boss." .. toKey(name))`), so three circles for one boss would share one zone
and block each other; one circle avoids that and matches CipSoft's pattern (a fight lasts at most 20 minutes, so the
circle serves about three teams an hour, more when fights are quick).

### 10.9 Findings for the tracker (found while designing)

1. **Raceless bosses share one cooldown:** `Player:get/setBossCooldown` key every boss by `boss.cooldown.<raceId>`; the
   134 reward bosses without a Bosstiary block all land on `boss.cooldown.0`, so a fight against one of them sets (and
   can shorten) the cooldown of every other, and BossLever writes the key even with `disableCooldown`. Fix (datapack,
   `bossKVScope` in `data/libs/functions/player.lua`): key by the boss's name when the race id is 0. The Almanac needs
   it (C3 step 1); a Track A chat may make it first. Players' old `boss.cooldown.0` values are simply ignored after it.
2. **The Wyrm Hills' night werehyaenas are missing** (real Tibia since 12.40): built by C3 with this quest (10.7).
3. **Antirra's treatise and two other Drefia books are not on our map** (Phases of the Moon..., Tableau of the
   Constellations, Places and Times of Power): the Gravedigger batch (P2-B1) may add the canon texts; the Almanac does
   not need them.
4. **Custom achievements must be secret** to show in the Standard Client (10.4): a rule for every later custom quest.
5. **A house decoration needs CipSoft's own "wrap" (or "take") flag.** The client offers Wrap only for objects whose
   client data say so; a `wrapableto` added on the server alone gives an object players cannot wrap again, and every
   house that maps that object would hand out a free kit whenever its owner leaves (`House::transferToDepot` wraps all
   wrappable items) and `!buyhouse` would refuse it. Checked with the huge telescope (750, mapped in the Low Waters
   Observatory). A rule for every later custom reward.
6. **BossLever lowercases boss names in its messages** ("You have to wait ... to face antirra grayhound again!", "The
   antirra grayhound has been defeated."), for every proper-named lever boss on the server: keep a display name for
   the messages (C3 with the Almanac, or a Track A chat first).
7. **"Use with" needs the multi-use flag; quest papers do not have it.** `Game::playerUseItemEx` refuses any item
   without CipSoft's multi-use flag (game.cpp:4380), and both clients offer "Use with ..." only for such items: a quest
   step "use the key on the scroll" with a paper key cannot work. Use the target while carrying or wearing the item
   instead (An Ancient Feud's column and this design). A rule for every later quest design.

---

## 11. Tests (for C3)

Bot Tester 1 (level 48 knight) never stands in a hunting area: the patterns of `af_lib` and `rm_lib` (one-tick visits,
NPCs moved to the bot, kills from Lua with 1-damage credit and no weapon proficiency, GOD's client for spoken phrases,
snapshot and restore). A new `deploy/tests/al_lib.lua` reuses `af_lib`: `KEYS` (80000-80004, the An Ancient Feud keys
the start needs), `ITEMS` (the item ids of section 6 and their aids), `reset`, `snapshot`/`restore`, KV cleanup
(`lunaris-almanac.*`, the quest tracker via `AFT.forgetTracker`).

| Test | Checks |
|---|---|
| `al1_ashes` | Domizian: no offer before An Ancient Feud is done; the level gate (a faked `getLevel`); the offer, "no", the offer, "yes" -> stage 1; the shrine items (aid 41100) at stage 0 (nothing), 1 (the page, stage 2), 2 (again only when the page is gone); the page's name, text and aid; Quest Log mission 1 texts |
| `al2_reading` | Suhayla's greetings (with and without the page), every plain topic once (`n3_almanac`), the reading -> stage 3, the page taken, the star key given, "lost star key" |
| `al3_library` | Antaly's scroll used while carrying the star key (the slip once; again only when lost) and the treatise's bookcase likewise; without the key the scroll shows its canon text and the bookcase opens (the handlers return false); the guards: the scroll cannot be picked up, the bookcase cannot be pushed or rotated; `Library` bits; Quest Log mission 3 checklist; the reveal refused without the treatise found |
| `al4_hills` | the shaman death rule (`Almanac.onHillShamanDeath` with a created shaman on each hilltop, as af5): credited players on stage 3 get the right piece, a party member too, a player holding that piece does not, a player on another stage does not, staff never; `Hills` bits; Quest Log mission 4 |
| `al4b_night_spawner` | with a faked world time: day = wyrms on the four squares, night = werehyaena + shaman per hill; the swap at the period change; the 90 s respawn; a player on a slot's square moves the spawn to the nearest free hilltop square |
| `al_reveal` | Suhayla's four "missing" answers in their order and the reveal: slip and pieces taken, the chart given, stage 4; "lost chart" |
| `al5_seal` | the four fires (each of the 16 basin items): "ordinary light" without the chart, carrying the chart -> the flare order, the vestibule and `Seal` 1, later without the chart; the vestibule's moonlight to the Gate of Phases and back, the way out to the fires; Antaly's topics (`n3_almanac`) and his stage lines |
| `al5b_moon_road` | **the tracer as a unit test** (all 8,192 mirror settings: exactly one reaches the seal, with the four reliefs in order; 256 enter NEW and 1,024 enter WAXING out of order; every other ends at a wall; no beam crosses a door square; the start settings end at FULL's north wall) and **the wing in game**: the gate's team move and lock, a second team refused while all three are taken, every mirror message (Use and the client's Rotate), the success sequence -> stage 5 and `Seal` 2, the reset after the team leaves and after 15 minutes |
| `al5c_inner_hall` | the lectern before the kill (frost, the echo, stage 6), Domizian's answer -> stage 7 |
| `al6_heliodor` | Heliodor at stages 6, 7 (-> 8), 8, 9; the An Ancient Feud "curse" story unchanged for An Ancient Feud's stages |
| `al6b_altar` | the phrase said by GOD's client (`run.ps1 "@say ..."`) on the altar square: without the ring worn (refused), with the ring (stage 9, `Ring` 1, the description), on another square (nothing), on stage < 8 (nothing); a new ring from Domizian blessed again |
| `al7_lever` | the lever refusals (level, stage, BossLever's cooldown under the boss's own key, fewer than two players); the full-moon notice with a faked date; a raceless CipSoft boss's cooldown untouched by an Antirra fight (the key fix of 10.4) |
| `al7b_mechanics` | with a created Antirra and a fake team: the damage factor by lit mirrors (0, 1, 4 lit), a lit mirror used while wearing the blessed ring (clouded until her next relight, 20 s per player; the adds within 2 squares freed and removed, others not), without the ring, with an unblessed ring, on a clouded mirror; the adds at 80/60/40/20%; Moon's Mark (the burst on the marked square, nothing on the next one); the full-moon numbers |
| `al7c_reward_rule` | `onBossReward` as the chest calls it (af11 method, **no real kill**: a real kill writes Hall of Fame and cooldown records): the full-moon extra roll only in full-moon fights; stage 9 -> 10; the achievements' flags; `HallOfFame.onBossKill` with the custom entry, run against a test copy of the tables or with `HOF.allow` and a voided record afterwards (af11's cleanup) |
| `al7d_end` | the lectern after the kill (the almanac once, "lost" again), Antaly's stage 10 lines, Suhayla's last reading (the almanac taken, the bound book in the Store inbox, a full inbox refused with nothing taken, 25 Moon Marks through `addMarks`, "Bound to Fail", stage 11), the book's full-moon line on a faked day 13 and day 20, Domizian's epilogue (stage 12), the Hall of Fame quest subject (with `HOF.allow`, record removed afterwards) |
| `al8_hunt` | the Moon Hunts entry exists, is listed only with `Seal` 1+, and counts the four creatures; the creatures load with 0 startup warnings |
| `al_full` | the whole quest in one run with the real objects (the boss fight replaced by `onBossReward`, as af8_full replaces the beasts) |

Also re-run: `af1_start`, `af7_end`, `af8_full`, `af11_boss_kill` (Domizian, Heliodor, the reward chest changed),
`cs5_alphas` (the chest hook order), `n3_ancient_feud`, Shalmar's and Kazzan's new keyword (in `al2_reading`, their
CipSoft topics unchanged), `p3_moon_hunts`,
`npc-regression.ps1 -Only n3` (its own task), `tools/quest-audit` ("0 new problems"), `tools/storage-check.php` (0),
a clean restart with 0 warnings, and both clients for the achievements' display (Standard Client and Lunaris Client).

---

## 12. The website (for W1)

Hint page at the release; the full walkthrough four weeks later (D-QC12). Title Case headings, plain words, no cheesy
taglines (memory website-capitalization; US spelling on the website).

**Card (the Exclusive hub):** picture: the wing with the moon's road lit. Badges beside the picture: "Level 130+",
"Finale: Team of 2-5, Level 200+". Hook: "In the ruins of Drefia, the dead are finishing an almanac of the moon." Line:
"Earned in game, never sold."

**Detail page (hint version):**

> **The Almanac of the Dark Orders**
>
> **Requirements** - Level 130 · An Ancient Feud completed · The finale: a team of 2 to 5, each level 200 or higher
>
> **The Story** - The werehyaenas' pact with Drefia's dead is broken, but Domizian still does not sleep. A scorched
> page in the ashes of the bone shrine leads to a stargazer of Darashia, to the libraries below Drefia and to a crypt
> that has waited for the right night for a very long time.
>
> **Where** - Darashia, the Hyaena Lairs, Drefia, the Darashia Wyrm Hills, the Lion Sanctum, and the Hall of Phases,
> a crypt no one has entered in centuries.
>
> **What You Will Do** - Search, read, hunt by night, carry moonlight through four chambers, and face what waits in
> the binding circle.
>
> **The Boss: Antirra Grayhound** - Health: 170,000 (200,000 under the full moon). Strong against death and earth,
> weak to holy. Four mirrors feed her with moonlight; her bound werehyaenas fight for her; from half health she marks
> the ground under her enemies. Once every 20 hours. Under the full moon, from the 12th to the 15th of each month, she
> is stronger and gives more.
>
> **Rewards** - Three achievements · An almanac of the moon for your house (it tells you when the moon is full) ·
> Moon Marks · Hall of Fame firsts · A new hunting ground with its own Moon Hunt
>
> Earned in game, never sold.

**Screenshots C2 should take** (Lunaris Client, a GM in ghost mode, full light where it helps, interface hidden,
scaled 2x nearest-neighbour; originals in `deploy/marketing/screens/almanac/` with `SOURCES.txt`):

1. A wing with the moon's road lit through all four chambers (the hero shot; full light off so the beam glows).
2. The chamber of the new moon, dark, with the beam crossing its relief.
3. The inner hall: the lectern with the almanac in its chains of light.
4. The binding circle with its four mirrors (without the boss).
5. The vestibule with Antaly's shade.
6. Suhayla in her study at the top of the caliph's palace, her telescope on the gallery.
7. The Drefia seal: the four fires of the ritual room south of the star study.
8. An overview of the crypt from the map editor (Take Screenshot), for the "Where" section after the spoiler date.

---

## 13. The checklist (D-quest-design section 5)

| # | Question | Answer |
|---|---|---|
| 1 | Real places, races, gods, named NPCs; nothing against TibiaWiki? | Yes: Drefia, Darashia (the palace, the Muhaydin), the Hyaena Lairs, the Wyrm Hills, the Lion Sanctum; werehyaenas, werelions, liches; Domizian, Heliodor, Rhargu, Kazzan, Shalmar, Kasmir (named by Suhayla), Omrabas; canon books and houses. Our additions are marked (2.2) and checked (2.3). |
| 2 | Legend in one sentence with a place, a threat and a reason? | Yes (section 1). |
| 3 | Do NPCs in the area mention the problem before and after? | Yes: Domizian, Suhayla (the shamans, the almanac), Rhargu and a Skull (optional), Omrabas, Shalmar and Kazzan (optional); afterwards Domizian, Heliodor, Rhargu, Suhayla. Canon Omur already says Drefia's tortured souls carry on the desert wind. |
| 4 | Is the reward plausible for this place and people? | Yes: a stargazer's fair copy of the moon tables, achievements; the boss drops werehyaena and Drefia goods and werewolf gear. |
| 5 | Every new NPC: greeting, farewell, walk-away, name, job, time, plain topics? | Yes (4.1, 4.2). |
| 6 | Only answerable keywords in braces, one to three per message? | Yes (checked line by line; C3 re-checks while building). |
| 7 | Yes/no questions end with "?", name a price, decline on anything but "yes"? | Yes: Domizian's offer; no prices in this quest. |
| 8 | Dangerous "yes" guarded? | Yes: Domizian's "yes" only on his topic; no other "yes" in the quest. |
| 9 | One consistent voice per NPC? | Yes: Suhayla the dry old scholar, Antaly the morbid pedant, Domizian and Heliodor as in their CipSoft lines. |
| 10 | No slang, emojis, meta words, "LunarisOT"? | Yes. ("Tibia" once, as the world's name, D-QC11.) |
| 11 | "mission" repeats the step; "lost <item>" exists? | Yes: every NPC's mission lines by stage; lost star key, lost chart, lost lion ring, and the world gives back the page, slip, pieces and almanac. |
| 12 | One signature moment; no two missions in a row with the same verb? | Yes: the moon's road (3.8); search, talk, investigate + kill, puzzle, ritual, boss. |
| 13 | Does the story turn? | Yes: the fresh ink, the signature A. G. (the author is the lich), Antaly the prisoner, Heliodor admitting he was wrong. |
| 14 | Return trips only for story beats? | Yes: missions 3 and 4 share one return; each Suhayla and Domizian visit adds a reveal or a step of the feud. |
| 15 | A shortcut after the finale? | Yes: the four fires without the chart, the vestibule's moonlight to the gate hall, the Door of Phases straight into the inner hall. |
| 16 | Feedback for every action? | Yes (3.8, 5.9, every step's messages). |
| 17 | A failed attempt restarts within a minute? | Yes: turn the mirror where the light went wrong; the boss fight is a normal lever boss (20 minutes, retry after the cooldown). |
| 18 | Kill counts sensible, shared, counted, shown? | Yes: two shamans, party-shared, shown in the Quest Log; the 700 Moon Hunts kills are Orion's system. |
| 19 | No required step blocked by RNG, real-time waiting or a narrow window? | Yes: the pieces drop for sure; the only time gate is the night (30 real minutes of every hour, R14); the finale is open every day. |
| 20 | Every task change updates the Quest Log, short enough for the tracker? | Yes (section 3; the tracker refreshes on flags). |
| 21 | Reward matches the effort, with something visible? | Yes: achievements, a book for the house that tells the full moon, the Hall of Fame, the boss's chest. (No outfit: D-QC6 and plan 5.5 leave none we may give. No separate decoration: none exists that is safe, D-AL14.) |
| 22 | Tradeable power once per character and checked? | Yes: no power reward from the quest; the boss's gear stays below the level-200 ceiling (8.6). |
| 23 | Repeatables at CipSoft's rhythm? | Yes: the boss every 20 hours; the Moon Hunt rests 20 hours (Orion's rule). |
| 24 | Gold and experience in line with an hour of hunting? | Yes: no quest gold or experience; the boss's loot is about a quarter of a lever boss's. |
| 25 | Every required step solvable from in-game information? | Yes (3.11, "Fair secrecy"). |
| 26 | An optional secret? | Yes: the lich's voice (a Skull), Omrabas' book, Antaly's opinions, the "Off the Leash" achievement. |
| 27 | Spoiler date decided? | Yes: hints at release, the walkthrough four weeks later (D-QC12, to confirm). |
| 28 | No player can block another? | Yes: three wings, one team each, a free wing or a clear message; the hilltop shamans respawn in 90 s; one binding circle, as every lever boss: while it is busy the lever answers "There's already someone fighting with Antirra Grayhound." and a fight lasts at most 20 minutes. |
| 29 | Solo where personal; team parts give every participant credit and loot? | Yes: missions 1-6 alone; the finale credits and rewards every participant. |
| 30 | A late joiner can still find a team? | Yes: helpers who finished may come (loot and cooldown, no quest progress), D-QC13. |

---

## 14. Decisions made for the owner, and lines written by us

### 14.1 Decisions (D-AL1..D-AL33; the owner answered D-AL1-4, D-AL12, D-AL14 and D-AL20, and Suhayla's character in D-AL2; the rest stand as recommended, to confirm; D-AL30 follows the owner's D-QC7 refinement and D-QC27; D-AL31 and D-AL32 the owner's, C2; D-AL33 the owner's, with its details, 2026-10-06)

| # | Decision | Recommendation / status |
|---|---|---|
| D-AL1 | The premise | "The Almanac of the Dark Orders" (**owner, 2026-10-05**) |
| D-AL2 | The scholar | a new Darashian stargazer, Suhayla (**owner, 2026-10-05**); written as Shalmar's old teacher because canon already has Shalmar as "the caliph's astrologer" (**owner kept her this way in the approval round**) |
| D-AL3 | The finale | a team boss for 2-5 at level 200+ (**owner, 2026-10-05**) |
| D-AL4 | Titles | none; achievements only (**owner, 2026-10-05**, D-QC10) |
| D-AL5 | The villain | Antirra Grayhound, the canon author of the moon treatise, is the lich of An Ancient Feud; a canon name used for our own story (risk low: blank since 10.10) |
| D-AL6 | The second new NPC | the shade of Antaly of Drefia in the crypt (hints, humour) |
| D-AL7 | The crypt's light source | a moon phase statue that holds stored moonlight: no night gate inside the crypt (its top needs an open floor above: 7.3) |
| D-AL8 | The moon's road | the exact grid of 3.8, three identical wings (one team each), 15 minutes per wing; all wings end in one shared inner hall with **one lever and one binding circle** (BossLever keys its room by the boss's name) |
| D-AL9 | The ring | the lion ring of An Ancient Feud is blessed at the werelions' altar (no new item) |
| D-AL10 | The Wyrm Hills at night | add real Tibia's night werehyaenas with a four-square day/night spawner (no global monster change) |
| D-AL11 | Missions 3 and 4 | side by side, one return to Suhayla for both |
| D-AL12 | The boss's numbers and fight | **owner, 2026-10-05: keep the fight** (the mirrors, the ring, the bound pack, the marks). 170,000 health / 75,000 experience; full moon 200,000 health, spell damage x1.25, more adds, one extra equipment roll (sized after the review so a level-200 duo fits the 20-minute limit) |
| D-AL13 | Gold and experience | no quest gold, no experience reward (the boss and the hunting ground are the income) |
| D-AL14 | The house decoration | **owner, 2026-10-05: the book is the keepsake.** No separate decoration: the bound almanac of the moon is the house keepsake and tells the full moon (5.7). No existing object is safe (section 6, "Why no telescope"). The way to a real one later: a small engine change for our build (a wrappable huge telescope in our items data and our own client's flags, the Low Waters Observatory's telescope excluded); the Standard Client would still offer no Wrap for it |
| D-AL15 | Moon Marks | 25, once per character |
| D-AL16 | Achievements | three (Bound to Fail 2/5, Once in a Full Moon 2/4, Off the Leash 1/2), ids 4001-4003, registered as secret so both clients show them |
| D-AL17 | Boss cooldown | 20 hours, BossLever's own, after the raceless-boss key fix in `player.lua` (10.4; it also fixes every other raceless boss) |
| D-AL18 | Hall of Fame | the first to complete the quest; the first team to defeat Antirra (a custom entry without a race id) |
| D-AL19 | Moon Hunts | "Hall of Phases", list 4, 700 kills of the four crypt creatures; the ground opens with the first entry (`Seal` 1), and Orion lists the hunt only from then on |
| D-AL20 | Every NPC line, book and message in this design is ours | **owner, 2026-10-05: the voice is approved** (14.2); single lines may still change at the playtest |
| D-AL21 | Optional cameo lines | Rhargu, a Skull, Omrabas, Shalmar, Kazzan; C3 builds them in that order if time allows |
| D-AL22 | Item bases | as section 6 (sprites reused from other papers and books, CipSoft's practice; every base checked pickupable, without Market flag or NPC sale data) |
| D-AL23 | Spoilers | the hint page at release, the walkthrough four weeks later (D-QC12) |
| D-AL24 | Site | G11 (33000,33032 - 33159,33191) as the research picked; final squares in 7.3 after C2's check |
| D-AL25 | The Drefia seal | the four blazing altar basins of the ritual room south of the star study (aid at startup; nothing added to the real map), not a new statue |
| D-AL26 | Suhayla's home | the astrologers' study at the top of the caliph's palace (the Muhaydin's roof has no way up); a huge telescope created on its gallery |
| D-AL27 | Using quest items | the scroll, the bookcase, the fires and the mirrors are used **while the key or chart is carried or the ring worn** ("use with" needs a multi-use flag that quest papers and the lion ring lack); An Ancient Feud's column works the same way |
| D-AL28 | The catacombs and the level-130 player | the catacombs are optional: the vestibule's moonlight takes everyone who has entered once (`Seal` 1+) to the Gate of Phases and back; the hunting ground stays for levels 200-300 |
| D-AL29 | The puzzle's second decoy | in WANING (mirrors l and m and the slit (17,10)), so the "new moon out of order" lesson can happen; one door moved to (10,9); checked over all 8,192 mirror settings |
| D-AL30 | Creature looks and the boss's own sprite (the owner's refinement of D-QC7 and the new D-QC27, 2026-10-05; plan 5.6; tracker row "Custom boss sprites pipeline"; noted by the C2 map chat) | To confirm. What it changes for C3: (1) the **phase keeper** (8.3) and the **moonwailer** (8.4) cannot keep the plain lich (99) and banshee (78) looks, and colours cannot help: neither outfit has colour layers (outfit renderer, 2026-10-05: the same picture with any colours). C3 picks another way from plan 5.6 (a rarely seen look, an item look, a mount under an outfit, a repeating effect) and shows the owner renders before building. The two moonbound werehyaenas keep their colours (outfit 1300 takes colours; they render unlike the normal werehyaena 57/77/1/1 and shaman 0/0/94/95); renders to the owner with the rest. (2) **Antirra Grayhound** (8.6) gets her own sprite at real Tibia boss standard (her echo in mission 5 too) and a **race id with Bosstiary data** instead of "no raceId": sections 1 and 8 (the rules), 8.6 (Look, Flags, the chest's bonus-roll note), 10.4 (the Hall of Fame custom entry), D-AL17, D-AL18 and the test al7c follow. The finale's build waits for the pipeline row. (3) C2 maps the binding circle with room for a boss up to 2x2 squares. No sprite or look is designed in C2 |
| D-AL31 | The moon's road as players see it (owner, 2026-10-05, C2 map chat: "Yes, match the picture") | **Confirmed.** The beam of 3.8 shows the whole road, not only a faint missile every 2 s: besides the distance effect along each straight run, an ice effect on every square the light crosses (the website's hero picture: `CONST_ME_ICEATTACK` on each road square every 300 ms, `deploy/tests/al0_tour.lua`), the lit reliefs glowing (`CONST_ME_MAGIC_BLUE`), the seal's square (`CONST_ME_ICEAREA`). C3 tunes the effect and its rate (the server load of three wings at once; players in the road stay visible), keeps it close to the picture or the pictures are retaken (`deploy/marketing/screens/almanac/SOURCES.txt`) |
| D-AL32 | The Hall of Phases in the beta (owner, 2026-10-05, C2 map chat: "Catacombs open, puzzle invite-only") | **Confirmed.** In the beta (Nov 14-30, D-L3) every tester can enter the vestibule and hunt the catacombs (exp and loot tested at scale); the Gate of Phases (the wings' puzzle), the Door of Phases and the lever (the boss) open only for invited testers, marked by a GM (C3: a flag the gate, door and lever check while the beta runs, e.g. a KV key set by a staff command, and off for the launch), so the solution stays secret until the release. The presentation plan (D80, `deploy/marketing/PRESENTING-NEW-AREAS.md`) keeps the solution out of every picture |
| D-AL33 | Antirra's rarest drop: the Phase Regalia (owner, 2026-10-05, in the C2 map chat: "I'd also like the boss to drop in highest rarity drop rate 1 piece of a new armor set ... in our identity ... animated ... a special perk to each armor piece"; plan 5.6 D-QC28, tracker D84) | **Owner (2026-10-05/06): the request (and "all weapon types" the same day) and every detail** (`deploy/quests/phase-regalia.md` section 16, R1-R8 answered). A Phase Regalia piece, rolled by our own code after the chest for each participant with at least half the expected share (a personal chance of 0.2%, +0.01% per fight without a piece, at most 3%, back to 0.2% after one, doubled under the full moon; no boosted-boss, Bosstiary or event multiplier): any of 26 animated level-300 pieces (helmet, armor and legs per vocation, and every vocation's weapon types; the sets zenith, ascendant, moonless, waning, meridian), each with a perk, numbers between the Falcon and Soul sets, tradeable, its Look naming who found it. **For C3: nothing to build;** 8.6's loot table stays as it is; C4 adds one hook line in `reward_chest.lua` (C3's step 8 is committed) and, with C3, Suhayla's keyword "regalia" (the story and each player's current chance) |

### 14.2 Lines written by us (approved by the owner, 2026-10-05)

Every line of these sections is ours. The owner approved the voice from the five best lines and the Quest Log texts of
missions 1 and 7; single lines may still change at the playtest:

- **Suhayla** (4.1): greeting x2, farewell, walk-away, 33 plain topics, 17 quest lines, the reading (6 messages), the
  reveal (4), the last reading (5).
- **Antaly** (4.2): greeting, farewell, walk-away, 24 topics, 5 stage lines.
- **Domizian** (4.3): the offer (3 + yes + no + level gate), suhayla, 6 stage lines, the warning (4), the epilogue (3).
- **Heliodor** (4.4): his answer (4) and 3 stage lines.
- **Optional** (4.5): Rhargu x2, a Skull, Omrabas x2, Shalmar, Kazzan.
- **Texts** (5.1-5.8): the scorched page, the star key, the slip, Antaly's chart, the almanac of the Dark Orders, the
  almanac of the moon and its two table lines, 10 look texts, the telescope's 3 lines.
- **Messages** (3.x, 5.9): every server message, Antirra's 10 shouts, the mirrors' and ring's 6 messages, the lever's
  line, the three moonlight lines.
- **Quest Log** (3.2-3.10): the texts of every mission and stage.
- **Achievements** (5.10): the three descriptions.

---

## 15. Build plan

### 15.1 C2: the map (about 8-12 h; needs this design approved, Q0's map editor and the custom-map switch)

1. Study the tile sets of 7.2 in the main map (read-only) and note the ids and brushes (1 h).
2. Confirm the site (G11) on every floor used with `tools/mapaudit` and against the runtime maps (30 min).
3. Map `world/custom/lunaris-hall-of-phases.otbm` with its `-npc.xml` (Antaly), `-monster.xml` (empty first: C3's
   creatures come later; leave the planned spawn squares in the notes) and `-zones.xml`: the vestibule, the catacombs,
   the gate hall, wing 1 exactly as 3.8 (then copy it twice), the inner hall, the binding circle; the open floor above
   each wing's statue (7.3); the aids of 7.4 on their objects (6-8 h).
4. The Drefia side: nothing on the main map: C3 sets the four fires' aid and look text at startup, and Suhayla's
   telescope; C2 confirms the 16 basin squares and the gallery square and takes a screenshot of both rooms (30 min).
5. Checks: mapaudit over the new file, a restart (announced), a GM walk in both clients, the spawn file diffed after
   every save (bug #126) (1-2 h).
6. Screenshots (section 12) and `SOURCES.txt`; three to the owner (1 h).
7. Records: PATCHES row, this design's 7.x updated with the exact squares, a finding for anything C3 must know.

### 15.2 C3: the build (about 25-35 h; needs C2 done)

| Step | What | Estimate |
|---|---|---|
| 1 | The raceless-boss cooldown key (10.4, with its test, if no Track A chat has done it); storages, the catalog module 100, `almanac.lua` skeleton (ids, positions, messages, lines, Quest Log texts) | 2.5 h |
| 2 | Items: `items.xml` names (43495/43496), the item makers, the readable texts, the aids of 7.4, the move and rotate guards | 2.5 h |
| 3 | NPCs: Suhayla and Antaly (N3 JSON + quest callbacks), Domizian, Heliodor, the optional lines; spawns | 4 h |
| 4 | Missions 1-4: the ashes, the reading, the library, the Wyrm Hills spawner and the shaman rule, the reveal; tests al1-al4b, al_reveal | 4 h |
| 5 | Creatures (5 files) and the crypt's spawns in the custom map's `-monster.xml`; 0 startup warnings | 2 h |
| 6 | Mission 5: the four fires, the gate and the wings, the beam tracer (unit test first), the mirrors, the success sequence, the lectern and the echo; tests al5-al5c | 5-6 h |
| 7 | Mission 6: Heliodor, the altar phrase; tests al6, al6b | 1.5 h |
| 8 | Mission 7: Antirra (monster file and events), the lever, the ring, the full moon, the cooldown, the reward hook, the Hall of Fame entry, achievements, Moon Marks, the almanac of the moon and its table line, the epilogue; tests al7-al7d | 6-8 h |
| 9 | Moon Hunts entry, al8; `al_full`; the regression list of section 11; quest-audit, storage-check; a clean restart | 3 h |
| 10 | A fresh-eyes re-read of every line in game; `deploy/ALMANAC-PLAYTEST.md`; the owner's playtest; fixes | 2-3 h |

**Side by side:** C2 is mostly a desk chat (the editor) and runs beside any batch chat; it restarts Canary only for its
checks (announced). C3 uses the server heavily: beside one Track A batch chat, or two with Q0's second test server
(`run.ps1 -Server 2`). W1 can write the hint page from section 12 at any time and needs C2's screenshots.
