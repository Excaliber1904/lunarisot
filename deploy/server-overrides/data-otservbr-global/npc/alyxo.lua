local internalNpcName = "Alyxo"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 330,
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

-- LunarisOT (P0-F, 2026-10-08): The Boards that Mean the World (lib/quests/kilmaresh_boards.lua, truth sheet
-- deploy/quests/truth/kilmaresh-quest.md). Her lines are CipSoft's (KilmareshLines.alyxo: TibiaWiki BR's transcripts of the
-- mission; CipSoft's transcript for her greeting, farewell, her answer before Fafnar's Wrath and her plain topics). The
-- mission's words are heard first, then her topics: the keyword handler would answer "fafnar" before "fafnar cultists"
-- reached the mission. OTServBR's lines, its greeting ("How could I help you?", another quest's template that also wrote
-- a key nothing reads) and its emblem at every "mission" and "yes" are gone. Not built here: the Royal Costume donation in
-- her transcript (the outfit's own batch, P1-E).
local B = Kilmaresh.Boards
local LINES = KilmareshLines.alyxo

-- her plain topics, in the transcript's order; true when one answered
local function topicSay(npc, creature, message)
	for _, topic in ipairs(LINES.topics) do
		for _, word in ipairs(topic.words) do
			if MsgContains(message, word) then
				-- (a single line goes as text, so its |TIME| becomes the game's time)
				npcHandler:say(#topic.lines == 1 and topic.lines[1] or topic.lines, npc, creature)
				return true
			end
		end
	end
	return false
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not player then
		return false
	end

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if not B.alyxoSay(npcHandler, npc, creature, player, message) then
		topicSay(npc, creature, message)
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, LINES.greet)
-- (a farewell given as a table is never said: the talk's end cancels its delayed lines; one line, as text)
npcHandler:setMessage(MESSAGE_FAREWELL, LINES.farewell[1])
npcHandler:setMessage(MESSAGE_WALKAWAY, "Well, bye then.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
