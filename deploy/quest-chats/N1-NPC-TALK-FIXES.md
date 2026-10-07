# Prompt N1: two conversation traps in the NPC library, and a stray Yaman

Written 2026-10-07 by quest lane 1 (P0-C1) at the owner's request ("can you fix these or should i start a new chat with
a different effort?"). P0-C1 fixed both traps for its own NPCs (the djinns, Marina, A Sweaty Cyclops) and recorded the
rest in `deploy/LAUNCH-PLAN.md` (Quests table, the row "Findings (P0-C1 ...)": **"Refused greetings start the talk in 19
upstream NPCs"**, **"A keyword's yes/no question stays open past the quest's own question in 30 upstream NPCs"**, **"A
second Yaman"**) and in `deploy/LESSONS.md` (P0-C1's lessons: "A djinn's refusal still opened the talk", "An N3 topic's
question stayed open"). Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort. The causes are known and one fix is proven per trap; the work is one
  library fix per trap, checking 49 NPCs against it, and proving nothing else changed.
- **Order:** after P0-C1's commits (it builds on `lib/quests/the_djinn_war.lua`). Before the beta (Sat 14 Nov).
- **Side by side:** it changes the shared NPC library (`data/npclib/npc_system/`): every NPC on the server. It needs a
  test server for about 3 hours (the full N3 regression, about 105 minutes, and the quest regression): book server 1 or
  2 with the quest lanes, and tell every chat that runs NPC tests before each restart (lesson L09).
- **Owner:** nothing expected, unless a refusing NPC has no source for a line (then "ours, to confirm"), and the stray
  Yaman's removal (🛑 if its purpose is unclear).
- **Estimated work:** about 6-10 h.

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/N1-NPC-TALK-FIXES.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the reading list), then fix in its order, testing each step before the next, following deploy/quest-chats/BATCH-RULES.md. Quality over speed: nothing is done until its test passes and the regressions are green.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`), a Tibia 15.11 server (Canary v3.6.1, the OTServBR
datapack, our own fixes). **This chat fixes two traps in how NPCs hold a conversation**, found by P0-C1's adversarial
review, in the NPC library so every NPC is safe, and checks the NPCs that depend on them. Stability and accuracy first:
an NPC conversation gates quest progress, gold and items, so treat every change here as Critical-class (CLAUDE.md
section 5: an adversarial review before each commit).

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. Name the session "LunarisOT N1 NPC talk fixes"; run `ListAgents`; read `deploy/TEAM-BOARD.md` and add your row (the
   NPC library, the NPC files you change, the test server and its times); message the chats whose NPCs or tests you
   touch (the quest lanes first).
3. Read: `CLAUDE.md`; `deploy/quest-chats/BATCH-RULES.md`; `deploy/LESSONS.md` (L09, and P0-C1's two lessons);
   memories `canary-engine-pitfalls` (its 2026-10-07 entry: both traps), `quest-bot-testing`, `n3-dialogue-workflow`;
   `server/data/npclib/npc_system/npc_handler.lua` (greet, onSay, unGreet), `keyword_handler.lua` (processMessage,
   processNodeMessage, reset), `modules.lua` (FocusModule); `server/data-otservbr-global/lib/quests/the_djinn_war.lua`
   (P0-C1's per-NPC fix of trap 1); `deploy/tests/dj_talk_gates.lua` (its tests, `sayAtOnce`).

## Trap 1: a refused greeting still starts the talk

`NpcHandler:greet` (`npc_handler.lua`, about line 409) runs the NPC's CALLBACK_GREET, then calls `setInteraction`
whatever the callback returned. A callback that refuses (says its refusal and returns false) still leaves the player in
conversation: until a delayed `unGreet` ends it (the djinns waited a second) or for good (no unGreet). In that time the
player's lines in the NPC channel reach the quest code. P0-C1 proved it on the djinns: a human Ubaid sent away was
sworn in by "here", "no", "yes", "yes" sent at once.

The 19 upstream NPCs whose greet callbacks can return false: an_old_dragon_lord, atrad, a_majestic_warwolf,
a_restless_soul, charos, cobra, edron_guardsman, emperor_rehal, gnome_trooper, kazzan, markwin, maryza, nurik,
one_eyed_joe, santiago, the_oracle, the_orc_king, vascalir, vescu (sweep of 2026-10-07: a `greetCallback` with
`return false`; check the list again yourself).

1. Classify each callback: (A) a refusal (no talk should start), (B) an accepted greeting that says its own line and
   returns false only so the handler's default greeting is not said too, (C) both.
2. Design one library fix. Recommended: `greet` starts the talk only when the callback returns true, and an NPC that
   says its own greeting either starts the talk itself (`setInteraction`, as the djinns' callbacks do) or returns a
   value that means "accepted, say nothing more". Every class B and C callback must keep working: list them and convert
   each.
3. Then the djinns: keep `DjinnWar.greeting`'s own greet, or drop it for the library's (their callbacks already start
   the talk themselves); `dj_talk_gates` must stay green either way.
4. Test each class A NPC the `dj_talk_gates` way: a refused greeting, then the NPC's quest lines sent at once in the NPC
   channel: no quest effect, no answer. Each class B NPC: its greeting still starts the talk.
5. Also (P0-C1's second review): after a refused greeting the handler keeps per-player entries that nothing clears:
   `NpcHandler:onGreet` calls `NpcDialog.add` whatever greet decided, `onSay` sets `talkStart`, and the refusal's `say`
   fills `eventSay`/`eventDelayedSay`; the old delayed `unGreet` used to clear them through `removeInteraction` and
   `resetNpc`. `NpcDialog._stateByPlayerId` is never cleared at logout either. Clear them in the library (rule: tables
   keyed by player are emptied at logout, or bounded), for the djinns' refusals too.

## Trap 2: a keyword's yes/no question stays open

The keyword handler keeps its last node (a question with "yes"/"no" children) until another keyword matches. A word the
NPC's own quest code answers (the message callback) matches no keyword, so the question stays open, and the next "yes"
answers it instead of the quest's question. King Tibianus: "promotion" (a node, "yes" promotes for 20,000 gold), then a
word his quest code answers, then "yes": the promotion, not the quest. P0-C1 proved it on Alesar and Nah'bob (fixed with
`keywordHandler:reset(creature)` at the top of their message callbacks).

The 30 upstream NPCs with a keyword "yes" question beside a quest "yes" in their message callback: amber, barnabas_dee,
bozo, brodrosch, charles, charlotta, dalbrect, elane, emperor_kruzak, emperor_rehal, eroth, eruaran, gewen, gregor,
king_tibianus, lynda, maris, muriel, myra, padreia, pemaret, queen_eloise, razan, sebastian, svenson, tamoril, tom,
trisha, ustan, zoltan (sweep of 2026-10-07; check it again).

1. The library fix, recommended: in `NpcHandler:onSay`, when no keyword matched and the message callback answers,
   reset the keyword handler's last node for that player (a question is over once the NPC has answered something else).
2. Search for NPCs that need the opposite (a node's children meant to answer after a callback-handled line): list what
   you find, and test it.
3. Then P0-C1's two per-NPC resets (`npc/alesar.lua`, `npc/nah_bob.lua`) can go (or stay: they become harmless).
4. Test King Tibianus' promotion case and a sample of the 30 (each with a quest yes/no), plus `dj_talk_gates`.

## Also: a second Yaman

`world/otservbr-npc.xml` (about line 1046) spawns a Yaman at 32895,31139,7 (Yalahar). CipSoft's NPC list in our 15.11
client has only Mal'ouquah's Yaman. Find what that spawn was for (`git log -S`, OTServBR's history, TibiaWiki,
TibiaMaps) before anything changes; remove it only if it is a stray (🛑 ask me if its purpose is unclear). Both
datapack copies, and the custom map if it has one.

## Testing and the definition of done

- Every fix has a test that fails on the old code (CLAUDE.md section 4), in a runner the same commit.
- A change to the NPC library is a shared hot path (L09): the full N3 regression (`quest-regression.ps1 -Only n3`, about
  105 minutes) and the quest regression must pass, and the Canary log stays clean.
- An adversarial review of the library diff before its commit (the classes: a talk that should not start, an answer
  that reaches the wrong question, a callback that relied on the old behaviour).
- Records: PATCHES rows, the two findings marked fixed where they stand (keep their text, strike it through, add "fixed
  by N1 in <commit>, test <name>, <date>"), a lesson if something new turned up, the session log, the board row moved
  to Finished.
