local internalNpcName = "Narsai"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 1199,
	lookHead = 114,
	lookBody = 74,
	lookLegs = 10,
	lookFeet = 79,
	lookAddons = 1,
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

-- LunarisOT (P0-F, 2026-10-08): Midnight Rituals (lib/quests/kilmaresh_rituals.lua, truth sheet
-- deploy/quests/truth/kilmaresh-quest.md): the list at "mission", the ingredients at "ritual" (CipSoft's lines,
-- KilmareshLines.narsai: TibiaWiki BR's transcripts). OTServBR's lines and its greeting ("How could I help you?", from
-- another quest's NPC template) are gone; it also gave Shimun's list (31714 for her 31717). The Aspiring Oracle's
-- "oracle" (lib/quests/kilmaresh_oracle.lua; P0-F K6) is heard first; her farewell is the spoiler's.
local R = Kilmaresh.Rituals
local LINES = KilmareshLines.narsai

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not player then
		return false
	end

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if not Kilmaresh.Oracle.narsaiSay(npcHandler, npc, creature, player, message) then
		R.memberSay(npcHandler, npc, creature, player, message, "Narsai")
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, LINES.greet)
-- (a gryphon rider is greeted otherwise: the spoiler; lib/quests/kilmaresh_regalia.lua)
npcHandler:setCallback(CALLBACK_GREET, function(npc, creature)
	return Kilmaresh.Regalia.greet(npcHandler, creature, LINES.greet, LINES.greetRider)
end)
-- (one line, as text: a farewell given as a table is never said, lesson L64)
npcHandler:setMessage(MESSAGE_FAREWELL, LINES.farewell[1])
npcHandler:setMessage(MESSAGE_WALKAWAY, "Well, bye then.")

npcHandler:setCallback(CALLBACK_SET_INTERACTION, onAddFocus)
npcHandler:setCallback(CALLBACK_REMOVE_INTERACTION, onReleaseFocus)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
