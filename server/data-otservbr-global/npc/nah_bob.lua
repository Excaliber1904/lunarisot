local internalNpcName = "Nah'Bob"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

-- LunarisOT (P0-C1): the name players see is CipSoft's "Nah'bob" (the 15.11 client's NPC list; TibiaWiki's actualname)
npcConfig.name = "Nah'bob"
npcConfig.description = "Nah'bob"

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

	npcHandler:say("<Sighs> Another {customer}! I've only just sat down! What is it, |PLAYERNAME|?", npc, creature)
	npcHandler:setInteraction(npc, creature)

	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	-- LunarisOT (P0-C1 review L1): no keyword answered this, so his question about Melchior (N3) is over: its "yes" and
	-- "no" must not answer the cookie's question
	keywordHandler:reset(creature)

	if MsgContains(message, "cookie") then
		if player:getStorageValue(Storage.Quest.U8_1.WhatAFoolishQuest.Questline) == 31 and player:getStorageValue(Storage.Quest.U8_1.WhatAFoolishQuest.CookieDelivery.Djinn) ~= 1 then
			npcHandler:say("You brought cookies! How nice of you! Can I have one?", npc, creature)
			npcHandler:setTopic(playerId, 1)
		end
	elseif MsgContains(message, "yes") then
		if npcHandler:getTopic(playerId) == 1 then
			if not player:removeItem(130, 1) then
				npcHandler:say("You have no cookie that I'd like.", npc, creature)
				npcHandler:setTopic(playerId, 0)
				return true
			end

			player:setStorageValue(Storage.Quest.U8_1.WhatAFoolishQuest.CookieDelivery.Djinn, 1)
			if player:getCookiesDelivered() == 10 then
				player:addAchievement("Allow Cookies?")
			end

			npc:getPosition():sendMagicEffect(CONST_ME_GIFT_WRAPS)
			npcHandler:say("You see, good deeds like this will ... YOU ... YOU SPAWN OF EVIL! I WILL MAKE SURE THE MASTER LEARNS ABOUT THIS!", npc, creature)
			npcHandler:removeInteraction(npc, creature)
			npcHandler:resetNpc(npc, creature)
		end
	elseif MsgContains(message, "no") then
		if npcHandler:getTopic(playerId) == 1 then
			npcHandler:say("I see.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	end
	return true
end

local function onTradeRequest(npc, creature)
	local player = Player(creature)
	local playerId = player:getId()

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

npcHandler:setMessage(MESSAGE_FAREWELL, "Bye now, Neutrala |PLAYERNAME|. Visit old Bob again one day!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Bye then.")
npcHandler:setMessage(MESSAGE_SENDTRADE, "Yeah, yeah. Just browse through my wares.") -- CipSoft's (s2ward)

npcHandler:setCallback(CALLBACK_ON_TRADE_REQUEST, onTradeRequest)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/djinn_marid.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Darashia/Ashta'daramai/Nah'Bob.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1; not his "job", which the recording addresses to a lady); the trade stays in his code
-- highlights of ours (D108, for the owner to confirm): alesar, ankrahmun, baa'leal, bo'ques, bob, brother, daraman, djinn, efreet, gabel, haroun, humans, malor, nah'bob, trade
keywordHandler:addKeyword({ "ab'dendriel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You are talking about some human place, aren't you?" })
keywordHandler:addKeyword({ "ascension", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yeah right. I don't know what it is about you {humans}. I have rarely met a human who did not have his head filled with some crazy religious idea." })
keywordHandler:addKeyword({ "fa'hradin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I think Fa'hradin has stopped taking things too seriously long time ago. You just got to love the old cynic." })
keywordHandler:addKeyword({ "ankrahmun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I know Ankrahmun - I've been there before. Lots of pyramids and stuff. Wicked." })
keywordHandler:addKeyword({ "kazordoon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You are talking about some human place, aren't you?" })
keywordHandler:addKeyword({ "kha'labal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Did you know that desert used to be fertile land? You should have seen it. It was all lush and verdant - a veritable paradise. ...", "There were flowers and birds everywhere, and more delicious food anybody could ever eat. ...", "But then that blockhead {Baa'leal} decided it was a good idea to burn it all down. Damn those stupid {Efreet}!" } })
keywordHandler:addKeyword({ "customer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My job around here is to buy and sell weapons, armors, helmets, legs, and shields. If you'd like to see my offers, ask me for a {trade}." })
keywordHandler:addKeyword({ "zathroth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say Zathroth created us because he wanted us to be mindless, greedy killing machines. Well, I'm not so sure about some of the {Efreet}, but as for me I think he's done a lousy job." })
local n3Question1 = keywordHandler:addKeyword({ "melchior", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Of course I remember old Melchior. He used to come up here regularly. Is he dead?" })
n3Question1:addChildKeyword({ "yes", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Oh. Well, I suppose that is bad. For him, anyway.", reset = true })
n3Question1:addChildKeyword({ "no", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "So the old skinflint is still alive? Amazing! I could have sworn the {Efreet} knocked the stuffing out of him. No human can fool a {djinn} for long, you know.", reset = true })
keywordHandler:addKeyword({ "baa'leal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Baa'leal? Of course I remember old bulldog face. I wasn't surprised at all when I heard that he sided with {Malor}. Wasn't a great loss anyway. ...", "He may be one mean {djinn}, but he is thicker than a senile ox. To think Malor made him his lieutenant <laughs>!" } })
keywordHandler:addKeyword({ "darashia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say Darashia is full of relaxed people. To me that sounds like a good place to be." })
keywordHandler:addKeyword({ "kha'zeel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I like the Kha'zeel mountains. It is true they are boring as hell, but personally I don't mind boredom. I hate excitement. Whenever somebody said 'Oh-that's-gonna-be-so-exciting' some really, really bad thing happened." })
keywordHandler:addKeyword({ "nah'bob", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I don't like that name. Call me {Bob}." })
keywordHandler:addKeyword({ "daraman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah yes. Daraman. The old prophet. Well - he was all right, I guess. But I am not sure I agree with him on all matters. I mean - that thing about asceticism... I think he was a bit extreme there." })
keywordHandler:addKeyword({ "pharaoh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The pharaoh? I have heard about that guy. That man is as mad as a march hare." })
keywordHandler:addKeyword({ "brother", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Haroun} is {Alesar}'s brother. Don't talk to him about it, though. Haroun may be a zealous fool, but he's all right. He has suffered enough." })
keywordHandler:addKeyword({ "bo'ques", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Honestly, if I did not have any other reason for hanging out here Bo'ques's cooking would make me stay." })
keywordHandler:addKeyword({ "scarabs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yuk! I wouldn't eat that!" })
keywordHandler:addKeyword({ "palace", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The palace in {Ankrahmun} used to be a place of orgies and of all kinds of debauchery. Aah - those were the days...!" })
keywordHandler:addKeyword({ "alesar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I know Alesar. Ran off to the {Efreet}, didn't he? Weird story. Always used to be such fanatic followers of {Daraman}, he and his {brother}. ...", "I guess that happens when you get all freaky about some silly idea. I'm sure that wouldn't have happened if he had taken a more relaxed approach to things. ...", "I remember how I always told him to chill out. But he was stubborn as a headstrong donkey. Just like his brother." } })
keywordHandler:addKeyword({ "haroun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Ah yes - Haroun. My esteemed fellow trader. Stiff like a butler and boring like a tax collector. He is a devout follower of {Daraman}, but I think he seriously misunderstood his teachings. ...", "I don't think it was the old prophet's intention to rid this world of laughter and of smiles." } })
keywordHandler:addKeyword({ "humans", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I have nothing against humans. ...", "Sure, there are always those who want to steal from you. ...", "Or blackmail you. ...", "Or torture you. ...", "Or just kill you for no reason. ...", "But all in all I think humans are amusing little people." } })
keywordHandler:addKeyword({ "scarab", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yuk! I wouldn't eat that!" })
keywordHandler:addKeyword({ "efreet", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The Efreet are a bunch of freaked out loonies, believe me. Nothing but 'war!' and 'domination!' and 'world rule!' all day long. Those people shoud chill out a bit." })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You are talking about some human place, aren't you?" })
keywordHandler:addKeyword({ "offer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My job around here is to buy and sell weapons, armors, helmets, legs, and shields. If you'd like to see my offers, ask me for a {trade}." })
keywordHandler:addKeyword({ "wares", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My job around here is to buy and sell weapons, armors, helmets, legs, and shields. If you'd like to see my offers, ask me for a {trade}." })
keywordHandler:addKeyword({ "gabel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He's the boss around here. You know - the big {djinn}. He's all right." })
keywordHandler:addKeyword({ "malor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Now THAT djnn really means stress. Too bad that doofus of an orc king freed him from his prison in the lamp. {Gabel} should have gotten rid of Malor for good when had the chance to do so." })
keywordHandler:addKeyword({ "djema", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The little girl djema is bored out of her mind here so she often comes round. We've always had a barrel of laughs together, she and me - playing chess, telling stories, playing tricks on {Haroun}. ...", "I really like her. I will miss her lots when she's gone. <clears his throat> Hey! Don't tell her I have said that, ok?" } })
keywordHandler:addKeyword({ "djinn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes, I am a djinn. How long did it take you to notice?" })
keywordHandler:addKeyword({ "human", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I have nothing against humans. ...", "Sure, there are always those who want to steal from you. ...", "Or blackmail you. ...", "Or torture you. ...", "Or just kill you for no reason. ...", "But all in all I think humans are amusing little people." } })
keywordHandler:addKeyword({ "marid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I guess I am one. I don't know why because I'm not really into all that {Daraman} stuff about ascetism, you know. ...", "But then, I don't like the Efreets' gibberish about war and world domination, either. ...", "In the end I chose the side which seemed more tolerant towards attitudes that are a bit... different. And that was clearly the Marid. ...", "Besides, {Bo'ques} chose to side with {Gabel}. And I would have hated never to eat his cooking again. Did you ever try his Chat d'Aramignon?" } })
keywordHandler:addKeyword({ "tibia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It's a mad, mad world." })
keywordHandler:addKeyword({ "edron", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You are talking about some human place, aren't you?" })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You are talking about some human place, aren't you?" })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, my name is {Nah'bob}, but I don't like it. Just call me {Bob}." })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "King? We do not have kings. Not anymore." })
keywordHandler:addKeyword({ "bob", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yep, that's me." })
npcHandler:setMessage(MESSAGE_FAREWELL, "Bye now, |PLAYERNAME|. Visit old Bob again one day!")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {
	{ itemName = "angelic axe", clientId = 7436, sell = 5000 },
	{ itemName = "blue robe", clientId = 3567, sell = 10000 },
	{ itemName = "bonelord shield", clientId = 3418, buy = 7000, sell = 1200 },
	{ itemName = "boots of haste", clientId = 3079, sell = 30000 },
	{ itemName = "broadsword", clientId = 3301, sell = 500 },
	{ itemName = "butcher's axe", clientId = 7412, sell = 18000 },
	{ itemName = "crown armor", clientId = 3381, sell = 12000 },
	{ itemName = "crown helmet", clientId = 3385, sell = 2500 },
	{ itemName = "crown legs", clientId = 3382, sell = 12000 },
	{ itemName = "crown shield", clientId = 3419, sell = 8000 },
	{ itemName = "crusader helmet", clientId = 3391, sell = 6000 },
	{ itemName = "dragon lance", clientId = 3302, sell = 9000 },
	{ itemName = "dragon shield", clientId = 3416, sell = 4000 },
	{ itemName = "fiery spike sword", clientId = 660, sell = 1000 },
	{ itemName = "fiery war hammer", clientId = 674, sell = 1200 },
	{ itemName = "earth spike sword", clientId = 779, sell = 1000 },
	{ itemName = "earth war hammer", clientId = 793, sell = 1200 },
	{ itemName = "energy spike sword", clientId = 794, sell = 1000 },
	{ itemName = "energy war hammer", clientId = 810, sell = 1200 },
	{ itemName = "fire axe", clientId = 3320, sell = 8000 },
	{ itemName = "fire sword", clientId = 3280, sell = 4000 },
	{ itemName = "glorious axe", clientId = 7454, sell = 3000 },
	{ itemName = "guardian shield", clientId = 3415, sell = 2000 },
	{ itemName = "ice rapier", clientId = 3284, sell = 1000 },
	{ itemName = "icy spike sword", clientId = 679, sell = 1000 },
	{ itemName = "icy war hammer", clientId = 693, sell = 1200 },
	{ itemName = "noble armor", clientId = 3380, buy = 8000, sell = 900 },
	{ itemName = "obsidian lance", clientId = 3313, buy = 3000, sell = 500 },
	{ itemName = "phoenix shield", clientId = 3439, sell = 16000 },
	{ itemName = "queen's sceptre", clientId = 7410, sell = 20000 },
	{ itemName = "royal helmet", clientId = 3392, sell = 30000 },
	{ itemName = "shadow sceptre", clientId = 7451, sell = 10000 },
	{ itemName = "spike sword", clientId = 3271, buy = 8000, sell = 1000 },
	{ itemName = "thaian sword", clientId = 7391, sell = 16000 },
	{ itemName = "war hammer", clientId = 3279, buy = 10000, sell = 1200 },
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
