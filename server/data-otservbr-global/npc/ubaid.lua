local internalNpcName = "Ubaid"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 51,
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

local function greetCallback(npc, creature, message)
	local player = Player(creature)
	local playerId = player:getId()

	if DjinnWar.needsWord(player, "efreet", message) then
		npcHandler:say("Shove off, little one! Humans are not welcome here, |PLAYERNAME|!", npc, creature)
		DjinnWar.refuse(npcHandler, npc, creature)
		return false
	end

	if player:getStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Start) == 1 then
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

	if not DjinnWar.joined(player, "efreet") then
		npcHandler:say("What? You know the word, |PLAYERNAME|? All right then - I won't kill you. At least, not now. What brings you {here}?", npc, creature)
	else
		npcHandler:say("Still alive, |PLAYERNAME|? What brings you {here}?", npc, creature)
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

	-- To Appease the Mighty Quest
	if MsgContains(message, "mission") and player:getStorageValue(Storage.Quest.U8_1.TibiaTales.ToAppeaseTheMightyQuest) == 2 then
		npcHandler:say({
			"You have the smell of the Marid on you. Tell me who sent you?",
		}, npc, creature)
		npcHandler:setTopic(playerId, 9)
	elseif MsgContains(message, "kazzan") and npcHandler:getTopic(playerId) == 9 then
		npcHandler:say({
			"And he is sending a worm like you to us!?! The mighty Efreet!! Tell him that we won't be part in his 'great' plans and now LEAVE!! ...",
			"...or do you want to join us and fight those stinking Marid who claim themselves to be noble and righteous?!? Just let me know.",
		}, npc, creature)
		player:setStorageValue(Storage.Quest.U8_1.TibiaTales.ToAppeaseTheMightyQuest, player:getStorageValue(Storage.Quest.U8_1.TibiaTales.ToAppeaseTheMightyQuest) + 1)
	end

	-- LunarisOT (P0-C1 review L2): an answer to his question comes first ("no, I want passage" is a no, not "passage"
	-- again)
	local answering = npcHandler:getTopic(playerId) >= 1 and npcHandler:getTopic(playerId) <= 3 and (MsgContains(message, "yes") or MsgContains(message, "no"))
	if not answering and MsgContains(message, "passage") then
		if not DjinnWar.joined(player, "efreet") then
			npcHandler:say({
				"Only the mighty Efreet, the true djinn of Tibia, may enter Mal'ouquah! ...",
				"All Marid and little worms like yourself should leave now or something bad may happen. Am I right?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 1)
		else
			npcHandler:say("You already pledged loyalty to king Malor!", npc, creature)
		end
	elseif not answering and MsgContains(message, "here") then
		npcHandler:say({
			"Only the mighty Efreet, the true djinn of Tibia, may enter Mal'ouquah! ...",
			"All Marid and little worms like yourself should leave now or something bad may happen. Am I right?",
		}, npc, creature)
		npcHandler:setTopic(playerId, 1)
	elseif npcHandler:getTopic(playerId) == 1 then
		if MsgContains(message, "yes") then
			npcHandler:say("Of course. Then don't waste my time and shove off.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		elseif MsgContains(message, "no") then
			if DjinnWar.joined(player, "marid") then
				npcHandler:say("Who do you think you are? A Marid? Shove off you worm!", npc, creature)
				npcHandler:setTopic(playerId, 0)
			else
				npcHandler:say({
					"Of cour... Huh!? No!? I can't believe it! ...",
					"You... you got some nerves... Hmm. ...",
					"Maybe we have some use for someone like you. Would you be interested in working for us. Helping to fight the Marid?",
				}, npc, creature)
				npcHandler:setTopic(playerId, 2)
			end
		end
	elseif npcHandler:getTopic(playerId) == 2 then
		if MsgContains(message, "yes") then
			npcHandler:say("So you pledge loyalty to king Malor and you are willing to never ever set foot on Marid's territory, unless you want to kill them? Yes?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif MsgContains(message, "no") then
			npcHandler:say("Of course. Then don't waste my time and shove off.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif npcHandler:getTopic(playerId) == 3 then
		if MsgContains(message, "yes") then
			npcHandler:say({
				"Well then - welcome to Mal'ouquah. ...",
				"Go now to general Baa'leal and don't forget to greet him correctly! ...",
				"And don't touch anything!",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.Faction.EfreetDoor, 1)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.Faction.Greeting, 0)
		elseif MsgContains(message, "no") then
			npcHandler:say("Of course. Then don't waste my time and shove off.", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	end
	return true
end

DjinnWar.greeting(keywordHandler, npcHandler, greetCallback)

npcHandler:setMessage(MESSAGE_FAREWELL, "Farewell human!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Farewell human!")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/djinn_efreet.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Ankrahmun/Mal'ouquah/Ubaid.txt; copy in deploy/n3/src/djinn): his topics and goodbyes (P0-C1); the passage and the pledge stay in his quest code
-- highlights of ours (D108, for the owner to confirm): ankrahmun, djinn, efreet, gabel, here, humans, mal'ouquah, malor, marid, pharaoh, scarab, tibia
keywordHandler:addKeyword({ "ashta'daramai", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The {Marid}'s hideout, isn't it? I have never been there, but I am sure one day I will. That will be the day Ashta'daramai falls into our hands!" })
keywordHandler:addKeyword({ "ab'dendriel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Isn't that the name of some petty human settlement?" })
keywordHandler:addKeyword({ "mal'ouquah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This place is our home, and as long as I'm {here} no meddler will trespass!" })
keywordHandler:addKeyword({ "ascension", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I think I've heard that term before. Has to do with that weirdo {Pharaoh}, right?" })
keywordHandler:addKeyword({ "fa'hradin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The old wizard is dangerous, but he will get what he deserves sooner or later." })
keywordHandler:addKeyword({ "ankrahmun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I know that damn city well. A long time ago we laid siege to it. ...", "We would have taken it, but those traitorous {humans} allowed a {Marid} garrison to entrench itself there, and we never managed to throw them out. Cowards and traitors the lot of them." } })
keywordHandler:addKeyword({ "kazordoon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Isn't that the name of some petty human settlement?" })
keywordHandler:addKeyword({ "kha'labal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I like the desert. Just ruins and sand. And no human dogs to be seen. The Kha'labal is a foretaste of what the {djinn} will do to the whole of {Tibia}!" })
keywordHandler:addKeyword({ "zathroth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Zathroth is our father! Of course, the son always has a right to hate his father, right?" })
keywordHandler:addKeyword({ "baa'leal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "General Baa'leal is our commander-in-chief of all his minions. He is as tough as an ancient {scarab}'s buttocks and as sly as a sand weasel." })
keywordHandler:addKeyword({ "darashia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "A human settlement to the west? I have not been there yet, but when I do I'm sure I will be remembered." })
keywordHandler:addKeyword({ "kha'zeel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This mountain range is our home. Too bad we have to share it with the {Marid}. That will change, though. And pretty soon, believe me." })
keywordHandler:addKeyword({ "pharaoh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say {Ankrahmun} is now ruled by a crazy Pharaoh who wants to tell his whole people into drooling undead. That's {humans}. Sickos and weirdos the lot of them." })
keywordHandler:addKeyword({ "scarabs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They make good pets if you know how to keep them. Did you know they just adore human flesh?" })
keywordHandler:addKeyword({ "daraman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "How dare you utter that name in my presence, human. Don't strain my patience, worm! You may know the secret word, but... who knows... it is always possible that your head is torn off in some terrible accident." })
keywordHandler:addKeyword({ "palace", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "One day we will sack that place and burn it to the ground." })
keywordHandler:addKeyword({ "efreet", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The Efreet are the true {djinn}! Those namby-pamby milksops who call themselves the {Marid} and still follow {Gabel}, no longer deserve the honour to call themselves djinn." })
keywordHandler:addKeyword({ "humans", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You are an inferior race of feeble, scheming jerks. No offence." })
keywordHandler:addKeyword({ "scarab", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They make good pets if you know how to keep them. Did you know they just adore human flesh?" })
keywordHandler:addKeyword({ "alesar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am not used to the sight of blueskins {here} in {Mal'ouquah}, and it does not make me too happy to see one. I am keeping an eye on this guy, and if I should ever find that he is playing games with us I will personally break his neck!" })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Isn't that the name of some petty human settlement?" })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Isn't that the name of some petty human settlement?" })
keywordHandler:addKeyword({ "uthun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Are you drunk?" })
keywordHandler:addKeyword({ "djinn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We are a race of rulers and dominators! Or at least we, the {Efreet}, are!" })
keywordHandler:addKeyword({ "marid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Marid? When? Where? How many? RED ALERT! ...", "Hey! There is nobody {here}! Don't do that again, human!" } })
keywordHandler:addKeyword({ "human", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You are an inferior race of feeble, scheming jerks. No offence." })
keywordHandler:addKeyword({ "malor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, Malor is not officially king of all {djinn} yet, but now that our beloved leader is back that is a mere formality." })
keywordHandler:addKeyword({ "gabel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I used to serve under Gabel, but he is no longer my king. If that wacky wimp should ever come {here} to {Mal'ouquah}, I will personally... you know... turn him away. Yes!" })
keywordHandler:addKeyword({ "tibia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This world is ours by right, and we will take it!" })
keywordHandler:addKeyword({ "edron", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Isn't that the name of some petty human settlement?" })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Isn't that the name of some petty human settlement?" })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My name is Ubaid. Why do you want to know that, human? Hmm... suspicious." })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, {Malor} is not officially king of all {djinn} yet, but now that our beloved leader is back that is a mere formality." })
keywordHandler:addKeyword({ "lamp", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am not taking a nap! I am on duty!" })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, what do you think? I keep watch around {here} to make sure people like you don't enter." })
keywordHandler:addKeyword({ "akh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Are you drunk?" })
keywordHandler:addKeyword({ "rah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Are you drunk?" })
keywordHandler:addKeyword({ "war", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I don't know why I am stuck {here}! I should be at the front, killing {Marid} and {humans}. Well, perhaps I will kill you..." })
npcHandler:setMessage(MESSAGE_FAREWELL, "Hail King Malor! See you on the battlefield, human worm.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Why did you waste my time?")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
