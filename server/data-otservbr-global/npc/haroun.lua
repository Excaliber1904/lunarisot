local internalNpcName = "Haroun"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 80,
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

local function greetCallback(npc, creature, message)
	local player = Player(creature)
	local playerId = player:getId()

	if DjinnWar.needsWord(player, "marid", message) then
		npcHandler:say("Whoa! A human! This is no place for you, |PLAYERNAME|. Go and play somewhere else.", npc, creature)
		DjinnWar.refuse(npcHandler, npc, creature)
		return false
	end

	if player:getStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Start) == 1 then
		npcHandler:say({
			"Hahahaha! ...",
			"|PLAYERNAME|, that almost sounded like the word of greeting. Humans - cute they are!",
		}, npc, creature)
		DjinnWar.refuse(npcHandler, npc, creature)
		return false
	end

	npcHandler:say("Be greeted, human |PLAYERNAME|. How can a humble djinn be of service?", npc, creature)
	npcHandler:setInteraction(npc, creature)

	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if table.contains({ "enchanted chicken wing", "boots of haste" }, message) then
		npcHandler:say("Do you want to trade Boots of haste for Enchanted Chicken Wing?", npc, creature)
		npcHandler:setTopic(playerId, 1)
	elseif table.contains({ "warrior sweat", "warrior helmet" }, message) then
		npcHandler:say("Do you want to trade 4 Warrior Helmet for Warrior Sweat?", npc, creature)
		npcHandler:setTopic(playerId, 2)
	elseif table.contains({ "fighting spirit", "royal helmet" }, message) then
		npcHandler:say("Do you want to trade 2 Royal Helmet for Fighting Spirit", npc, creature)
		npcHandler:setTopic(playerId, 3)
	elseif table.contains({ "magic sulphur", "fire sword" }, message) then
		npcHandler:say("Do you want to trade 3 Fire Sword for Magic Sulphur", npc, creature)
		npcHandler:setTopic(playerId, 4)
	elseif table.contains({ "items" }, message) then -- LunarisOT (P0-C1): "job" is CipSoft's line now (N3 block)
		npcHandler:say("I trade Enchanted Chicken Wing for Boots of Haste, Warrior Sweat for 4 Warrior Helmets, Fighting Spirit for 2 Royal Helmet Magic Sulphur for 3 Fire Swords", npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) <= 4 and npcHandler:getTopic(playerId) >= 1 then
		local trade = {
			{ NeedItem = 3079, Ncount = 1, GiveItem = 5891, Gcount = 1 }, -- Enchanted Chicken Wing
			{ NeedItem = 3369, Ncount = 4, GiveItem = 5885, Gcount = 1 }, -- Flask of Warrior's Sweat
			{ NeedItem = 3392, Ncount = 2, GiveItem = 5884, Gcount = 1 }, -- Spirit Container
			{ NeedItem = 3280, Ncount = 3, GiveItem = 5904, Gcount = 1 }, -- Magic Sulphur
		}
		if player:getItemCount(trade[npcHandler:getTopic(playerId)].NeedItem) >= trade[npcHandler:getTopic(playerId)].Ncount then
			player:removeItem(trade[npcHandler:getTopic(playerId)].NeedItem, trade[npcHandler:getTopic(playerId)].Ncount)
			player:addItem(trade[npcHandler:getTopic(playerId)].GiveItem, trade[npcHandler:getTopic(playerId)].Gcount)
			return npcHandler:say("Here you are.", npc, creature)
		else
			npcHandler:say("Sorry but you don't have the item.", npc, creature)
		end
	elseif MsgContains(message, "no") and (npcHandler:getTopic(playerId) >= 1 and npcHandler:getTopic(playerId) <= 5) then
		npcHandler:say("Ok then.", npc, creature)
		npcHandler:setTopic(playerId, 0)
		npcHandler:removeInteraction(npc, creature)
		npcHandler:resetNpc(npc, creature)
	end
	return true
end

local function onTradeRequest(npc, creature)
	local player = Player(creature)

	if player:getStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission03) ~= 3 then
		-- his "permission" answer (CipSoft's s2ward transcript), as the refusal
		npcHandler:say("I am not allowed to trade with you unless Gabel gave you the permission to trade with us.", npc, creature)
		return false
	end

	return true
end

-- LunarisOT (P0-C1 review L3): "permission" (CipSoft's line, s2ward transcript) only to whom Gabel has not allowed the
-- trade; an ally used to be told the same (no source records his answer to one)
keywordHandler:addKeyword({ "permission", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am not allowed to trade with you unless Gabel gave you the permission to trade with us." }, function(player)
	return player:getStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission03) ~= 3
end)

DjinnWar.greeting(keywordHandler, npcHandler, greetCallback)

npcHandler:setMessage(MESSAGE_FAREWELL, "Farewell! May the serene light of the enlightened one rest shine on your travels.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Farewell, human.")
npcHandler:setMessage(MESSAGE_SENDTRADE, "At your service. Just browse through my wares.") -- CipSoft's (s2ward)

npcHandler:setCallback(CALLBACK_ON_TRADE_REQUEST, onTradeRequest)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/djinn_marid.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Darashia/Ashta'daramai/Haroun.txt; copy in deploy/n3/src/djinn): his topics (P0-C1); the trade and the extractions stay in his code
-- highlights of ours (D108, for the owner to confirm): daraman, djinn, efreet, extractions, gabel, haroun, humans, palace, permission, pharaoh, tibia, trade
keywordHandler:addKeyword({ "ashta'daramai", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "This is the name of the humble abode you are currently visiting. After {Daraman} had shown him the true way {Gabel} decided to tear down his former {palace} and to erect the present structure. ...", "Its name is meant as a tribute to the invaluable service Daraman has done to our race." } })
keywordHandler:addKeyword({ "extractions", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's my speciality. I can extract magic sulphur, enchanted chicken wings, fighting spirit and warrior's sweat." })
keywordHandler:addKeyword({ "ab'dendriel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the {humans} have founded impressive communities to the north. I hope their spiritual integrity matches their entrepreneurial spirit." })
keywordHandler:addKeyword({ "extraction", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's my speciality. I can extract magic sulphur, enchanted chicken wings, fighting spirit and warrior's sweat." })
keywordHandler:addKeyword({ "mal'ouquah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That is the name of the Efreets' hideout. It certainly is one filthy hotbed of vice and degeneration." })
keywordHandler:addKeyword({ "fa'hradin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Fa'hradin is a learned man, and this alone is enough to make me respect him. However, I sometimes can't help the feeling that he is lacking spiritual strength." })
keywordHandler:addKeyword({ "kazordoon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the {humans} have founded impressive communities to the north. I hope their spiritual integrity matches their entrepreneurial spirit." })
keywordHandler:addKeyword({ "ankrahmun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ankrahmun has a venerable tradition, but now that heretic fool has acceeded to the throne it has degenerated into a breeding place for wicked heresy." })
keywordHandler:addKeyword({ "ascension", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have heard this is what the {pharaoh} has promised his followers. It is sad to see this wicked sinner is still allowed to spread his heresy!" })
keywordHandler:addKeyword({ "kha'labal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Kha'labal. It makes me sad just to hear that name. Long, long time ago this used to be a garden, you know? ...", "You should have seen it then. You should have seen the springs and the meadows and the flowers. It was a paradise. <sighs>. Oh, this terrible war." } })
keywordHandler:addKeyword({ "melchior", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I remember Melchior. I used to meet him regularly, but strictly in matters of business. He was not really a likeable fellow then. ...", "All money and profit he was, and not as quite as clever as he thought. He made quite a pretty penny by doing business both with us and the {efreet}. ...", "He thought we wouldn't notice, but the truth is we just chose to look the other way." } })
keywordHandler:addKeyword({ "zathroth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "An evil, evil god. He was the creator of my race, but he rejected us because we were not evil enough and far too independent to his taste. For this reason the {djinn} do not worship him anymore, not even those depraved {efreet}. ...", "It is difficult, you know. We djinn had to learn to find our own way, to create a destiny of our own. And although we are not evil by nature the fact that we were created by this fiend was lying like a curse on us. ...", "For a long time we walked in darkness, filled with hate of ourselves and of all creation. But then everything changed. A human came and made us realise how blind we were. ...", "Praise the gods who have spoken to us through {Daraman}! That human taught us how we could overcome our grim heritage and heal the scars that marred our souls. Humility and asceticism are the keys to a fuller existence. ...", "The task may be tedious, but the price that awaits the disciples of the true creed is worth it all." } })
keywordHandler:addKeyword({ "darashia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I understand the {humans} living there are self-indulgent and decadent. I am sure {Daraman} would disapprove of their ways." })
keywordHandler:addKeyword({ "kha'zeel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The Kha'zeel mountains have been created by the gods as a vantage point from where they could watch their creation. ...", "Isn't it uplifting to think that even now we are standing on ground that was blessed by the great creators." } })
keywordHandler:addKeyword({ "bo'ques", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Bo'ques is a cook. Cooking! What a useless craft. If I were {Gabel} I would have little use for a cook such as him, but perhaps not all djinns are as spiritual as {Daraman} would have them be." })
keywordHandler:addKeyword({ "daraman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "How could my unworthy tongue ever find words to praise the enlightened one the way he deserves to be praised? Daraman took the veil from our eyes. He made us realise the extent of our misery. ...", "However, he did much more than that. He showed us a way out. He gave meaning to our lives. The service he has done to my race will never be forgotten." } })
keywordHandler:addKeyword({ "scarabs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The scarab is an ancient species. It's chitinous shell can be turned into excellent armour." })
keywordHandler:addKeyword({ "pharaoh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have heard many a gruesome stories about this presumptuous fool, who calls himself a pharaoh. Such hubris! {Daraman} himself, who was certainly the most divine mortal that ever walked {Tibia}, would never have dared to call himself a god." })
keywordHandler:addKeyword({ "haroun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That is the name my honourable father chose for me." })
keywordHandler:addKeyword({ "alesar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Who? Yes, I... I have never... I mean, I don't know who that is." })
keywordHandler:addKeyword({ "scarab", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The scarab is an ancient species. It's chitinous shell can be turned into excellent armour." })
keywordHandler:addKeyword({ "efreet", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Daraman} has taught us restraint. But I am sure one day those apostates will pay dearly for their sinful rebellion!" })
keywordHandler:addKeyword({ "humans", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Back in the dark days we used to be enemies, the humans and us. But then a human came and radically changed the way we see things. ...", "He taught us to see your race as brothers. Of course... of course we still have lessons to learn, I suppose." } })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the {humans} have founded impressive communities to the north. I hope their spiritual integrity matches their entrepreneurial spirit." })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the {humans} have founded impressive communities to the north. I hope their spiritual integrity matches their entrepreneurial spirit." })
keywordHandler:addKeyword({ "palace", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am a peaceful {djinn}, but with all those stories I have heard I really feel like visiting the palace and to cleanse this place from all the evil and the misbelief infesting that place." })
keywordHandler:addKeyword({ "offer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My task is to buy and sell supplies. We are dealing with magical equipment like rings, amulets, rods and some special items. I can also perform magical {extractions}. If you'd like to see my offers, ask me for a {trade}." })
keywordHandler:addKeyword({ "wares", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My task is to buy and sell supplies. We are dealing with magical equipment like rings, amulets, rods and some special items. I can also perform magical {extractions}. If you'd like to see my offers, ask me for a {trade}." })
keywordHandler:addKeyword({ "gabel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "He is our leader. Not because he desires power or distinction, of course, but because the community needs a guide in spiritual and in worldly matters. ...", "He has accepted this burden with the modesty that is required of a true follower of {Daraman}." } })
keywordHandler:addKeyword({ "malor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That filthy heretic! To me he is the very embodiment of all the evilness and the baseness we {djinn} must leave behind." })
keywordHandler:addKeyword({ "djinn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "That is my race. I like to compare it to iron. It has the potential to be forged into the finest steel, but it does need a lot of work and devotion. ...", "Without that it is nothing but worthless scrap metal. Like our master said in the scriptures: Forge thyself! Be a blade of the true creed! (Book VI, chapter 14, verses 3 and 4)." } })
keywordHandler:addKeyword({ "marid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We are the chosen ones. Those who walk the path to enlightenment with serenity and humility." })
keywordHandler:addKeyword({ "human", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Back in the dark days we used to be enemies, the humans and us. But then a human came and radically changed the way we see things. ...", "He taught us to see your race as brothers. Of course... of course we still have lessons to learn, I suppose." } })
keywordHandler:addKeyword({ "edron", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the {humans} have founded impressive communities to the north. I hope their spiritual integrity matches their entrepreneurial spirit." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the {humans} have founded impressive communities to the north. I hope their spiritual integrity matches their entrepreneurial spirit." })
keywordHandler:addKeyword({ "uthun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Another one of the {pharaoh}'s confused ideas." })
keywordHandler:addKeyword({ "tibia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Despite all the evil that stalks this world it is still a source of endless marvel and joy to me. Like the master said: ...", "'Look at the world and reflect in admiration. For there is peace in a sunset and wisdom in the ocean's neverending melody.' (Book I, chapter 3, verses 2 and 3)." } })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My name is {Haroun}. At your service." })
keywordHandler:addKeyword({ "sell", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My task is to buy and sell supplies. We are dealing with magical equipment like rings, amulets, rods and some special items. I can also perform magical {extractions}. If you'd like to see my offers, ask me for a {trade}." })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We do not have kings. Of the members of our community, {Gabel} is closest to being what you would consider a leader, but he would resent being called by that presumptuous title." })
keywordHandler:addKeyword({ "lamp", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The lamp is a {djinn}'s resting place of choice." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I am a merchant. Though I have not chosen this position for myself I have accepted the task with humility and devotion. ...", "If you have the {permission} of {Gabel} to trade with me, I can sell you some useful magical equipment." } })
keywordHandler:addKeyword({ "akh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Another one of the {pharaoh}'s confused ideas." })
keywordHandler:addKeyword({ "rah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Another one of the {pharaoh}'s confused ideas." })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {
	{ itemName = "axe ring", clientId = 3092, buy = 500, sell = 100 },
	{ itemName = "bronze amulet", clientId = 3056, buy = 100, sell = 50, count = 200 },
	{ itemName = "club ring", clientId = 3093, buy = 500, sell = 100 },
	{ itemName = "elven amulet", clientId = 3082, buy = 500, sell = 100, count = 50 },
	{ itemName = "garlic necklace", clientId = 3083, buy = 100, sell = 50 },
	{ itemName = "life crystal", clientId = 3061, sell = 50 },
	{ itemName = "magic light wand", clientId = 3046, buy = 120, sell = 35 },
	{ itemName = "mind stone", clientId = 3062, sell = 100 },
	{ itemName = "orb", clientId = 3060, sell = 750 },
	{ itemName = "power ring", clientId = 3050, buy = 100, sell = 50 },
	{ itemName = "stealth ring", clientId = 3049, buy = 5000, sell = 200 },
	{ itemName = "stone skin amulet", clientId = 3081, buy = 25000, sell = 500, count = 5 },
	{ itemName = "sword ring", clientId = 3091, buy = 500, sell = 100 },
	{ itemName = "wand of cosmic energy", clientId = 3073, sell = 2000 },
	{ itemName = "wand of decay", clientId = 3072, sell = 1000 },
	{ itemName = "wand of defiance", clientId = 16096, sell = 6500 },
	{ itemName = "wand of draconia", clientId = 8093, sell = 1500 },
	{ itemName = "wand of dragonbreath", clientId = 3075, sell = 200 },
	{ itemName = "wand of everblazing", clientId = 16115, sell = 6000 },
	{ itemName = "wand of inferno", clientId = 3071, sell = 3000 },
	{ itemName = "wand of starstorm", clientId = 8092, sell = 3600 },
	{ itemName = "wand of voodoo", clientId = 8094, sell = 4400 },
	{ itemName = "wand of vortex", clientId = 3074, sell = 100 },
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
