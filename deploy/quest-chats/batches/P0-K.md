# Quest batch P0-K: Ferumbras' Ascension

Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;
generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of
`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.

- **Tier:** P0, before the beta (Sat 14 Nov). **Estimated work:** about 11 h (a research guess; 2 quests).
- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: verify and fix).
- **Order:** After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.
- **Side by side:** Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.
- **Decisions it needs:** D-QC21 (imbuements stay open) and D-QC22 (real entrance gates only together with a VERIFIED quest); also D-QC13 (access per character, helpers allowed).
- **Owner:** stay for the first few minutes (the start check and any open decision).

**To start the chat, paste this:**

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/batches/P0-K.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its "Scope and order" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch P0-K (Ferumbras' Ascension)**:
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

- **Scope and order:** Check 7 boss teleport aids 24830-24836 + Shulgrax lever 34301 (dead on the map), Quest Log, GM run; Rift Warrior outfit.
- **Map:** dead aids: confirm obsolete or place by Lua
- **Shared files:** ferumbras_ascension/*
- **Carried lower-tier quests** (done here because they share files): Rift Warrior Outfits Quest (P1).

## The quests (listed A-Z; work in the order of "Scope and order" above)

### 1. Ferumbras' Ascension Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Ferumbras'_Ascension_Quest (and `/Spoiler`); version 10.90, level 150 required / 250+ recommended; region Darashia, the Dungeons of The Ruthless Seven Minions..
- **Now:** PARTIAL (register guess; exact match). Our parts: ferumbras_ascension. Our Quest Log: no (real Tibia: yes).
- **Next action:** VERIFY+FIX (+QL), effort L.
- **Evidence:** H2 partial: no Quest Log; 8 aids on no map item (boss teleports 24830-24836, Shulgrax lever 34301; not in the audit); Q1-001/007/014/015/018/028 + MON-013 fixed (7 tests)
- **Gap / blocker:** -
- **Key NPCs:** no file: Demonic Messenger
- **Outside sources:** 4.1.7 ferumbras_ascension (66 f/6429 l); main ferumbras_ascension (66 f/6429 l); ours 66 f/6292 l
- **Rewards at stake:** Hat Hunter Achievement, Rift Warrior Outfits, 5 Silver Tokens, Ferumbras' Teddy, 4 Folded Rift Carpets, 4 Rift Tapestries, 10 Crystal Coins. Also, the possibility to obtain Ferumbras' Hat and Mysterious Scroll from Fe... Access: Ferumbras' Ascension boss dungeons.
- **Notes:** top-40 #18; Rift Warrior outfit (Cledwyn)

### 2. Rift Warrior Outfits Quest

- TibiaWiki: https://tibia.fandom.com/wiki/Rift_Warrior_Outfits_Quest (and `/Spoiler`); version 10.90, level 0 required / 250 recommended; region Dungeons of The Ruthless Seven Minions, Adventurer's Guild.
- **Now:** LIKELY OK (register guess; medium match). Our parts: ferumbras_ascension (Cledwyn). Our Quest Log: n/a (real Tibia has none) (real Tibia: no).
- **Next action:** VERIFY, effort S.
- **Evidence:** Cledwyn grants (kwscan)
- **Gap / blocker:** Ferumbras' Ascension
- **Outside sources:** 4.1.7 ferumbras_ascension (66 f/6429 l); main ferumbras_ascension (66 f/6429 l); ours 66 f/6292 l
- **Rewards at stake:** Rift Warrior Outfits and addons:; and the Rift Warrior achievement.

## Done when

- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its
  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),
  with a tracker row for it.
- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs
  no warnings or errors.
- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including
  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.
