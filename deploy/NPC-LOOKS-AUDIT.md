# NPC looks audit

Game content chat, 2026-10-04. The owner's rule (2026-10-04): every character look we cannot verify is researched and
set to the most accurate version, never "closest by eye". It started with Salbra: matched by eye, wrong. This audit
checked every NPC of the datapack (`server/data-otservbr-global/npc`, 1,035 named NPC files) against its TibiaWiki
sprite.

## Results

| | NPC files |
|---|---|
| **Fixed**: an exact pixel match found, the file changed (both copies) | **492** |
| Already exact (nothing to change) | 393 |
| Manual list: no exact match (below) | 89 |
| Item looks (`lookTypeEx`): not a sprite the tool can render | 32 |
| No TibiaWiki page (Canary-only or renamed NPCs) | 26 |
| No look at all (`a Skull`, `A Sleeping Dragon`, `Grumpy Stone`: invisible NPCs) | 3 |

The 492 changes, by kind: colours only on most; the outfit type changed on 11 (e.g. Neill, Shanoya, Ula and Willem on
the Isle of Destiny still wore Canary's Noblewoman placeholder, Neill being a man on TibiaWiki; Khanna, Mr. West,
Brewster, Ulala, A Beautiful Girl, A Ghostly Woman, Testserver Assistant); addons changed on about 30. Every changed
file says so in a comment above its outfit with the old values: `-- LunarisOT (2026-10, owner rule 2026-10-04):
TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was ...)`.

## Method

`tools/npc-audit/look-match.js` (the matcher, its header has the how-to and the traps) and this run's script, both in
the browser pane on an outfit-images.ots.me tab:

1. **Our looks**: `tools/npc-audit/npc-looks-list.php` (name and outfit of every NPC file).
2. **TibiaWiki's sprite**: every page of "Category:NPCs" (1,251), our names matched case-insensitively ("Norman the
   Foreman" = "Norman The Foreman", "Willow" = "Willow (NPC)"), each page's `File:<page>.gif` (1,009 found). The green
   name drawn over the sprite is removed and its rows are left out of the comparison.
3. **Shape**: renders of the outfit (walk frames and the standing pose, four directions, four addon sets) aligned with
   the sprite; the overlap of their pixels (1 = identical).
4. **Colours**: each paintable part (head, body, legs, feet) found by rendering it dark, then all 133 palette colours
   tried on the sprite's pixels of that part.
5. **Exact** = overlap at least 0.95 and the whole sprite within 5 of TibiaWiki's colours on average (GIF noise is about
   2). A part's colour is only changed when it fits with an error of 5 or less over at least 10 pixels; otherwise the
   old value stays. People whose outfit type did not fit were searched across all 126 outfits of their TibiaWiki
   gender.
6. Checked by eye on random samples (TibiaWiki, ours, the fix side by side). Written by
   `tools/npc-audit/npc-looks-apply.php` (both copies; LuaJIT syntax check of every changed file).
7. In game: `deploy/tests/looks2_npcs.lua` compares the live outfit of all 851 verified NPC names with these values
   (generated; it fails if anyone changes a verified look later). `looks1_npcs.lua` covers the first 9. Run after the
   restart of 2026-10-05 00:00 (0 startup warnings): 830 NPCs wear their TibiaWiki look; 21 names were not spawned at
   that moment (event and quest NPCs) and were skipped; `looks1_npcs` 11/11.

A first run compared against wrong current head colours (a bug in the run's script, fixed and re-checked), and a second
check per part found 39 more wrong small parts (hair, boots) that the whole-sprite average had hidden. Both are in the
numbers above.

## Manual list (89): no exact match, kept as they are

What the checks found, by kind. Each needs a person to look (or a later, deeper search):

- **Creature-shaped NPCs whose TibiaWiki sprite is not their current creature type or pose** (best overlap 0.4-0.9):
  A Behemoth, A Dragon Lord, A Dragon Mother, An Old Dragonlord, Tamoril (the dragon look type 39 does not fit their
  pictures), A Grumpy Cyclops, A Sweaty Cyclops, A Majestic Warwolf, A Wrinkled Bonelord, the djinns on look type 80
  (Alesar, Bo'Ques, Fa'Hradin, Gabel, Haroun, Nah'Bob, Ocelus, Umar) and 51 (Baa'Leal, Ubaid, Zumtah), Asnarus and Jean
  Pierre (104), Kais, Malor and Yaman (103), Amra (1537), Auron, Cerebrir, Chuckles, Dr Merlay and Zirkon (285),
  Dreadeye, Emberwing, Ghost Of A Priest, Ghostly Wolf, Golem Guardian, Telas Golem, Ikassis, Izsh, King Tibianus,
  Ninev and Shimun (1199), Oblivion, Pyromental, Pythius The Rotten, Saideh, Stan, The Empress, The First Dragon,
  The Orc King, Vuzrog, Zarak, Strange Pipe (4 files; the look type 668 renders nothing usable).
  **Rafzan** is right (the same goblin sprite; TibiaWiki shows his idle animation, lifting his hat: checked by eye).
- **The shape fits but the colours do not** (an older or newer sprite, or a hood or hat over a paintable part):
  A Dwarven Ghost, Brom, Melfar, Uso (dwarf look type 69), Farhilorn and Shirtalis Of The Summer and Winter Court (990),
  Tamed Lion, Vanys, Eirik, Fynn and Sirik (Svargrond, 251: head and feet fit, body and legs do not), Arkulius,
  Huntsman, Mordecai, Oressa, Tigo, Shadowpunch.
- **People: no outfit of their gender fits** (likely an NPC-only look type, or a newer sprite): A Ghostly Guardian,
  Edron Guardsman, Dronk, Elbert, Eustacio, Fillias, Gnomfurry, Myra, Tamara, Wesley, Dream Butterfly (not a person),
  **Druid Yandur and Raffael** (Isle of Destiny, still Canary's Noblewoman placeholder), **Tylius** (Isle of Destiny:
  outfit 145 with two addons fits the shape exactly and body, legs and feet fit, but not the head: kept as is until
  someone looks), **Domizian** (the Sun Priest with its first addon: the owner's pick of 2026-10-02, kept).

## Not checkable by sprite

- **Item looks (32)**: A Strange Chalice, A Swan, Altar, Alternative Rock, An Idol, Aurita, Cobra, Crowned Tree, Dancing
  Fairy, Denominator, Eighty, Frans, Gelidrazah's Thirst, Larry, Marina, Maritima, Mysterious Ornate Chest, Oberon's
  Bile, Hate, Ire and Spite, Old Rock Boy, Omrabas, Orockle, Rock In A Hard Place, Rock Steady, Rock With A Soft Spot,
  Scrutinon, The Destiny Seer and The Oracle (both checked by hand 2026-10-04), Tired Tree, Yawno. TibiaWiki's notes say
  what most of them look like; a later check can compare item ids.
- **No TibiaWiki page (26)**: A Weakened Forest Fury, Archery, Archery Rook, Awarness Of The Emperor, Battlemart,
  Bright, Cold and Dark Percht Sleigh, Cassino, Gnome, Gnomish Operative (5 files), Guide Kroak, Imbuement Assistant,
  Jack Drone, Jeronimo, Nymph Challenging, Orion, Rashid of Island, Runtel Blackspark, Test Server, The Lootmonger,
  Zuma Magehide. Some are ours or Canary's (Battlemart, Imbuement Assistant, Test Server, The Lootmonger), some carry
  another name on TibiaWiki.

## Doing it again

`tools/npc-audit/npc-looks-list.php`, then `tools/npc-audit/look-audit.js` (the audit's matcher: name rows left out,
standing pose, four directions, per-part colours, a cache per NPC; its header has the steps) or the simpler
`look-match.js` in the browser pane (open `https://outfit-images.ots.me/latest/outfit.php?id=128`, paste the file), then
`tools/npc-audit/npc-looks-apply.php <list>`, add the verified files to `tools/npc-audit/npc-looks-verified.txt`, run
`tools/npc-audit/npc-looks-test.php` (regenerates `deploy/tests/looks2_npcs.lua`) and the test after a restart. The
follow-up chat for the manual list: `deploy/NPC-LOOKS-MANUAL-CHAT-PROMPT.md`. TibiaWiki needs no
sign-in (its API answers with `origin=*`; its images load with `referrerPolicy: 'no-referrer'`). Be gentle with
outfit-images.ots.me: this audit made about 20,000 render requests, one at a time.
