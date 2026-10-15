local internalNpcName = "Fa'Hradin"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

-- LunarisOT (P0-C1): the name players see is CipSoft's "Fa'hradin" (the 15.11 client's NPC list; TibiaWiki's actualname)
npcConfig.name = "Fa'hradin"
npcConfig.description = "Fa'hradin"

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

	npcHandler:say("Aaaah... what have we here. A human - interesting. And such an ugly specimen, too... All right, human |PLAYERNAME|. How can I help you?", npc, creature)
	npcHandler:setInteraction(npc, creature)

	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local missionProgress = player:getStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission02)
	-- (an answer to his question comes first: "yes, here's the report" is a yes; P0-C1 review L2)
	local answering = npcHandler:getTopic(playerId) == 1 and (MsgContains(message, "yes") or MsgContains(message, "no"))
	-- LunarisOT (P0-C1): CipSoft's words for it (s2ward transcript: "mission / report / spy / work")
	if not answering and (MsgContains(message, "mission") or MsgContains(message, "report") or MsgContains(message, "spyreport") or MsgContains(message, "spy") or MsgContains(message, "work")) then
		if player:getStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission01) ~= 2 then
			npcHandler:say("Looking for work, are you? Well, it's very tempting, you know, but I'm afraid we do not really employ beginners. Perhaps our cook could need a helping hand in the kitchen.", npc, creature)
		elseif missionProgress < 1 then
			npcHandler:say({
				"I have heard some good things about you from Bo'ques. But I don't know. ...",
				"Well, all right. I do have a job for you. ...",
				"In order to stay informed about our enemy's doings, we have managed to plant a spy in Mal'ouquah. ...",
				"He has kept the Efreet and Malor under surveillance for quite some time. ...",
				"But unfortunately, I have lost contact with him months ago. ...",
				"I do not fear for his safety because his cover is foolproof, but I cannot contact him either. This is where you come in. ...",
				"I need you to infiltrate Mal'ouqhah, contact our man there and get his latest spyreport. The password is {PIEDPIPER}. Remember it well! ...",
				"I do not have to add that this is a dangerous mission, do I? If you are discovered expect to be attacked! So goodluck, human!",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission02, 1)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.DoorToEfreetTerritory, 1)
		elseif missionProgress == 1 then
			npcHandler:say("Did you already retrieve the spyreport?", npc, creature)
			npcHandler:setTopic(playerId, 1)
		else
			npcHandler:say("Did you already talk to Gabel about the report? I think he will have further instructions for you.", npc, creature)
		end
	elseif npcHandler:getTopic(playerId) == 1 then
		if MsgContains(message, "yes") then
			if player:getStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.RataMari) ~= 2 or not player:removeItem(3232, 1) then
				npcHandler:say({
					"Don't waste any more time. We need the spyreport of our man in Mal'ouquah as soon as possible! ...",
					"Also don't forget the password to contact our man: PIEDPIPER!",
				}, npc, creature)
			else
				npcHandler:say({
					"You really have made it? You have the report? How come you did not get slaughtered? I must say I'm impressed. Your race will never cease to surprise me. ...",
					"Well, let's see. ...",
					"I think I need to talk to Gabel about this. I am sure he will know what to do. Perhaps you should have a word with him, too.",
				}, npc, creature)
				player:setStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission02, 2)
			end
		elseif MsgContains(message, "no") then
			npcHandler:say({
				"Don't waste any more time. We need the spyreport of our man in Mal'ouquah as soon as possible! ...",
				"Also don't forget the password to contact our man: PIEDPIPER!",
			}, npc, creature)
		end
		-- (his question is over once answered: it stayed open, so every later "yes" got his reminder; P0-C1, the second
		-- review)
		npcHandler:setTopic(playerId, 0)
	end
	return true
end

DjinnWar.greeting(keywordHandler, npcHandler, greetCallback)

npcHandler:setMessage(MESSAGE_FAREWELL, "Farewell, human. I will always remember you. Unless I forget you, of course.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Farewell, human. I will always remember you. Unless I forget you, of course.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- LunarisOT (P0-C1 review L2): the quest's words come before his topics (N3, below) in the same message: "Rata'mari's
-- report" is the report, not Rata'mari (keywords are matched before the message callback)
for _, word in ipairs({ "mission", "report", "spyreport", "spy", "work" }) do
	keywordHandler:addKeyword({ word, callback = FocusModule.messageMatcherDefault }, function(npc, creature, message)
		-- (a goodbye still ends the talk: "bye, I have work to do"; the second review)
		if MsgContains(message, "bye") or MsgContains(message, "farewell") then
			return false
		end
		return creatureSayCallback(npc, creature, TALKTYPE_PRIVATE_PN, message)
	end)
end

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/djinn_marid.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Darashia/Ashta'daramai/Fa'Hradin.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1); the mission, report, spy and work stay in his quest code
-- highlights of ours (D108, for the owner to confirm): ankrahmun, djinn, efreet, fa'hradin, gabel, humans, malor, marid, pharaoh, tibia, war
keywordHandler:addKeyword({ "fa'hradin lamp", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I hate to flatter myself, but that lamp was a masterpiece. {Malor} would have been imprisoned in it for the rest of his miserable life if it had not been for that nincompoop who calls himself an orc king. That foolish troglodyte!" })
keywordHandler:addKeyword({ "ashta'daramai", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That is what this place is called. It is not difficult to guess that that name was not my idea." })
keywordHandler:addKeyword({ "ab'dendriel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am not much of a traveller, but I would like to see the northern cities everybody is talking about. Perhaps one day I will do that. Oh, I will use some kind of magical disguise, of course." })
keywordHandler:addKeyword({ "mal'ouquah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Mal'ouquah is {Malor}'s fortress which lies to the south. Of course you cannot enter it through the front door. But there's also an unguarded back door in the north-west corner of the fortress..." })
keywordHandler:addKeyword({ "fa'hradin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes, that is me. It seems you have heard my name before." })
keywordHandler:addKeyword({ "rata'mari", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah yes. Have you seen him? One of my best works so far. Nobody will ever suspect he is in fact a transformed {djinn}. The only problem is I'm much better with transforming people into other forms than with transforming them back. Poor fellow." })
keywordHandler:addKeyword({ "kha'labal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The Kha'labal used to be a paradise. I remember it well. The fact that it is a barren desert today might give you an idea of the things that happened during the {war}." })
keywordHandler:addKeyword({ "kazordoon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am not much of a traveller, but I would like to see the northern cities everybody is talking about. Perhaps one day I will do that. Oh, I will use some kind of magical disguise, of course." })
keywordHandler:addKeyword({ "ankrahmun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That is one of the oldest human settlements in the whole of {Tibia}. I understand it is currently ruled by the {pharaoh} - some sort of undead priest-king. I am sure that must be a charming fellow." })
keywordHandler:addKeyword({ "ascension", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "A fundamental part of the {pharaoh}'s cult. I have not studied it in any detail, though." })
keywordHandler:addKeyword({ "zathroth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "He created our race, but we find it hard to love him. Sometimes I think that whole {war} has erupted because there is something like a design flaw in us djinns, an inconsistency in the way we are. ...", "I have never been able to put my finger on it, but it keeps me wondering..." } })
keywordHandler:addKeyword({ "melchior", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah. I remember him. A trader, was he not? I haven't seen him for a long time." })
keywordHandler:addKeyword({ "baa'leal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Oh, you just have to love that {djinn}. We have met on the battlefield on half a dozen occasions, and he lost each single one of these battles. ...", "To be sure, he is a great warrior, but he is also lousy general and a complete dunce. As long as he is {Malor}'s commander-in-chief I think we're safe." } })
keywordHandler:addKeyword({ "kha'zeel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "None of the mountains here has developed naturally. The whole range has been raised by using powerful magic, and a lot of this magic lingers to this very day. A great place to be a wizard, but a dangerous place to travel." })
keywordHandler:addKeyword({ "darashia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Darashia is comparatively young. The local ruler managed to establish his own little caliphate thanks to the riches he accumulated. ...", "As long as he continues to control the eastern trade routes Darashia will continue to flourish." } })
keywordHandler:addKeyword({ "scarabs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "An interesting species. Oh, they are as thick as two short planks, of course, but there is definitely something magic about them. ...", "I have not carried out many studies, however, because dissecting scarabs is a real hassle." } })
keywordHandler:addKeyword({ "daraman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I have met him myself. He was a sharp thinker and a charismatic conversationalist. ...", "I suppose he never managed to convince me quite as thoroughly as he managed to convince {Gabel}, but I came to admire his amazing personal integrity. ...", "In the end I chose to follow his creed because I felt that we {djinn} lacked something, and I thought that perhaps Daraman had an answer." } })
keywordHandler:addKeyword({ "pharaoh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Apparently the whole issue of dying in order to extend the natural life span was his idea. Those {humans}. You never know what they come up with next!" })
keywordHandler:addKeyword({ "efreet", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I have not be been able to figure out exactly why the Efreet have developed a different skin colour. ...", "This poses an interesting scientific problem, you know. Perhaps it is a magical effect, but I have a feeling that there are other forces at work here." } })
keywordHandler:addKeyword({ "humans", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "You are a curious species: Weak, yet strong. Stupid, yet clever. Evil, yet good. Fascinating, really. ...", "For thousands of years we regarded the northern continent as barbaric and wild. ...", "And all of sudden there are roads and pastures and mighty cities. The problem with us {djinn} is that we always underestimate other species, especially humans." } })
keywordHandler:addKeyword({ "scarab", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "An interesting species. Oh, they are as thick as two short planks, of course, but there is definitely something magic about them. ...", "I have not carried out many studies, however, because dissecting scarabs is a real hassle." } })
keywordHandler:addKeyword({ "alesar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That name brings up bad memories. I never really liked him, but you just had to admire his skills at the forge. His desertion was a great loss for our cause." })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am not much of a traveller, but I would like to see the northern cities everybody is talking about. Perhaps one day I will do that. Oh, I will use some kind of magical disguise, of course." })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am not much of a traveller, but I would like to see the northern cities everybody is talking about. Perhaps one day I will do that. Oh, I will use some kind of magical disguise, of course." })
keywordHandler:addKeyword({ "palace", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The {pharaoh}'s palace in {Ankrahmun} is an impressive building. At least that is how I remember it to be. ...", "I suppose it is a little less cheerful these days, with all that undead riff-raff roaming its halls." } })
keywordHandler:addKeyword({ "djinn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Our race is in a deplorable state at the moment. However, it is interesting from a scientific point of view. I am really curious to see if the {Efreet} and the {Marid} are really going to develop into two completely different species..." })
keywordHandler:addKeyword({ "marid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That is what we call ourselves. We like to think of ourselves as the true inheritors of the {djinn} legacy." })
keywordHandler:addKeyword({ "human", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "You are a curious species: Weak, yet strong. Stupid, yet clever. Evil, yet good. Fascinating, really. ...", "For thousands of years we regarded the northern continent as barbaric and wild. ...", "And all of sudden there are roads and pastures and mighty cities. The problem with us {djinn} is that we always underestimate other species, especially humans." } })
keywordHandler:addKeyword({ "gabel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is our leader. He does have his mistakes, but then he always tries to do what he thinks is right, and I suppose that makes him a good leader." })
keywordHandler:addKeyword({ "malor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That treacherous snake has been waiting for a chance to seize power for as long as I can remember. He and {Gabel} used to be as close as brothers, you know." })
keywordHandler:addKeyword({ "edron", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am not much of a traveller, but I would like to see the northern cities everybody is talking about. Perhaps one day I will do that. Oh, I will use some kind of magical disguise, of course." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am not much of a traveller, but I would like to see the northern cities everybody is talking about. Perhaps one day I will do that. Oh, I will use some kind of magical disguise, of course." })
keywordHandler:addKeyword({ "tibia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Eons ago when I was still young I felt the world was a place of wonder and joy. Now all I see is a badly working system full of design flaws. ...", "Must have been the first world the gods have created. Who knows? Perhaps they have learnt from their mistakes, and they are creating a better world somewhere else?" } })
keywordHandler:addKeyword({ "uthun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Another cornerstone of the undead {pharaoh}'s theological theories. I do not know much more about it, I'm afraid." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am known as {Fa'hradin}." })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Djinns do not have kings. {Gabel} has long abdicated the title because of his convictions, and {Malor}... Well, I suppose he would not refuse to take the crown, but I doubt he will ever get a chance to do so." })
keywordHandler:addKeyword({ "lamp", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah yes. We {djinn} sleep in lamps. We have a natural ability to dematerialise, you see." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, you could say I am the wizard of the {Marid}. Of course, I know that all {djinn} are magical creatures. But let us put it this way: I am slightly better at wielding magic than your average djinn in the street." })
keywordHandler:addKeyword({ "akh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Another cornerstone of the undead {pharaoh}'s theological theories. I do not know much more about it, I'm afraid." })
keywordHandler:addKeyword({ "rah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Another cornerstone of the undead {pharaoh}'s theological theories. I do not know much more about it, I'm afraid." })
keywordHandler:addKeyword({ "war", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "For a long time it seemed that the war was over for good. But now that {Malor} is free again he will surely kindle the flame of war again. ...", "Damn that foolish orc. If I manage to get hold of him he will be turned into something much worse than a slime." } })
npcHandler:setMessage(MESSAGE_WALKAWAY, "Farewell, human.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
