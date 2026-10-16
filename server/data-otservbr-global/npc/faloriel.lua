local internalNpcName = "Faloriel"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 113/100/29/97, addons 0)
npcConfig.outfit = {
	lookType = 159,
	lookHead = 113,
	lookBody = 63,
	lookLegs = 29,
	lookFeet = 97,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "banker",
}
npcConfig.speechBubble = SPEECHBUBBLE_BANKER

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Health potions! Mana potions! Buy them here!" },
	{ text = "All kinds of potions available here!" },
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

-- LunarisOT (P0-F, 2026-10-08): Fafnar's Wrath (lib/quests/kilmaresh_fafnar.lua): the flask of hallucinogen for 1000
-- gold, as many as wanted while the memories are sought (TibiaWiki: "You can buy multiple Flasks of Hallucinogen, and give
-- them to players that have already completed the mission"), until the Empress's favour. His lines are CipSoft's
-- (KilmareshLines.faloriel, TibiaWiki BR's transcript); "hallucinogen" asks too (TibiaWiki: "by asking for it
-- specifically"). The flask goes into the bags first and the gold is taken after it, both or neither (a full bag lost the
-- gold before); OTServBR's "regarding a ring" answer was its own and is gone.
local F = Kilmaresh.Fafnar
local LINES = KilmareshLines.faloriel
local TOPIC_FLASK = 1

-- the flask for its price, both or neither; false after the reason was given
local function sellFlask(npc, creature, player)
	if player:getMoney() + player:getBankBalance() < F.FLASK_PRICE then
		npcHandler:say(npcHandler:getMessage(MESSAGE_NEEDMONEY), npc, creature)
		return false
	end
	local flask = Game.createItem(F.ITEM.FLASK, 1)
	local ret = flask and player:addItemEx(flask, false) or RETURNVALUE_NOTPOSSIBLE
	if ret ~= RETURNVALUE_NOERROR then
		player:sendCancelMessage(ret)
		return false
	end
	-- the engine's own payment (the bags' coins first, then the bank), with its result (Player.removeMoneyBank ignored it until the Lua fixes chat, 2026-10-16)
	if not player:removeMoney(F.FLASK_PRICE, 0, true) then
		flask:remove()
		npcHandler:say(npcHandler:getMessage(MESSAGE_NEEDMONEY), npc, creature)
		return false
	end
	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	-- from the Librarian's word until the Empress's favour (a shard lost after Eshaya's audience is fetched again)
	local seeking = player:getStorageValue(F.S.Memories) >= 1 and player:getStorageValue(F.S.Memories) <= 5
	if MsgContains(message, "ring") or MsgContains(message, "hallucinogen") then
		if seeking then
			npcHandler:say(LINES.offer, npc, creature)
			npcHandler:setTopic(playerId, TOPIC_FLASK)
		end
	elseif npcHandler:getTopic(playerId) == TOPIC_FLASK then
		npcHandler:setTopic(playerId, 0)
		if MsgContains(message, "yes") and seeking and sellFlask(npc, creature, player) then
			npcHandler:say(LINES.sold, npc, creature)
		end
	end

	return true
end

npcHandler:setMessage(MESSAGE_GREET, LINES.greet)
npcHandler:setMessage(MESSAGE_WALKAWAY, "Well, bye then.")

npcHandler:setCallback(CALLBACK_SET_INTERACTION, onAddFocus)
npcHandler:setCallback(CALLBACK_REMOVE_INTERACTION, onReleaseFocus)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {
	{ itemName = "empty potion flask", clientId = 283, sell = 5 },
	{ itemName = "empty potion flask", clientId = 284, sell = 5 },
	{ itemName = "empty potion flask", clientId = 285, sell = 5 },
	{ itemName = "great health potion", clientId = 239, buy = 225 },
	{ itemName = "great mana potion", clientId = 238, buy = 158 },
	{ itemName = "great spirit potion", clientId = 7642, buy = 254 },
	{ itemName = "health potion", clientId = 266, buy = 50 },
	{ itemName = "mana potion", clientId = 268, buy = 56 },
	{ itemName = "strong health potion", clientId = 236, buy = 115 },
	{ itemName = "strong mana potion", clientId = 237, buy = 108 },
	{ itemName = "supreme health potion", clientId = 23375, buy = 650 },
	{ itemName = "ultimate health potion", clientId = 7643, buy = 379 },
	{ itemName = "ultimate mana potion", clientId = 23373, buy = 488 },
	{ itemName = "ultimate spirit potion", clientId = 23374, buy = 488 },
	{ itemName = "vial", clientId = 2874, sell = 5 },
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

npcType:register(npcConfig)
