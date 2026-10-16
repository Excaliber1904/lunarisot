local internalNpcName = "Gnomission"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 41/115/100/95, addons 0)
-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks follow-up QA, every frame on the client's own sprites; was 62/58/100/95, addons 0)
npcConfig.outfit = {
	lookType = 493,
	lookHead = 62,
	lookBody = 58,
	lookLegs = 40,
	lookFeet = 95,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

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

-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): Gnomission with CipSoft's lines (BigfootsBurdenLines.gnomission: s2ward's
-- transcript, TibiaWiki's spoiler for the permission and the three trades). "hero" is understood (TibiaWiki: "by saying
-- mission then hero"; only "heroes" right after "job" was), "mission" grants the permission at any time, the trade
-- refusals name the right warzone (two and three were swapped), "You already have this permission." (CipSoft's), and the
-- third spoil gives Gnomish Art Of War ("After giving Gnomission all 3 of these", TibiaWiki; it was never given). He
-- takes a spoil only for a warzone the player can enter (TibiaWiki: "Gnomission will only accept items if you can access
-- the corresponding warzone"). The refusals are OTServBR's (their grammar fixed) or ours where marked. His plain topics
-- are the N3 block below.
local SPOILS = {
	snippet = { item = 16136, access = Storage.Quest.U9_60.BigfootsBurden.Warzone1Access, status = 1, line = "heroSnippet", number = "one", name = "a Deathstrike's snippet" },
	hat = { item = 16205, access = Storage.Quest.U9_60.BigfootsBurden.Warzone2Access, status = 2, line = "heroHat", number = "two", name = "a Gnomevil's hat", before = "You need to defeat the first warzone boss to be able to get free access to the second warzone." },
	lash = { item = 16206, access = Storage.Quest.U9_60.BigfootsBurden.Warzone3Access, status = 3, line = "heroLash", number = "three", name = "an Abyssador's lash", before = "You need to defeat the second warzone boss to be able to get free access to the third warzone." },
}
local T_HERO = 3

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not player then
		return false
	end

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local playerId = player:getId()
	local lines = BigfootsBurdenLines.gnomission
	local K = Storage.Quest.U9_60.BigfootsBurden
	local rankFour = player:getStorageValue(K.Rank) >= 1440

	if MsgContains(message, "warzones") then
		npcHandler:say(lines.warzones, npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "mission") or MsgContains(message, "missions") then
		if not rankFour then
			npcHandler:say("Sorry, you have not yet earned enough renown that we would risk your life in such a dangerous mission.", npc, creature)
		elseif player:getStorageValue(K.WarzoneStatus) < 1 then
			npcHandler:say(lines.missionGranted, npc, creature)
			player:setStorageValue(K.WarzoneStatus, 1)
		else
			npcHandler:say(lines.missionDone, npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "hero") or MsgContains(message, "heroes") then
		npcHandler:say(lines.heroes, npc, creature)
		npcHandler:setTopic(playerId, T_HERO)
	elseif npcHandler:getTopic(playerId) == T_HERO then
		for word, spoil in pairs(SPOILS) do
			if MsgContains(message, word) then
				if not rankFour then
					npcHandler:say("It seems you did not even set one big foot into the warzone, I am sorry.", npc, creature)
				elseif player:getStorageValue(spoil.access) >= 1 then
					npcHandler:say(lines.heroDone, npc, creature)
				elseif player:getStorageValue(K.WarzoneStatus) < spoil.status then
					-- (ours for the first warzone: no source records it)
					npcHandler:say(spoil.before or "You are not even allowed to enter the warzones yet. Ask me for a {mission} first.", npc, creature)
				elseif player:removeItem(spoil.item, 1) then
					player:setStorageValue(spoil.access, 1)
					npcHandler:say(lines[spoil.line], npc, creature)
					if player:getStorageValue(K.Warzone1Access) >= 1 and player:getStorageValue(K.Warzone2Access) >= 1 and player:getStorageValue(K.Warzone3Access) >= 1 then
						player:addAchievement("Gnomish Art Of War")
					end
				else
					npcHandler:say("I can't let you enter the warzone teleporter " .. spoil.number .. " for free, unless you hand me " .. spoil.name .. ". But you can still always use a red teleport crystal.", npc, creature)
				end
				npcHandler:setTopic(playerId, 0)
				return true
			end
		end
	end
	return true
end

if BigfootsBurdenLines then
	npcHandler:setMessage(MESSAGE_GREET, BigfootsBurdenLines.gnomission.greet[1])
	npcHandler:setMessage(MESSAGE_SENDTRADE, BigfootsBurdenLines.gnomission.trade[1])
end

local function onTradeRequest(npc, creature)
	if Player(creature):getStorageValue(Storage.Quest.U9_60.BigfootsBurden.BossKills) < 20 then
		npcHandler:say("Only if you have killed 20 of our major enemies in the warzones I am allowed to trade with you.", npc, creature)
		return false
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setCallback(CALLBACK_ON_TRADE_REQUEST, onTradeRequest)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/bigfoots_burden.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Kazordoon/Gnomegate/Gnomission.txt; copy in deploy/n3/src/gnomes): the plain topics (P0-H1); its quest words are its quest code (lib/quests/bigfoots_burden.lua, BigfootsBurdenLines)
-- highlights of ours (D108, for the owner to confirm): heroes, missions, those below, trade, warzones
keywordHandler:addKeyword({ "global warming", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Those below} are heating up the earth. Probably to burn everything but themselves." })
keywordHandler:addKeyword({ "those below", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The more we learn about them, the more it becomes clear how little we know." })
keywordHandler:addKeyword({ "mushroom", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "In the last century mushrooms have become more and more important for producing raw materials and tools and less important for sustenance." })
keywordHandler:addKeyword({ "crystal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah you are amazed by our crystals, aren't you? Well, you have only seen a tiny fraction of what they are able to do." })
keywordHandler:addKeyword({ "surface", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "For all I heard it has to be a place of incredible poverty! They say peole there are so poor, that they even are often out of doors!" })
keywordHandler:addKeyword({ "dwarf", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Dwarfs have been our allies for quite a while now." })
keywordHandler:addKeyword({ "gnome", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We gnomes are masters of growing and working crystals and we also mastered the raising of a variety of mushrooms for different purposes." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We have established a teleport outpost somewhere near the city, although not many gnomes use it at the moment to visit this strange city." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am Gnomission. I am responsible for our war {missions}, to {trade} with seasoned soldiers and rewarding war {heroes}. You have to be rank 4 to enter the {warzones}." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am responsible for our war {missions}, to {trade} with seasoned soldiers and rewarding war {heroes}. You have to be rank 4 to enter the {warzones}." })
keywordHandler:addKeyword({ "sky", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The sky is a somewhat frightening concept to us gnomes." })
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye!")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {
	{ itemName = "arbalest", clientId = 5803, sell = 42000 },
	{ itemName = "arcane staff", clientId = 3341, sell = 42000 },
	{ itemName = "baby seal doll", clientId = 7183, sell = 20000 },
	{ itemName = "bejeweled ship's telescope", clientId = 9616, sell = 20000 },
	{ itemName = "blade of corruption", clientId = 11693, sell = 60000 },
	{ itemName = "bloody edge", clientId = 7416, sell = 30000 },
	{ itemName = "blue legs", clientId = 645, sell = 15000 },
	{ itemName = "blue rose", clientId = 3659, sell = 250 },
	{ itemName = "bright sword", clientId = 3295, sell = 6000 },
	{ itemName = "ceremonial ankh", clientId = 6561, sell = 20000 },
	{ itemName = "claw of 'the noxious spawn'", clientId = 9393, sell = 15000 }, -- LunarisOT: 9393, the claw as dropped and as a worn one (9392) turns back when taken off (finding (194))
	{ itemName = "claw of 'The Noxious Spawn'", clientId = 9393, sell = 15000 },
	{ itemName = "claw of 'The Noxious Spawn'", clientId = 9394, sell = 15000 },
	{ itemName = "claw of 'The Noxious Spawn'", clientId = 9395, sell = 15000 },
	{ itemName = "claw of 'The Noxious Spawn'", clientId = 9397, sell = 15000 },
	{ itemName = "claw of 'The Noxious Spawn'", clientId = 9398, sell = 15000 },
	{ itemName = "crystal wand", clientId = 3068, sell = 10000 },
	{ itemName = "demon helmet", clientId = 3387, sell = 40000 },
	{ itemName = "dragon robe", clientId = 8039, sell = 50000 },
	{ itemName = "dwarven axe", clientId = 3323, sell = 1500 },
	{ itemName = "dwarven legs", clientId = 3398, sell = 40000 },
	{ itemName = "egg of the many", clientId = 9606, sell = 15000 },
	{ itemName = "executioner", clientId = 7453, sell = 55000 },
	{ itemName = "frozen starlight", clientId = 3249, sell = 20000 },
	{ itemName = "golden amulet", clientId = 3013, sell = 2000 },
	{ itemName = "golden fafnar trophy", clientId = 9626, sell = 10000 },
	{ itemName = "golden sickle", clientId = 3306, sell = 1000 },
	{ itemName = "greenwood coat", clientId = 8041, sell = 50000 },
	{ itemName = "marlin trophy", clientId = 902, sell = 5000 },
	{ itemName = "modified crossbow", clientId = 8021, sell = 10000 },
	{ itemName = "mucus plug", clientId = 16102, sell = 500 },
	{ itemName = "mushroom pie", clientId = 16103, buy = 150 },
	{ itemName = "orichalcum pearl", clientId = 5021, sell = 40 },
	{ itemName = "ornamented shield", clientId = 3424, sell = 1500 },
	{ itemName = "panda teddy", clientId = 5080, sell = 30000 },
	{ itemName = "pet pig", clientId = 16165, sell = 1500 },
	{ itemName = "purple tome", clientId = 2848, sell = 2000 },
	{ itemName = "red tome", clientId = 2852, sell = 2000 },
	{ itemName = "runed sword", clientId = 7417, sell = 45000 },
	{ itemName = "sea serpent trophy", clientId = 9613, sell = 10000 },
	{ itemName = "silkweaver bow", clientId = 8029, sell = 12000 },
	{ itemName = "silver fafnar trophy", clientId = 9627, sell = 1000 },
	{ itemName = "silver rune emblem explosion", clientId = 11607, sell = 5000 },
	{ itemName = "silver rune emblem heavy magic missile", clientId = 11605, sell = 5000 },
	{ itemName = "silver rune emblem sudden death", clientId = 11609, sell = 5000 },
	{ itemName = "silver rune emblem ultimate healing", clientId = 11603, sell = 5000 },
	{ itemName = "souleater trophy", clientId = 11679, sell = 7500 },
	{ itemName = "star amulet", clientId = 3014, sell = 500 },
	{ itemName = "statue of abyssador", clientId = 16232, sell = 4000 },
	{ itemName = "statue of deathstrike", clientId = 16236, sell = 3000 },
	{ itemName = "statue of devovorga", clientId = 4065, sell = 1500 },
	{ itemName = "statue of gnomevil", clientId = 16240, sell = 2000 },
	{ itemName = "stuffed dragon", clientId = 5791, sell = 6000 },
	{ itemName = "the avenger", clientId = 6527, sell = 42000 },
	{ itemName = "the ironworker", clientId = 8025, sell = 50000 },
	{ itemName = "trophy of Jaul", clientId = 14224, sell = 4000 },
	{ itemName = "trophy of Obujos", clientId = 14222, sell = 3000 },
	{ itemName = "trophy of Tanjis", clientId = 14223, sell = 2000 },
	{ itemName = "unholy book", clientId = 6103, sell = 30000 },
	{ itemName = "windborn colossus armor", clientId = 8055, sell = 50000 },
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
