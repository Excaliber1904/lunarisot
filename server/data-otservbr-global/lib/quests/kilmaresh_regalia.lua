-- LunarisOT (P0-F, quest lane 2, 2026-10-08): the Kilmaresh Quest's Regalia of Suon. Four missions give one part each
-- (Fafnar's Wrath the Sun Medal, Midnight Rituals the Blue and Golden Cordon, The Boards that Mean the World the Sunray
-- Emblem, The Revenge of the Ogres the Golden Bijou); Yonan the jeweller joins them (TibiaWiki's spoiler, its
-- transcript); the Regalia used on a gryphon by a player wearing the gryphon mask tames it (scripts/actions/mounts/
-- mounts.lua; TibiaWiki "The Regalia of Suon", "Gryphon (Mount)"); Eshaya, Kallimae, Narsai and Taya greet a gryphon
-- rider otherwise (the spoiler); the achievement Sun and Sea for the first five missions (TibiaWiki "Sun and Sea"). Truth
-- sheet deploy/quests/truth/kilmaresh-quest.md. The words marked "ours" are not in any source.
local G = {}
Kilmaresh.Regalia = G
local LINES = KilmareshLines

G.PARTS = { 31572, 31573, 31574, 31575 } -- blue and golden cordon, sun medal, sunray emblem, golden bijou
G.REGALIA = 31576 -- the Regalia of Suon
G.MASK = 31369 -- the gryphon mask (Fafnar's Wrath's; worn on the head)
G.MOUNT = 144 -- the Gryphon (data/XML/mounts.xml)
G.TOPIC = 31 -- Yonan's question (Midnight Rituals' member topic is 81)
G.NO_PARTS = "Only with all four parts of the Regalia of Suon could I combine them into the full insignia." -- ours

-- Yonan: "the regalia of suon" (any word with "regalia") and its "yes": the four parts joined into the Regalia. True when
-- the message was his.
function G.yonanSay(npcHandler, npc, creature, player, message)
	local playerId = player:getId()
	if MsgContains(message, "regalia") then
		npcHandler:setTopic(playerId, 0)
		if Kilmaresh.hasAll(player, G.PARTS) then
			npcHandler:say(LINES.yonan.regaliaOffer, npc, creature)
			npcHandler:setTopic(playerId, G.TOPIC)
		else
			npcHandler:say(G.NO_PARTS, npc, creature)
		end
		return true
	end
	if npcHandler:getTopic(playerId) ~= G.TOPIC then
		return false
	end
	npcHandler:setTopic(playerId, 0)
	if not MsgContains(message, "yes") then
		return true -- (no source gives his answer to anything else: none)
	end
	if not Kilmaresh.hasAll(player, G.PARTS) then
		npcHandler:say(G.NO_PARTS, npc, creature)
		return true
	end
	-- the Regalia into the bags first: when it does not fit (the engine's reason is sent), nothing is taken. A give-back
	-- after taking the parts would fail for the same reason (a full main backpack hides its bags from a new item, and a
	-- character can carry more than its capacity): nothing is taken before the Regalia is in the bags. Then the four parts
	-- go; should one not come away (it cannot: all four were there a moment ago), the Regalia goes again and the parts
	-- taken so far come back.
	local regalia = Game.createItem(G.REGALIA, 1)
	local ret = regalia and player:addItemEx(regalia, false) or RETURNVALUE_NOTPOSSIBLE
	if ret ~= RETURNVALUE_NOERROR then
		player:sendCancelMessage(ret)
		return true
	end
	for i, id in ipairs(G.PARTS) do
		if not player:removeItem(id, 1) then
			regalia:remove()
			for j = 1, i - 1 do
				if not Kilmaresh.give(player, G.PARTS[j], 1) then
					logger.error("[Kilmaresh] the Regalia of Suon: part {} could not be given back to {}", G.PARTS[j], player:getName())
				end
			end
			logger.error("[Kilmaresh] the Regalia of Suon: part {} could not be taken from {}", id, player:getName())
			return true
		end
	end
	npcHandler:say(LINES.yonan.regaliaJoined, npc, creature)
	return true
end

-- the greeting of Eshaya, Kallimae, Narsai or Taya: their own, or to a player who owns the Gryphon mount the spoiler's
-- greeting for a gryphon rider. Set for this greeting only (the npclib reads MESSAGE_GREET right after its greet
-- callback); true: the greeting goes on.
function G.greet(npcHandler, creature, plain, rider)
	local player = Player(creature)
	npcHandler:setMessage(MESSAGE_GREET, (player and player:hasMount(G.MOUNT)) and rider or plain)
	return true
end

-- the first five missions done (Fafnar's Wrath, Midnight Rituals, The Boards that Mean the World, The Revenge of the
-- Ogres, A Shark in Need): the achievement Sun and Sea, and with the two of 12.70 the Nykri River shortcuts
-- (lib/quests/kilmaresh_shortcuts.lua)
function G.firstFive(player)
	if not Kilmaresh.Fafnar.done(player) or Kilmaresh.Rituals.stepOf(player) < 3 or Kilmaresh.Boards.stepOf(player) < 3 then
		return false
	end
	return player:getStorageValue(Storage.Quest.U12_20.KilmareshQuest.Ogres.Mission) >= 3 and player:getStorageValue(Storage.Quest.U12_20.KilmareshQuest.Shark.Mission) >= 2
end

-- the achievement Sun and Sea: the first five missions done (TibiaWiki "Sun and Sea": "completing the first 5 missions";
-- TibiaWiki BR's walkthrough names the four that give the Regalia's parts: to confirm). Each of the five missions'
-- rewards calls it; true when it was given now.
function G.sunAndSea(player)
	if player:hasAchievement("Sun and Sea") or not G.firstFive(player) then
		return false
	end
	player:addAchievement("Sun and Sea")
	return true
end
