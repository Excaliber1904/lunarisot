local internalNpcName = "Umar"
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

	if not DjinnWar.joined(player, "marid") then
		npcHandler:say({
			"Whoa? You know the word! Amazing, |PLAYERNAME|! ...",
			"I should go and tell Fa'hradin. ...",
			"Well. Why are you here anyway, |PLAYERNAME|?",
		}, npc, creature)
	else
		npcHandler:say("|PLAYERNAME|! How's it going these days? What brings you {here}?", npc, creature)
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
	if MsgContains(message, "mission") and player:getStorageValue(Storage.Quest.U8_1.TibiaTales.ToAppeaseTheMightyQuest) == 1 then
		npcHandler:say({
			"I should go and tell Fa'hradin. ...",
			"I am impressed you know our address of welcome! I honour that. So tell me who sent you on a mission to our fortress?",
		}, npc, creature)
		npcHandler:setTopic(playerId, 9)
	elseif MsgContains(message, "kazzan") and npcHandler:getTopic(playerId) == 9 then
		npcHandler:say({
			"How dare you lie to me?!? The caliph should choose his envoys more carefully. We will not accept his peace-offering ...",
			"...but we are always looking for support in our fight against the evil Efreets. Tell me if you would like to join our fight.",
		}, npc, creature)
		player:setStorageValue(Storage.Quest.U8_1.TibiaTales.ToAppeaseTheMightyQuest, player:getStorageValue(Storage.Quest.U8_1.TibiaTales.ToAppeaseTheMightyQuest) + 1)
	end

	-- LunarisOT (P0-C1): CipSoft's gate words too (s2ward transcript: "gate / pass / door / enter / follow", "gatekeeper")
	local gateWord = false
	for _, word in ipairs({ "passage", "pass", "gate", "door", "enter", "follow", "gatekeeper" }) do
		gateWord = gateWord or MsgContains(message, word)
	end
	-- (an answer to his question comes first: "yes, let me pass" is a yes, not "pass" again; P0-C1 review L2)
	local answering = (npcHandler:getTopic(playerId) == 1 or npcHandler:getTopic(playerId) == 2) and (MsgContains(message, "yes") or MsgContains(message, "no"))
	if gateWord and not answering then
		if not DjinnWar.joined(player, "marid") then
			npcHandler:say({
				"If you want to enter our fortress you have to become one of us and fight the Efreet. ...",
				"So, are you willing to do so?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 1)
		else
			npcHandler:say("You already have the permission to enter Ashta'daramai.", npc, creature)
		end
	elseif npcHandler:getTopic(playerId) == 1 then
		if MsgContains(message, "yes") then
			if not DjinnWar.joined(player, "efreet") then
				npcHandler:say("Are you sure? You pledge loyalty to king Gabel, who is... you know. And you are willing to never ever set foot on Efreets' territory, unless you want to kill them? Yes?", npc, creature)
				npcHandler:setTopic(playerId, 2)
			else
				npcHandler:say("I don't believe you! You better go now.", npc, creature)
				npcHandler:setTopic(playerId, 0)
			end
		elseif MsgContains(message, "no") then
			npcHandler:say("This isn't your war anyway, human.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif npcHandler:getTopic(playerId) == 2 then
		if MsgContains(message, "yes") then
			npcHandler:say({
				"Oh. Ok. Welcome then. You may pass. ...",
				"And don't forget to kill some Efreets, now and then.",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.Faction.MaridDoor, 1)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.Faction.Greeting, 0)
		elseif MsgContains(message, "no") then
			npcHandler:say("This isn't your war anyway, human.", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	end
	return true
end

DjinnWar.greeting(keywordHandler, npcHandler, greetCallback)

npcHandler:setMessage(MESSAGE_FAREWELL, "<salutes>Aaaa -tention!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "<salutes>Aaaa -tention!")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/djinn_marid.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Darashia/Ashta'daramai/Umar.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1); the passage, the gate words and the pledge stay in his quest code
-- highlights of ours (D108, for the owner to confirm): ankrahmun, ashta'daramai, daraman, djinn, dwarf, efreet, fa'hradin, gabel, girls, gods, humans, kha'labal, lamp, malor, marid, pharaoh, philosopher, war, zathroth
keywordHandler:addKeyword({ "ashta'daramai", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This place is the {Marid}'s safe haven. No enemy has ever managed to take this fortress by assault, and we will see to it that it stays this way." })
keywordHandler:addKeyword({ "philosopher", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes. Comes with the job. You see - here I am, sitting on the same chair all day and staring at the same blank wall. So what happens is that my mind starts wandering. And, you know, I start thinking. You know - about all kinds of things." })
keywordHandler:addKeyword({ "ab'dendriel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I understand the {humans} have founded some beautiful cities. I would like to see them, but as long as I have to stay here that won't happen. Which means I will not go anywhere as long as the {war} goes on." })
keywordHandler:addKeyword({ "mal'ouquah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That is the {Efreet}'s fortress. I have never seen it, but I'm sure it can't compare to this place." })
keywordHandler:addKeyword({ "kha'labal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Ah yes - the desert. I still remember how beautiful that land was back in the days before the {war}. ...", "A land full of song and bliss it was - a veritable paradise. {Fa'hradin} once said its destruction was a supreme example of the transitoriness of all things mortal. ...", "I am not sure I agree because I don't know what 'transitoriness' means." } })
keywordHandler:addKeyword({ "kazordoon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I understand the {humans} have founded some beautiful cities. I would like to see them, but as long as I have to stay here that won't happen. Which means I will not go anywhere as long as the {war} goes on." })
keywordHandler:addKeyword({ "ankrahmun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I was there, long ago. We had a garrison based in Ankrahmun during the early phases of the {war}. That was before the whole plains of the {Kha'labal} were set on fire." })
keywordHandler:addKeyword({ "fa'hradin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Fa'hradin is a powerful wizard and the smartest {djinn} I know. I love talking to him because there is so much he can teach me, but he rarely has time for me." })
keywordHandler:addKeyword({ "ascension", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Apparently that is what the followers of the {Pharaoh} are striving for. It has to do with that Pharaoh's teachings." })
keywordHandler:addKeyword({ "kha'zeel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "When I look up from my wall, what do I see? Huge, forbidding mountains! No wonder I feel claustrophobic." })
keywordHandler:addKeyword({ "darashia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say Darashia is a beautiful human city somewhere to the north. I would really love to see it, but I can't abandon my post." })
keywordHandler:addKeyword({ "zathroth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Zathroth is not very popular among the djinns because it is said that he abandoned us even though he was our creator. Legend has it that we failed to meet his expectations. ...", "{Fa'hradin} once said that all djinns are oedipally traumatised because of this, but I have no idea what he is talking about" } })
keywordHandler:addKeyword({ "bo'ques", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That fat old cook. I like his food, but I find him a bit boring. Food and cooking is all he ever talks about." })
keywordHandler:addKeyword({ "daraman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Daraman has changed our lives. I mean, we were not stupid or anything before he came, but still it was different. {Fa'hradin} says that while {Zathroth} made us intelligent, Daraman made us think." })
keywordHandler:addKeyword({ "scarabs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I don't care whether or not they are special animals. None of that creeping vermin will enter {Ashta'daramai} as long as I am here!" })
keywordHandler:addKeyword({ "pharaoh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the new Pharaoh is mad!" })
keywordHandler:addKeyword({ "things", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes. About the world and the {gods} and all that. And about {girls}. Yes, about girls, mostly." })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I understand the {humans} have founded some beautiful cities. I would like to see them, but as long as I have to stay here that won't happen. Which means I will not go anywhere as long as the {war} goes on." })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I understand the {humans} have founded some beautiful cities. I would like to see them, but as long as I have to stay here that won't happen. Which means I will not go anywhere as long as the {war} goes on." })
keywordHandler:addKeyword({ "alesar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah. That guy. He was one of us, a {Marid}, but he left long ago. I have no idea why. Rumours and hearsay is all I ever get." })
keywordHandler:addKeyword({ "dwarfs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Yes. Consider this: Dwarfs live in the mountains. So do I. And just like dwarfs I really like gold. But most of all, dwarfs like beer. ...", "Isn't that amazing? I think that is more than a coincidence. You know - perhaps I am a reincarnated dwarf or something. You never know." } })
keywordHandler:addKeyword({ "humans", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "See. That's another problem. In the past, it was us against you - {djinn} against humans. But one day this guy came along, and all of a sudden things were so much more complicated. ...", "All of a sudden there was good djinn and evil djinn, and good humans and evil humans. Everything got so damn complicated. ...", "All of a sudden we did not know who to trust and who to fight. Should we join the evil djnn and battle all humans? ...", "Or was it smarter to ally with the good humans and to battle the bad djinn? ...", "Perhaps we should join nobody and fight the bad humans? So many choices." } })
keywordHandler:addKeyword({ "efreet", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have thought long and hard about this and I have come to the conclusion that all Efreet are vermin." })
keywordHandler:addKeyword({ "scarab", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I don't care whether or not they are special animals. None of that creeping vermin will enter {Ashta'daramai} as long as I am here!" })
keywordHandler:addKeyword({ "palace", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I remember the palace. It was a beautiful place. Ah... those were happy days." })
keywordHandler:addKeyword({ "temple", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "In these heretic times the priests at {Ankrahmun}'s temple are devoted to the teachings of that pompous {Pharaoh}." })
keywordHandler:addKeyword({ "girls", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You did not know there are female djinns, did you? That's because they are quite rare. They are the greatest treasures of our race, and we guard them jealously." })
keywordHandler:addKeyword({ "tibia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Tibia is a beautiful world. Not that I see much of it, staring at this wall night and day." })
keywordHandler:addKeyword({ "edron", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I understand the {humans} have founded some beautiful cities. I would like to see them, but as long as I have to stay here that won't happen. Which means I will not go anywhere as long as the {war} goes on." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I understand the {humans} have founded some beautiful cities. I would like to see them, but as long as I have to stay here that won't happen. Which means I will not go anywhere as long as the {war} goes on." })
keywordHandler:addKeyword({ "gabel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is our king and leader. Well, he isn't a king, you know. I mean, from a technical point of view he is, but he does not wear a crown or anything. And he says he isn't one, so even though he is one, he isn't, right?" })
keywordHandler:addKeyword({ "malor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Malor is evil. I mean - really evil. Things used to be much better when he was still locked away in that {lamp}." })
keywordHandler:addKeyword({ "djema", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You know her? She's a human like you. I like her lots because she often comes down here for a chat. Nobody else around here does that." })
keywordHandler:addKeyword({ "dwarf", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Yes. Consider this: Dwarfs live in the mountains. So do I. And just like dwarfs I really like gold. But most of all, dwarfs like beer. ...", "Isn't that amazing? I think that is more than a coincidence. You know - perhaps I am a reincarnated dwarf or something. You never know." } })
keywordHandler:addKeyword({ "human", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "See. That's another problem. In the past, it was us against you - {djinn} against humans. But one day this guy came along, and all of a sudden things were so much more complicated. ...", "All of a sudden there was good djinn and evil djinn, and good humans and evil humans. Everything got so damn complicated. ...", "All of a sudden we did not know who to trust and who to fight. Should we join the evil djnn and battle all humans? ...", "Or was it smarter to ally with the good humans and to battle the bad djinn? ...", "Perhaps we should join nobody and fight the bad humans? So many choices." } })
keywordHandler:addKeyword({ "djinn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, I am a djinn, but only as far as my physical aspect is concerned. As far as my way of thinking is concerned, I think I might actually be somebody else. You now - not even a djinn. In fact, I think I might be a {dwarf}." })
keywordHandler:addKeyword({ "marid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's us. I suppose we are the good guys in this {war}. Although good is relative, of course. So let's say, we are relatively good. Depends on the point of view, really." })
keywordHandler:addKeyword({ "uthun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's just some heretic drivel. Don't ask me about it." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am Umar. Pleased to meet you!" })
keywordHandler:addKeyword({ "girl", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You did not know there are female djinns, did you? That's because they are quite rare. They are the greatest treasures of our race, and we guard them jealously." })
keywordHandler:addKeyword({ "lamp", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Djinns sleep in lamps. I don't know what is so special about that." })
keywordHandler:addKeyword({ "gods", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have not made my mind up what to think about the gods yet. I am still struggling with {Daraman}'s teachings." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am the gatekeeper of {Ashta'daramai}. That's what {Gabel} told me to do. You know - keeping the courtyard clean, getting rid of salesmen, keeping {Efreet} vermin out... that kind of thing. But in my spare time I work as a part-time {philosopher}." })
keywordHandler:addKeyword({ "war", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We had thought the war was over for good when {Malor} was finally imprisoned. That little creep is as obstinate as... as... well, as a really obstinate {djinn}." })
keywordHandler:addKeyword({ "god", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have not made my mind up what to think about the gods yet. I am still struggling with {Daraman}'s teachings." })
keywordHandler:addKeyword({ "akh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's just some heretic drivel. Don't ask me about it." })
keywordHandler:addKeyword({ "rah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's just some heretic drivel. Don't ask me about it." })
npcHandler:setMessage(MESSAGE_WALKAWAY, "Back to work.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
