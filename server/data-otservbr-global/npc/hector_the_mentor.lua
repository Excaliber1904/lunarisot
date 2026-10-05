-- TibiaOT: Hector the Mentor (Thais Peninsula, real Tibia 13.32). Canary's datapack never had him.
-- Dialogue: TibiaWiki transcript. Trades and prices: the 15.11 client's own NPC data (CipSoft); the
-- vocation limits on what he buys: TibiaWiki. Spells: TibiaWiki BR, at the prices the other teachers use.
-- His quest, Ravenous Madness (LunarisOT, 2026-10): data-otservbr-global/lib/quests/ravenous_madness.lua.
local internalNpcName = "Hector the Mentor"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 0/3/20/3, addons 0)
npcConfig.outfit = {
	lookType = 130,
	lookHead = 0,
	lookBody = 2,
	lookLegs = 20,
	lookFeet = 57,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

-- his sound (TibiaWiki)
npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Be careful out there!" },
}

local shopItems = {
	{ itemName = "antidote potion", clientId = 7644, buy = 50 },
	{ itemName = "arrow", clientId = 3447, buy = 3 },
	{ itemName = "axe", clientId = 3274, sell = 7 },
	{ itemName = "bolt", clientId = 3446, buy = 4 },
	{ itemName = "bone club", clientId = 3337, sell = 5 },
	{ itemName = "bow", clientId = 3350, sell = 100 },
	{ itemName = "brass armor", clientId = 3359, sell = 150 },
	{ itemName = "brass legs", clientId = 3372, sell = 49 },
	{ itemName = "bunch of troll hair", clientId = 9689, sell = 30 },
	{ itemName = "chain helmet", clientId = 3352, sell = 17 },
	{ itemName = "cheese", clientId = 3607, buy = 5, sell = 2 },
	{ itemName = "convince creature rune", clientId = 3177, buy = 80 },
	{ itemName = "cookie", clientId = 3598, buy = 2, sell = 1 },
	{ itemName = "crossbow", clientId = 3349, sell = 100 },
	{ itemName = "cure poison rune", clientId = 3153, buy = 65 },
	{ itemName = "destroy field rune", clientId = 3148, buy = 15 },
	{ itemName = "doublet", clientId = 3379, sell = 3 },
	{ itemName = "empty potion flask", clientId = 285, sell = 5 },
	{ itemName = "energy field rune", clientId = 3164, buy = 38 },
	{ itemName = "fire field rune", clientId = 3188, buy = 28 },
	{ itemName = "fishing rod", clientId = 3483, buy = 150, sell = 30 },
	{ itemName = "ham", clientId = 3582, buy = 8, sell = 4 },
	{ itemName = "hand axe", clientId = 3268, sell = 4 },
	{ itemName = "hatchet", clientId = 3276, sell = 25 },
	{ itemName = "health potion", clientId = 266, buy = 50 },
	{ itemName = "intense healing rune", clientId = 3152, buy = 95 },
	{ itemName = "jagged sword", clientId = 7774, sell = 100 },
	{ itemName = "leather armor", clientId = 3361, sell = 12 },
	{ itemName = "leather boots", clientId = 3552, sell = 2 },
	{ itemName = "leather helmet", clientId = 3355, sell = 4 },
	{ itemName = "leather legs", clientId = 3559, sell = 2 },
	{ itemName = "light magic missile rune", clientId = 3174, buy = 4 },
	{ itemName = "longsword", clientId = 3285, sell = 51 },
	{ itemName = "mace", clientId = 3286, sell = 30 },
	{ itemName = "mage hat", clientId = 7992, sell = 25 },
	{ itemName = "magician's robe", clientId = 7991, sell = 150 },
	{ itemName = "mana potion", clientId = 268, buy = 56 },
	{ itemName = "meat", clientId = 3577, buy = 5, sell = 2 },
	{ itemName = "pick", clientId = 3456, buy = 50, sell = 15 },
	{ itemName = "poison field rune", clientId = 3172, buy = 21 },
	{ itemName = "protection amulet", clientId = 3084, sell = 100 },
	{ itemName = "quiver", clientId = 35562, buy = 400, sell = 100 },
	{ itemName = "ranger legs", clientId = 8095, sell = 36 },
	{ itemName = "ranger's cloak", clientId = 3571, sell = 150 },
	{ itemName = "rapier", clientId = 3272, sell = 5 },
	{ itemName = "rope", clientId = 3003, buy = 50, sell = 15 },
	{ itemName = "short sword", clientId = 3294, sell = 10 },
	{ itemName = "shovel", clientId = 3457, buy = 50, sell = 8 },
	{ itemName = "small health potion", clientId = 7876, buy = 20 },
	{ itemName = "snakebite rod", clientId = 3066, sell = 100 },
	{ itemName = "soldier helmet", clientId = 3375, sell = 16 },
	{ itemName = "spear", clientId = 3277, sell = 3 },
	{ itemName = "spellbook", clientId = 3059, sell = 30 },
	{ itemName = "steel shield", clientId = 3409, sell = 30 },
	{ itemName = "studded armor", clientId = 3378, sell = 25 },
	{ itemName = "studded club", clientId = 3336, sell = 10 },
	{ itemName = "studded helmet", clientId = 3376, sell = 20 },
	{ itemName = "studded shield", clientId = 3426, sell = 16 },
	{ itemName = "torch", clientId = 2920, buy = 2 },
	{ itemName = "wand of vortex", clientId = 3074, sell = 100 },
	{ itemName = "wolf paw", clientId = 5897, sell = 70 },
	{ itemName = "wolf tooth chain", clientId = 3012, sell = 100 },
	{ itemName = "wooden shield", clientId = 3412, sell = 5 },
	{ itemName = "worm", clientId = 3492, buy = 1, sell = 1 },
}
npcConfig.shop = shopItems

-- He buys this starting equipment only from its own vocation (base vocation ids: 1 sorcerer, 2 druid, 3 paladin, 4 knight)
local sellVocations = {
	[3350] = { 3 }, -- bow
	[3349] = { 3 }, -- crossbow
	[35562] = { 3 }, -- quiver
	[8095] = { 3 }, -- ranger legs
	[3571] = { 3 }, -- ranger's cloak
	[3359] = { 4 }, -- brass armor
	[3372] = { 4 }, -- brass legs
	[3268] = { 4 }, -- hand axe
	[7774] = { 4 }, -- jagged sword
	[3375] = { 4 }, -- soldier helmet
	[7992] = { 1, 2 }, -- mage hat
	[7991] = { 1, 2 }, -- magician's robe
	[3059] = { 1, 2 }, -- spellbook
	[3066] = { 2 }, -- snakebite rod
	[3409] = { 3, 4 }, -- steel shield
	[3074] = { 1 }, -- wand of vortex
}

-- The trade window for this player: everything he sells, and only what he buys from the player's vocation
local function getShopFor(player)
	local vocation = player:getVocation():getBaseId()
	local items = {}
	for _, entry in ipairs(shopItems) do
		local vocations = sellVocations[entry.clientId]
		if not vocations or table.contains(vocations, vocation) then
			items[#items + 1] = entry
		elseif entry.buy then
			items[#items + 1] = { itemName = entry.itemName, clientId = entry.clientId, buy = entry.buy }
		end
	end
	return items
end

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

-- Bank (as Naji in Thais)
local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	-- Ravenous Madness: "mission"/"quest" and the answers to his question
	if RavenousMadness.onHector(npc, creature, message, npcHandler) then
		return true
	end

	npc:parseBank(message, npc, creature, npcHandler)
	npc:parseGuildBank(message, npc, creature, playerId, npcHandler)
	npc:parseBankMessages(message, npc, creature, npcHandler)
	return true
end

-- While the bank waits for an answer (amount, name, yes/no) and for "transfer ... to <name>", the bank reads the
-- message first: a recipient called e.g. "Lightbane" would otherwise start the Light spell offer. The bank uses topics
-- 1-22 and 122-128; Ravenous Madness' question (topic 200) takes the normal way to the quest.
npcHandler:setCallback(CALLBACK_ON_SAY, function(npc, creature, msgtype, message)
	if msgtype ~= TALKTYPE_PRIVATE_PN or not npcHandler:checkInteraction(npc, creature) or not npcHandler:isInRange(npc, creature) then
		return true
	end
	-- Ravenous Madness: his question must be answered right away
	RavenousMadness.dropQuestion(npcHandler, creature, message, RavenousMadness.TOPIC_OFFER)
	if MsgContains(message, "bye") or MsgContains(message, "farewell") then
		return true
	end
	local playerId = creature:getId()
	local topic = npcHandler:getTopic(playerId) or 0
	if (topic == 0 or topic >= RavenousMadness.TOPIC_OFFER) and not MsgContains(message, "transfer") then
		return true
	end
	creatureSayCallback(npc, creature, msgtype, message)
	npcHandler:setTalkStart(playerId, os.time())
	return false
end)

npcHandler:setCallback(CALLBACK_ON_TRADE_REQUEST, function(npc, creature, message)
	local player = Player(creature)
	npc:openShopWindowTable(player, getShopFor(player))
	npcHandler:say(npcHandler:getMessage(MESSAGE_SENDTRADE), npc, player)
	return false
end)

-- Spells. Names that contain another keyword ("light healing": "light", "heal") come before it.
local spells = {
	{ name = "apprentice's strike", price = 0, vocations = { 1, 2 } },
	{ name = "lesser ethereal spear", price = 0, vocations = { 3 } },
	{ name = "lesser front sweep", price = 0, vocations = { 4 } },
	{ name = "wound cleansing", price = 0, vocations = { 4 } },
	{ name = "light healing", price = 0, vocations = { 1, 2 } },
	{ name = "intense healing", price = 350, vocations = { 1, 2, 3 } },
	{ name = "heal friend", price = 800, vocations = { 2 } },
	{ name = "conjure arrow", price = 450, vocations = { 3 } },
	{ name = "brutal strike", price = 1000, vocations = { 4 } },
	{ name = "death strike", price = 800, vocations = { 1 } },
	{ name = "energy strike", price = 800, vocations = { 1, 2 } },
	{ name = "flame strike", price = 800, vocations = { 1, 2 } },
	{ name = "ice strike", price = 800, vocations = { 1, 2 } },
	{ name = "terra strike", price = 800, vocations = { 1, 2 } },
	{ name = "physical strike", price = 800, vocations = { 2 } },
	{ name = "fire wave", price = 850, vocations = { 1 } },
	{ name = "ice wave", price = 850, vocations = { 2 } },
	{ name = "cure poison", price = 150, vocations = { 1, 2, 3, 4 } },
	{ name = "magic rope", price = 200, vocations = { 1, 2, 3, 4 } },
	{ name = "light", price = 0, vocations = { 1, 2, 3, 4 } },
}

for _, spell in ipairs(spells) do
	local vocations = spell.vocations
	local cost = spell.price == 0 and "for free" or string.format("for %d gold", spell.price)
	local node = keywordHandler:addKeyword({ spell.name }, StdModule.say, {
		npcHandler = npcHandler,
		onlyFocus = true,
		text = string.format("Would you like to learn {%s} magic spell %s?", spell.name, cost),
	}, function(player)
		return table.contains(vocations, player:getVocation():getBaseId())
	end)
	node:addChildKeyword({ "yes" }, StdModule.learnSpell, { npcHandler = npcHandler, premium = false, spellName = spell.name, price = spell.price })
	node:addChildKeyword({ "" }, StdModule.say, { npcHandler = npcHandler, text = "Maybe next time.", reset = true })
	keywordHandler:addKeyword({ spell.name }, StdModule.say, { npcHandler = npcHandler, onlyFocus = true, text = "Sorry, I can't teach you this spell." })
end

local spellLists = {
	[1] = "{Apprentice's Strike}, {Cure Poison}, {Death Strike}, {Energy Strike}, {Fire Wave}, {Flame Strike}, {Ice Strike}, {Intense Healing}, {Light}, {Light Healing}, {Magic Rope} and {Terra Strike}",
	[2] = "{Apprentice's Strike}, {Cure Poison}, {Energy Strike}, {Flame Strike}, {Heal Friend}, {Ice Strike}, {Ice Wave}, {Intense Healing}, {Light}, {Light Healing}, {Magic Rope}, {Physical Strike} and {Terra Strike}",
	[3] = "{Conjure Arrow}, {Cure Poison}, {Intense Healing}, {Lesser Ethereal Spear}, {Light} and {Magic Rope}",
	[4] = "{Brutal Strike}, {Cure Poison}, {Lesser Front Sweep}, {Light}, {Magic Rope} and {Wound Cleansing}",
}
for vocation, list in pairs(spellLists) do
	keywordHandler:addKeyword({ "spell" }, StdModule.say, { npcHandler = npcHandler, text = "I can teach you these spells: " .. list .. "." }, function(player)
		return player:getVocation():getBaseId() == vocation
	end)
end
keywordHandler:addKeyword({ "spell" }, StdModule.say, { npcHandler = npcHandler, text = "I have no spells for your vocation." })

-- Healing: any harmful condition, and health up to 65
local harmfulConditions = {
	CONDITION_POISON,
	CONDITION_FIRE,
	CONDITION_ENERGY,
	CONDITION_PARALYZE,
	CONDITION_DRUNK,
	CONDITION_DROWN,
	CONDITION_FREEZING,
	CONDITION_DAZZLED,
	CONDITION_CURSED,
	CONDITION_BLEEDING,
}

keywordHandler:addKeyword({ "heal" }, StdModule.say, { npcHandler = npcHandler, text = "You are looking really bad. Let me heal your wounds." }, function(player)
	if player:getHealth() < 65 then
		return true
	end
	for _, condition in ipairs(harmfulConditions) do
		if player:getCondition(condition) then
			return true
		end
	end
	return false
end, function(player)
	local health = player:getHealth()
	if health < 65 then
		player:addHealth(65 - health)
	end
	for _, condition in ipairs(harmfulConditions) do
		player:removeCondition(condition)
	end
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
end)
keywordHandler:addKeyword({ "heal" }, StdModule.say, { npcHandler = npcHandler, text = "You aren't looking really bad. Eat some food to regain strength." })

-- Talk (TibiaWiki transcript)
keywordHandler:addKeyword({ "started" }, StdModule.say, { npcHandler = npcHandler, text = RavenousMadness.LINES.STARTED })
keywordHandler:addKeyword({ "services" }, StdModule.say, { npcHandler = npcHandler, text = "I offer what equipment is left from my fellow students for {trade} as well as {banking} services, teach {spells} and provide {healing}." })
-- the bank's own texts answer "bank" (whole word only), so "banking" gets the same answer here
keywordHandler:addKeyword({ "banking" }, StdModule.say, { npcHandler = npcHandler, text = "We can {change} money for you. You can also access your {bank account}." })
keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "My name is Hector, pleased to meet you, traveller!" })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I am a philosopher from Thais, working both for king Tibianus as an advisor as well as mentoring new students of the Edron Academy. Which is also part of the reason why I'm here now." })
keywordHandler:addKeyword({ "time" }, StdModule.say, { npcHandler = npcHandler, text = "It should be exactly |TIME| by now." })
keywordHandler:addKeyword({ "thais" }, StdModule.say, { npcHandler = npcHandler, text = "Thais is the commercial and cultural centre of Tibia. There's a lot to see and do." })
keywordHandler:addKeyword({ "edron" }, StdModule.say, { npcHandler = npcHandler, text = "I've been teaching and lecturing at Edron's academy for decades. It's an honourable faculty with many bright and talented individuals such as my dear friend and colleague {Spectulus}." })
keywordHandler:addKeyword({ "spectulus" }, StdModule.say, { npcHandler = npcHandler, text = "A dear friend of mine who I have worked with many an hour on countless projects and experiments. He's quite the character, always busy but will grow on you over time." })
keywordHandler:addKeyword({ "tibianus" }, StdModule.say, { npcHandler = npcHandler, text = "King Tibianus is the righteous and wise ruler I have the honour of working as an advisor for." })
keywordHandler:addKeyword({ "eclesius" }, StdModule.say, { npcHandler = npcHandler, text = "A troubled mind but he is kind at heart. He would lose his head if it wasn't firmly attached, however." })
keywordHandler:addKeyword({ "excalibug" }, StdModule.say, { npcHandler = npcHandler, text = "A tall tale, some warriors are quite obsessed with it." })
keywordHandler:addKeyword({ "temple" }, StdModule.say, { npcHandler = npcHandler, text = "I took my vows to help any adventurer in need, including {healing} and other {services}." })

npcHandler:setMessage(MESSAGE_GREET, RavenousMadness.LINES.GREETING)
npcHandler:setMessage(MESSAGE_FAREWELL, "Farewell, traveller and take care!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Farewell, traveller and take care!")
npcHandler:setMessage(MESSAGE_SENDTRADE, "Certainly, surely you can make some use of this for a small obolus.")
npcHandler:setCallback(CALLBACK_GREET, NpcBankGreetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
