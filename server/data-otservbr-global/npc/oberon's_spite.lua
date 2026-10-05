local internalNpcName = "Oberon's Spite"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks follow-up: TibiaWiki's picture is its name only, an invisible NPC players answer in the Oberon fight; was item look 11212)
npcConfig.outfit = {
	lookType = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

-- npcType registering the npcConfig table
npcType:register(npcConfig)
