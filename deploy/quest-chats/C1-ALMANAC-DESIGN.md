# Prompt C1: design the flagship questline "The Almanac of the Dark Orders"

Written 2026-10-04 by the quest research chat. Plan: `deploy/QUESTS-AND-CONTENT-PLAN.md` section 5 (Track B);
order of all chats: `deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort (creative writing, lore research, design from scratch).
- **Order:** first, beside Q0. C2 (map) and C3 (build) wait for its approved design.
- **Side by side:** a desk chat: it needs no server restarts and touches no shared game files, so it runs beside
  anything. **One chat** for the whole design (it must stay consistent).
- **Owner:** stay for the start (the premise check) and come back for the approval round at the end.
- **Estimated work:** about 6-10 h.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/C1-ALMANAC-DESIGN.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, the premise check with me), then write the design in the order of "The design, part by part", and finish with my approval round. Quality over speed: this design must read like CipSoft made it.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1, client 15.11, the OTServBR real map,
an Optional-PvP world, launch Sat 12 Dec 2026 (beta Sat 14 Nov). Our identity is the moon (worlds Lunara, Nocturne,
Selene, Eclipse; Moon Hunts with Orion; Full Moon events on the 12th-15th). A research chat (2026-10-04) chose our first
exclusive questline: **"The Almanac of the Dark Orders"**, a sequel to the real quest An Ancient Feud that we rebuilt
(Lion Sanctum, werelions, Domizian, Heliodor). **This chat writes its complete design**, ready for a map chat (C2) and a
build chat (C3), in the form of `deploy/LION-SANCTUM-DESIGN.md`. It builds nothing in the game.

The bar: a Tibia veteran must feel CipSoft made it. Canon-safe lore, NPCs that talk like CipSoft NPCs, a quest log that
reads like CipSoft's, mechanics that work with everything else on our server, rewards that never hurt the economy. My
words: stability, accuracy, quality, player immersion and Tibia identity. At every 🛑 ask me with AskUserQuestion:
recommended option first, plain words.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. `ListAgents`; tell busy chats you are a design-only chat (no server use, no shared files).
3. Read:
   - memory: MEMORY.md, quests-and-content-plan, ingame-text-style, say-lunarisot, rankings-and-player-text,
     quest-bot-testing (what tests can do), canary-engine-pitfalls (what the engine can't do);
   - `deploy/QUESTS-AND-CONTENT-PLAN.md` sections 2.2-2.5, 3, 5, 6, 7, 8;
   - `deploy/content-research/C-lore.md` in full (the moon and werecurse canon, the safety rules in 2.10, the open
     hooks, premise rank 1), `D-quest-design.md` in full (rules R1-R22, NPC conventions, written-text conventions, the
     30-question checklist, the worked example), `F-balance.md` sections 0, 6, 7 (guardrails, safe rewards),
     `G-mapspace.md` (free underground sites; **G11**, 33000,33032 - 33159,33191, floors 8-15 free, under the Darama
     desert south of Ankrahmun, is the research pick for the crypt, reached by a portal from Drefia; Darashia itself
     has no free pocket);
   - `deploy/LION-SANCTUM-DESIGN.md` (the shape of our design documents) and `data-otservbr-global/lib/quests/ancient_feud.lua`,
     the NPC files of Domizian, Heliodor, Rhargu, A Skull, Daniel Steelsoul (what they say today, what state the
     player has after An Ancient Feud);
   - `deploy/TASK-SYSTEM.md` (Moon Hunts: a new hunt list entry for the crypt), `deploy/EVENT-CALENDAR.md` (Full Moon),
     the Hall of Fame code (`hall_of_fame.lua`: how quest "firsts" are recorded);
   - `deploy/quests/the-curse-spreads.md` (the game content chat builds it: Milos, Edron, ley lines; don't collide with
     its NPC lines or storages).
   - TibiaWiki pages through the API as needed: Drefia, Drefia Library, the two moon-phase books, Werehyaena, Werehyaena
     Shaman, Darashia Wyrm Hills, Hyaena Lairs, Lion Sanctum, Grimvale Quest/Spoiler, Golden Symbol of Suon, Moon
     Compass, Necromancer, Lich, Banshee, and real NPCs you may reuse.
4. 🛑 **Premise check** (one AskUserQuestion call): show the one-line hook and the 7-mission outline from plan 5.1, and
   ask: (a) keep this premise, or switch to "The Silent Totem" (plan 5.4); (b) the scholar who reads the runes: a new
   Darashian stargazer NPC (recommended: keeps clear of The Curse Spreads' Milos) or Milos; (c) the finale: a team
   boss for 2-5 players at 200+ (recommended) or solo-able; (d) titles (D-QC10): one small engine diff for a LunarisOT
   title (recommended) or an achievement only.

## The design, part by part

Write `deploy/quests/almanac-of-the-dark-orders.md`. Every part below is a section.

1. **Summary card:** name, one-line legend (R1), level range, team size, length, region, rewards in one line, what it
   needs (An Ancient Feud done?), what it unlocks.
2. **Lore basis:** every canon fact used, with its TibiaWiki page; what is ours (marked PROPOSAL / OUR LORE); the
   canon-safety check against C-lore 2.10 (no moon creation myth, curse origin untouched, nothing from 15.30, the full
   moon on the 12th-15th, night = real :45-:15).
3. **The story, mission by mission** (about 7 missions; each: goal, where, who, the verb (R4: no two in a row the same),
   what the player does, what can go wrong and how it restarts (R9), the Quest Log title and text at each state (our
   style: short, present tense, what to do next), the storage value, the step's test).
   - **The signature moment** (R3): the Hall of Phases' mirrors carrying moonlight through four phase chambers. Design
     it in detail: what the player sees, every message and effect, how it works for a team, how it resets.
   - **The finale:** fightable any night; under the full moon (12th-15th) stronger with an extra reward (R14: no
     waiting gate for a required step).
   - A story turn (R5), dry humour (R6), fair secrecy with hints in-game (R7, R12), feedback for every action (R8), a
     "lost <item>" path (R20), a shortcut after the finale.
4. **NPCs:** for each new NPC (at most two or three) the full dialogue in CipSoft's voice: greeting, farewell,
   walk-away, name, job, time, news, opinions (cities, races, other NPCs, gods), the quest keywords with every state,
   yes/no questions, the decline lines; the {keywords} highlighted; outfit (an existing look type with colours and
   addons; `tools/creatureimages` can draw it). For existing NPCs (Domizian, Heliodor...) only the new topics and the
   state-dependent lines. Every line is marked as ours (no source has them) for my confirmation. No "LunarisOT", no
   modern words (D-quest-design 3.6). D-QC11: "Tibia" allowed where CipSoft's NPCs would say it.
5. **Books and texts:** the pages of the Almanac and Antaly's chart (our writing, in the style of the real Drefia library
   books), item look texts, server messages, boss room messages, the achievement text (second-person story).
6. **Items:** every item by existing client id (`tools/appearanceids`), with our name/description where it is a quest
   item (base objects with no Market entry: plan 2.2), weight, how it is obtained and lost, whether it is bound.
7. **The crypt (for C2):** location (G11 or a better pocket you justify), size, floors, a room-by-room layout sketch
   (ASCII or a grid), the tile sets to use (Drefia crypt walls, Moonshadow Temple mirrors and black-granite/white-marble
   floors, the Lion Sanctum's sun/moon mosaic, Moon Phase Statues: list their item ids), lights, the entrance from
   Drefia (a Lua-created portal on the real map is preferred over overlapping real tiles), every action/unique id and
   what it does (ranges from `startup/README.md`), zones, where spawns go, the shortcut, and what the website screenshots
   should show.
8. **Creatures and the boss:** for each creature an existing look type, a new name in the right naming style, health,
   experience, speed, attacks and spells, elements, loot by item id with chances, all inside `F-balance.md` section 6
   for its band (show the numbers next to the band's limits); no new Bestiary/Bosstiary race ids (D-QC7). The boss:
   phases and mechanics in plain words (positioning, adds, the moonlight mechanic; never only a bigger health bar),
   health/experience, cooldown (20 h via BossLever), the reward chest table with chances sized from kills per week,
   the full-moon variant, the level gate, team rules (everyone who took part gets credit and loot, R15).
9. **Rewards:** the achievement(s) (text, grade, points), the title (if D-QC10), the readable Almanac and a bound house
   decoration (existing ids without an NPC price), Moon Marks, the Hall of Fame "first" entries, the crypt as a Moon
   Hunts list entry, any gold (at most one hour of hunting income for the level, once per account). Check every reward
   against plan 5.5 and `F-balance.md` 6.4 (never coin-only store cosmetics, never a real quest's reward).
10. **Systems and code plan (for C3):** storages from the LunarisOT block (the Q0 chat documents it in `storages.lua`;
    if Q0 hasn't yet, propose one and mark it "to confirm with Q0"), KV keys, the Quest Log catalog module (059 or the
    next free), the lib file (`lib/quests/almanac.lua`, like `ancient_feud.lua`), scripts, zones, BossLever, chest,
    doors, the night and full-moon checks (the Tibian clock's known drift: memory canary-engine-pitfalls), what touches
    shared files, every engine limit you hit and its Lua workaround.
11. **Tests (for C3):** a step test per mission plus a full walkthrough (`al1`..`alN`, `al_full`), using the af_lib /
    rm_lib patterns; what each test checks; how the boss is tested without a permanent Bosstiary/Hall of Fame record.
12. **The website (for W1):** a non-spoiler blurb (Title Case headings, plain words, no cheesy taglines: memory
    website-capitalization), the requirement strip, the boss card in plain words, the reward list, and the screenshots
    C2 should take.
13. **The checklist:** answer the 30 questions of `D-quest-design.md` section 5, each yes or a fix.
14. **Decisions made for the owner** (D-AL1, D-AL2, ...: each with the recommendation) and **Lines written by us**
    (all of them, for my confirmation).
15. **Build plan:** C2's steps and C3's steps in order, with estimates, and what can run beside other chats.

After the draft: re-read it once with fresh eyes as a Tibia veteran would (lore holes, dialogue that sounds modern,
missions with the same verb twice, rewards that break the economy). An independent read-only review agent against
`D-quest-design.md` and `C-lore.md` is welcome.

## 🛑 Approval round (at the end)

Ask me (two AskUserQuestion calls at most) the biggest choices of the design (the boss concept, the rewards, the
scholar's character, anything with a real trade-off), recommendation first, and show the five best NPC lines and the
Quest Log texts of missions 1 and 7 so I can judge the voice. Everything else: recommended, "to confirm".

## Rules

- No changes to `server/`, `deploy/server-overrides/`, the website, the client or config. This chat writes documents
  only (the design, the tracker rows, memory).
- Texts: CipSoft's real lines (for existing NPCs) are copied from sources by script, never retyped; our lines are
  marked as ours. "LunarisOT", never "Lunara", and never in NPC speech.
- Commits: one for the design, one for the tracker rows (stage only your files and rows: memory tibiaot-project-basics;
  `deploy/LAUNCH-PLAN.md` is shared).

## At the end

- The tracker: the C1-C3 row (design done, decisions D-AL "to confirm" or answered), a D-AL row in Decisions, the Owner
  to-do (the lines to confirm), a session-log row.
- `deploy/quest-chats/README.md`: mark C1 done; note anything C2/C3 must know.
- A short summary in plain words: the story in five lines, what I decided, what is still mine to confirm, what C2 and C3
  will do.
