local internalNpcName = "Bo'Ques"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

-- LunarisOT (P0-C1): the name players see is CipSoft's "Bo'ques" (the 15.11 client's NPC list; TibiaWiki's actualname)
npcConfig.name = "Bo'ques"
npcConfig.description = "Bo'ques"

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

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Now, where was I..." },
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

	if player:getStorageValue(Storage.Quest.U7_4.DjinnWar.Faction.Greeting) == -1 then
		npcHandler:say({
			"Hahahaha! ...",
			"|PLAYERNAME|, that almost sounded like the word of greeting. Humans - cute they are!",
		}, npc, creature)
		DjinnWar.refuse(npcHandler, npc, creature)
		return false
	end

	if DjinnWar.joined(player, "marid") then
		npcHandler:say("Hey! A human! What are you doing in my kitchen, |PLAYERNAME|?", npc, creature)
	else
		DjinnWar.refuse(npcHandler, npc, creature)
		return false
	end

	npcHandler:setInteraction(npc, creature)

	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local missionProgress = player:getStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission01)
	if MsgContains(message, "recipe") or MsgContains(message, "recipes") or MsgContains(message, "mission") then -- (CipSoft: "recipe", "recipes")
		if missionProgress < 1 then
			npcHandler:say({
				"My collection of recipes is almost complete. There are only but a few that are missing. ...",
				"Hmmm... now that we talk about it. There is something you could help me with. Are you interested?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 1)
		elseif missionProgress == 1 then
			npcHandler:say("I already told you about the recipes I am missing, now please try to find a cookbook of the dwarven kitchen.", npc, creature)
		else
			-- CipSoft's line once the cookbook is delivered (s2ward transcript, "recipe" and "recipes")
			npcHandler:say("Thank you for helping me retrieve the recipes I was missing.", npc, creature)
		end
	elseif MsgContains(message, "cookbook") then
		if missionProgress == -1 then
			npcHandler:say({
				"I'm preparing the {food} for all djinns in {Ashta'daramai}. ...",
				"Therefore, I'm what is commonly called a cook, although I do not like that word too much. It is vulgar. I prefer to call myself 'chef'.",
			}, npc, creature)
		elseif missionProgress == 1 then
			npcHandler:say("Do you have the cookbook of the dwarven kitchen with you? Can I have it?", npc, creature)
			npcHandler:setTopic(playerId, 2)
		else
			npcHandler:say("Thanks again, for bringing me that book!", npc, creature)
		end
	elseif npcHandler:getTopic(playerId) == 1 then
		if MsgContains(message, "yes") then
			npcHandler:say({
				"Fine! Even though I know so many recipes, I'm looking for the description of some dwarven meals. ...",
				"So, if you could bring me a cookbook of the dwarven kitchen I will reward you well.", -- TibiaWiki's transcript
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Start, 1)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission01, 1)
		elseif MsgContains(message, "no") then
			npcHandler:say("Well, too bad.", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif npcHandler:getTopic(playerId) == 2 then
		if MsgContains(message, "yes") then
			if not player:removeItem(3234, 1) then
				npcHandler:say("Too bad. I must have this book.", npc, creature)
				return true
			end

			npcHandler:say({
				"The book! You have it! Let me see! <browses the book> ...",
				"Dragon Egg Omelette, Dwarven beer sauce... it's all there. This is great! Here is your well-deserved reward. ...",
				"Incidentally, I have talked to Fa'hradin about you during dinner. I think he might have some work for you. Why don't you talk to him about it?",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission01, 2)
			player:addItem(3029, 3)
		elseif MsgContains(message, "no") then
			npcHandler:say("Too bad. I must have this book.", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	end
	return true
end

DjinnWar.greeting(keywordHandler, npcHandler, greetCallback)

npcHandler:setMessage(MESSAGE_FAREWELL, "Goodbye. I am sure you will come back for more. They all do.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Goodbye. I am sure you will come back for more. They all do.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/djinn_marid.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Darashia/Ashta'daramai/Bo'Ques.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1); the recipes, the cookbook and the mission stay in his quest code
-- highlights of ours (D108, for the owner to confirm): ashta'daramai, bo'ques, djinn, efreet, food, gabel, humans, kitchen, lamp, pharaoh, recipes, tibia
keywordHandler:addKeyword({ "ashta'daramai", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's our little fortress - our home. Nice, isn't it? I find it inspirational, although I find the culinary facilities could do with some improvements." })
keywordHandler:addKeyword({ "ab'dendriel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, the northern cities. One day I will start an extensive culinary expedition there. I have this dream of writing some sort of culinary guide, you know. Isn't that a great idea?" })
keywordHandler:addKeyword({ "connoisseur", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes! That's it! I have always trouble with pronouncing that damn word. A conno... conni... ah, hang it all!" })
keywordHandler:addKeyword({ "mal'ouquah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah yes. The {Efreet}'s notorious fortress. I've never been there. That's no place for an artist such as myself." })
keywordHandler:addKeyword({ "kha'labal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Such a shame about that land. It wasn't always a desert, you know. That land was a garden, a veritable paradise. Just the thought of the fruit that used to grow there makes my mouth water <sighs>. Well, guess who messed it up." })
keywordHandler:addKeyword({ "kazordoon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, the northern cities. One day I will start an extensive culinary expedition there. I have this dream of writing some sort of culinary guide, you know. Isn't that a great idea?" })
keywordHandler:addKeyword({ "ankrahmun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "No {djinn} who is in his right state of mind would want to go there! What for? The land is ruled by an undead nut case, and from what I've heard his subjects are no better." })
keywordHandler:addKeyword({ "fa'hradin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That {djinn} is so engrossed in his work! I constantly have to remind him to eat because if I didn't, he would simply forget. Forgetting to eat! Can you imagine that?" })
keywordHandler:addKeyword({ "ascension", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "As far as I know that is one of the {Pharaoh}'s crazy ideas. Just a load of nonsense." })
keywordHandler:addKeyword({ "kha'zeel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "These mountains are a nice place to live in, but {food}-wise they are pretty lousy. We basically import everything we eat from the lowlands, trading them for magic trinkets and for gold. ...", "The only plants that grow well in these mountains are potatoes, and they are not really my idea of Haute Cuisine." } })
keywordHandler:addKeyword({ "darashia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I've heard good things about this place. I understand the caliph is a true gourmet. People who eat good {food} can't be bad, that's what I say." })
keywordHandler:addKeyword({ "zathroth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "That's a sad story, and like most djinns I dislike talking about it. Let's put it this way. Once there was a great cook who worked hard to prepare the finest meal of his life. ...", "But when he found that the product of his efforts did not meet his expectations he just ditched it even though it was wonderfully unique in its own special way. ...", "You know what I think? I think Zathroth was a bad cook." } })
keywordHandler:addKeyword({ "melchior", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah yes, the trader - right? I remember him. He used to travel the mountains with his mule. A tough haggler and a real scrooge, he was. I thought he had fallen down a cliff with all his money." })
keywordHandler:addKeyword({ "kitchen", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I'm preparing the {food} for all djinns in {Ashta'daramai}. ...", "Therefore, I'm what is commonly called a cook, although I do not like that word too much. It is vulgar. I prefer to call myself 'chef'." } })
keywordHandler:addKeyword({ "bo'ques", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You want Bo'ques? Well, you've found him, I'd say." })
keywordHandler:addKeyword({ "daraman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Ah yes. That human WAS special, believe me. Did you know I talked to him myself, back in those days? In fact, I even had an argument with him because he dared to insult my work! He drove me mad when he called me a self-indulgent glutton. ...", "But you know, eventually we came to respect each other! He taught me to stress quality rather than quantity, and he came to appreciate my 'Chilli con Cobra'. Today I know that having met him was a major step forward in my development as a culinary artist." } })
keywordHandler:addKeyword({ "pharaoh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Apparently he is an undead! And what's worse, he actually chose that fate for himself! Undead! Imagine that! Never sleep, never laugh, and worst of all: Never eat!" })
keywordHandler:addKeyword({ "humans", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I totally agree with {Gabel} that djinns and humans can learn from each other. ...", "Take cooking, for example. It has such a long tradition among humans - even I could still learn a thing or two from the famous cooks at king Tibianus' court!" } })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, the northern cities. One day I will start an extensive culinary expedition there. I have this dream of writing some sort of culinary guide, you know. Isn't that a great idea?" })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, the northern cities. One day I will start an extensive culinary expedition there. I have this dream of writing some sort of culinary guide, you know. Isn't that a great idea?" })
keywordHandler:addKeyword({ "efreet", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "A bunch of ignorants and primitives, that's what they are. You should see the things they eat! ...", "You know they serve ketchup with just about every kind of meal! Ketchup! Oh, those barbarians." } })
keywordHandler:addKeyword({ "alesar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah - that guy. You probably don't know it, but nobody around here likes to hear that name. It brings back painful memories, you know. His betrayal was such a heavy blow to us. I think I will never understand what made him do it? It's a mystery." })
keywordHandler:addKeyword({ "palace", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Who would like to live in a palace if there is never the delicious smell of freshly prepared {food}! I wouldn't want to live there. Neither for love nor for money." })
keywordHandler:addKeyword({ "human", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I totally agree with {Gabel} that djinns and humans can learn from each other. ...", "Take cooking, for example. It has such a long tradition among humans - even I could still learn a thing or two from the famous cooks at king Tibianus' court!" } })
keywordHandler:addKeyword({ "tibia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It may be that this world is wide and full of adventure, but to be honest I'm not at all keen to see it myself. A comfortable {lamp} to sleep in and a well-equipped {kitchen} is all I need." })
keywordHandler:addKeyword({ "edron", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, the northern cities. One day I will start an extensive culinary expedition there. I have this dream of writing some sort of culinary guide, you know. Isn't that a great idea?" })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, the northern cities. One day I will start an extensive culinary expedition there. I have this dream of writing some sort of culinary guide, you know. Isn't that a great idea?" })
keywordHandler:addKeyword({ "gabel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He's my boss. A most loyal customer and a real con... conni... well, a man of taste, at any rate. His favourite dish is Scarabée au Vin served with onions and rice." })
keywordHandler:addKeyword({ "djinn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "That's our race. It has seen better days, you know. ...", "It would have been better for us all if more djinns would share my interest in cooking. But no! Bashing each others' heads in is the only thing they are good at! Vandals and trogo ...trogli ... and cavemen, that's what they are!" } })
keywordHandler:addKeyword({ "marid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's us - the loyalists who have remained faithful to {Gabel} and to good cooking." })
keywordHandler:addKeyword({ "djema", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Djema is a nice girl, but she eats so little. It's frustrating, really. {Humans} and their little stomachs!" })
keywordHandler:addKeyword({ "uthun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hm. Is that some exotic spice? Hang on, I know! It is a kind of lizard stew - right?" })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My name is {Bo'ques}. Perhaps you know my name from a restaurant guide." })
keywordHandler:addKeyword({ "food", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I know many {recipes} for preparing the finest food on Darama and maybe even whole {Tibia}!" })
keywordHandler:addKeyword({ "chef", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Chef sounds nice, doesn't it? Well... I must admit I do not really know what it means, but it certainly sounds classy." })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Gabel} used to be king, you know. I must confess I miss those days a bit because I was allowed to carry the title of his royal majesty's personal cook. Ah, those were the days." })
keywordHandler:addKeyword({ "lamp", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You would not believe it, but those lamps are actually quite comfy. And on top of that they are immensely practical! Did you ever try to put one of your beds into your pocket?" })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I'm preparing the {food} for all djinns in {Ashta'daramai}. ...", "Therefore, I'm what is commonly called a cook, although I do not like that word too much. It is vulgar. I prefer to call myself 'chef'." } })
keywordHandler:addKeyword({ "war", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I've never been much of a warrior, but I will storm into battle swinging my meat cleaver if necessary. We simply must win this war!" })
keywordHandler:addKeyword({ "akh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hm. Is that some exotic spice? Hang on, I know! It is a kind of lizard stew - right?" })
keywordHandler:addKeyword({ "rah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hm. Is that some exotic spice? Hang on, I know! It is a kind of lizard stew - right?" })
npcHandler:setMessage(MESSAGE_FAREWELL, "Goodbye. I'm sure you will come back for more. They all do.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Goodbye. I'm sure you will come back for more. They all do.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
