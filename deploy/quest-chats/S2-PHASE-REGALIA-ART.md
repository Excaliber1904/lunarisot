# Prompt S2: the Phase Regalia's pictures (26 animated objects)

Written 2026-10-05/06 by the C2 map chat at the owner's request: the moon armor "must be animated like that armor set
[the Soul set] is though", "high quality", "in our identity", and every vocation's weapon types. **The plan is
approved** (the owner, 2026-10-06): `deploy/quests/phase-regalia.md` (sections 5, 6 and 12; D84, D-QC28); the research:
`deploy/content-research/phase-regalia-research.md`; board: `deploy/quest-chats/README.md`. Everything below the line
is the prompt.

- **Model and effort:** Opus 5.5, **max** effort (creative work, animation tooling, both clients' formats).
- **Order:** **after S1's phase 2** (S1 builds the writers for new objects and sprite sheets and proves the Standard
  Client route with a throwaway object; this chat reuses them). Its **first step comes early**: the 26 placeholder
  objects, so C4 can build and test the real items. Then (the owner, R7: "Armor first, weapons after") the 15 armor
  pieces for the beta (Sat 14 Nov), then the 11 weapons by the freeze (Thu 10 Dec) or with the first full moon after
  the launch. Each set goes live once the owner approves it.
- **Side by side:** desk work and art; it touches the client build (`deploy/ltc`, the client chat's files) and the
  server's `server/data/items/appearances.dat`: agree with the client chat and C4 first. It uses a test server only to
  look at the pieces in both clients.
- **Owner:** short approvals at every 🛑: each paid AI run (quote first), the briefs, the drafts, each finished set.
- **Estimated work:** about 30-40 h: placeholders (2 h), briefs and drafts (8-12 h), cleanup and animation (15-22 h),
  both clients and checks (3-5 h). A second session with the same prompt continues where the tracker row says.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/S2-PHASE-REGALIA-ART.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, the checks), then work through its steps in order, stopping at every 🛑 for my answer. The placeholders come first so the build chat (C4) is never waiting on the art.
```

**Updated 2026-10-07 by C4** (steps 1-3 built, 441f9327): S1's phase 2 is done, so S2 can start now. Below the line, the
section "Updates since this prompt was written" wins where it differs (the pipeline, the names and references from
C4's generator, the Market row kept, light 2 on the armors, the `ids.json` handover, who else installs objects). Use
this kickoff from now on (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/S2-PHASE-REGALIA-ART.md in full and follow it exactly: everything below the "---" line is your prompt, and its section "Updates since this prompt was written" (2026-10-07) wins where it differs. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, the checks), then do step 1, the 26 placeholder objects with the ids.json handover for C4, without waiting for me; after that work through the steps in order, stopping at every 🛑 for my answer. Read CLAUDE.md first and follow it. Quality over speed: nothing is done until its check passes.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), a Tibia 15.11 server (Canary) with its own client
(the Lunaris Client, OTClient 4.1 based) beside CipSoft's Standard Client. **This chat makes the pictures of the Phase
Regalia**: 26 new animated objects: 15 armor pieces (a helmet, an armor and legs per vocation) and 11 weapons (the
knight's blade, longsword, hatchet, greataxe, mace and warhammer; the paladin's bow and crossbow; the sorcerer's wand;
the druid's rod; the monk's claws), at the standard of CipSoft's animated Soul pieces, in our identity, in both clients
and in the server's item data. The sets: **zenith** (knight, the full moon), **ascendant** (paladin, the waxing
crescent), **moonless** (sorcerer, the new moon), **waning** (druid), **meridian** (monk, the half moon).

My words: "animated like that armor set", "high quality", "in our identity". Stability, accuracy, quality, player
immersion and Tibia identity. At every 🛑 ask me with AskUserQuestion: recommended option first, with pictures where a
picture decides.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. `ListAgents`; message the client chat (its build adds our assets), C4 (it needs the ids and the placeholders) and S1
   if it is still running.
3. Check: S1's phase 2 done (its tools in `tools/`, `deploy/BOSS-SPRITES.md`, a throwaway item object shown in both
   clients, the LunarisOT id ranges recorded). If not, stop and tell me.
4. Read: memory MEMORY.md, then ai-art-weave, otclient-ltc, custom-creature-looks, use-existing-resources,
   no-implicit-downloads, offer-ways-not-limits, client-naming, layout-readable-symmetrical, lettering-straight-serious;
   the plan's sections 5, 6, 12 and 14; the research file's section 2 (animation, prices, Moonsilver) and
   `deploy/content-research/phase-regalia/client-animation-frames.tsv` (the real pieces' frames, timings and light);
   `deploy/BOSS-SPRITES.md` and S1's research; the plan 5.6 (D-QC27, D-QC28).

## Updates since this prompt was written (C4, 2026-10-07: they win where they differ)

- **S1's phase 2 is done**, so this chat can start: the pipeline `tools/boss-sprites` (41b5e48a) and its how-to
  `deploy/BOSS-SPRITES.md`. Read all of it: the rules every object follows (section 1), the id ranges (section 2: items
  64000-64998, 64999 is the test item; take the next free ids right before you build and add yours to its table), the
  source format (section 4: `deploy/assets/lunaris/<name>/object.json` with `"kind": "object"`, `copyFlagsFrom` and
  `flags`), the AI rules (section 5) and the pitfalls (section 7, with what Antirra's sprite taught S1b, S1c and S1d).
  The tool writes `appearances.dat` and the clients' assets: never edit them by hand. Memory: `boss-sprites-pipeline`.
- **The art route the owner chose:** AI drafts in PixelLab (the owner's account; a quote and the owner's OK before every
  run), cleaned up by hand to CipSoft's standard. The owner judged Antirra's first outline "more pixelated than the
  game's own sprites" and opened S1d for her quality (D-S1.15, "Slant + hand"). Read S1d's results before your drafts
  (its row on `deploy/TEAM-BOARD.md`, `deploy/quest-chats/S1D-ANTIRRA-QUALITY.md`): the same bar applies to the 26
  items, and `art check` (with S1d's `art quality`, 77b8b625) must pass on every frame. **If S1d is still running when
  you reach step 3, do steps 1 and 2, then pause before the drafts** and message S1d: its method (the clean-up, the
  hand finishing, the reviews) is the one to follow, and PixelLab's monthly generations are shared with it.
- **C4 has built the perks and the drop** (441f9327; plan section 13.1 "As built"). What step 1 must match:
  - the names exactly as `PhaseRegalia.PIECE_LIST` in `server/data/libs/systems/phase_regalia.lua` (lower case:
    "zenith helm", "ascendant leggings", "meridian claws" and so on);
  - `copyFlagsFrom` = each piece's reference item in `deploy/content-research/phase-regalia/regalia-items.php` (the
    `PIECES` list), so the slot, weapon type, hands, ammunition and proficiency tree match the `items.xml` entry C4
    writes; `minLevel` 300; `vocations` by set (zenith 1, ascendant 2, moonless 3, waning 4, meridian 5);
  - **keep each object's Market row:** the owner's R3 makes the pieces tradeable on the Market. Never `noMarket` (it
    also takes an item off the Market; `deploy/BOSS-SPRITES.md` section 7);
  - **light 2 on the armors** (C4's recommendation): a whole set's Attunement already gives light 3 in the set's colour,
    so armors with light 3 of their own would glow as brightly as a whole set. The weapons' light is the brief's call
    (step 2's 🛑).
- **Hand C4 the ids** as `deploy/content-research/phase-regalia/ids.json`, committed:
  `{"zenith helm": 64000, ..., "proficiency": {"zenith blade": <proficiency id>, ...}}` (the proficiency ids the
  weapons got from their reference items). That is the file `regalia-items.php` reads: `tools\php\php.exe
  deploy\content-research\phase-regalia\regalia-items.php <ids.json>` prints the 26 `items.xml` entries, and `--check`
  compares them with `items.xml`. Then tell the owner that C4's step 4 can start (the kickoff is in
  `deploy/quest-chats/C4-PHASE-REGALIA.md`'s header).
- **Who else touches the same files:** S1c and S1d install Antirra (outfit 4000, effect 1000) with the same tool into
  `client\`, `server/data/items/appearances.dat` and its copy in `deploy/server-overrides`; her frames wait for the
  owner's approval (D-S1.14). Agree the order with them by message: one install at a time, and never install Antirra's
  unapproved frames with your placeholders (check how the tool picks the folders it builds). `deploy/ltc` is client
  chat 3's now (its packages ship only what the catalog names, e2da636e). Canary reads `appearances.dat` only at
  start-up, and server 2's `data\items` is a junction to server 1's: announce each restart to the quest lanes.
- **The owner is needed** for step 2's briefs and step 3's drafts (pictures to judge) and for the Standard Client
  login check (only the owner types into CipSoft's client). Step 1 needs no owner: do it first, without waiting.

## Step 1: the placeholders (for C4, first)

- 26 new objects in the LunarisOT range (recommended 64000-64999; S1's range if it set one), in the plan's order (the
  armor by vocation, then the weapons). Each with: wearable on its slot (weapons: their type and hands), the market data
  (category, vocation, minimum level 300, trade as itself), forge classification 4, the client name, a placeholder
  picture (a recoloured existing object of the same kind, clearly temporary), light 3 on the armors and the two-handed
  weapons.
- In `server/data/items/appearances.dat` (in git; `deploy/server-overrides` has no copy today: tell the VPS deploy chat
  that the VPS needs this file too, tracker Phase 6) and the Lunaris Client's dev assets; the Standard Client copy by
  S1's route.
- A check: the server starts with 0 warnings, the Lunaris Client shows the 26 placeholders in a backpack and on their
  slots, the Market lists them, nothing else changed (a diff of the objects). Hand C4 the ids.

## Step 2: the style briefs (with renders)

One brief for the whole regalia and one short page per set: night-blue metal and moon-cloth with gold trim and a pale
moonlight glow (the colours of LunarisOT; **not** silver, which is CipSoft's 2026 Moonsilver, and not the Soul set's
black-grey smoke), the phase as an emblem; the accents: zenith a full white-gold disc, ascendant a pale blue rising
crescent like a bow, moonless deep violet-black with starlight pinpoints, waning sea-teal light fading to one side,
meridian split down the middle (one half lit, one half shadow). Each piece's silhouette beside its 15.11 neighbours (the
Soul, Falcon, inferniarch and monk pieces rendered from our client data at 1x and 4x); what must read at 1x in a
backpack. 🛑 I approve the briefs (one question).

## Step 3: drafts

By the route S1 chose (AI drafts cleaned to pixel art, or a base from existing parts reworked, or both). Each paid run:
a quote first and my OK (memory ai-art-weave); only our own pictures as references; never "Tibia", a server's or an
artist's name in a prompt; a `SOURCES.txt` beside the art (tool, model, date, prompt, terms). 🛑 I pick a draft per set
(or ask for another round).

## Step 4: finished pictures and the animation

- Cleanup to 32 x 32 frame by frame: CipSoft's outline and light from the top left, the palette, no stray pixels; the
  base picture checked at 1x and 4x beside the Soul pieces.
- **The animation by a script** (in `tools/`, whitelisted like `tools/rme-bridge/`): from the base picture and masks
  (metal or cloth, emblem, star pixels), CipSoft's measured pattern: one still frame of 2,000 ms, then 12-16 frames of
  100 ms in which a moonlight gleam runs over the piece; robes and mantles may loop all the time (the Soul robes do).
  One layer, looping forever. The same script for all 26, so they move alike.
- Animated GIFs at 1x and 4x beside a Soul piece for each set. 🛑 I approve each finished set (the armor sets first,
  then the weapons; one question per round).

## Step 5: into the game

- The final pictures replace the placeholders under the same ids: both clients (the Lunaris Client through the client
  chat's build; the Standard Client copy by S1's route) and `server/data/items/appearances.dat`.
- Checks: in both clients each piece in a backpack, on its slot, in the Market, in the Cyclopedia's items; the animation
  plays; the light; no other object changed; both clients start and play; the server 0 warnings.
- The website's files for W1: each piece's GIF (1x, 2x) with its name; `deploy/marketing/screens/regalia/` with a
  `SOURCES.txt`.

## Rules

`deploy/quest-chats/BATCH-RULES.md` for files, commits, secrets and downloads. The client's files belong to the client
chat: change them only as agreed. Never copy CipSoft's, TibiaWiki's or another server's art: real pieces are measured
and studied, not reused. Nothing ships without my approval of the art. Never "Lunara" in any text (memory
say-lunarisot).

## At the end

- The tracker: the Phase Regalia art row (with commits), D numbers for my decisions, findings; C4's handover (the ids,
  what changed); W1's (the GIFs); a session-log row.
- `deploy/quest-chats/README.md`: S2's status.
- Memory: the pipeline's reference memory (from S1) with the item and animation lessons.
- A short summary in plain words with the sets' GIFs attached.
