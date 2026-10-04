# Peter, the Yalahar Gate Guard (already fixed: nothing left to build)

Written 2026-10-04 by the overnight chat for the tracker's "Findings to address later (Phase 3 chat 1)" item (3) and
the #4 row's note "Peter (Yalahar gate) teleports on 'factory'/'trade' without 'pass'". **Both are stale: chat 5 fixed
it on 2026-10-01 (A3, commit eb5e7c33, test `deploy/tests/a3_npc_fixes.lua` 25/25).** This note records what real Tibia
does, what we do now and why the other six gate guards need nothing.

## What Real Tibia Does

- TibiaWiki, "Peter": between the Factory Quarter and the Trade Quarter (posx 128.89, posy 122.70 = 32857,31302,7);
  "Say **pass** and the destination to go through his gate."
- TibiaWiki, "Yalahar Guard NPCs": seven guards (Barry, Bruce, Hal, Oliver, Peter, Reed, Tony) keep the passages between
  quarters; "To pass between two quarters just say **pass** to the guard and then your destination." They also take
  the In Service of Yalahar "report" (mission 2, Watching the Watchmen).
- CipSoft's own transcript for Peter is not in github.com/s2ward/tibia (the raw file answers 404 on both branches) and
  TibiaWiki has no Peter/Transcripts page; the lines below are TibiaWiki's and OTServBR's, checked by the A3 test.

## What We Had (before 2026-10-01)

OTServBR's Peter had travel-style shortcuts: "factory" or "trade" alone teleported the player through the gate (with a
ship's "Set the sails!"), and "trade quarter" after "pass" got the quarter's small talk instead of the gate.

## What We Do Now (`data-otservbr-global/npc/peter.lua`, both copies; PATCHES.md, A3)

| Player says | Peter |
|---|---|
| hi | "Hello. Unless you have official business here or want to pass the gate, please move on." |
| factory / trade (without pass) | nothing happens (no keyword; stays) |
| trade quarter (without pass) | "The leader of their pack is the biggest criminal among them all." (small talk; stays) |
| pass / gate | "Pass the gate? If it must be. Are you headed for the {factory} or the former {trade quarter}?" |
| factory (after pass) | through the gate to 32859,31302,7 |
| trade / trade quarter (after pass) | "Be on your guard. Some people are nice, some... aren't." and through to 32854,31302,7 |
| report | the In Service of Yalahar mission step (unchanged) |

The destinations are child keywords of "pass"/"gate", so they are checked right after the question and win over the
quarters' small-talk keywords.

## The Other Six Guards (checked 2026-10-04, read only)

Barry, Bruce, Hal, Oliver, Reed and Tony already need **pass** first: "pass" sets topic 1 ("You can {pass} either to
the {X Quarter} or {Y Quarter}. Which one will it be?"), and only then does the destination word teleport. None of
them has a "... quarter" small-talk keyword that could swallow the destination (unlike Peter's old file), and
`MsgContains` also takes "arena quarter" for "arena". Nothing to change.

| Guard | Gate words (after pass) |
|---|---|
| Barry | magician, sunken |
| Bruce | alchemist, cemetery |
| Hal | arena, alchemist |
| Oliver | factory, sunken |
| Reed | cemetery, magician |
| Tony | arena, foreigner |

## Build Plan

Nothing to build. The tracker's two stale notes are marked done (overnight chat, 2026-10-04). If a later chat wants the
guards' gate lines verified word for word, CipSoft's transcripts for the six others may exist in s2ward's `Yalahar`
folder (list it with a blobless clone, not the GitHub API: memory npc-audit-sources).
