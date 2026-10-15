local internalNpcName = "Mr Morris"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 115/114/0/0, addons 2)
npcConfig.outfit = {
	lookType = 289,
	lookHead = 115,
	lookBody = 95,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 2,
}

npcConfig.flags = {
	floorchange = false,
}
-- LunarisOT (P0-A2, 2026-10-05): the quest giver's bubble (it was the banker's)
npcConfig.speechBubble = SPEECHBUBBLE_QUEST

-- LunarisOT (P0-A2): TibiaWiki "Mr Morris" (Sound List); two of the old lines were Inigo's and our own
npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Hey, you. Yes, you. I could use your help." },
	{ text = "Hmmm. Interesting. If only someone could help investigate this." },
	{ text = "I have a quest that needs doing. Interested?" },
	{ text = "There's a task for an intrepid adventurer open! Any volunteers?" },
	{ text = "So many unsolved mysteries, so many things lost..." },
	{ text = "<sigh> The Adventurers' Guild really should have equipped me with more man power. Who's to keep all those monsters in check?" },
	{ text = "Hmm? I'm a very busy man. Look into your quest log to keep track of your progress in a quest, please." },
	{ text = "So much to investigate, so little time..." },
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

-- The Dawnport Quest (P0-A2 Dawnport start, 2026-10-05; truth sheet deploy/quests/truth/dawnport-quest.md). CipSoft's
-- lines from TibiaWiki "Dawnport Quest/Spoiler", TibiaWiki BR and the s2ward transcript (deploy/n3/src/dawnport);
-- the lines no source has are marked "ours". Each errand: not asked yet -> his offer; done -> what he says afterwards.
local DP = Storage.Quest.U10_55.Dawnport
local GOLD, AMULET, LOG_BOOK, DORM_KEY = 3031, 21379, 21378, 21392
local TOPIC = { amulet = 1, logBook = 2, herbs = 3, key = 4, keyReport = 5, task = 6 }

local function reward(player)
	player:addItem(GOLD, 50)
end

-- the three kill tasks: they also start with the first kill (creaturescripts_*_kill.lua), as in real Tibia
local tasks = {
	{
		words = { "troll", "trolls" },
		state = DP.MorriskTroll,
		count = DP.MorrisTrollCount,
		-- ours (no source has his offer for the trolls): in the voice of his goblin offer
		offer = {
			"Mountain trolls roam all over the island and ambush anyone who strays too far from the outpost. Our scouts can hardly set foot outside anymore! ...",
			"I will reward you if you kill 20 mountain trolls. Would you do that?",
		},
		-- ours (OTServBR's; no source has it)
		notYet = "Come back when you have slain 20 mountain trolls!",
		after = "You have slain 20 just recently, that is quite enough, thank you.",
	},
	{
		words = { "goblin", "goblins" },
		state = DP.MorrisGoblin,
		count = DP.MorrisGoblinCount,
		offer = {
			"Footmen of the muglex clan are worse than magpies, stealing everything that's not nailed down. Lately, they have raided our ship and made off with most of the Captain's rum stock! ...",
			"I will reward you if you kill 20 muglex clan footmen. Would you do that?",
		},
		notYet = "Come back when you have slain 20 muglex clan footmen!",
		after = "Yes, what about them? Those 20 you killed are quite sufficient, thank you. You may carry on with whatever else you were doing.",
	},
	{
		words = { "mino", "minos", "minotaur", "minotaurs" },
		state = DP.MorrisMinos,
		count = DP.MorrisMinosCount,
		-- ours (no source has his offer for the minotaurs): from his "kill" answer ("if you are up to it or together with
		-- some friends ... risky minotaur bruisers")
		offer = {
			"The minotaur bruisers in the caves below are no easy prey, so better go there with some friends. But they are growing bolder by the day, and someone has to show them who rules this island! ...",
			"I will reward you if you kill 20 minotaur bruisers. Would you do that?",
		},
		notYet = "Come back when you have slain 20 minotaur bruisers!",
		after = "We don't require further help with the minotaurs just now, thank you.",
	},
}

-- a question counts only for the very next message: any other message (also one a keyword answers) drops it
npcHandler:setCallback(CALLBACK_ON_SAY, function(npc, creature, type, message)
	local player = Player(creature)
	if player and npcHandler:checkInteraction(npc, player) and not (MsgContains(message, "yes") or MsgContains(message, "no")) then
		npcHandler:setTopic(player:getId(), 0)
	end
	return true
end)

local function said(message, words)
	for _, word in ipairs(words) do
		if MsgContains(message, word) then
			return true
		end
	end
	return false
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	-- a question counts only for the next message (as CipSoft's NPCs: anything else drops it)
	local topic = npcHandler:getTopic(playerId)
	npcHandler:setTopic(playerId, 0)
	if topic ~= 0 and (MsgContains(message, "yes") or MsgContains(message, "no")) then
		if not MsgContains(message, "yes") or MsgContains(message, "no") then
			return true -- a "no": nothing is said (no source has a line for it)
		end
		if topic == TOPIC.amulet then
			npcHandler:say("Wonderful. I don't believe you will find Dormovo alive, though. He would not have stayed abroad that long without refilling his inkpot for his research notes. But at least the amulet should be retrieved.", npc, creature)
			player:setStorageValue(DP.TheLostAmulet, 1)
		elseif topic == TOPIC.logBook then
			npcHandler:say("Good. The logbook or whatever is left of it is very valuable to my research. If you return its contents to me, I will reward you accordingly.", npc, creature)
			player:setStorageValue(DP.TheStolenLogBook, 1)
		elseif topic == TOPIC.herbs then
			npcHandler:say({
				"Splendid. Those Dawnfire buds are just the thing against nasty troll bites, you know? But they're quite rare. ...",
				"Look for a bush with yellow glowing flower buds. It grows only on a special, light grey-brown sand, and is usually surrounded by fireflies. Use the herb to pluck off the fresh flower buds, and return to me.",
			}, npc, creature)
			player:setStorageValue(DP.TheRareHerb, 1)
		elseif topic == TOPIC.key then
			npcHandler:say("Good. Just chat with the guys. Someone is bound to remember *something* about that key.", npc, creature)
			player:setStorageValue(DP.TheDormKey, 1)
		elseif topic == TOPIC.keyReport then
			local keys = player:getItemCount(DORM_KEY)
			if keys > 0 and player:removeItem(DORM_KEY, keys) then
				-- he takes every key 0010 the player carries (TibiaWiki: "drop one on the floor before talking to him")
				npcHandler:say("The key to the dormitory! Finally! You're a real sleuth. Here's your reward.", npc, creature)
				reward(player)
				player:setStorageValue(DP.TheDormKey, 5)
			end
		elseif topic >= TOPIC.task then
			local task = tasks[topic - TOPIC.task + 1]
			npcHandler:say("Good. Killing 20 will teach them a lesson, without provoking desperate retaliation. Still, take care!", npc, creature)
			player:setStorageValue(task.state, 1)
			player:setStorageValue(task.count, math.max(player:getStorageValue(task.count), 0))
		end
		return true
	end

	if MsgContains(message, "amulet") then
		local state = player:getStorageValue(DP.TheLostAmulet)
		if state < 1 then
			npcHandler:say("One of our ...less fortunate members lost an ancient amulet somewhere on the island, along with his life. If you could retrieve the amulet at least, there's a little reward. Would you go on that errand?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC.amulet)
		elseif state == 2 and player:removeItem(AMULET, 1) then
			npcHandler:say({
				"Ah, you found the amulet! Ah. Really? Poor Dormovo. Always a bit hasty. Forgot his rope, or food, or potions - it was to be expected he would meet an early end. Oh, well. ...",
				"Here is your reward, as promised.",
			}, npc, creature)
			reward(player)
			player:setStorageValue(DP.TheLostAmulet, 3)
		elseif state >= 3 then
			npcHandler:say("Yes, the engravings are not easy to make out, it is a very contextual language. This word could mean 'snake' or it could mean 'gold' - or 'fabulous weather'.", npc, creature)
		end
	elseif MsgContains(message, "log") or MsgContains(message, "book") or MsgContains(message, "logbook") then
		local state = player:getStorageValue(DP.TheStolenLogBook)
		if state < 1 then
			npcHandler:say("The first log book from the first foray group has been stolen by trolls. One wonders what for, as they can hardly read! Anyway, we need it back. Would you go looking for it?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC.logBook)
		elseif state == 1 and player:getItemCount(LOG_BOOK) > 0 then
			-- only the book from the trolls' chest counts (its storage): any other torn log book is "not readable"
			if player:getStorageValue(DP.TornLogBook) == 1 and player:removeItem(LOG_BOOK, 1) then
				npcHandler:say("Ah, yes, that's it! Torn and gnawed, but, ah well, the information is still retrievable. Thank you. Here's your reward.", npc, creature)
				reward(player)
				player:setStorageValue(DP.TheStolenLogBook, 2)
			else
				npcHandler:say("Hm, not readable at all. I'm not sure that this is it... Please go back and have a look in the troll caves yourself. Maybe the trolls put the book in a chest somewhere, they like to hide things away.", npc, creature)
			end
		elseif state >= 2 then
			npcHandler:say("I have begun retrieving information. This is very interesting. Apparently they found lots of monsters, caves, and hidden treasures. Or maybe that blotch there means 'not a lot'? Anyway, lots to read and learn!", npc, creature)
		end
	elseif MsgContains(message, "herb") or MsgContains(message, "herbs") then
		local state = player:getStorageValue(DP.TheRareHerb)
		if state < 1 then
			npcHandler:say("Some of those salamanders have crawled into Oressa's herb garden and munched all her Dawnfire herbs. Would you get some fresh herbs?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC.herbs)
		elseif state == 2 then
			npcHandler:say("Ah, wonderful. Freshly cut and full of potent... whatever it is it does. Thanks. Here's your reward.", npc, creature)
			reward(player)
			player:setStorageValue(DP.TheRareHerb, 3)
		elseif state >= 3 then
			npcHandler:say("Thanks, that bushel of dawnfire herbs still last us. Don't hesitate to explore around on your own for a while.", npc, creature)
		end
	elseif MsgContains(message, "key") then
		local state = player:getStorageValue(DP.TheDormKey)
		if state < 1 then
			npcHandler:say("This is an undercover thing - the key to the dormitory has disappeared. No one wants to own up who has lost it, at least not to me. Maybe they'll talk to you. I'll reward you if you find it. You in?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC.key)
		elseif state >= 5 then
			npcHandler:say("Well, it's a good thing you found it. That stuff in the dormitory really needs a good washing.", npc, creature)
		elseif player:getItemCount(DORM_KEY) > 0 then
			-- Woblin's key or the one in the dormitory's drawers
			npcHandler:say("Ah, you're here to report about the {key} - any progress?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC.keyReport)
		end
	elseif MsgContains(message, "legion") or MsgContains(message, "helmet") then
		-- the Sanctuary of the Lizard God (its chest: startup/tables/chest.lua [6006], quest KV "legiondawnport")
		if player:questKV("legiondawnport"):get("completed") then
			npcHandler:say({
				"Ah, you found a legion helmet down in a cave? Interesting. This means some humans have been here before us. Please describe what you saw in detail. <listens intently>...",
				"Mhm. A lizard god? Maybe the Serpent God? Fascinating.",
			}, npc, creature)
		else
			npcHandler:say("You ask after a legion helmet? I'm not aware that Coltrayne has one in stock, and it seems we're the first humans to set foot on this island... so if there is a legion helmet on Dawnport, it has not been found yet.", npc, creature)
		end
	else
		for index, task in ipairs(tasks) do
			if said(message, task.words) then
				local state = player:getStorageValue(task.state)
				if state < 1 then
					npcHandler:say(task.offer, npc, creature)
					npcHandler:setTopic(playerId, TOPIC.task + index - 1)
				elseif state == 1 and player:getStorageValue(task.count) >= 20 then
					npcHandler:say("Ah, very good job. That should put a crimp in their activities. Here's your reward.", npc, creature)
					reward(player)
					player:setStorageValue(task.state, 2)
				elseif state == 1 then
					npcHandler:say(task.notYet, npc, creature)
				else
					npcHandler:say(task.after, npc, creature)
				end
				break
			end
		end
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Welcome, young adventurer. If you seek to help me with some things, I might have a little {quest} or {mission} for you.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setMessage(MESSAGE_FAREWELL, "Watch your back, young friend.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Manners.")

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/dawnport.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Mr_Morris.txt; copy in deploy/n3/src/dawnport); the Dawnport Quest steps and the after-quest answers are the quest code above (P0-A2)
-- highlights of ours (D108, for the owner to confirm): adventurers, archeological, cults, dawnport, guild, mission, mr morris, quest, quests
keywordHandler:addKeyword({ "archaeological", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It seems that throughout its history, this island was inhabited by very different species. I like to study their remains and try to find out what they did here, and why. A lot of ancient {cults} seem to have been here, and then vanished. Very strange." })
keywordHandler:addKeyword({ "archeological", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It seems that throughout its history, this island was inhabited by very different species. I like to study their remains and try to find out what they did here, and why. A lot of ancient {cults} seem to have been here, and then vanished. Very strange." })
keywordHandler:addKeyword({ "plunderpurse", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Well, for him it's always been just a question of 'Your gold or your life' - gold it is nowadays. You can stash your loose change at ol' Abram, it's safe enough there. He just likes to look at it, that's all. ...", "If you're worried, you can withdraw your money anytime, and in any city bank on the mainland, too. Easy as pie." } })
keywordHandler:addKeyword({ "adventurers", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Ah, I couldn't live without the thrill of adventure! The Adventurer's {Guild} has grown too relaxed, to my mind. I wasn't content staying there or just going on some small field trip into the Pits of Inferno! ...", "The Guild really needs some shaking up, some fresh blood. Well, anyway, the old adventurers were very keen on me exploring the far-off corners of our world. That odd magical signal was a welcome excuse to see me off. ...", "And I certainly wasn't going to miss the opportunity. When we found the source of the strange magical pulse was this island, I decided to stay and investigate. ...", "However, turns out we're a little understaffed what with all these monsters that infest the caves and trample any {archeological} hints that {Dawnport} may offer - so you see, your help with our {quests} is needed." } })
keywordHandler:addKeyword({ "archaeology", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It seems that throughout its history, this island was inhabited by very different species. I like to study their remains and try to find out what they did here, and why. A lot of ancient {cults} seem to have been here, and then vanished. Very strange." })
keywordHandler:addKeyword({ "adventures", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Ah, I couldn't live without the thrill of adventure! The Adventurer's {Guild} has grown too relaxed, to my mind. I wasn't content staying there or just going on some small field trip into the Pits of Inferno! ...", "The Guild really needs some shaking up, some fresh blood. Well, anyway, the old adventurers were very keen on me exploring the far-off corners of our world. That odd magical signal was a welcome excuse to see me off. ...", "And I certainly wasn't going to miss the opportunity. When we found the source of the strange magical pulse was this island, I decided to stay and investigate. ...", "However, turns out we're a little understaffed what with all these monsters that infest the caves and trample any {archeological} hints that {Dawnport} may offer - so you see, your help with our {quests} is needed." } })
keywordHandler:addKeyword({ "adventurer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Ah, I couldn't live without the thrill of adventure! The Adventurer's {Guild} has grown too relaxed, to my mind. I wasn't content staying there or just going on some small field trip into the Pits of Inferno! ...", "The Guild really needs some shaking up, some fresh blood. Well, anyway, the old adventurers were very keen on me exploring the far-off corners of our world. That odd magical signal was a welcome excuse to see me off. ...", "And I certainly wasn't going to miss the opportunity. When we found the source of the strange magical pulse was this island, I decided to stay and investigate. ...", "However, turns out we're a little understaffed what with all these monsters that infest the caves and trample any {archeological} hints that {Dawnport} may offer - so you see, your help with our {quests} is needed." } })
keywordHandler:addKeyword({ "archeology", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It seems that throughout its history, this island was inhabited by very different species. I like to study their remains and try to find out what they did here, and why. A lot of ancient {cults} seem to have been here, and then vanished. Very strange." })
keywordHandler:addKeyword({ "first name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Not for a long time now." })
keywordHandler:addKeyword({ "adventure", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Ah, I couldn't live without the thrill of adventure! The Adventurer's {Guild} has grown too relaxed, to my mind. I wasn't content staying there or just going on some small field trip into the Pits of Inferno! ...", "The Guild really needs some shaking up, some fresh blood. Well, anyway, the old adventurers were very keen on me exploring the far-off corners of our world. That odd magical signal was a welcome excuse to see me off. ...", "And I certainly wasn't going to miss the opportunity. When we found the source of the strange magical pulse was this island, I decided to stay and investigate. ...", "However, turns out we're a little understaffed what with all these monsters that infest the caves and trample any {archeological} hints that {Dawnport} may offer - so you see, your help with our {quests} is needed." } })
keywordHandler:addKeyword({ "coltrayne", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "What about him? Is he in one of his dark moods again? That's his normal mood, I mean. Just buy your armor, weaponry and ammunition there and don't worry." })
keywordHandler:addKeyword({ "mr morris", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Exactly. Has a nice ring to it" })
keywordHandler:addKeyword({ "rookgaard", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yeah. Long time I haven't been to that place. How's old Vascalir? Still hanging around in the academy? And Kraknaknork? Hah, I remember our brawl after that last card game. Fun times." })
keywordHandler:addKeyword({ "wentworth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Be careful that he doesn't bore you to death with accountants of, well, your bank account history." })
keywordHandler:addKeyword({ "dawnport", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Ah yes. Well, the magic that led us here seems to be most potent at a certain time, close before sunrise. Perhaps like a giant pulse, or beacon. Maybe the gods set it here, or a mad sorcerer, we don't know for sure yet. ...", "The portal deep down in the caves, resonating with magical energy where you came through, can maybe bring something else into this world as well. So it must be carefully guarded while we investigate the island for more clues. ...", "There are some very interesting {archeological} findings here on the island throughout. Seems the island has drawn some {cults} here, but why they are gone now, no one knows." } })
keywordHandler:addKeyword({ "garamond", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Tired of the academy, maybe, but not of teaching. If you need druid or sorcerer spells, go to him." })
keywordHandler:addKeyword({ "missions", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hm. Well, you look like you want to take a look at the unknown yourself. I might have a job for you. Choose what you would like to do - {fetch} some things, or {kill} some monsters." })
keywordHandler:addKeyword({ "menesto", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He's still down there? And what about the others of his group? Oh? Only Menesto survived? Hm. Well, thanks for telling me. I'll have some folks sent down there to help him." })
keywordHandler:addKeyword({ "mission", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hm. Well, you look like you want to take a look at the unknown yourself. I might have a job for you. Choose what you would like to do - {fetch} some things, or {kill} some monsters." })
keywordHandler:addKeyword({ "richard", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We found him here half-dead and fixed him up, now he fixes us dinner and roof beams. Definitely someone you should check out for food, a rope and a shovel." })
keywordHandler:addKeyword({ "hamish", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, good old Hamish. A real wizard with potions. Will supply you with very useful magic equipment for hunting." })
keywordHandler:addKeyword({ "quests", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hm. Well, you look like you want to take a look at the unknown yourself. I might have a job for you. Choose what you would like to do - {fetch} some things, or {kill} some monsters." })
keywordHandler:addKeyword({ "woblin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, the goblin who sneaks around here now and then? Lives in a cave to the west, somewhere." })
keywordHandler:addKeyword({ "morris", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That name suits me fine. By the way, the 'Mr' would be appreciated." })
keywordHandler:addKeyword({ "sloppy", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Sloppy? Me? Who on Tibia told you that! What an outrageous lie! I am the most organised person in this outpost. I know *exactly* where I put my stuff! But someone has ... dislocated it." })
keywordHandler:addKeyword({ "oressa", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "She's a good listener if you should still hesitate as to the choice of your definite vocation." })
keywordHandler:addKeyword({ "tybald", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Been together through many a desperate situation. A romantic underneath it all. Found the time to specialise on spells for paladins and knights somewhere along the way." })
keywordHandler:addKeyword({ "guild", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The Adventurer's Guild is a loose association of hardened {adventurers} which investigate mysteries and always have directions and advice for young adventurers uncertain of which {quest} to undertake. ...", "The Guild is situated on an uninhabited island off the Tibian mainland. When you leave {Dawnport}, you can go there if you feel like a little peace and quiet, or if you need some advice or want to apply for a {mission}. ...", "Once you choose your vocation and leave Dawnport, you'll receive the Adventurer's Stone, a magical stone that, if used in a city temple, will bring you to the Adventurer's Guild." } })
keywordHandler:addKeyword({ "stone", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The Adventurer's Stone is imbued with magic that resonates in harmony with the magical energies of the temples in the cities of Tibia. . ...", "It only works if you're inside a city temple, but it can be any city temple - like Venore or Liberty Bay or Darashia - the stone will always work in a city temple and teleport you to the Adventurer's {Guild} upon use. ...", "Once you choose your vocation and leave {Dawnport}, you'll receive the Adventurer's Stone along with your vocation equipment. ...", "Once you're on the mainland in a city, maybe Venore, I recommend you use it in a temple and check out the Guild - old Rotem Valos is a nice guy to chat to." } })
keywordHandler:addKeyword({ "cults", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Several of them around in Tibia. Some worship a Serpent God, some one demon or another; or they worship Zathroth, the god of destruction - necromancers do, mostly; and in the city of Ankrahmun, they worship undeath. ...", "It pays to be careful when entering a dungeon, you never know if there's not a hidden cult temple somewhere with maniacs jumping at you for trespassing. <shrugs>" } })
keywordHandler:addKeyword({ "inigo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ran across Inigo a few times on some remote islands, years and years ago. Talked him into coming along here, and he seems to enjoy passing his knowledge on to the next generation of {adventurers}, how to fight monsters and explore Tibia's mysteries." })
keywordHandler:addKeyword({ "quest", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hm. Well, you look like you want to take a look at the unknown yourself. I might have a job for you. Choose what you would like to do - {fetch} some things, or {kill} some monsters." })
keywordHandler:addKeyword({ "fetch", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "There's three things that need to be found. You can look for an {amulet}, a {log book} or pick some rare {herbs}. Take your pick." })
keywordHandler:addKeyword({ "cult", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Several of them around in Tibia. Some worship a Serpent God, some one demon or another; or they worship Zathroth, the god of destruction - necromancers do, mostly; and in the city of Ankrahmun, they worship undeath. ...", "It pays to be careful when entering a dungeon, you never know if there's not a hidden cult temple somewhere with maniacs jumping at you for trespassing. <shrugs>" } })
keywordHandler:addKeyword({ "kill", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, those monsters have grown very uppity lately. There's a choice of three - mountain {trolls}, muglex clan {goblins} or, if you are up to it or together with some friends, there's a need to weed out some risky {minotaur} bruisers. Choose your target." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Mr Morris} will do." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "There's always someone who needs to be at the front, to take the first step into the unknown. My whole life has been full of such steps." })
npcHandler:setMessage(MESSAGE_GREET, "Welcome, young adventurer. If you seek to help me with some things, I might have a little {quest} or {mission} for you.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Watch your back, young friend.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
