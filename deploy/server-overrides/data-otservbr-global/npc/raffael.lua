local internalNpcName = "Raffael"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks follow-up, all 8 frames on the client's own sprites; was outfit 140, 60/24/38/0, addons 0)
npcConfig.outfit = {
	lookType = 128,
	lookHead = 38,
	lookBody = 39,
	lookLegs = 96,
	lookFeet = 118,
	lookAddons = 3,
}

npcConfig.flags = {
	floorchange = false,
	profession = "banker",
}
npcConfig.speechBubble = SPEECHBUBBLE_BANKER

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Don't forget to deposit your money here in the Global Bank before you head out for adventure.", yell = false },
}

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
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	-- Parse bank
	npc:parseBank(message, npc, creature, npcHandler)
	-- Parse guild bank
	npc:parseGuildBank(message, npc, creature, playerId, npcHandler)
	-- Normal messages
	npc:parseBankMessages(message, npc, creature, npcHandler)
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Yes? What may I do for you, |PLAYERNAME|? Bank business, perhaps?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Have a nice day.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Have a nice day.")
npcHandler:setCallback(CALLBACK_GREET, NpcBankGreetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- Trade window: the real NPC's offers (CipSoft's data in the 15.11 client, tools/npc-shops.php)
npcConfig.shop = {
	{ itemName = "arrow", clientId = 3447, buy = 3 },
	{ itemName = "backpack", clientId = 2854, buy = 20 },
	{ itemName = "blue quiver", clientId = 35848, buy = 350 },
	{ itemName = "bow", clientId = 3350, buy = 350 },
	{ itemName = "brass armor", clientId = 3359, buy = 450 },
	{ itemName = "brass helmet", clientId = 3354, sell = 22 },
	{ itemName = "brass legs", clientId = 3372, buy = 195 },
	{ itemName = "brass shield", clientId = 3411, sell = 25 },
	{ itemName = "chain armor", clientId = 3358, buy = 200, sell = 40 },
	{ itemName = "copper shield", clientId = 3430, sell = 50 },
	{ itemName = "daramian mace", clientId = 3327, buy = 500 },
	{ itemName = "egg", clientId = 3606, buy = 2 },
	{ itemName = "empty potion flask", clientId = 285, sell = 5 },
	{ itemName = "fish", clientId = 3578, buy = 3 },
	{ itemName = "fishing rod", clientId = 3483, buy = 150 },
	{ itemName = "ham", clientId = 3582, buy = 8 },
	{ itemName = "health potion", clientId = 266, buy = 50 },
	{ itemName = "jagged sword", clientId = 7774, buy = 500 },
	{ itemName = "katana", clientId = 3300, sell = 35 },
	{ itemName = "leather armor", clientId = 3361, sell = 12 },
	{ itemName = "leather boots", clientId = 3552, buy = 10, sell = 2 },
	{ itemName = "leather helmet", clientId = 3355, sell = 4 },
	{ itemName = "leather legs", clientId = 3559, sell = 9 },
	{ itemName = "legion helmet", clientId = 3374, sell = 22 },
	{ itemName = "mace", clientId = 3286, sell = 30 },
	{ itemName = "mage hat", clientId = 7992, buy = 150 },
	{ itemName = "magician's robe", clientId = 7991, buy = 450 },
	{ itemName = "mana potion", clientId = 268, buy = 56 },
	{ itemName = "meat", clientId = 3577, buy = 5 },
	{ itemName = "orange", clientId = 3586, buy = 7 },
	{ itemName = "plate shield", clientId = 3410, buy = 125, sell = 40 },
	{ itemName = "quiver", clientId = 35562, buy = 350 },
	{ itemName = "ranger's cloak", clientId = 3571, buy = 450 },
	{ itemName = "red quiver", clientId = 35849, buy = 350 },
	{ itemName = "rope", clientId = 3003, buy = 50 },
	{ itemName = "sabre", clientId = 3273, sell = 12 },
	{ itemName = "scarf", clientId = 3572, buy = 15 },
	{ itemName = "short sword", clientId = 3294, sell = 10 },
	{ itemName = "shovel", clientId = 3457, buy = 50 },
	{ itemName = "snakebite rod", clientId = 3066, buy = 500 },
	{ itemName = "soldier helmet", clientId = 3375, buy = 200 },
	{ itemName = "spear", clientId = 3277, buy = 10, sell = 3 },
	{ itemName = "steel axe", clientId = 7773, buy = 500 },
	{ itemName = "steel shield", clientId = 3409, buy = 200 },
	{ itemName = "studded armor", clientId = 3378, sell = 20 },
	{ itemName = "studded club", clientId = 3336, sell = 10 },
	{ itemName = "studded legs", clientId = 3362, buy = 50, sell = 15 },
	{ itemName = "studded shield", clientId = 3426, sell = 16 },
	{ itemName = "sword", clientId = 3264, sell = 25 },
	{ itemName = "torch", clientId = 2920, buy = 2 },
	{ itemName = "viking shield", clientId = 3431, buy = 260 },
	{ itemName = "wand of vortex", clientId = 3074, buy = 500 },
	{ itemName = "wooden shield", clientId = 3412, sell = 3 },
	{ itemName = "worm", clientId = 3492, buy = 1 },
}
-- On buy npc shop message
npcType.onBuyItem = function(npc, player, itemId, subType, amount, ignore, inBackpacks, totalCost)
	npc:sellItem(player, itemId, amount, subType, 0, ignore, inBackpacks)
end
-- On sell npc shop message
npcType.onSellItem = function(npc, player, itemId, subtype, amount, ignore, name, totalCost)
	player:sendTextMessage(MESSAGE_TRADE, string.format("Sold %ix %s for %i gold.", amount, name, totalCost))
end
-- On check npc shop message (look item)
npcType.onCheckItem = function(npc, player, clientId, subType) end

-- npcType registering the npcConfig table
npcType:register(npcConfig)
