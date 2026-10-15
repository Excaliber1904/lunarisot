local internalNpcName = "Angus"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 57/132/114/113, addons 0)
npcConfig.outfit = {
	lookType = 133,
	lookHead = 57,
	lookBody = 113,
	lookLegs = 95,
	lookFeet = 113,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "sailor",
}
npcConfig.speechBubble = SPEECHBUBBLE_SAILOR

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

local TheNewFrontier = Storage.Quest.U8_54.TheNewFrontier
-- LunarisOT (P0-D): the explorer society's joining, missions and buy-back topics are shared with Mortimer
-- (lib/quests/the_explorer_society.lua); Angus is the Port Hope base (the spectral stone's base 1)
local SOCIETY_BASE = { stoneBase = 1, otherCity = "Northport" }
local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if ExplorerSociety.npcMessage(npcHandler, npc, creature, message, SOCIETY_BASE) then
		return true
	end

	-- The New Frontier Start
	if MsgContains(message, "farmine") and player:getStorageValue(TheNewFrontier.Questline) == 14 then
		if player:getStorageValue(TheNewFrontier.Mission05.Angus) == 1 then
			npcHandler:say("Oh yes, an interesting topic. We had vivid discussions about this discovery. But what is it that you want?", npc, creature)
			npcHandler:setTopic(playerId, 1)
		else
			npcHandler:say("You bring up this topic again? I don't think our talks make any sense unless you prove that you are a supporter of science. Do you have some proof for your dedication to science?", npc, creature)
			npcHandler:setTopic(playerId, 35)
		end
	elseif MsgContains(message, "bluff") and player:getStorageValue(TheNewFrontier.Mission05.AngusKeyword) == 1 and player:getStorageValue(TheNewFrontier.Questline) == 14 and player:getStorageValue(TheNewFrontier.Mission05.Angus) == 1 then
		if npcHandler:getTopic(playerId) == 1 or npcHandler:getTopic(playerId) == 2 then
			if player:getStorageValue(TheNewFrontier.Mission05.Angus) == 1 then
				npcHandler:say({
					"Those stories are just amazing! Men with faces on their stomach instead of heads you say? And hens that lay golden eggs? Whereas, most amazing is this fountain of youth you've mentioned! ...",
					"I'll immediately send some of our most dedicated explorers to check those things out!",
				}, npc, creature)
				player:setStorageValue(TheNewFrontier.Mission05.Angus, 3)
			end
		end
	elseif MsgContains(message, "impress") and player:getStorageValue(TheNewFrontier.Mission05.AngusKeyword) == 2 and player:getStorageValue(TheNewFrontier.Questline) == 14 and player:getStorageValue(TheNewFrontier.Mission05.Angus) == 1 then
		if npcHandler:getTopic(playerId) == 1 then
			if player:getStorageValue(TheNewFrontier.Mission05.Angus) == 1 then
				npcHandler:say("A whole new land is indeed very tempting. I can hardly imagine all the wonders that await us there. I doubt I could stop our explorers from going there even if I tried to.", npc, creature)
				player:setStorageValue(TheNewFrontier.Mission05.Angus, 3)
			end
		elseif npcHandler:getTopic(playerId) == 2 then
			if player:getStorageValue(TheNewFrontier.Mission05.Angus) == 1 then
				npcHandler:say({ "For all I've heard, this is rather a barren isle than a whole new land. There are so many places to explore in this world, I won't send our best explorers on account of a rumour." }, npc, creature)
				player:setStorageValue(TheNewFrontier.Mission05.Angus, 3)
			end
		end
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 35 then
		if player:getStorageValue(TheNewFrontier.Questline) == 14 and player:getStorageValue(TheNewFrontier.Mission05.Angus) == 2 and player:removeItem(10011, 1) then
			npcHandler:say("What a strange map. I wonder if any of our explorers recognises this coastal lines. However, you earned yourself another chance to convince me. Why do you think that Farmine would be interesting for us?", npc, creature)
			player:setStorageValue(TheNewFrontier.Mission05.Angus, 1)
			npcHandler:setTopic(playerId, 2)
		end
	elseif MsgContains(message, "yes") or MsgContains(message, "no") then
		-- (answers to no question of The New Frontier: as before, no "Wrong Word.")
	elseif player:getStorageValue(TheNewFrontier.Questline) == 14 and player:getStorageValue(TheNewFrontier.Mission05.Angus) == 1 then
		npcHandler:say({ "Wrong Word." }, npc, creature)
		player:setStorageValue(TheNewFrontier.Mission05.Angus, 2)
	end
	-- The New Frontier End
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Greetings, what can I do for you?")
-- LunarisOT (P0-D): CipSoft's goodbyes (transcript, github.com/s2ward/tibia data/npcs/text/Port_Hope/Angus.txt)
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "How rude!")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/explorer_society.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Port_Hope/Angus.txt; copy in deploy/n3/src/explorer_society): his plain topics (P0-D); the joining, the missions, the portals and the buy-back topics stay in lib/quests/the_explorer_society.lua
-- highlights of ours (D108, for the owner to confirm): explorer society
keywordHandler:addKeyword({ "explorer society", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Our noble society is dedicated to exploring the unknown. No location is too remote for our members to travel there ...", "No beast is too wild to be hunted. No treasure buried too deep to be unearthed ...", "Only the most dedicated and fearless adventurers may join our ranks." } })
keywordHandler:addKeyword({ "base", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Currently we maintain public bases in Port Hope and Northport." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am the local representative of the {explorer society}." })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)
-- LunarisOT (P0-D): the trade list as TibiaWiki's item pages give it: the atlas from relic hunter on (QuestLine >= 35),
-- the orichalcum pearl and the crown backpack after The Astral Portals (CipSoft's own trade data keeps the rest as it was);
-- "old parchment" is 4831 (5956 was a lottery ticket)
npcConfig.shop = {
	{
		itemName = "atlas",
		clientId = 6108,
		buy = 150,
		storageKey = Storage.Quest.U7_6.ExplorerSociety.QuestLine,
		storageValue = 35,
	},
	{
		itemName = "botanist s container",
		clientId = 4867,
		buy = 500,
	},
	{
		itemName = "butterfly conservation kit",
		clientId = 4863,
		buy = 250,
	},
	{
		itemName = "crown backpack",
		clientId = 9605,
		buy = 800,
		storageKey = Storage.Quest.U7_6.ExplorerSociety.TheAstralPortals,
		storageValue = 56,
	},
	{
		itemName = "ectoplasm container",
		clientId = 4852,
		buy = 750,
	},
	{
		itemName = "explorer brooch",
		clientId = 4871,
		sell = 50,
	},
	{
		itemName = "hydra egg",
		clientId = 4839,
		sell = 500,
	},
	{
		itemName = "old parchment",
		clientId = 4831,
		sell = 500,
	},
	{
		itemName = "giant smithhammer",
		clientId = 3208,
		sell = 250,
	},
	{
		itemName = "orichalcum pearl",
		clientId = 5021,
		buy = 80,
		storageKey = Storage.Quest.U7_6.ExplorerSociety.TheAstralPortals,
		storageValue = 56,
	},
	{
		itemName = "skull of ratha",
		clientId = 3207,
		sell = 250,
	},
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
