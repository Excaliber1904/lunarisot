local internalNpcName = "Humnog, the guard"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 70,
	lookHead = 20,
	lookBody = 30,
	lookLegs = 40,
	lookFeet = 50,
	lookAddons = 0,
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

-- TibiaOT (N3): Emperor Kruzak's guards (CipSoft transcripts): a plain "hi" near the emperor is scolded, the emperor's
-- title greeting ("hail / hello / salutations emperor") is answered, and swearing while talking to the emperor gets
-- "How dare you!" (custom_modules.lua: RoyalGreeting, RoyalGuard; no effect of it is recorded, so none is added)
keywordHandler:addRoyalRudeKeyword("emperor", "MIND YOUR MANNERS, FOREIGNER! To address the emperor greet with his title!", npcHandler)
RoyalGuard.listen(npcHandler, "How dare you!")
keywordHandler:addRoyalGreetKeyword("emperor", { npcHandler = npcHandler, text = "HAIL TO THE EMPEROR!" })
npcHandler:setMessage(MESSAGE_FAREWELL, "LONG LIVE THE EMPEROR!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "LONG LIVE THE EMPEROR!")
-- FocusModule adds no farewell words when its greeting words are off, so "bye"/"farewell" are added here
keywordHandler:addFarewellKeyword({ "bye" }, { npcHandler = npcHandler, text = "LONG LIVE THE EMPEROR!" })
keywordHandler:addFarewellKeyword({ "farewell" }, { npcHandler = npcHandler, text = "LONG LIVE THE EMPEROR!" })

npcHandler:addModule(FocusModule:new(), npcConfig.name, false, false, false)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
