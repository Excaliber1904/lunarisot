local internalNpcName = "Peremin"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 19/86/86/76, addons 0)
npcConfig.outfit = {
	lookType = 128,
	lookHead = 38,
	lookBody = 104,
	lookLegs = 104,
	lookFeet = 57,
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
keywordHandler:addKeyword({ "vehicle" }, StdModule.say, { npcHandler = npcHandler, text = { "So, you are looking for some kind of vehicle to ease travelling around these parts? Well then ...", "One of the teams I was in, recently conducted some experiments concerning some kind of glider. We were tasked with the actual flight of the thing. ...", "However, we could never quite get that thing to do what we asked it to. Still, a revolutionary thing - incredible, really. It was glooth powered but don't get your hopes up just yet. ...", "The only thing left from this project, are {blueprints}. We never got it to actually lift off. I know of some guy who claimed to have found a way - but that one is not working with us anymore. ...", "If I remember correctly, his name was professor Pierre Zeronex. But beware, that guy can be... dangerous. ...", "And even in case you find those plans, there are a lot of other factors and requirements to count in as well: ...", "We are constantly raided by bandits, we need a certain amount of clean glooth, you would need a way to constantly 'power' the glooth its running on and there is the 'secret ingredient' from that weird Zeronex." } })
keywordHandler:addKeyword({ "blueprint" }, StdModule.say, { npcHandler = npcHandler, text = "We usually draw blueprints before building anything. They also serve as documentation as well as base for prototypes, we also revise them often." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I work here. Doin' the stuff that I'm ordered to." })

npcHandler:setMessage(MESSAGE_GREET, "Hi there. I hope I can help you, I really do. Did you know that we worked on some revolutionary {vehicles} here? No? Oh well.")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
