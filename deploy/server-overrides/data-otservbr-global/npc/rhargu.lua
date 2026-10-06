-- LunarisOT (2026-10-02): Rhargu, the werehyaenas' leader in her cave in the Hyaena Lairs (the 15.11 client's place),
-- An Ancient Feud (data-otservbr-global/lib/quests/ancient_feud.lua, deploy/LION-SANCTUM-DESIGN.md). CipSoft's file
-- for her is empty: TibiaWiki's transcripts (EN: "curse"; BR: "undead" and her greeting "Grr. Intruder!"). She asks
-- for food once Domizian knows about the pact and gives the empty cask (Quest Log "Rhargu's Demand"); with all the
-- food she gives the torch and the goblin zombie cask. "lost cask" repeats the part of her demand that hands over the
-- cask (D-AF3); "lost torch" and her answer to "yes" without all the food are ours (D-AF3).
local internalNpcName = "Rhargu"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- a werehyaena, as on TibiaWiki's picture (D-AF7)
-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 57/82/1/82, addons 0)
npcConfig.outfit = {
	lookType = 1300,
	lookHead = 38,
	lookBody = 96,
	lookLegs = 100,
	lookFeet = 2,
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

local AF = AncientFeud
local STAGE = AF.STAGE
local DEMAND = AF.STORAGE.RhargusDemand

local DEMAND_TEXT = {
	"None of your business, the undead! On the other hand .. they haven't done so much for us. Gave us some talismans for our shamans. But no food! I asked for it. They never brought it. ...",
	"If you bring me the food I wish for, I could end this. Or tell you how to end it. But you have to bring me a boar haunch, those are so tasty! And a hard-boiled hydra egg. Always wanted to try one. ...",
	"Also, take this cask and fill it with salted cave rats. My favourite snack! At last, bring me five lion manes. Want to decorate my cave with them, grhrr. And make sure you can take this cask.",
}
local ASK = "Do you have my food?"
local THANKS = {
	"Give me! And take this. A special torch, made of sandalwood. Burn down the bone shrine at the dragon skeleton with this torch. That will destroy the connection with the undead. ...",
	"And I have a little reward for you. Take this cask. It's funny but smelly. You can have it.",
}
local NOT_ALL = "Grr. That's not all my food!" -- ours (D-AF3)
local NEW_TORCH = "Grr. Here, another torch." -- ours (D-AF3)

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	local demand = player:getStorageValue(DEMAND)

	-- LunarisOT (2026-10-05): The Almanac of the Dark Orders, "dead" and "lich" (lib/quests/almanac.lua; her own
	-- "undead" is another word)
	if Almanac and Almanac.onRhargu(npcHandler, npc, creature, message) then
		return true
	end

	-- (a reward the player cannot carry lands at the player's feet: Player:addItem)
	if MsgContains(message, "lost cask") then
		if demand == 1 and not AF.hasCask(player) then
			player:addItem(AF.ITEM.EMPTY_CASK, 1)
			npcHandler:say(DEMAND_TEXT[3], npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "lost torch") then
		if demand >= 2 and player:getItemCount(AF.ITEM.TORCH) == 0 then
			player:addItem(AF.ITEM.TORCH, 1)
			npcHandler:say(NEW_TORCH, npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "curse") or MsgContains(message, "undead") then
		if demand < 1 and AF.stage(player) >= STAGE.REPORTED then
			player:addItem(AF.ITEM.EMPTY_CASK, 1)
			player:setStorageValue(DEMAND, 1)
			npcHandler:say(DEMAND_TEXT, npc, creature)
		elseif demand == 1 then
			npcHandler:say(ASK, npc, creature)
			npcHandler:setTopic(playerId, 1)
		end
	elseif npcHandler:getTopic(playerId) == 1 and MsgContains(message, "yes") then
		npcHandler:setTopic(playerId, 0)
		if not AF.hasFood(player) then
			npcHandler:say(NOT_ALL, npc, creature)
			return true
		end
		for _, food in ipairs(AF.FOOD) do
			player:removeItem(food.id, food.count)
		end
		player:addItem(AF.ITEM.TORCH, 1)
		player:addItem(AF.ITEM.GOBLIN_CASK, 1)
		player:setStorageValue(DEMAND, 2)
		if AF.stage(player) < STAGE.TORCH then
			AF.setStage(player, STAGE.TORCH)
		end
		npcHandler:say(THANKS, npc, creature)
	elseif npcHandler:getTopic(playerId) == 1 and MsgContains(message, "no") then
		npcHandler:setTopic(playerId, 0)
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Grr. Intruder!")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
