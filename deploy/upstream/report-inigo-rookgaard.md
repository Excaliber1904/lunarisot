# Upstream report: Inigo sends players to Rookgaard without asking (for the owner to post)

Written 2026-10-04 by the game content chat. **Not posted:** the owner posts it if they want to (GitHub, as an issue on
https://github.com/opentibiabr/canary/issues). Checked against Canary `main` on 2026-10-04: the line is still there
(`data-otservbr-global/npc/inigo.lua:554` on `main`, `:552` in v3.6.1). Our fix: `deploy/PATCHES.md`, the Inigo row;
our test: `deploy/tests/npc025_inigo_rookgaard.lua`.

Everything below the line is the text to paste. Title:

> Inigo (Dawnport) sends any player who says "sure" or "leave" to Rookgaard and deletes their items

---

**Bug**

In `data-otservbr-global/npc/inigo.lua`, the confirmation of the Rookgaard trip has no brackets:

```lua
elseif npcHandler:getTopic(playerId) == 2 and MsgContains(message, "yes") or MsgContains(message, "sure") or MsgContains(message, "leave") then
```

Lua reads this as `(topic == 2 and "yes") or "sure" or "leave"`. So any message to Inigo that contains the word "sure" or
"leave" ("I'm not sure", "how do I leave?") runs the trip, with no question asked and at any level:

- `player:setTown(Rookgaard)`
- `player:changeVocation(VOCATION.ID.NONE)`
- teleport to Rookgaard's temple
- every equipped item is removed (except a few ids), and nearly everything in the backpack, money above 21465 too

A level 10+ character is then stuck in Rookgaard without a vocation (the Oracle refuses it).

**Steps to reproduce**

1. Any character on Dawnport, any level.
2. `hi` to Inigo, then `I'm not sure` (or `leave`).
3. The character is in Rookgaard's temple without a vocation, and its equipment is gone.

**Fix**

Brackets around the three answers:

```lua
elseif npcHandler:getTopic(playerId) == 2 and (MsgContains(message, "yes") or MsgContains(message, "sure") or MsgContains(message, "leave")) then
```

Optional, because the trip cannot be undone (we did both on our server):

- An answer containing "no", "not", "don't" or "never" never counts as a yes ("I'm not sure" after the question).
- The two questions must be answered right away: a `CALLBACK_ON_SAY` sets the topic back to 0 when the next message
  is not the expected answer, so a "leave" said later in the same conversation does not confirm.

Also in the same lines: the typo "you will **loso** all your Dawnport equipment" (should be "lose").
