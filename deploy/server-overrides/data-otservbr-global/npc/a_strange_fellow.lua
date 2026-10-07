local internalNpcName = "A Strange Fellow"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 95/118/57/95, addons 2)
npcConfig.outfit = {
	lookType = 128,
	lookHead = 95,
	lookBody = 43,
	lookLegs = 38,
	lookFeet = 76,
	lookAddons = 2,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)

npcType.onThink = function(npc, interval)
	npcHandler:onThink(npc, interval)
end

npcType.onAppear = function(npc, creature)
	npcHandler:onAppear(npc, creature)
end

npcType.onDisappear = function(npc, creature)
	npcHandler:onDisappear(npc, creature)
end

npcType.onMove = function(npc, creature, fromPosition, toPosition)
	npcHandler:onMove(npc, creature, fromPosition, toPosition)
end

npcType.onSay = function(npc, creature, type, message)
	npcHandler:onSay(npc, creature, type, message)
end

npcType.onCloseChannel = function(npc, creature)
	npcHandler:onCloseChannel(npc, creature)
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	-- LunarisOT (P0-C2, quest lane 2, 2026-10-07): The Postman Missions, mission 3, as CipSoft's transcript (s2ward
	-- Venore/A_Strange_Fellow.txt) and TibiaWiki: his greeting (it was the first "hat" answer, so five were needed), four
	-- "hat"s, the bill taken only after his question (any "yes" ate it), his answers outside the mission.
	if player:getStorageValue(Storage.Quest.U7_24.ThePostmanMissions.Mission03) ~= 1 then
		if MsgContains(message, "hat") then
			npcHandler:say("Get lost!", npc, creature)
		elseif MsgContains(message, "bill") then
			npcHandler:say("That's not my concern, you are probably looking for someone else and now get lost!", npc, creature)
		elseif MsgContains(message, "david") and player:getStorageValue(Storage.Quest.U7_24.ThePostmanMissions.Mission03) >= 2 then
			npcHandler:say("Yes, yes... Its me .. you exposed me! Stop nagging me with that.", npc, creature)
		end
		return true
	end
	if MsgContains(message, "bill") then
		if npcHandler:getTopic(playerId) == 6 then
			npcHandler:say("A bill? Oh boy so you are delivering another bill to poor me?", npc, creature)
			npcHandler:setTopic(playerId, 7)
		else
			npcHandler:say("That's not my concern, you are probably looking for someone else and now get lost!", npc, creature)
		end
	elseif MsgContains(message, "yes") then
		if npcHandler:getTopic(playerId) == 7 and player:removeItem(3216, 1) then
			npcHandler:say("Ok, ok, I'll take it. I guess I have no other choice anyways. And now leave me alone in my misery please.", npc, creature)
			player:setStorageValue(Storage.Quest.U7_24.ThePostmanMissions.Mission03, 2)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "hat") then
		if npcHandler:getTopic(playerId) < 3 then
			npcHandler:say("What? My hat?? Theres... nothing special about it!", npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif npcHandler:getTopic(playerId) == 3 then
			npcHandler:say("Stop bugging me about that hat, do you listen?", npc, creature)
			npcHandler:setTopic(playerId, 4)
		elseif npcHandler:getTopic(playerId) == 4 then
			npcHandler:say("Hey! Don't touch that hat! Leave it alone!!! Don't do this!!!!", npc, creature)
			npcHandler:setTopic(playerId, 5)
		elseif npcHandler:getTopic(playerId) == 5 then
			for i = 1, 5 do
				Game.createMonster("Rabbit", npc:getPosition())
			end
			npcHandler:say("Noooooo! Argh, ok, ok, I guess I can't deny it anymore, I am David Brassacres, the magnificent, so what do you want?", npc, creature)
			npcHandler:setTopic(playerId, 6)
		end
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- LunarisOT (P0-C2): CipSoft's greeting, goodbye and topics (s2ward transcript)
npcHandler:setMessage(MESSAGE_GREET, "Uh? What do you want, |PLAYERNAME|?!")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good riddance.")
keywordHandler:addKeyword({ "want", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I think there is nothing to talk about." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's only my business, not yours." })

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
