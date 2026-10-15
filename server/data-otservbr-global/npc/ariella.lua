local internalNpcName = "Ariella"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 155,
	lookHead = 115,
	lookBody = 3,
	lookLegs = 1,
	lookFeet = 76,
	lookAddons = 2,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Have a drink in Meriana's only tavern!" },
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

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if MsgContains(message, "cookie") then
		if player:getStorageValue(Storage.Quest.U8_1.WhatAFoolishQuest.Questline) == 31 and player:getStorageValue(Storage.Quest.U8_1.WhatAFoolishQuest.CookieDelivery.Ariella) ~= 1 then
			npcHandler:say("So you brought a cookie to a pirate?", npc, creature)
			npcHandler:setTopic(playerId, 1)
		end
	elseif MsgContains(message, "addon") and player:getStorageValue(Storage.Quest.U7_8.PirateOutfits.PirateBaseOutfit) == 1 then
		npcHandler:say("You mean my hat? Well, I might have another one just like that, but I won't simply give it away, even if you earned our trust. You'd have to fulfil a task first.", npc, creature)
		npcHandler:setTopic(playerId, 2)
	elseif npcHandler:getTopic(playerId) == 2 and MsgContains(message, "task") then
		npcHandler:say("Your task is to bring me the shirt of the Lethal Lissy, the sabre of Ron the Ripper, the hat of Brutus Bloodbeard and the eye patch of Deadeye Devious. Did you succeed?", npc, creature)
		npcHandler:setTopic(playerId, 5)
	elseif MsgContains(message, "mission") then
		-- LunarisOT (P0-D): her two missions on her own storage, in any order with the other town missions; a whisper
		-- beer from Karl's trade counts too (CipSoft's trade data sells it there); lib/quests/the_shattered_isles.lua
		local SI = ShatteredIsles
		SI.migrate(player)
		local step = player:getStorageValue(SI.ST.SabrehavenAriella)
		npcHandler:setTopic(playerId, 0)
		if not SI.askingAround(player) then
			return true
		elseif step < SI.ARIELLA.BREAD_ASKED then
			npcHandler:say("You know, we have plenty of rum here but we lack some basic food. Especially food that easily becomes mouldy is a problem. Bring me 100 breads and you will help me a lot.", npc, creature)
			player:setStorageValue(SI.ST.SabrehavenAriella, SI.ARIELLA.BREAD_ASKED)
		elseif step == SI.ARIELLA.BREAD_ASKED then
			npcHandler:say("Are you here to bring me the 100 pieces of bread that I requested?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif step == SI.ARIELLA.BREAD_DONE then
			npcHandler:say({
				"The sailors always tell tales about the famous beer of Carlin. You must know, alcohol is forbidden in that city. ...",
				"The beer is served in a secret whisper bar anyway. Bring me a sample of the whisper beer, NOT the usual beer but whisper beer. I hope you are listening.",
			}, npc, creature)
			player:setStorageValue(SI.ST.SabrehavenAriella, SI.ARIELLA.BEER_ASKED)
		elseif step == SI.ARIELLA.BEER_ASKED then
			npcHandler:say("Did you get a sample of the whisper beer from Carlin?", npc, creature)
			npcHandler:setTopic(playerId, 4)
		else
			-- CipSoft's transcript (s2ward, Ariella)
			npcHandler:say("I have no further missions for you, sorry.", npc, creature)
		end
	elseif MsgContains(message, "yes") then
		if npcHandler:getTopic(playerId) == 1 then
			if not player:removeItem(130, 1) then
				npcHandler:say("You have no cookie that I'd like.", npc, creature)
				npcHandler:setTopic(playerId, 0)
				return true
			end

			player:setStorageValue(Storage.Quest.U8_1.WhatAFoolishQuest.CookieDelivery.Ariella, 1)
			if player:getCookiesDelivered() == 10 then
				player:addAchievement("Allow Cookies?")
			end

			npc:getPosition():sendMagicEffect(CONST_ME_GIFT_WRAPS)
			npcHandler:say("How sweet of you ... Uhh ... OH NO ... Bozo did it again. Tell this prankster I'll pay him back.", npc, creature)
			npcHandler:removeInteraction(npc, creature)
			npcHandler:resetNpc(npc, creature)
		elseif npcHandler:getTopic(playerId) == 3 then
			npcHandler:setTopic(playerId, 0)
			local SI = ShatteredIsles
			if player:getStorageValue(SI.ST.SabrehavenAriella) == SI.ARIELLA.BREAD_ASKED then
				if player:removeItem(3600, 100) then
					npcHandler:say("What a joy. At least for a few days adequate supply is ensured.", npc, creature)
					player:setStorageValue(SI.ST.SabrehavenAriella, SI.ARIELLA.BREAD_DONE)
					SI.townMissionFinished(player)
				else
					npcHandler:say("Come back when you got all necessary items.", npc, creature)
				end
			end
		elseif npcHandler:getTopic(playerId) == 4 then
			npcHandler:setTopic(playerId, 0)
			local SI = ShatteredIsles
			if player:getStorageValue(SI.ST.SabrehavenAriella) == SI.ARIELLA.BEER_ASKED then
				if player:removeItem(6106, 1) then
					npcHandler:say("Thank you very much. I will test this beauty in privacy.", npc, creature)
					player:setStorageValue(SI.ST.SabrehavenAriella, SI.ARIELLA.BEER_DONE)
					SI.townMissionFinished(player)
				else
					npcHandler:say("Come back when you got the necessary item.", npc, creature)
				end
			end
		elseif npcHandler:getTopic(playerId) == 5 and player:getStorageValue(Storage.Quest.U7_8.PirateOutfits.PirateHatAddon) == -1 then
			if player:getItemCount(6101) > 0 and player:getItemCount(6102) > 0 and player:getItemCount(6100) > 0 and player:getItemCount(6099) > 0 then
				if player:removeItem(6101, 1) and player:removeItem(6102, 1) and player:removeItem(6100, 1) and player:removeItem(6099, 1) then
					npcHandler:say("INCREDIBLE! You have found all four of them! |PLAYERNAME|, you have my respect. You more than deserve this hat. There you go.", npc, creature)
					player:getPosition():sendMagicEffect(CONST_ME_MAGIC_RED)
					player:addOutfitAddon(155, 2)
					player:addOutfitAddon(151, 2)
					player:setStorageValue(Storage.Quest.U7_8.PirateOutfits.PirateHatAddon, 1)
				end
			else
				npcHandler:say("You do not have all the required items.", npc, creature)
				npcHandler:setTopic(playerId, 0)
			end
		end
	elseif MsgContains(message, "no") then
		if npcHandler:getTopic(playerId) == 1 then
			npcHandler:say("I see.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		elseif npcHandler:getTopic(playerId) == 2 then
			npcHandler:say("Alright then. Come back when you got all neccessary items.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	end

	return true
end

-- LunarisOT (P0-D): CipSoft's greeting and goodbye (s2ward transcript, Ariella)
npcHandler:setMessage(MESSAGE_GREET, "Hi there |PLAYERNAME|, and welcome to my {tavern}.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/shattered_isles.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/.../Ariella.txt; copy in deploy/n3/src/shattered_isles): the plain topics (P0-D); the quest's words stay in the NPC's quest code (lib/quests/the_shattered_isles.lua)
-- highlights of ours (D108, for the owner to confirm): chondur, drinks, food, fruits, governor, liberty bay, rum, sugar, tavern, thais, trade
keywordHandler:addKeyword({ "liberty bay", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Liberty Bay was once my home but I feel comfortable here too. There is nothing that I really miss." })
keywordHandler:addKeyword({ "plantation", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Did you know that they harvest the {sugar} canes with fire?" })
keywordHandler:addKeyword({ "wyrmslicer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The others say he's quite competent and makes life hard for us and our ships." })
keywordHandler:addKeyword({ "charlotta", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Can you imagine that she was already old when I was a little girl?" })
keywordHandler:addKeyword({ "excalibug", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "If you ever stumble upon that weapon, I know some persons that are interested in buying it for a decent price." })
keywordHandler:addKeyword({ "ferumbras", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The regulars often tell stories about this evil mage. Some claim to have heard his laughter in the howling of a storm." })
keywordHandler:addKeyword({ "governor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The governor is just a Venorean puppet." })
keywordHandler:addKeyword({ "loveless", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He and the {governor} are good pals. Loveless' wishes are the governor's commands." })
keywordHandler:addKeyword({ "theodore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He and the {governor} are good pals. Loveless' wishes are the governor's commands." })
keywordHandler:addKeyword({ "chondur", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is a strange fellow, but given his profession, he's probably supposed to behave in a strange way." })
keywordHandler:addKeyword({ "natives", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We feel ourselves as natives of these isles." })
keywordHandler:addKeyword({ "striker", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ray is our leader. He neither was elected nor asked for this position. He's just the best captain we have and he is very smart." })
keywordHandler:addKeyword({ "tristan", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "A young knight from {Thais} who defeated some of our best men in combat." })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Carlin is too far away to be of any concern for us." })
keywordHandler:addKeyword({ "isolde", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "A paladin that rarely leaves the bastion." })
keywordHandler:addKeyword({ "pirate", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The true pirates are those that give us a bad name. They operate from a place called the Howling Grotto as far as I know. I have no clue where that might be though." })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say that Venore is responsible for many bad things that have happened to {Liberty Bay}. We made them pay for what they did to us and we'll continue to do so until these moneybags give up and retreat." })
keywordHandler:addKeyword({ "voodoo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "No talks about magic and that stuff in my {tavern}!" })
keywordHandler:addKeyword({ "tavern", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I can offer you {food} and {drinks}. I also offer juice squeezers. If you like to see my offers, ask me for a {trade}." })
keywordHandler:addKeyword({ "drinks", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, we usually drink {rum} here, but right now we're running dry. However, I sell juice squeezers to make fruit juice. If you're interested, ask me for a {trade}." })
keywordHandler:addKeyword({ "fruits", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have bananas, apples, oranges, strawberries, melons, pumpkins, blueberries, mangoes and pears, sweety. Just ask me for a {trade}." })
keywordHandler:addKeyword({ "quara", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The fishmen are terrifying. They are the nightmare that lurks in the depths of the sea." })
keywordHandler:addKeyword({ "sugar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Rum} is made of sugar." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "For all what I have heard of my regulars, it is a loud and crowded town." })
keywordHandler:addKeyword({ "cake", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Sorry, but I'm all out of stock." })
keywordHandler:addKeyword({ "cult", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Chondur} looks out that our little community does not get associated with that cult." })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I wish that fine king would walk in here some day. Boy, I'd give him a piece of my mind for sure." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My name is Ariella, sweety." })
keywordHandler:addKeyword({ "food", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Are you looking for food? I have cheese, ham, and meat as well as a variety of {fruits}. Just ask me for a {trade}." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I run this {tavern}. If you know anything about sailors, you will know what an essential job that is <wink>." })
keywordHandler:addKeyword({ "rum", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Rum is a sailor's lifeblood." })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {
	{ itemName = "banana", clientId = 3587, buy = 5 },
	{ itemName = "blueberry", clientId = 3588, buy = 1 },
	{ itemName = "cheese", clientId = 3607, buy = 6 },
	{ itemName = "ham", clientId = 3582, buy = 8 },
	{ itemName = "juice squeezer", clientId = 5865, buy = 100 },
	{ itemName = "mango", clientId = 5096, buy = 10 },
	{ itemName = "meat", clientId = 3577, buy = 5 },
	{ itemName = "melon", clientId = 3593, buy = 10 },
	{ itemName = "orange", clientId = 3586, buy = 10 },
	{ itemName = "pear", clientId = 3584, buy = 5 },
	{ itemName = "pineapple", clientId = 11459, buy = 12 },
	{ itemName = "pumpkin", clientId = 3594, buy = 10 },
	{ itemName = "red apple", clientId = 3585, buy = 5 },
	{ itemName = "strawberry", clientId = 3591, buy = 2 },
	{ itemName = "valentine's cake", clientId = 6392, buy = 100 },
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
