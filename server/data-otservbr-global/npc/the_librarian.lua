local internalNpcName = "The Librarian"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 1065,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "I really have to find this scroll. Where did I put it?" },
	{ text = "Too much dust here. I should tidy up on occasion." },
	{ text = "Someone opened the Grimoire of Flames without permission. Egregious!" },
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

-- LunarisOT (P0-F, 2026-10-08): Fafnar's Wrath (lib/quests/kilmaresh_fafnar.lua): how to see the memories in the ring.
-- His lines are CipSoft's (KilmareshLines.librarian: TibiaWiki BR's transcript; CipSoft's own "A Ring of Secret Thoughts
-- is a powerful artefact." when the ring is not the player's business yet, for "ring / secret thoughts / shard /
-- memory"). Ours: he repeats his instructions while the memories are sought.
local F = Kilmaresh.Fafnar
local LINES = KilmareshLines.librarian

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not player then
		return false
	end

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if MsgContains(message, "ring") or MsgContains(message, "secret thoughts") or MsgContains(message, "shard") or MsgContains(message, "memory") then
		local moe = player:getStorageValue(F.S.Moe)
		if moe == 5 then
			player:setStorageValue(F.S.Moe, 6)
			if player:getStorageValue(F.S.Memories) < 1 then
				player:setStorageValue(F.S.Memories, 1)
			end
			if player:getStorageValue(F.S.Shards) < 0 then
				player:setStorageValue(F.S.Shards, 0)
			end
			F.logUpdated(player)
			npcHandler:say(LINES.ring, npc, creature)
		elseif moe == 6 and player:getStorageValue(F.S.Memories) < 4 then
			npcHandler:say(LINES.ring, npc, creature)
		else
			npcHandler:say(LINES.artefact, npc, creature)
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
	{ itemName = "Inkwell black", clientId = 28568, sell = 720 },
	{ itemName = "black book", clientId = 2838, buy = 20 },
	{ itemName = "blue book", clientId = 2844, sell = 40 },
	{ itemName = "book", clientId = 2840, buy = 30 },
	{ itemName = "book", clientId = 2841, buy = 30 },
	{ itemName = "book", clientId = 2845, buy = 30 },
	{ itemName = "book", clientId = 2846, sell = 30 },
	{ itemName = "book", clientId = 2847, buy = 30 },
	{ itemName = "book page", clientId = 28569, sell = 640 },
	{ itemName = "brown book", clientId = 2837, buy = 20 },
	{ itemName = "bunch of reed", clientId = 30975, sell = 25 },
	{ itemName = "document", clientId = 2834, buy = 20 },
	{ itemName = "gemmed book", clientId = 2842, sell = 150 },
	{ itemName = "glowing rune", clientId = 28570, sell = 350 },
	{ itemName = "greeting card", clientId = 6386, buy = 40 },
	{ itemName = "grey small book", clientId = 2839, buy = 20 },
	{ itemName = "inkwell", clientId = 3509, buy = 20, sell = 9 }, -- TibiaWiki; 15 was more than other NPCs sell it for (10)
	{ itemName = "orange book", clientId = 2843, sell = 60 },
	{ itemName = "parchment", clientId = 2835, buy = 15 },
	{ itemName = "parchment", clientId = 2814, buy = 15, sell = 6 },
	{ itemName = "quill", clientId = 28567, sell = 1100 },
	{ itemName = "scroll", clientId = 2815, buy = 10 },
	{ itemName = "silken bookmark", clientId = 28566, sell = 1300 },
	{ itemName = "valentine's card", clientId = 6538, buy = 40 },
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
