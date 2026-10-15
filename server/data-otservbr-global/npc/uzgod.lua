local internalNpcName = "Uzgod"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 96/60/97/116, addons 0)
npcConfig.outfit = {
	lookType = 160,
	lookHead = 77,
	lookBody = 79,
	lookLegs = 56,
	lookFeet = 115,
}

npcConfig.flags = {
	floorchange = false,
	profession = "banker",
}
npcConfig.speechBubble = SPEECHBUBBLE_BANKER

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

	-- LunarisOT (P0-D, lesson L40): no keyword answered this, so his excalibug question (N3) is over: its "yes" and "no"
	-- must not answer the pickaxe's or the brooch's next question
	keywordHandler:reset(creature)

	if MsgContains(message, "piece of draconian steel") and player:getStorageValue(Storage.Quest.U7_8.ObsidianKnife) < 1 then
		npcHandler:say("You bringing me draconian steel and obsidian lance in exchange for obsidian knife?", npc, creature)
		npcHandler:setTopic(playerId, 15)
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 15 then
		if player:getItemCount(5889) >= 1 and player:getItemCount(3313) >= 1 then
			if player:removeItem(5889, 1) and player:removeItem(3313, 1) then
				npcHandler:say("Here you have it.", npc, creature)
				player:addItem(5908, 1)
				player:setStorageValue(Storage.Quest.U7_8.ObsidianKnife, 1)
				npcHandler:setTopic(playerId, 0)
			end
		else
			npcHandler:say("You don't have these items.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	end

	-- LunarisOT (P0-D): The Explorer Society's pickaxe (TibiaWiki's transcript; mission storage only, the questline is
	-- lib/quests/the_explorer_society.lua's); outside the mission CipSoft's answer (s2ward transcript)
	-- The brooch handed in, the talk cut short before the pickaxe (a goodbye, a step away): "pickaxe" or "brooch" asks
	-- his question again (BroochReturned; the brooch was gone and the pickaxe out of reach)
	local broochBack = player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.JoiningTheExplorers) == 3 and player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.BroochReturned) == 1
	if broochBack and (MsgContains(message, "pickaxe") or MsgContains(message, "brooch")) then
		npcHandler:say("Thanking you for brooch. Me guessing you now want your pickaxe?", npc, creature)
		npcHandler:setTopic(playerId, 4)
	elseif MsgContains(message, "pickaxe") then
		if player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.JoiningTheExplorers) == 1 then
			npcHandler:say("True dwarven pickaxes having to be maked by true weaponsmith! You wanting to get pickaxe for explorer society?", npc, creature)
			npcHandler:setTopic(playerId, 1)
		else
			npcHandler:say("True dwarven pickaxes having to be maked by true weaponsmith! Me order book full though.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "crimson sword") then
		if player:getStorageValue(Storage.Quest.U8_1.TheTravellingTrader.Mission05) == 1 then
			npcHandler:say("Me don't sell crimson sword.", npc, creature)
			npcHandler:setTopic(playerId, 5)
		end
	elseif MsgContains(message, "forge") then
		if npcHandler:getTopic(playerId) == 5 then
			npcHandler:say("You telling me to forge one?! Especially for you? You making fun of me?", npc, creature)
			npcHandler:setTopic(playerId, 6)
		end
	elseif MsgContains(message, "brooch") then
		if player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.JoiningTheExplorers) == 3 then
			npcHandler:say("You got me brooch?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		end
	elseif MsgContains(message, "yes") then
		if npcHandler:getTopic(playerId) == 1 then
			npcHandler:say("Me order book quite full is. But telling you what: You getting me something me lost and Uzgod seeing that your pickaxe comes first. Jawoll! You interested?", npc, creature)
			npcHandler:setTopic(playerId, 2)
		elseif npcHandler:getTopic(playerId) == 2 and player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.JoiningTheExplorers) == 1 then
			-- one table: four separate says left only the last line (each cancels the one before)
			npcHandler:say({
				"Good good. You listening: Me was stolen valuable heirloom. Brooch from my family. Good thing is criminal was caught. Bad thing is, criminal now in dwarven prison of Dwacatra is and must have taken brooch with him ...",
				"To get into Dwacatra you having to get several keys. Each key opening way to other key until you get key to dwarven prison ...",
				"Last key should be in the generals quarter near armory. Only general might have key to enter there, too. But me not knowing how to enter general's private room at barracks. You looking on your own ...",
				"When got key, then you going down to dwarven prison and getting me that brooch. Tell me that you got brooch when having it.",
			}, npc, creature)
			npcHandler:setTopic(playerId, 0)
			ExplorerSociety.advance(player, "JoiningTheExplorers", 2)
			player:setStorageValue(Storage.Quest.U7_6.ExplorerSociety.DwacatraDoor, 1)
		elseif npcHandler:getTopic(playerId) == 3 then
			if player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.JoiningTheExplorers) == 3 and player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.BroochReturned) < 1 and player:removeItem(4834, 1) then
				player:setStorageValue(Storage.Quest.U7_6.ExplorerSociety.BroochReturned, 1)
				npcHandler:say("Thanking you for brooch. Me guessing you now want your pickaxe?", npc, creature)
				npcHandler:setTopic(playerId, 4)
			end
		elseif npcHandler:getTopic(playerId) == 4 then
			npcHandler:setTopic(playerId, 0)
			if broochBack then
				npcHandler:say("Here you have it.", npc, creature)
				player:addItem(4845, 1)
				ExplorerSociety.advance(player, "JoiningTheExplorers", 4)
			end
		elseif npcHandler:getTopic(playerId) == 8 then
			-- LunarisOT (P0-C2): his cheap sword, the notchy crimson sword 860 (TibiaWiki's transcript; "yes" gave
			-- nothing). Rashid wants a good one, so mission 5 stays where it is and the player can haggle again.
			if player:removeMoneyBank(300) then
				npcHandler:say("Uhm. Ok, me do this... cheap just like you wanted it <ploing>... here you have it!", npc, creature)
				player:addItem(860, 1)
			end
			npcHandler:setTopic(playerId, 0)
		elseif npcHandler:getTopic(playerId) == 9 then
			if player:getMoney() + player:getBankBalance() >= 250 and player:getItemCount(5880) >= 3 then
				if player:removeMoneyBank(250) and player:removeItem(5880, 3) then
					npcHandler:say("Ah, that's how me like me customers. Ok, me do this... <pling pling> ... another fine swing of the hammer here and there... <ploing>... here you have it!", npc, creature)
					player:addItem(7385, 1)
					player:setStorageValue(Storage.Quest.U8_1.TheTravellingTrader.Mission05, 2)
					npcHandler:setTopic(playerId, 0)
				end
			end
		end
	elseif MsgContains(message, "no") then
		if npcHandler:getTopic(playerId) == 6 then
			npcHandler:say("Well. Thinking about it, me a smith, so why not. 1000 gold for your personal crimson sword. Ok?", npc, creature)
			npcHandler:setTopic(playerId, 7)
		elseif npcHandler:getTopic(playerId) == 7 then
			npcHandler:say("Too expensive?! You think me work is cheap? Well, if you want cheap, I can make cheap. Hrmpf. I make cheap sword for 300 gold. Ok?", npc, creature)
			npcHandler:setTopic(playerId, 8)
		elseif npcHandler:getTopic(playerId) == 8 then
			npcHandler:say("Cheap but good quality? Impossible. Unless... you bring material. Three iron ores, 250 gold. Okay?", npc, creature)
			npcHandler:setTopic(playerId, 9)
		end
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Hiho |PLAYERNAME|! Wanna {weapon}, eh?")
-- LunarisOT (P0-D): CipSoft's goodbye names the player (TibiaWiki's transcripts)
npcHandler:setMessage(MESSAGE_FAREWELL, "Guut bye. Coming back soon, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Guut bye. Coming back soon, |PLAYERNAME|.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/explorer_society.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Kazordoon/Uzgod.txt; copy in deploy/n3/src/explorer_society): his plain topics (P0-D); the pickaxe, the brooch, the crimson sword and the obsidian knife stay in his quest code
-- highlights of ours (D108, for the owner to confirm): armor, prison isle, weapons
keywordHandler:addKeyword({ "prison isle", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Bad ones locked up there. Never come out again there, jawoll." })
keywordHandler:addKeyword({ "ammunition", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I sell arrows for bows and bolts for crossbows. Ask me for a {trade} if you're interested to see my wares." })
local n3Question1 = keywordHandler:addKeyword({ "excalibug", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You want sell me excalibug for 1,000 platinum coins and an enchanted {armor}?" })
n3Question1:addChildKeyword({ "yes", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Stop make fun of old dwarf, you not having it!", reset = true })
n3Question1:addChildKeyword({ "no", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me wouldn't sell it, too.", reset = true })
keywordHandler:addKeyword({ "equipment", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "What you need? Me just the weapons sell. Let's {trade}." })
keywordHandler:addKeyword({ "thank you", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me enjoy doing that." })
keywordHandler:addKeyword({ "monsters", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me make often hunt on big nasties. Me small, but very big muscles me have, jawoll." })
keywordHandler:addKeyword({ "distance", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I sell arrows for bows and bolts for crossbows. Ask me for a {trade} if you're interested to see my wares." })
keywordHandler:addKeyword({ "crossbow", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I don't buy used crossbows. If you want to buy one, just ask me for a {trade}." })
keywordHandler:addKeyword({ "weapons", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "See my weapons, light an' heavy ones? Ask for {trade}." })
keywordHandler:addKeyword({ "monster", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me make often hunt on big nasties. Me small, but very big muscles me have, jawoll." })
keywordHandler:addKeyword({ "dungeon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We no dungeon need. We {prison isle} have." })
keywordHandler:addKeyword({ "weapon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "See my weapons, light an' heavy ones? Ask for {trade}." })
keywordHandler:addKeyword({ "prison", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Bad ones locked up there. Never come out again there, jawoll." })
keywordHandler:addKeyword({ "shield", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me just sell {weapons}." })
keywordHandler:addKeyword({ "helmet", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me just sell {weapons}." })
keywordHandler:addKeyword({ "arrows", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I sell arrows for bows and bolts for crossbows. Ask me for a {trade} if you're interested to see my wares." })
keywordHandler:addKeyword({ "thanks", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me enjoy doing that." })
keywordHandler:addKeyword({ "mines", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me smashing rocks as me was little dwarf, jawoll." })
keywordHandler:addKeyword({ "armor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me just sell {weapons}." })
keywordHandler:addKeyword({ "wares", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "What you need? Me just the weapons sell. Let's {trade}." })
keywordHandler:addKeyword({ "offer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "What you need? Me just the weapons sell. Let's {trade}." })
keywordHandler:addKeyword({ "bolts", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I sell arrows for bows and bolts for crossbows. Ask me for a {trade} if you're interested to see my wares." })
keywordHandler:addKeyword({ "arrow", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I sell arrows for bows and bolts for crossbows. Ask me for a {trade} if you're interested to see my wares." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me is Uzgod Hammerslammer, son of Fire from the Savage Axes." })
keywordHandler:addKeyword({ "time", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Time is |TIME| now." })
keywordHandler:addKeyword({ "poem", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Can't you see I'm working?" })
keywordHandler:addKeyword({ "legs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me just sell {weapons}." })
keywordHandler:addKeyword({ "ware", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "What you need? Me just the weapons sell. Let's {trade}." })
keywordHandler:addKeyword({ "sell", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "What you need? Me just the weapons sell. Let's {trade}." })
keywordHandler:addKeyword({ "bolt", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I sell arrows for bows and bolts for crossbows. Ask me for a {trade} if you're interested to see my wares." })
keywordHandler:addKeyword({ "help", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You can buy the {weapons} me maked or sell weapons you have, jawoll." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me a blacksmith is, an' {weapons} me sell. You want buy weapons?" })
keywordHandler:addKeyword({ "buy", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "What you need? Me just the weapons sell. Let's {trade}." })
keywordHandler:addKeyword({ "bow", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I don't buy used bows. If you want to buy one, just ask me for a {trade}." })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {
	{ itemName = "arrow", clientId = 3447, buy = 3 },
	{ itemName = "axe", clientId = 3274, buy = 20, sell = 7 },
	{ itemName = "battle axe", clientId = 3266, buy = 235, sell = 80 },
	{ itemName = "battle hammer", clientId = 3305, buy = 350, sell = 120 },
	{ itemName = "blue quiver", clientId = 35848, buy = 400 },
	{ itemName = "bolt", clientId = 3446, buy = 4 },
	{ itemName = "bone club", clientId = 3337, sell = 5 },
	{ itemName = "bone sword", clientId = 3338, buy = 75, sell = 20 },
	{ itemName = "bow", clientId = 3350, buy = 400 },
	{ itemName = "carlin sword", clientId = 3283, buy = 473, sell = 118 },
	{ itemName = "club", clientId = 3270, buy = 5, sell = 1 },
	{ itemName = "crossbow", clientId = 3349, buy = 500 },
	{ itemName = "crowbar", clientId = 3304, buy = 260, sell = 50 },
	{ itemName = "dagger", clientId = 3267, buy = 5, sell = 2 },
	{ itemName = "double axe", clientId = 3275, sell = 260 },
	{ itemName = "durable exercise axe", clientId = 35280, buy = 1250000, count = 1800 },
	{ itemName = "durable exercise bow", clientId = 35282, buy = 1250000, count = 1800 },
	{ itemName = "durable exercise club", clientId = 35281, buy = 1250000, count = 1800 },
	{ itemName = "durable exercise shield", clientId = 44066, buy = 1250000, count = 1800 },
	{ itemName = "durable exercise sword", clientId = 35279, buy = 1250000, count = 1800 },
	{ itemName = "durable exercise wraps", clientId = 50294, buy = 1250000 },
	{ itemName = "exercise axe", clientId = 28553, buy = 347222, count = 500 },
	{ itemName = "exercise bow", clientId = 28555, buy = 347222, count = 500 },
	{ itemName = "exercise club", clientId = 28554, buy = 347222, count = 500 },
	{ itemName = "exercise shield", clientId = 44065, buy = 347222, count = 500 },
	{ itemName = "exercise sword", clientId = 28552, buy = 347222, count = 500 },
	{ itemName = "exercise wraps", clientId = 50293, buy = 347222 },
	{ itemName = "fire sword", clientId = 3280, sell = 1000 },
	{ itemName = "halberd", clientId = 3269, sell = 400 },
	{ itemName = "hand axe", clientId = 3268, buy = 8, sell = 4 },
	{ itemName = "hatchet", clientId = 3276, sell = 25 },
	{ itemName = "katana", clientId = 3300, sell = 35 },
	{ itemName = "lasting exercise axe", clientId = 35286, buy = 10000000, count = 14400 },
	{ itemName = "lasting exercise bow", clientId = 35288, buy = 10000000, count = 14400 },
	{ itemName = "lasting exercise club", clientId = 35287, buy = 10000000, count = 14400 },
	{ itemName = "lasting exercise shield", clientId = 44067, buy = 10000000, count = 14400 },
	{ itemName = "lasting exercise sword", clientId = 35285, buy = 10000000, count = 14400 },
	{ itemName = "lasting exercise wraps", clientId = 50295, buy = 10000000 },
	{ itemName = "longsword", clientId = 3285, buy = 160, sell = 51 },
	{ itemName = "mace", clientId = 3286, buy = 90, sell = 30 },
	{ itemName = "morning star", clientId = 3282, buy = 430, sell = 100 },
	{ itemName = "orcish axe", clientId = 3316, sell = 350 },
	{ itemName = "pair of monk fists", clientId = 50181, buy = 270, sell = 90 },
	{ itemName = "nunchaku", clientId = 50182, buy = 405, sell = 135 },
	{ itemName = "quiver", clientId = 35562, buy = 400 },
	{ itemName = "rapier", clientId = 3272, buy = 15, sell = 5 },
	{ itemName = "red quiver", clientId = 35849, buy = 400 },
	{ itemName = "sabre", clientId = 3273, buy = 35, sell = 12 },
	{ itemName = "sais", clientId = 50183, buy = 540, sell = 180 },
	{ itemName = "short sword", clientId = 3294, buy = 26, sell = 10 },
	{ itemName = "sickle", clientId = 3293, buy = 7, sell = 3 },
	{ itemName = "small axe", clientId = 3462, sell = 5 },
	{ itemName = "spear", clientId = 3277, buy = 9, sell = 3 },
	{ itemName = "spike sword", clientId = 3271, buy = 8000, sell = 240 },
	{ itemName = "studded club", clientId = 3336, sell = 10 },
	{ itemName = "swampling club", clientId = 17824, sell = 40 },
	{ itemName = "sword", clientId = 3264, buy = 85, sell = 25 },
	{ itemName = "throwing knife", clientId = 3298, buy = 25, sell = 2 },
	{ itemName = "two handed sword", clientId = 3265, buy = 950, sell = 450 },
	{ itemName = "war hammer", clientId = 3279, buy = 10000, sell = 470 },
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
