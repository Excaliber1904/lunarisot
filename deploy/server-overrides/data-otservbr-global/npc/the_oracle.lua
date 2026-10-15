-- The Oracle (Rookgaard academy). LunarisOT (2026-10): as in real Tibia 15.11 (CipSoft's transcript,
-- github.com/s2ward/tibia data/npcs/text/Rookgaard/The_Oracle.txt; owner D-IoD1/D-IoD2): she speaks only to level 8 or 9
-- players without a vocation and sends them to the Isle of Destiny, where the four vocation masters give the vocation
-- (lib/quests/child_of_destiny.lua, deploy/quests/isle-of-destiny.md). Canary's version picked Carlin/Thais/Venore and a
-- vocation, Monk included, at the statue (the pre-8.2 Oracle): gone. Monk is chosen on Dawnport, as in 15.11.
local internalNpcName = "The Oracle"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookTypeEx = 2031,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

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

local T = ChildOfDestiny.T
local TOPIC_PREPARED, TOPIC_SURE = 1, 2

-- the talk ends right after the greeting (NpcHandler:greet set the talk up even when the greeting was refused; since
-- 2026-10-15, playtest chat A's A5, a refusal starts no talk, and this finds none)
local function endTalk(npc, player)
	addEvent(function(npcId, playerId)
		local n, p = Npc(npcId), Player(playerId)
		if n and p and npcHandler:checkInteraction(n, p) then
			npcHandler:resetNpc(n, p)
			npcHandler:removeInteraction(n, p)
		end
	end, 0, npc:getId(), player:getId())
end

local function greetCallback(npc, creature)
	local player = Player(creature)
	local level = player:getLevel()
	local refusal
	if level < 8 then
		refusal = T["Oracle:2"]
	elseif level >= 10 then
		refusal = T["Oracle:4"]:gsub("|PLAYERNAME|", player:getName())
	elseif player:getVocation():getId() > VOCATION.ID.NONE then
		refusal = "YOU ALREADY HAVE A VOCATION!" -- Canary's line (no CipSoft line for it, D-IoD4)
	end
	if refusal then
		npcHandler:say(refusal, npc, creature)
		endTalk(npc, player)
		return false
	end
	npcHandler:setMessage(MESSAGE_GREET, T["Oracle:6"])
	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local topic = npcHandler:getTopic(playerId)
	if topic == TOPIC_PREPARED or topic == TOPIC_SURE then
		if not MsgContains(message, "yes") then
			-- any other answer to either question ends the talk (CipSoft: "no / (any)")
			npcHandler:say(T["Oracle:10"], npc, creature)
			npcHandler:resetNpc(npc, creature)
			npcHandler:removeInteraction(npc, creature)
			return true
		end
		if topic == TOPIC_PREPARED then
			npcHandler:say(T["Oracle:8"], npc, creature)
			npcHandler:setTopic(playerId, TOPIC_SURE)
		else
			npcHandler:say(T["Oracle:12"], npc, creature)
			npcHandler:setTopic(playerId, 0)
			ChildOfDestiny.toIsle(player)
			-- the player is gone: the talk ends (no walk-away line after "SO BE IT!"; the line above still arrives)
			npcHandler:resetNpc(npc, creature)
			npcHandler:removeInteraction(npc, creature)
		end
	end
	return true
end

-- the greeting asks the first question
npcHandler:setCallback(CALLBACK_SET_INTERACTION, function(npc, player)
	npcHandler:setTopic(player:getId(), TOPIC_PREPARED)
	return true
end)
npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

npcHandler:setMessage(MESSAGE_FAREWELL, T["Oracle:14"])
npcHandler:setMessage(MESSAGE_WALKAWAY, T["Oracle:14"])

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
