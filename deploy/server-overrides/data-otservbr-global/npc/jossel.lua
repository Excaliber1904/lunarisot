local internalNpcName = "Jossel"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 104/104/104/104, addons 0)
npcConfig.outfit = {
	lookType = 131,
	lookHead = 66,
	lookBody = 66,
	lookLegs = 66,
	lookFeet = 66,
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

-- Dialogue from TibiaWiki's transcript (TibiaOT, NPC plan N2)
keywordHandler:addKeyword({ "danger" }, StdModule.say, { npcHandler = npcHandler, text = "The minotaurs try to breach our defences. They employ several dirty {tricks} to do so, but the greatest threat comes from their {wallbreaker}." })
keywordHandler:addKeyword({ "tricks" }, StdModule.say, { npcHandler = npcHandler, text = { "They use mystic totems to heal their warriors. Unless the totems are destroyed, it is hard to finish their soldiers, so focus on the totems first. ...", "Then there are the minotaurs that they pumped full with some {potions} that they create with stolen glooth." } })
keywordHandler:addKeyword({ "potion" }, StdModule.say, { npcHandler = npcHandler, text = { "In their glooth empowered state, they are next to unstoppable. Luckily we learned from previous attacks and our scientists installed several glooth extractors on the field. ...", "When you manage to lure one of the powered miotaurs over an extractor, it will nullify the glooth efect and the beast should become easy to handle." } })
keywordHandler:addKeyword({ "wallbreaker" }, StdModule.say, { npcHandler = npcHandler, text = { "The wallbreakers are beasts that they have bred as living siege weapons. How they manage to do that is an enigma to us but it seems at least they have only a very limited number of them at disposal and they don't get along too well with each other. ...", "So in each of their attacks they will also employ one wallbreaker. Wallbreakers are slow and single minded bound to reach our plant. If they reach it, they'll breach it and this will result in an explosion. ...", "The wallbreakers have to be stopped at any cost before they reach the plant!" } })

npcHandler:setMessage(MESSAGE_GREET, "Greetings, I advise you to stay inside the plant unless you feel prepared to face the {danger} outside!")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
