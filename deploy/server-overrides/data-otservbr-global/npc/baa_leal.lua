local internalNpcName = "Baa'Leal"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

-- LunarisOT (P0-C1): the name players see is CipSoft's "Baa'leal" (the 15.11 client's NPC list; TibiaWiki's actualname)
npcConfig.name = "Baa'leal"
npcConfig.description = "Baa'leal"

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

-- LunarisOT (P0-C1): his soulfire for a human who greets him without the word of greeting: 150 times 10 fire damage,
-- over 12.5 minutes (TibiaWiki, The Djinn War - Efreet Faction/Spoiler); it was made here but never cast
local condition = Condition(CONDITION_FIRE)
condition:setParameter(CONDITION_PARAM_DELAYED, 1)
condition:addDamage(150, 5000, -10)

local function greetCallback(npc, creature, message)
	local player = Player(creature)
	local playerId = player:getId()

	if DjinnWar.needsWord(player, "efreet", message) then
		npcHandler:say("Shove off, little one! Humans are not welcome here, |PLAYERNAME|!", npc, creature)
		player:addCondition(condition)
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

	if player:getStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Mission01) < 1 then
		npcHandler:say("You know the code human! Very well then... What do you want, |PLAYERNAME|?", npc, creature)
	else
		npcHandler:say("You are still alive, |PLAYERNAME|? Well, what do you want?", npc, creature)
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

	local missionProgress = player:getStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Mission01)
	if MsgContains(message, "mission") then
		if missionProgress < 1 then
			npcHandler:say({
				"Each mission and operation is a crucial step towards our victory! ...",
				"Now that we speak of it ...",
				"Since you are no djinn, there is something you could help us with. Are you interested, human?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 1)
		elseif table.contains({ 1, 2 }, missionProgress) then
			npcHandler:say("Did you find the thief of our supplies?", npc, creature)
			npcHandler:setTopic(playerId, 2)
		else
			npcHandler:say("Did you already talk to Alesar? He has another mission for you!", npc, creature)
		end
	elseif npcHandler:getTopic(playerId) == 1 then
		if MsgContains(message, "yes") then
			npcHandler:say({
				"Well ... All right. You may only be a human, but you do seem to have the right spirit. ...",
				"Listen! Since our base of operations is set in this isolated spot we depend on supplies from outside. These supplies are crucial for us to win the war. ...",
				"Unfortunately, it has happened that some of our supplies have disappeared on their way to this fortress. At first we thought it was the Marid, but intelligence reports suggest a different explanation. ...",
				"We now believe that a human was behind the theft! ...",
				-- LunarisOT (P0-C1): Thais, as CipSoft changed it in December 2014 (TibiaWiki's transcript; the old Carlin clue
				-- with Shauna's waterpipe is gone)
				"His identity is still unknown but we have been told that the thief fled to the human settlement called Thais. I want you to find him and report back to me. Nobody messes with the Efreet and lives to tell the tale! ...",
				"Now go! Travel to the northern city Thais! Keep your eyes open and look around for something that might give you a clue!",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Start, 1)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Mission01, 1)
		elseif MsgContains(message, "no") then
			npcHandler:say("After all, you're just a human.", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif npcHandler:getTopic(playerId) == 2 then
		if MsgContains(message, "yes") then
			npcHandler:say("Finally! What is his name then?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif MsgContains(message, "no") then
			npcHandler:say("Then go to Thais and search for him! Look for something that might give you a clue!", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif npcHandler:getTopic(playerId) == 3 then
		if MsgContains(message, "partos") then
			if missionProgress ~= 2 then
				npcHandler:say("Hmmm... I don't think so. Return to Thais and continue your search!", npc, creature)
			else
				npcHandler:say({
					"You found the thief! Excellent work, soldier! You are doing well - for a human, that is. Here - take this as a reward. ...",
					"Since you have proven to be a capable soldier, we have another mission for you. ...",
					"If you are interested go to Alesar and ask him about it.",
				}, npc, creature)
				player:addMoney(600)
				player:setStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Mission01, 3)
			end
		else
			npcHandler:say("Hmmm... I don't think so. Return to Thais and continue your search!", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	end
	return true
end

DjinnWar.greeting(keywordHandler, npcHandler, greetCallback)

npcHandler:setMessage(MESSAGE_FAREWELL, "Stand down, soldier!")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/djinn_efreet.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Ankrahmun/Mal'ouquah/Baa'Leal.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1); the missions stay in his quest code
-- highlights of ours (D108, for the owner to confirm): ankrahmun, baa'leal, djinn, efreet, gabel, general, humans, mal'ouquah, marid, mission, pharaoh, udla, war
keywordHandler:addKeyword({ "ashta'daramai", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ashta'daramai is the enemy's base of operations. I am looking forward to the moment when we raise our flag there!" })
keywordHandler:addKeyword({ "ab'dendriel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the {humans} have built some big cities over there. I'm looking forward to see them burn." })
keywordHandler:addKeyword({ "mal'ouquah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "At the moment Mal'ouquah is our headquarter. However, I'm already working on a cunning plan to move our base of operations deep into the enemy's territory." })
keywordHandler:addKeyword({ "ascension", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Apparently, ascension is what the followers of the {Pharaoh} are after. No idea what exactly that is, though." })
keywordHandler:addKeyword({ "fa'hradin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is {Gabel}'s lieutenant and confidant. He is a powerful wizard, one has to admit that - and that's the only reason he is still alive. Without all his magical mumbo jumbo we would have won this {war} long ago." })
keywordHandler:addKeyword({ "ankrahmun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "That old city has some impressive defensive structures. But I swear I will bring it down one day... I have a cunning plan already! ...", "I am thinking of a huge wooden camel." } })
keywordHandler:addKeyword({ "kazordoon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the {humans} have built some big cities over there. I'm looking forward to see them burn." })
keywordHandler:addKeyword({ "kha'labal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Kha'labal? Yes, it was me who devastated it. Couldn't leave it to the enemy, you see? We had to destroy it in order to save it!" })
keywordHandler:addKeyword({ "baa'leal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That is {GENERAL} Baa'leal for you, human." })
keywordHandler:addKeyword({ "zathroth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I understand he created us. Must have been a great {general}." })
keywordHandler:addKeyword({ "melchior", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Melchior! I remember that greedy little civilian. I would have court-martialled him, but I suppose it is just as well the way it is." })
keywordHandler:addKeyword({ "darashia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The {humans} living in the northern deserts used to be nomads. Even though they are just humans they used to be respectable fighters. ...", "However, now that they are living in this city, they have grown fat and decadent. They will be easy prey." } })
keywordHandler:addKeyword({ "kha'zeel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It was an excellent idea to build our headquarter in the mountains of Kha'zeel. Easy to defend, you know. Too bad the enemy had the same idea." })
keywordHandler:addKeyword({ "general", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I'm general {Baa'leal}. What do you want in {Mal'ouquah}?" })
keywordHandler:addKeyword({ "pharaoh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Ankrahmun}'s Pharaoh apparently believes himself to be some sort of god. Ah well. A solid blow with my scimitar will bring him back to earth soon enough!" })
keywordHandler:addKeyword({ "scarabs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Impressive animals. I have this idea of training them as battle steeds. Imagine this: {Djinn} mounted on scarabs! With a battalion of those I would crush the enemy in the blink of an eye!" })
keywordHandler:addKeyword({ "daraman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Damn that liberal peacenik, that treacherous mealy-mouthed double-faced good-for-nothing surrender monkey! ...", "He has infected this proud people's minds with his peace-for-all blabber." } })
keywordHandler:addKeyword({ "palace", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I suppose the palace is where the {Pharaoh} resides. I have a distinct feeling I shall see it burn rather soon." })
keywordHandler:addKeyword({ "efreet", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We are the true {djinn}! We do not live in denial of our true nature like those damn liberals, the {Marid}." })
keywordHandler:addKeyword({ "humans", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "No offence, but your race is weak. You lack both the physical strength and the true warrior spirit. And worst of all, you have no strategic thinking." })
keywordHandler:addKeyword({ "scarab", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Impressive animals. I have this idea of training them as battle steeds. Imagine this: {Djinn} mounted on scarabs! With a battalion of those I would crush the enemy in the blink of an eye!" })
keywordHandler:addKeyword({ "alesar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah yes, Alesar! Excellent smith that man!" })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the {humans} have built some big cities over there. I'm looking forward to see them burn." })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the {humans} have built some big cities over there. I'm looking forward to see them burn." })
keywordHandler:addKeyword({ "uthun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Spare me that pseudo-theological hogwash." })
keywordHandler:addKeyword({ "djinn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We are a race of warriors! We {Efreet} are destined to rule and to conquer." })
keywordHandler:addKeyword({ "marid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Nothing but a bunch of mealy-mouthed, mollycoddled wimps and milksops the lot of them. They may be superior in numbers, but we will win anyway because of our superior strategic thinking." })
keywordHandler:addKeyword({ "human", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "No offence, but your race is weak. You lack both the physical strength and the true warrior spirit. And worst of all, you have no strategic thinking." })
keywordHandler:addKeyword({ "gabel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is weak. Much too weak to be our leader." })
keywordHandler:addKeyword({ "malor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hail to our great leader!" })
keywordHandler:addKeyword({ "tibia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It is our {mission} to achieve total and decisive dominion of this world within two years. Well perhaps ... three. Always be realistic, that's what I say." })
keywordHandler:addKeyword({ "edron", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the {humans} have built some big cities over there. I'm looking forward to see them burn." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the {humans} have built some big cities over there. I'm looking forward to see them burn." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I'm general {Baa'leal}. What do you want in {Mal'ouquah}?" })
keywordHandler:addKeyword({ "udla", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Yes. The United {Djinn} Liberation Army. ...", "The title has been given to our valiant armed forces in order to stress both the revolutionary focus of our agenda and the universal nature of our political approach. ...", "Don't ask me what that means. Wasn't my idea." } })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The {UDLA} does not serve a king because there isn't any. Of course, that is bound to change." })
keywordHandler:addKeyword({ "lamp", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We sleep in those lamps. I like them - they are small and functional. We do not need cosy beds and fluffy duvets like decadent {humans}." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I'm commander-in-chief of the armed forces of the {UDLA}, all branches of service. ...", "Hence I'm responsible for all operations in the enemy's territory." } })
keywordHandler:addKeyword({ "akh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Spare me that pseudo-theological hogwash." })
keywordHandler:addKeyword({ "rah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Spare me that pseudo-theological hogwash." })
keywordHandler:addKeyword({ "war", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "War is the father of things, and I live and breathe it. Ok, it's a tad bit silly that we are forced to fight against our own kind, but as a good soldier I will do my duty! <salutes> ...", "And if I hear anybody talking about 'peace', he will be court-martialled and summarily executed! Or vice versa!" } })
npcHandler:setMessage(MESSAGE_WALKAWAY, "Hail Malor!")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
