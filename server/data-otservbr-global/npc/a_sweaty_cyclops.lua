local internalNpcName = "A Sweaty Cyclops"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 22,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Hum hum, huhum" },
	{ text = "Silly lil' human" },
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

-- LunarisOT (P0-C1 review M3): what he takes comes from the backpack first; only then a worn one (removeItem looks at
-- the worn slots first, so it took an imbued helmet on the head before the spare in the bag)
local function takeItem(player, itemId, count)
	return player:removeItem(itemId, count, -1, true) or player:removeItem(itemId, count)
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local msg = string.lower(message)
	local isYes = (msg == "yes")

	-- LunarisOT (P0-C1): The Sweaty Cyclops Quest (truth sheet deploy/quests/truth/the-sweaty-cyclops.md). Every metal of
	-- his (CipSoft's transcript: Za'Ralator, Uth'Kean, Uth'Lokr, Uth'Prta) asks "Li'l one want to trade?"; a "yes" before
	-- the favour asks for it (TibiaWiki's spoiler, after Uth'Lokr; only Uth'Lokr did that here), and the skirts are asked
	-- for with "bast skirt" (TibiaWiki; there was no such keyword, so the wiki's way got no answer)
	local stor = player:getStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheSweatyCyclops)
	local metals = {
		{ word = "uth'lokr", topic = 6, text = "Firy steel it is. Need green ones' breath to melt. Or red even better. Me can make from shield. Li'l one want to trade?" },
		{ word = "uth'kean", topic = 5, text = "Very noble. Shiny. Me like. But breaks so fast. Me can make from shiny armour. Li'l one want to trade?" },
		{ word = "za'ralator", topic = 7, text = "Hellsteel is. Cursed and evil. Dangerous to work with. Me can make from evil helmet. Li'l one want to trade?" },
		{ word = "uth'prta", topic = 8, text = "Good iron is. Me friends use it much for fight. Me can make from weapon. Li'l one want to trade?" },
	}
	for _, metal in ipairs(metals) do
		if MsgContains(msg, metal.word) then
			if stor == 1 then
				-- the favour taken, the skirts not yet brought
				npcHandler:say("Lil' one bring three bast skirts?", npc, creature)
				npcHandler:setTopic(playerId, 4)
			else
				npcHandler:say(metal.text, npc, creature)
				if stor == 2 then
					npcHandler:setTopic(playerId, metal.topic) -- friends: this metal's trade
				else
					npcHandler:setTopic(playerId, 1) -- not yet: the favour first
				end
			end
			return true
		end
	end

	-- (whole words: the plural his own question uses counts too)
	if (MsgContains(msg, "bast skirt") or MsgContains(msg, "bast skirts")) and stor == 1 then
		npcHandler:say("Lil' one bring three bast skirts?", npc, creature)
		npcHandler:setTopic(playerId, 4)
		return true
	end

	-- the weapons he asks about (CipSoft's lines, s2ward transcript): left from the old Fire Sword quest, he takes none of
	-- them (TibiaWiki "A Sweaty Cyclops": "he will not accept these items"). The question replaces the trade he asked
	-- about before (review M2: "uth'kean", "dragon shield", "yes" took the crown armor); its "yes" ends it, silent (no
	-- source records his line)
	local weapons = {
		{ "enchanted plate", "an enchanted plate armor" },
		{ "sword of valor", "a sword of valor" },
		{ "warlord sword", "a warlord sword" },
		{ "dragon shield", "a dragon shield" },
		{ "serpent sword", "a serpent sword" },
		{ "bright sword", "a bright sword" },
		{ "fire sword", "a fire sword" },
	}
	for _, weapon in ipairs(weapons) do
		if MsgContains(msg, weapon[1]) then
			npcHandler:say("Do li'l one want to trade " .. weapon[2] .. "?", npc, creature)
			npcHandler:setTopic(playerId, 13)
			return true
		end
	end
	if isYes and npcHandler:getTopic(playerId) == 13 then
		npcHandler:setTopic(playerId, 0)
		return true
	end

	-- "no" to any of his questions (TibiaWiki's transcript)
	if msg == "no" and (npcHandler:getTopic(playerId) >= 1 and npcHandler:getTopic(playerId) <= 9 or npcHandler:getTopic(playerId) == 13) then
		npcHandler:say("Silly li'l one you are.", npc, creature)
		npcHandler:setTopic(playerId, 0)
		return true
	end

	-- the favour
	if isYes and npcHandler:getTopic(playerId) == 1 then
		npcHandler:say("Wait. Me work no cheap is. Do favour for me first, yes?", npc, creature)
		npcHandler:setTopic(playerId, 2)
		return true
	end

	-- uth'lokr - Step 2
	if isYes and npcHandler:getTopic(playerId) == 2 then
		npcHandler:say("Me need gift for woman. We dance, so me want to give her bast skirt. But she big is. So I need many to make big one. Bring three okay? Me wait.", npc, creature)
		player:setStorageValue(Storage.Quest.U7_8.FriendsAndTraders.DefaultStart, 1)
		player:setStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheSweatyCyclops, 1)
		npcHandler:setTopic(playerId, 3)
		return true
	end

	-- bast skirts delivery
	if isYes and npcHandler:getTopic(playerId) == 4 then
		if takeItem(player, 3560, 3) then
			npcHandler:say("Good good! Woman happy will be. Now me happy too and help you.", npc, creature)
			player:setStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheSweatyCyclops, 2)
			npcHandler:setTopic(playerId, 0)
		else
			npcHandler:say("Lil' one bring three bast skirts.", npc, creature)
			npcHandler:setTopic(playerId, 3)
		end
		return true
	end

	----------------------------------------------------------------------------
	-- the forging, once friends (the metal words above set the topic). A "yes" without the item ends the question too
	-- (it stayed open, so a later "yes" to another of his questions made this trade: review M2; he says nothing, as
	-- before: no source records his line)
	-- uth'kean (crown armor -> piece of royal steel)
	if isYes and npcHandler:getTopic(playerId) == 5 then
		if takeItem(player, 3381, 1) then
			npcHandler:say("Cling clang!", npc, creature)
			player:addItem(5887, 1)
		end
		npcHandler:setTopic(playerId, 0)
		return true
	end

	-- uth'lokr (dragon shield -> piece of draconian steel)
	if isYes and npcHandler:getTopic(playerId) == 6 then
		if takeItem(player, 3416, 1) then
			npcHandler:say("Cling clang!", npc, creature)
			player:addItem(5889, 1)
		end
		npcHandler:setTopic(playerId, 0)
		return true
	end

	-- za'ralator (devil helmet -> piece of hell steel)
	if isYes and npcHandler:getTopic(playerId) == 7 then
		if takeItem(player, 3356, 1) then
			npcHandler:say("Cling clang!", npc, creature)
			player:addItem(5888, 1)
		end
		npcHandler:setTopic(playerId, 0)
		return true
	end

	-- uth'prta (giant sword -> huge chunk of crude iron)
	if isYes and npcHandler:getTopic(playerId) == 8 then
		if takeItem(player, 3281, 1) then
			npcHandler:say("Cling clang!", npc, creature)
			player:addItem(5892, 1)
		end
		npcHandler:setTopic(playerId, 0)
		return true
	end

	-- soul orb -> 3 infernal bolts each (TibiaWiki: "Infernal Bolt", "Soul Orb", the quest's spoiler; this file gave 100,
	-- sometimes 200, per orb). He wants room for the bolts and does not count the orbs he takes (2,900 oz for 1,000 orbs).
	if MsgContains(msg, "soul orb") or MsgContains(msg, "soul orbs") then
		if stor == 2 then
			npcHandler:say("Uh. Me can make some nasty lil' bolt from soul orbs. Lil' one want to trade all?", npc, creature)
			npcHandler:setTopic(playerId, 9)
			return true
		end
	end

	if isYes and npcHandler:getTopic(playerId) == 9 then
		local count = player:getItemCount(5944)
		if count > 0 then
			local bolts = count * 3
			-- room: his capacity rule (the weight per bolt times the bolts: ItemType:getWeight(count) reads a 16-bit
			-- count), and a free slot in the bags for every stack of 100, so no bolt falls on the floor (review M1)
			local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
			if player:getFreeCapacity() < ItemType(6528):getWeight() * bolts + ItemType(5944):getWeight() * count or not backpack or backpack:getEmptySlots(true) < math.ceil(bolts / 100) then
				npcHandler:say("No can do. Make some room in your inventory first.", npc, creature)
			elseif player:removeItem(5944, count) then
				player:addItem(6528, bolts)
				npcHandler:say("Cling clang!", npc, creature)
			end
		end
		npcHandler:setTopic(playerId, 0)
		return true
	end

	-- melt gold ingot
	if MsgContains(msg, "melt") then
		npcHandler:say("Can melt gold ingot for li'l one. You want?", npc, creature)
		npcHandler:setTopic(playerId, 10)
		return true
	end

	if isYes and npcHandler:getTopic(playerId) == 10 then
		if player:removeItem(9058, 1) then
			player:addItem(12804, 1)
			npcHandler:say("Whoooosh There!", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
		npcHandler:setTopic(playerId, 0)
		return true
	end

	-- gear whell
	if MsgContains(msg, "gear whell") then
		npcHandler:say("Want to make gear wheel from iron ore?", npc, creature)
		npcHandler:setTopic(playerId, 11)
		return true
	end

	if isYes and npcHandler:getTopic(playerId) == 11 then
		if player:removeItem(5880, 1) then
			player:addItem(8775, 1)
			npcHandler:say("Cling clang!", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
		return true
	end

	----------------------------------------------------------------------------
	-- Koshei Amulet Quest

	if MsgContains(msg, "amulet") then
		-- quest already done
		if player:kv():get("koshei-amulet-done") then
			npcHandler:say("Lil' one already has mighty amulet. Big Ben no make another!", npc, creature)
			npcHandler:setTopic(playerId, 0)
			return true
		end

		-- check timer
		if player:kv():get("koshei-amulet-timer") then
			local finishTime = player:kv():get("koshei-amulet-timer")

			-- amulet still not done
			if finishTime > os.time() then
				local remaining = finishTime - os.time()

				-- time conversion
				local hours = math.floor(remaining / 3600)
				local minutes = math.floor((remaining % 3600) / 60)
				local timeStr = ""

				if hours > 0 then
					timeStr = hours .. " hour" .. (hours > 1 and "s" or "")
				end
				if minutes > 0 then
					if timeStr ~= "" then
						timeStr = timeStr .. " and "
					end
					timeStr = timeStr .. minutes .. " minute" .. (minutes > 1 and "s" or "")
				end
				if timeStr == "" then
					timeStr = "less than a minute"
				end

				npcHandler:say("Big Ben still hammering! Come back in " .. timeStr .. "!", npc, creature)
				return true
			end

			-- amulet done
			if finishTime <= os.time() then
				player:addItem(7532, 1)
				npcHandler:say("Ahh, li'l one wants amulet. Here! Have it! Mighty, mighty amulet li'l one has. Don't know what but mighty, mighty it is!!!", npc, creature)
				player:kv():set("koshei-amulet-done", true)
				npcHandler:setTopic(playerId, 0)
				return true
			end
		end

		-- step 1
		npcHandler:say("Me can do unbroken but Big Ben want gold 5000 and all four pieces. Yes?", npc, creature)
		npcHandler:setTopic(playerId, 12)
		return true
	end

	-- yes confirmations
	if isYes and npcHandler:getTopic(playerId) == 12 then
		-- quest already done
		if player:kv():get("koshei-amulet-done") then
			npcHandler:say("Lil' one already did this! Big Ben no make again!", npc, creature)
			npcHandler:setTopic(playerId, 0)
			return true
		end
		-- if not done yet
		if player:kv():get("koshei-amulet-timer") then
			npcHandler:say("Big Ben already working! Come back later!", npc, creature)
			npcHandler:setTopic(playerId, 0)
			return true
		end
		-- the pieces first, then the gold (the 5000 gold were taken even without all four pieces)
		if not (player:getItemCount(7528) > 0 and player:getItemCount(7529) > 0 and player:getItemCount(7530) > 0 and player:getItemCount(7531) > 0) then
			npcHandler:say("Lil' one not have all pieces.", npc, creature)
		elseif not player:removeMoneyBank(5000) then
			npcHandler:say("Lil' one has not enough money.", npc, creature)
		else
			player:removeItem(7528, 1)
			player:removeItem(7529, 1)
			player:removeItem(7530, 1)
			player:removeItem(7531, 1)
			-- timer 24h
			player:kv():set("koshei-amulet-timer", os.time() + 24 * 60 * 60)
			npcHandler:say("Well, well. I do that! Big Ben makes li'l amulet unbroken with big hammer in big hands! No worry! Come back after sun hits the horizon 24 times and ask me for amulet.", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
		return true
	end
end

-- LunarisOT (P0-C1): his topics, greeting and goodbye are CipSoft's now (the N3 block below, from his s2ward transcript):
-- the old lines here swapped Uth'Amon and Uth'Maer and answered "steel" with the ancient steels

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/friends_traders.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Ab'Dendriel/A_Sweaty_Cyclops.txt; copy in deploy/n3/src/friends_traders): his topics, greeting and goodbye (P0-C1); the forging, the favour, melting and the amulet stay in his quest code
-- highlights of ours (D108, for the owner to confirm): cyclops, elves, here, li'l li'l, melt, steel
keywordHandler:addKeyword({ "mesh kaha rogh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Steel} that is singing when forged. No one knows where find today." })
keywordHandler:addKeyword({ "ancient steel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Very old. Like {Mesh Kaha Rogh}, {Za'Kalortith}, {Uth'Byth}, {Uth'Morc}, {Uth'Amon}, {Uth'Maer}, {Uth'Doon}, and {Zatragil}." })
keywordHandler:addKeyword({ "za'kalortith", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It's evil. Demon iron is. No good {cyclops} goes where you can find and need evil flame to {melt}." })
keywordHandler:addKeyword({ "ab'dendriel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me parents live {here} before town was. Me not care about li'l ones." })
keywordHandler:addKeyword({ "magic sword", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Silly li'l one you are." })
keywordHandler:addKeyword({ "big old one", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Mountain in south. {Li'l li'l} ones living there." })
keywordHandler:addKeyword({ "minotaurs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They were friend with me parents. Long before {elves} here, they often made visit. No longer come here." })
keywordHandler:addKeyword({ "lil' lil'", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Li'l li'l ones are so fun. We often chat." })
keywordHandler:addKeyword({ "li'l li'l", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Li'l li'l ones are so fun. We often chat." })
keywordHandler:addKeyword({ "excalibug", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me wish I could make weapon like it." })
keywordHandler:addKeyword({ "uth'byth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Not good to make stuff off. Bad {steel} it is. But eating magic, so useful is." })
keywordHandler:addKeyword({ "uth'morc", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Li'l ones it thieves' {steel} call sometimes. It's dark and making not much noise." })
keywordHandler:addKeyword({ "uth'amon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Brightsteel is. Much art made with it. Sorcerers too lazy and afraid to enchant much." })
keywordHandler:addKeyword({ "uth'maer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Heartiron from heart of big old mountain, found very deep. {Li'l li'l} ones fiercely defend. Not wanting to have it used for stuff but holy stuff." })
keywordHandler:addKeyword({ "uth'doon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It's high {steel} called. Only {li'l li'l} ones know how make." })
keywordHandler:addKeyword({ "zatragil", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Most ancients use dream silver for different stuff. Now ancients most gone. Most not know about." })
keywordHandler:addKeyword({ "minotaur", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They were friend with me parents. Long before {elves} here, they often made visit. No longer come here." })
keywordHandler:addKeyword({ "deraisim", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Is one of elven family or such thing. Me not understand li'l ones and their business." })
keywordHandler:addKeyword({ "dwarves", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Li'l li'l} ones are so fun. We often chat." })
keywordHandler:addKeyword({ "cyclops", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me people not live {here} much. Most are far away." })
keywordHandler:addKeyword({ "teshial", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Is one of elven family or such thing. Me not understand li'l ones and their business." })
keywordHandler:addKeyword({ "kuridai", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Is one of elven family or such thing. Me not understand li'l ones and their business." })
keywordHandler:addKeyword({ "humans", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Always asking me for stuff they can't afford." })
keywordHandler:addKeyword({ "dwarfs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Li'l li'l} ones are so fun. We often chat." })
keywordHandler:addKeyword({ "cenath", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Is one of elven family or such thing. Me not understand li'l ones and their business." })
keywordHandler:addKeyword({ "smith", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Working {steel} is my profession." })
keywordHandler:addKeyword({ "steel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Many kinds of. Some I {forge}. But not {ancient steel}." })
keywordHandler:addKeyword({ "forge", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me can forge equipment back to steel. Like {Za'Ralator}, {Uth'Kean}, {Uth'Lokr}, {Uth'Prta}." })
keywordHandler:addKeyword({ "human", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Always asking me for stuff they can't afford." })
keywordHandler:addKeyword({ "elves", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me not fight them, they not fight me." })
keywordHandler:addKeyword({ "dwarf", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Li'l li'l} ones are so fun. We often chat." })
keywordHandler:addKeyword({ "tibia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "One day I'll go and look." })
keywordHandler:addKeyword({ "here", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am {smith}." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I called Bencthyclthrtrprr by me people. Li'l ones me call Big Ben." })
keywordHandler:addKeyword({ "orcs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Silly ones. Not talk much. Always screaming and hitting." })
keywordHandler:addKeyword({ "gods", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You shut up. Me not want to hear." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am {smith}." })
keywordHandler:addKeyword({ "orc", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Silly ones. Not talk much. Always screaming and hitting." })
keywordHandler:addKeyword({ "elf", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me not fight them, they not fight me." })
keywordHandler:addKeyword({ "god", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You shut up. Me not want to hear." })
npcHandler:setMessage(MESSAGE_GREET, "Hum Humm! Welcume {here} li'l |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye li'l one.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
