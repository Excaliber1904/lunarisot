-- LunarisOT (P0-F, quest lane 2, 2026-10-08): Taya, a cleric near the small temple of the Nykri Delta (TibiaWiki
-- "Taya": 33815,31464,7; implemented 12.70), who would become an oracle: the Kilmaresh Quest's Aspiring Oracle
-- (lib/quests/kilmaresh_oracle.lua, truth sheet deploy/quests/truth/kilmaresh-quest.md). OTServBR had no Taya. Her
-- greeting, the mission's lines, her farewell and her sounds are CipSoft's (KilmareshLines.taya: TibiaWiki BR's
-- transcripts, the spoiler's, her page). Her look: TibiaWiki's sprite matched pixel by pixel on the client's own
-- sprites (tools/npc-audit outfitserver: every frame exact; outfit 1199, the Issavi NPCs' id, as Narsai's and Kallimae's).
local internalNpcName = "Taya"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}
local LINES = KilmareshLines.taya

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 1199,
	lookHead = 114,
	lookBody = 0,
	lookLegs = 68,
	lookFeet = 79,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
}

npcConfig.voices = {
	interval = 15000,
	chance = 50,
}
for _, text in ipairs(LINES.voices) do
	npcConfig.voices[#npcConfig.voices + 1] = { text = text }
end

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
	if not player then
		return false
	end

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	Kilmaresh.Oracle.tayaSay(npcHandler, npc, creature, player, message)
	return true
end

-- (single lines, as text: a farewell given as a table is never said, lesson L64)
npcHandler:setMessage(MESSAGE_GREET, LINES.greet[1])
-- (a gryphon rider is greeted otherwise: the spoiler; lib/quests/kilmaresh_regalia.lua)
npcHandler:setCallback(CALLBACK_GREET, function(npc, creature)
	return Kilmaresh.Regalia.greet(npcHandler, creature, LINES.greet[1], LINES.greetRider[1])
end)
npcHandler:setMessage(MESSAGE_FAREWELL, LINES.farewell[1])
-- (no source gives her words when a player walks away: her farewell, ours)
npcHandler:setMessage(MESSAGE_WALKAWAY, LINES.farewell[1])
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
