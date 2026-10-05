local internalNpcName = "Eathar"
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
keywordHandler:addKeyword({ "danger" }, StdModule.say, { npcHandler = npcHandler, text = { "It seems our plant causes the some local wildlife of the underground to go mad for some odd reason. We have no idea what's happening but the attacks of the beasts are undeniable. ...", "The worst part is, that even creatures formerly unknown in this area, {burrow} their way to the plant. And some of this creatures are {HUGE}, I tell you" } })
keywordHandler:addKeyword({ "huge" }, StdModule.say, { npcHandler = npcHandler, text = { "The worst attacker is the occasional tremor worm as we have called them. They are enormous solitary beasts whose presence alone causes enough damage to threaten the stability of the plant. ...", "Their digging and moving underground send tremors to the delicate machines in the plant and they often destroy parts of our cooling system. ...", "This will sooner or later cause our systems to malfunction and some of them even to explode. ...", "Causing massive damage to the plant. The only way to stop them, is to kill them before they caused too much damage to our systems." } })
keywordHandler:addKeyword({ "burrow" }, StdModule.say, { npcHandler = npcHandler, text = "The whole area in undermined by a web of old and new tunnels. When such a tunnel opens, the best thing is to destroy it quickly, to keep it from allowing more and more creatures entrance." })

npcHandler:setMessage(MESSAGE_GREET, "Greetings, I advise you to stay inside the plant unless you feel prepared to face the {danger} outside!")

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
