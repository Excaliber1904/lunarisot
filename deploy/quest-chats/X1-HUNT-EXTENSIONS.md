# Prompt X1: two hunt extensions at levels 150-400

Written 2026-10-04 by the quest research chat. Plan: `deploy/QUESTS-AND-CONTENT-PLAN.md` section 5.2; order of all
chats: `deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort (choosing, designing and mapping hunting grounds that must feel real
  and stay balanced).
- **Order:** after Q0 (map editor) and after the flagship's map (C2), so the editor lessons are known. Before or early
  in the beta, so testers can measure them. First to drop if time runs short (plan section 10).
- **Side by side:** map work is desk work; spawns and checks use the server. Beside Track A batches, C3, W1. **One
  chat** for both extensions (shared lessons), or one chat per extension if the owner wants them faster.
- **Owner:** the pick of the two (🛑) and a look at the screenshots.
- **Estimated work:** about 6-10 h per extension.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/X1-HUNT-EXTENSIONS.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the reading list), then the research and my pick of two, then build them one after the other, following deploy/quest-chats/BATCH-RULES.md. Quality over speed: they must look real and never beat the real hunts.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). Our rates (RubinOT's table up to 400) mean players
reach 200 in about 9 hours and 300 in about 26 hours of hunting: crowding at the popular real hunts moves fast after the
launch. Aurera's "Map Extensions" show the answer players like: more room at the busy real hunts, same creatures, same
style. **This chat picks two crowded real hunts for levels 150-400 and builds an extension for each** as a custom map
file joined to the real cave, balanced so it is never better than the real spots.

My words: stability, accuracy, quality, player immersion and Tibia identity. At every 🛑 ask me with AskUserQuestion:
recommended option first.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. `ListAgents`; message busy chats (map files, spawns, restarts).
3. Read: `deploy/quest-chats/BATCH-RULES.md` and its memory list; `deploy/content-research/F-balance.md` sections 0,
   1, 6.2 (the per-hour ceilings), `G-mapspace.md` (free pockets near towns, `data/analysis.txt`), `E-competitors.md`
   (Aurera's extensions), `deploy/TASK-SYSTEM.md` (Moon Hunts lists: which hunts we already point players to),
   memory map-and-content-tooling; C2's map notes (editor lessons).

## The work, in order

1. **Research the candidates:** which real hunts for 150-400 are the most crowded on 15.x servers (TibiaWiki hunting
   place pages and their level ranges, our Moon Hunts lists, community guides, RubinOT's public wiki for what its
   players use), how many players a spawn holds, and whether a free pocket lies next to or under the real cave
   (`data/analysis.txt` pockets; a teleport is fine when nothing is adjacent). Shortlist 3-4.
2. 🛑 **My pick of two:** for each candidate: the real hunt, its level, why it crowds, where the extension goes, how
   players reach it, a sketch, the estimated experience and loot per hour against F-balance 6.2's ceiling.
3. **Design each extension:** the same creatures as the real cave (no new ones), spawn density and respawn like the
   real cave, aiming at 80-100% of the best real spot for the level (never above), the real cave's tile style, a
   believable reason for the passage (a collapsed wall, a lower level, a flooded tunnel), where the seam is.
4. **Map each** as `world/custom/lunaris-ext-<name>.otbm` (+ `-monster.xml`, `-npc.xml`, `-zones.xml`), with the seam
   tiles included where it joins the real cave; spawns in its own monster XML; no houses.
5. **Check:** `tools/mapaudit` clean; restart (announced); walk it with a GM in both clients; count spawns per
   walkable area against the real cave; diff spawn XMLs after each save (editor bug #126).
6. **Measure plan for the beta:** two testers, the hunt analyser, the numbers to compare (experience and loot per hour
   vs the real cave); write it in `deploy/QUESTS-PLAYTEST.md` (or a section of the beta guide) and a tracker row.
7. **Pictures:** before/after screenshots (the real cave, then with the extension) and an in-game shot for W1, in
   `deploy/marketing/screens/extensions/` with a `SOURCES.txt`.
8. Moon Hunts: propose the extension as part of the real hunt's list entry (🛑 owner); add it only if approved.

## At the end

- The tracker's X1 row (built, measured in the beta: todo), findings, a session-log row; `deploy/quest-chats/README.md`.
- Memory: map-and-content-tooling.
- A short summary in plain words with the pictures and the balance numbers.
