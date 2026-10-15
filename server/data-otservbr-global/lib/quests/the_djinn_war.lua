-- LunarisOT (P0-C1, quest lane 1): The Djinn War, both factions (truth sheets deploy/quests/truth/
-- the-djinn-war-efreet-faction.md and the-djinn-war-marid-faction.md). The rules every djinn NPC shares:
--   - the word of greeting: a human who has not joined the djinn's side must say "djanni'hah" (Melchior's word); once
--     joined, "hi" works too (TibiaWiki, both spoilers: "From thereon you no longer have to greet them using
--     DJANNI'HAH, Hi works, too");
--   - the NPC's own greeting line is the one the player sees: its greet callback says it, and the handler's default
--     greeting is not said after it (a second say cancels the first, so "hi" used to show the generic greeting).
DjinnWar = DjinnWar or {}
DjinnWar.ST = Storage.Quest.U7_4.DjinnWar

-- "efreet" or "marid": has the player pledged loyalty to this side (Ubaid's or Umar's yes)? (>= 1 as the quest doors
-- read it: the free-quests switch sets 2)
function DjinnWar.joined(player, faction)
	local door = faction == "efreet" and DjinnWar.ST.Faction.EfreetDoor or DjinnWar.ST.Faction.MaridDoor
	return player:getStorageValue(door) >= 1
end

-- a greeting without the word of greeting, from a human who has not joined this side: the djinn sends it away
function DjinnWar.needsWord(player, faction, message)
	return not MsgContains(message or "", "djanni'hah") and not DjinnWar.joined(player, faction)
end

-- Registers the NPC's greeting: greetCallback(npc, creature, message) says its own line, or refuses (DjinnWar.refuse),
-- and starts the talk itself (npcHandler:setInteraction) only when it accepts. "djanni'hah" reaches it as a greeting
-- keyword, "hi" through this NPC's greet. The handler's own greet would start the talk whatever the callback decided,
-- so a refused human could still talk to the djinn (and take its missions) until the refusal ended the talk a second
-- later (P0-C1 review H1): this djinn's greet only runs the callback. (2026-10-15, playtest chat A's A5: the library's
-- greet now starts the talk only when the callback accepts, for every NPC; this greet stays as it is.)
function DjinnWar.greeting(keywordHandler, npcHandler, greetCallback)
	keywordHandler:addCustomGreetKeyword({ "djanni'hah" }, greetCallback, { npcHandler = npcHandler })
	npcHandler.greet = function(self, npc, creature, message)
		if self:checkInteraction(npc, creature) then
			return
		end
		greetCallback(npc, creature, message)
	end
end

-- A refusal: the djinn's line (said by the caller) and no talk. A talk that had already started (the word said again
-- after a change) ends a second later, as the djinns always did; ids only across the event.
function DjinnWar.refuse(npcHandler, npc, creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return
	end
	local npcId, playerId = npc:getId(), creature:getId()
	addEvent(function()
		local npcNow, playerNow = Npc(npcId), Player(playerId)
		if npcNow and playerNow then
			npcHandler:unGreet(npcNow, playerNow)
		end
	end, 1000)
end
