# Prompt S1: the boss pipeline, and Antirra Grayhound's look

Written 2026-10-05 by the C2 map chat at the owner's request: "We need to ensure we have solid, unique and high quality
but inspired boss from real Tibia. We can even do more research out to get ideas from other servers. It will be a big
selling point of the server so it must stand out and be done correctly. We don't need to recreate the wheel as that
puts more unnecessary work, we have a lot of info to go off on from real Tibia and its resources. But we do need to try
and keep our identity too." Plan: `deploy/QUESTS-AND-CONTENT-PLAN.md` 5.6 (D-QC27); the tracker row "Custom boss
sprites pipeline"; board: `deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort (open research: real bosses, other servers, the client's data formats,
  the tools to pick; then new tooling).
- **Order:** now, beside C3. C3 builds and tests Antirra's fight with a stand-in look; S1 delivers her sprite, race id
  and Bosstiary data, ideally before C3's playtest and at the latest before the beta (Sat 14 Nov). Every later
  LunarisOT boss goes through the same pipeline, and S2 (the Phase Regalia's 26 animated armor pieces and weapons)
  starts on it as soon as phase 2 is done.
- **Side by side:** mostly desk work and art; it touches the client build (`deploy/ltc`, the client chat's files) and
  the server's monster file (C3's): agree with those chats first. It uses a test server only to look at the boss in
  both clients.
- **Owner:** several short approvals (each 🛑 below): the route and any download, the style brief, each paid AI run
  (quote first), the draft to develop, the finished sprite, the Standard Client route.
- **Estimated work:** about 12-20 h in two parts: research and pipeline (6-10 h), then Antirra (6-10 h).

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/S1-BOSS-SPRITES.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the reading list), then work through its phases in order, stopping at every 🛑 for my answer. Research first, then build: the boss must look and play like it belongs in real Tibia while being clearly ours.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), a Tibia 15.11 server (Canary) with its own client
(the Lunaris Client, OTClient 4.1 based) beside CipSoft's Standard Client. **This chat builds the pipeline that gives
every LunarisOT boss its own sprite at real Tibia boss standard, and takes the first boss through it: Antirra
Grayhound**, the finale of "The Almanac of the Dark Orders" (`deploy/quests/almanac-of-the-dark-orders.md`, section 8.6
and the fight; decision D-AL30).

My words: "solid, unique and high quality but inspired" by real Tibia bosses; "a big selling point ... it must stand
out and be done correctly"; "we don't need to recreate the wheel" (use what real Tibia and its resources already
teach us); "keep our identity". Stability, accuracy, quality, player immersion and Tibia identity. At every 🛑 ask me
with AskUserQuestion: recommended option first, plain words, with pictures where a picture decides.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. `ListAgents`; message C3 (the Almanac build: it owns Antirra's monster file and her fight) and the client chat (it
   owns `deploy/ltc` and the client builds): what you will touch and when.
3. Read: memory MEMORY.md, then custom-creature-looks, ai-art-weave, otclient-ltc, map-and-content-tooling,
   use-existing-resources, no-implicit-downloads, offer-ways-not-limits, immersive-maps, lettering-straight-serious,
   client-naming; the plan 5.6 and D-QC6/D-QC27; the design's sections 1, 8 (all of 8.6 and the fight), 10.4 and 14
   (D-AL30); the tracker row "Custom boss sprites pipeline"; `deploy/marketing/PRESENTING-NEW-AREAS.md` (D80: the boss
   card, the boss shot).

## Phase 1: research (sourced, nothing copied) -> `deploy/content-research/S1-boss-research.md`

a. **Real Tibia's bosses as the standard.** Look at real bosses in our own client data (render them with
   `tools\npc-audit-bin\outfitserver.exe`; read their objects with `tools/rme-bridge/appflags.php`-style protobuf
   reading): Antirra's relatives first (the werecreature bosses of Grimvale and the Hyaena Lairs, e.g. Feroxa's moon
   forms; the werelion line; Drefia's necromancers; the Goshnar bosses and Bakragore as recent CipSoft work). For each:
   size on the grid (32 or 64 pixels, how many squares), frames per direction (idle, walk), colour layers, palette and
   outline, how it reads as "a boss" at a glance (size, silhouette, colour against the floor, aura or effect), its
   signature effects, its Bosstiary entry (class, stars, kills, what the card shows). TibiaWiki for facts; our client
   for pixels. Write the measured numbers down: they become the brief's standard.
b. **Other servers' signature bosses:** what makes a custom boss memorable on successful OT servers and 2D MMOs
   (RubinOT, Medivia, Gunzodus/Ezodus, Kasteria, Taleon and any you find with a strong reputation): the look, the
   mechanic players talk about, the story, the reward, the presentation; what drew complaints (a reskin, unreadable
   effects, a health sponge, art that clashes with the game). Look at their pages and videos; copy nothing; cite.
c. **The client side:** how a new boss reaches both clients: a new outfit or object in `appearances-*.dat`, its
   pictures in the sprite sheets (`sprites-*.bmp.lzma`, listed in `catalog-content.json`), its race in
   `staticdata-*.dat` (the Bestiary/Bosstiary names and looks live there: "Feroxa" and "Bakragore" are in it), what the
   Lunaris Client reads and how its build adds files (the client chat, `deploy/ltc/build-ltc.ps1`), what our patched
   Standard Client copy needs and how players would get it (D-QC27 says both clients; find the safest update path and
   any check CipSoft's client makes). Prove it with a throwaway test object before the real one.
d. **Tools:** what we have (the outfit renderer, the protobuf readers, `tools/moonart` image scripts, Figma Weave
   through the Figma MCP: paid, a quote and my OK per run), what we may add (SpriteCook: a connector I must authorize
   in claude.ai; a pixel editor such as LibreSprite (free) or Aseprite (paid); the Arch-Mina assets editor: use only,
   no licence file), and what we must write ourselves (a writer for appearances, sprite sheets and staticdata, the
   reverse of our readers). Every download goes to me first: source, files, size (memory no-implicit-downloads).
e. **Route:** compare (1) AI drafts cleaned to pixel art by our scripts frame by frame, (2) a base built from parts the
   15.11 client already has (outfits, colours, addons, effects), reworked into a new, clearly different creature, (3) a
   hired pixel artist; quality, cost, time, rights, and how each keeps our identity. Recommend one.

🛑 Show me the research's findings in short and the recommended route, tools and downloads. Wait for my answer.

## Phase 2: the pipeline (built once, for every boss)

- The tools chosen in phase 1, in `tools/` (whitelisted in `.gitignore` like `tools/rme-bridge/`), with a short
  `deploy/BOSS-SPRITES.md`: how to make the next boss from brief to both clients, with the checks.
- The writers prove themselves on the throwaway test object: it shows in the Lunaris Client and the Standard Client
  copy, the Cyclopedia/Bosstiary shows its race (not blank), nothing else in the client changed (a diff of the
  objects), both clients still start and play.
- **Item objects too** (owner, 2026-10-05: the Phase Regalia, `deploy/quests/phase-regalia.md`, D84): the writers
  must also add animated item objects with their market data, forge classification and light, in both clients and
  in the server's `server/data/items/appearances.dat` (the server reads those flags from it). S2
  (`deploy/quest-chats/S2-PHASE-REGALIA-ART.md`) reuses them right after this phase for 26 animated objects (armor
  and weapons): prove one throwaway item object as well, and **record the LunarisOT id ranges** in
  `deploy/BOSS-SPRITES.md` (objects, outfits, races; recommended for items 64000-64999, far above 15.11's last item id,
  51,747; *correction, S1, 2026-10-07: 51,950, counted in `appearances.dat`*).
- Rules for AI runs (memory ai-art-weave): a quote and my OK before each paid run; only our own pictures as references
  (never CipSoft's, never another server's); never "Tibia" or an artist's name in a prompt; a `SOURCES.txt` beside the
  art (tool, model, date, prompt, terms).

## Phase 3: Antirra Grayhound

1. **The style brief** (one page, renders beside it): who she is (design 8.6: a werehyaena sorceress of the House of
   Howls, Drefia's dead, the moon she binds; the worn lion ring and the four mirrors of her fight), what must read at a
   glance at 1x in a crowded fight, size on the grid (the binding circle has room for up to 2x2), silhouette, palette
   (her own colours against the circle's black marble and silver; the moon's pale light; not CipSoft's own moon look
   of 2026, our motifs: phases, mirrors, the almanac), frames and directions at the standard of phase 1, her
   signature effect (for the fight and D80's boss shot), her name in the Bosstiary, class and stars (design numbers).
   🛑 Approve the brief.
2. **Drafts** by the chosen route; 🛑 I pick one (or ask for another round).
3. **Clean-up** to finished pixel art, frame by frame: CipSoft's outline and light from the top left, the palette,
   clean animation; renders at 1x and 2x beside the real bosses of phase 1 and in a game-like scene on the binding
   circle's floor. 🛑 I approve the finished sprite.
4. **Into the game:** her outfit in both clients' assets; her race id and Bosstiary data (the LunarisOT block; the
   server's monster file is C3's: agree on the change, or hand C3 the exact lines); her echo (mission 5) with the same
   look if the design wants it; the Lunaris Client build through the client chat; the Standard Client copy by the route
   I chose; a check in both clients (her look, the Bosstiary card, no crash, no other object changed); tests where code
   changed.
5. **Her card and shot (D80):** the boss card in CipSoft's card format (name in our straight, serious lettering) and the
   staged boss shot for W1, or the exact files C3/W1 need for them.

## Rules

`deploy/quest-chats/BATCH-RULES.md` for files, commits, secrets and downloads. The client's files belong to the client
chat and Antirra's monster file to C3: change them only as agreed, in small commits. Never copy CipSoft's, TibiaWiki's
or another server's art; real bosses are measured and studied, not reused. Nothing ships without my approval of the
art.

## At the end

- The tracker: the pipeline row done (with commits), D numbers for my decisions, findings; C3's handover (what changed
  in the monster file, what to retest); W1's (the card, the shot); a session-log row.
- `deploy/quest-chats/README.md`: S1's status.
- Memory: a new reference memory for the pipeline (formats, tools, pitfalls); custom-creature-looks updated.
- A short summary in plain words, with the finished sprite and the card attached.
