local internalNpcName = "Demonguard"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 131,
	lookHead = 97,
	lookBody = 94,
	lookLegs = 94,
	lookFeet = 94,
	lookAddons = 3,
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

-- TibiaOT (N3): TibiaWiki: "He will burn you when you try to talk to him, resulting in a loss of 10 hp per turn" (no
-- line of his is known). Greeting him burns the player (10 damage a second, 10 times) and he never talks. Before, he
-- greeted like a town guard and only punished a one-word swear.
local burn = TownGuard.burn(10)
keywordHandler:addKeyword({
	callback = function(_, message)
		return FocusModule.messageMatcher(FOCUS_GREETWORDS, message)
	end,
}, function(npc, creature)
	local player = Player(creature)
	if player then
		player:getPosition():sendMagicEffect(CONST_ME_HITBYFIRE)
		player:addCondition(burn)
	end
	return true
end)

npcHandler:addModule(FocusModule:new(), npcConfig.name, false, false, false)
-- npcType registering the npcConfig table
npcType:register(npcConfig)
