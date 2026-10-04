# Quest batch P0-D: Travel and access gates II (Explorer Society, Shattered Isles, Barbarian Test)

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.

- **Tier:** P0, before the beta (Sat 14 Nov). **Estimated work:** about 9 h (a research guess; 3 quests).
- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: verify and fix).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC13 (access per character, helpers allowed); nothing else beyond the plan.
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P0-D.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P0-D (Travel and access gates II (Explorer Society, Shattered Isles, Barbarian Test))**:
real Tibia quests that must work exactly as in real Tibia at version 15.11. The goal for every quest below is the
plan's Definition of Done (section 4.2): a truth sheet, a clean static check, a passing end-to-end walkthrough test,
NPC lines as in real Tibia, PATCHES/register/tracker updated. A quest that cannot be finished is left with its exact
remaining gap recorded, never half-built in `server/`.

My words for this project: stability, accuracy, quality, player immersion and Tibia identity. At every 🛑 ask me with
AskUserQuestion: recommended option first, plain words.

## At the start

1. Read `deploy/quest-chats/BATCH-RULES.md` in full and do its "At the start" steps (my to-dos, ListAgents and
   messages, the reading list, open decisions).
2. Read the **live** register rows of the quests below (`deploy/quests/QUEST-REGISTER.md`): if a row changed since
   this prompt was generated (another chat verified or fixed it), the register wins.
3. Check `git status` and the other chats' work on the shared files listed below before touching them.

## The batch

- **Scope and order:** End-to-end bot runs of The Explorer Society (teleports, Calassa), The Shattered Isles (17 missions, reputation nil values; Nargor floor-6 gap), Barbarian Test.
- **Map:** Nargor floor-6 piece missing (check what players need)
- **Shared files:** catalogs 022/025/028; Liberty Bay/Svargrond NPCs

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Barbarian Test Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Barbarian_Test_Quest (and `/Spoiler`); version 8.00, level 0 required / 25 recommended; region Svargrond.
- **Now:** LIKELY OK (register guess; exact match). Our parts: barbarian_test. Our Quest Log: yes (inside The Ice Islands Quest, as in real Tibia) (real Tibia: yes (The Ice Islands)).
- **Next action:** VERIFY, effort S.
- **Evidence:** H2 complete*; PATCHES L24 (Canary #4025 ported)
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 barbarian_test (2 f/87 l); main barbarian_test (2 f/87 l); ours 2 f/90 l Canary #4025 (taken)
- **Rewards at stake:** Mead Horn, ability to fight in the Svargrond Arena, ability to become a citizen of Svargrond, ability to travel with Buddel, ability to start the Ice Islands Quest. Access: Svargrond Arena, citizenship, travel with Buddel.
- **Notes:** Svargrond citizenship, arena, Buddel boats; met at level 25

### 2. The Explorer Society Quest

- TibiaWiki: https://tibia.fandom.com/wiki/The_Explorer_Society_Quest (and `/Spoiler`); version 7.6, level 0 required / 110+ recommended; region Begins in Port Hope or Northport, but requires travel throughout Tibia..
- **Now:** LIKELY OK (register guess; exact match). Our parts: The Explorer Society. Our Quest Log: yes: The Explorer Society (17 missions) (real Tibia: yes).
- **Next action:** VERIFY+FIX(QL), effort M.
- **Evidence:** H2 complete*; Quest Log 17 (values 47/50/55/59 show nil); NPC-001, Q3-007 fixed; Canary #4047 taken
- **Gap / blocker:** none known (static scan only): walk it through
- **Outside sources:** 4.1.7 the_explorer_society (11 f/323 l); main the_explorer_society (11 f/323 l); ours 11 f/325 l
- **Rewards at stake:** Ice Pick, Spectral Stone, 6 Orichalcum Pearls, 1 Crown Backpack, 5250 gp, the ability to buy Atlases, Orichalcum Pearls and Crown Backpacks. You can use the teleporters between Port Hope and Northport, and between Lib... Access: Explorer Society teleporters; travel to Calassa and Frozen Trench.
- **Notes:** top-40 #23 (teleport network)

### 3. The Shattered Isles Quest

- TibiaWiki: https://tibia.fandom.com/wiki/The_Shattered_Isles_Quest (and `/Spoiler`); version 7.8, level 20 required / 65+ recommended; region Liberty Bay, Meriana, Goroma, Nargor, Edron.
- **Now:** LIKELY OK (register guess; exact match). Our parts: The Shattered Isles. Our Quest Log: yes: The Shattered Isles (17 missions) (real Tibia: yes).
- **Next action:** VERIFY+FIX(QL), effort M.
- **Evidence:** H2 complete*; Quest Log 17 (reputation values 13/17/22 show nil); MAP-002, Q3-011, NPC-006 fixed
- **Gap / blocker:** Nargor floor-6 piece missing on our map (G-mapspace 31896-31935,32800-32903)
- **Outside sources:** 4.1.7 the_shattered_isles_quest (4 f/143 l); main the_shattered_isles_quest (4 f/143 l); ours 4 f/139 l Crystal #620 (Meriana)
- **Rewards at stake:** Ability to travel to Goroma from Liberty Bay, access to Meriana, access to Laguna Islands, access to Nargor, access to Morgaroth's lair, access to Ramoa, access to Talahu, access to Malada, access to Ferumbras Citadel... Access: Travel Liberty Bay-Goroma; Meriana, Laguna Islands, Nargor, Morgaroth's lair, Ramoa, Talahu, Malada, Ferumbras' Citadel.
- **Notes:** top-40 #4 (Liberty Bay archipelago)

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
