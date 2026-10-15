local internalNpcName = "Gabel"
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

	npcHandler:say("Welcome, human |PLAYERNAME|, to our humble abode.", npc, creature)
	npcHandler:setInteraction(npc, creature)

	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local missionProgress = player:getStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission03)
	if MsgContains(message, "mission") then
		if player:getStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission02) ~= 2 then
			npcHandler:say({
				"So you would like to fight for us, would you. Hmm. ...",
				"That is a noble resolution you have made there, human, but I'm afraid I cannot accept your generous offer at this point of time. ...",
				"Do not get me wrong, but I am not the kind of guy to send an inexperienced soldier into certain death! So you might ask around here for a more suitable mission.",
			}, npc, creature)
		elseif missionProgress < 1 then
			npcHandler:say({
				"Sooo. Fa'hradin has told me about your extraordinary exploit, and I must say I am impressed. ...",
				"Your fragile human form belies your courage and your fighting spirit. ...",
				"I hardly dare to ask you because you have already done so much for us, but there is a task to be done, and I cannot think of anybody else who would be better suited to fulfill it than you. ...",
				"Think carefully, human, for this mission will bring you into real danger. Are you prepared to do us that final favour?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 1)
		elseif missionProgress == 1 then
			npcHandler:say("You haven't finished your final mission yet. Shall I explain it again to you?", npc, creature)
			npcHandler:setTopic(playerId, 1)
		elseif missionProgress == 2 then
			npcHandler:say("Have you found Fa'hradin's lamp and placed it in Malor's personal chambers?", npc, creature)
			npcHandler:setTopic(playerId, 2)
		else
			npcHandler:say("There's no mission left for you, friend of the Marid. However, I have a task for you.", npc, creature)
		end
	elseif npcHandler:getTopic(playerId) == 1 then
		if MsgContains(message, "yes") then
			npcHandler:say({
				"All right. Listen! Thanks to Rata'mari's report we now know what Malor is up to: he wants to do to me what I have done to him - he wants to imprison me in Fa'hradin's lamp! ...",
				"Of course, that won't happen. Now, we know his plans. ...",
				"But I am aiming at something different. We have learnt one important thing: At this point of time, Malor does not have the lamp yet, which means it is still where he left it. We need that lamp! If we get it back we can imprison him again! ...",
				"From all we know the lamp is still in the Orc King's possession! Therefore I want to ask you to enter thewell guarded halls over at Ulderek's Rock and find the lamp. ...",
				"Once you have acquired the lamp you must enter Mal'ouquah again. Sneak into Malor's personal chambersand exchange his sleeping lamp with Fa'hradin's lamp! ...",
				"If you succeed, the war could be over one night later! I and all djinn will be in your debt forever! May Daraman watch over you!",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission03, 1)
		elseif MsgContains(message, "no") then
			npcHandler:say("As you wish.", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif npcHandler:getTopic(playerId) == 2 then
		if MsgContains(message, "yes") then
			npcHandler:say({
				"Daraman shall bless you and all humans! You have done us all a huge service! Soon, this awful war will be over! ...",
				-- (TibiaWiki's transcript; the talk goes on: the farewell comes with the player's bye)
				"Know, that from now on you are considered one of us and are welcome to trade with Haroun and Nah'bob whenever you want to!",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission03, 3)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.DoorToEfreetTerritory, 1)
			player:addAchievement("Marid Ally")
		elseif MsgContains(message, "no") then
			npcHandler:say("Don't give up! May Daraman watch over you!", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "task") and player:getStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission03) == 3 then
		if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.GreenDjinnTask) < 0 or player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.GreenDjinnTask) == 3 then
			npcHandler:say({
				"You've proven to be an experienced soldier, human. Though I still hope the war to be over soon, the Efreet are still threatening our tower. ...",
				"Thus we need your help in killing the green ones. If you kill 500 green djinns or Efreet for us, I'll reward you with bonus experience and some extra gold pieces. Do you agree?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.GreenDjinnTask) == 0 then
			if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.GreenDjinnCount) >= 500 then
				npcHandler:say({
					"You've done it, human! Daraman be praised! Take this for your efforts. ...",
					"What's left to do now is seek out Merikh the Slaughterer, an especially cruel Efreet. He hides somewhere in Yalahar. I don't know if you can kill him, but you should at least try.",
				}, npc, creature)
				player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.BossKillCount.MerikhCount, 0)
				player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.GreenDjinnTask, 1)
			else
				npcHandler:say("Come back when you kill 500 green djinns or Efreet.", npc, creature)
			end
		elseif player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.GreenDjinnTask) == 2 then
			npcHandler:say({
				"So you've been there and faced Merikh the Slaughterer! Whether you killed him or not, I hope your presence at least scared him. He is so mighty that we can only hope to truly defeat him one day. ...",
				"When you've recovered from your fight and would like to kill green djinns in our service again, just talk to me about that task.",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.GreenDjinnTask, 3)
			player:addExperience(10000, true)
			payKillingInTheNameOfReward(player, 5000) -- LunarisOT (P0-C2): the coins that do not fit go to the bank
		end
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 3 then
		npcHandler:say("All right. May Daraman bless your hunt, human.", npc, creature)
		player:setStorageValue(JOIN_STOR, 1)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.GreenDjinnCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.GreenDjinnCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.EfreetCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.GreenDjinnTask, 0)
	end
	return true
end

-- LunarisOT (P0-C1 review L3): "permission" (CipSoft's line, s2ward transcript, said to an ally) only to an ally; it was
-- said to everyone (no source records his answer to anyone else)
keywordHandler:addKeyword({ "permission", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You are welcome to trade with Haroun and Nah'bob whenever you want to, |PLAYERNAME|!" }, function(player)
	return player:getStorageValue(Storage.Quest.U7_4.DjinnWar.MaridFaction.Mission03) == 3
end)

DjinnWar.greeting(keywordHandler, npcHandler, greetCallback)

npcHandler:setMessage(MESSAGE_FAREWELL, "Farewell, stranger. May Uman open your minds and your hearts to Daraman's wisdom!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Farewell, stranger. May Uman open your minds and your hearts to Daraman's wisdom!")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/djinn_marid.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Darashia/Ashta'daramai/Gabel.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1); the missions stay in his quest code, the task in Killing in the Name of's (P0-C2)
-- highlights of ours (D108, for the owner to confirm): ankrahmun, daraman, djinn, efreet, fa'hradin, gabel, gods, humans, leader, malor, marid, palace, pharaoh, war
keywordHandler:addKeyword({ "fa'hradin lamp", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah yes. This lamp was his masterpiece. It was so satisfying to see that dirty little schemer fall for a ploy himself. If only he'd never come back!" })
keywordHandler:addKeyword({ "ashta'daramai", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "This place is a gift of {Daraman} to the {djinn} people. Oh, he did not build it himself, of course. It was us {Marid} who did it. We erected it on the place where once stood my old {palace}. ...", "Its serene majesty is a visual expression of the inner peace and light that are bestowed by the great Daraman's teachings." } })
keywordHandler:addKeyword({ "ab'dendriel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have often heard of the splendid cities the {humans} have erected on the continent. I would like to visit them one day and send them a message of peace and friendship in the name of my people." })
keywordHandler:addKeyword({ "mal'ouquah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The Mal'ouquah is the Efreets' fortress. {Malor} built it when it was clear that the djinns had definitely split in two fractions. I will personally raze it to the ground once we have finally won this disastrous {war}!" })
keywordHandler:addKeyword({ "ascension", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Apparently, that is what the followers of the {pharaoh} are striving for. It has to do with his heretical teachings." })
keywordHandler:addKeyword({ "fa'hradin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "He is my trusted counsellor and friend. If you would like to help us you should talk to him. ...", "By the way - don't worry if his behaviour appears a bit odd sometimes. He is incurably eccentric. Always has been. I think it is a job hazard of being a wizard." } })
keywordHandler:addKeyword({ "rata'mari", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "So you know about him. Hm. Since nobody else knows about him, {Fa'Hradin} must have told you. ...", "I suppose he had his reasons, but I would appreciate it if you did not tell anybody about him. If {Malor} out found about him, he would start a little rat hunt I guess." } })
keywordHandler:addKeyword({ "kha'labal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah yes - that horrid desert. I still recall how beautiful it was back in the times before the struggle it began. It was a land full of song and bliss - a veritable paradise. But look at it now. <sighs> It is such a shame." })
keywordHandler:addKeyword({ "kazordoon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have often heard of the splendid cities the {humans} have erected on the continent. I would like to visit them one day and send them a message of peace and friendship in the name of my people." })
keywordHandler:addKeyword({ "ankrahmun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I haven't seen the venerable city in a long time. I would like to visit it again, but I can't help the feeling that I would not be welcome these days." })
keywordHandler:addKeyword({ "zathroth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The name brings up painful memories. I'd rather not talk about this subject." })
keywordHandler:addKeyword({ "baa'leal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is {Malor}'s lieutenant and the commander-in-chief of all his minions. He is nothing without his master. Never stirred while Malor was gone." })
keywordHandler:addKeyword({ "orc king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The power-hungry fool released {Malor} from his prison, and now the evil is upon us once again! He should have known better than to believe Malor's sugar-covered lies. ...", "But what can you expect from a power-crazed, stupid-as-a-brick orc. Nothing but blockheads, the lot of them." } })
keywordHandler:addKeyword({ "kha'zeel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "These majestic mountains were chosen by the {gods} as a vantage point from which they watched their creation." })
keywordHandler:addKeyword({ "darashia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Darashia was nothing but a forlorn pool of mud last time I passed there. I hear it has now risen to great wealth and glory. Perhaps the Caliph is more open to the true creed than that dangerous fool, the {pharaoh} of {Ankrahmun}." })
keywordHandler:addKeyword({ "welcome", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am the true {leader} of all {djinn}, both in worldly and in spiritual matters. <sighs> Unfortunately, there are those among my kind who disagree." })
keywordHandler:addKeyword({ "pharaoh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The new pharaoh seems to hold some very eccentric ideas about life and death. I have a feeling that his so-called teachings are nothing but an ignorant perversion of the true creed." })
keywordHandler:addKeyword({ "daraman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Daraman may have been just a human, but he bore in him the spark of the divine. We have paid a heavy price for following his teachings, but I have never felt any regret for my decision." })
keywordHandler:addKeyword({ "bo'ques", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My good old cook. Of all worldly temptations his food is the greatest." })
keywordHandler:addKeyword({ "scarabs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The scarabs are ancient beings, as ancient as ourselves. We djinns feel a lot of respect for them." })
keywordHandler:addKeyword({ "leader", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Some call me a king, even though I do not like the title. {Daraman} has taught us to think little of worldly matters such as power or station in life." })
keywordHandler:addKeyword({ "palace", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Stay clear of that place. I have heard bad things about it." })
keywordHandler:addKeyword({ "temple", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "In these heretic times the temple is devoted to the teachings of that pompous {pharaoh}. I haven't been there for a long time." })
keywordHandler:addKeyword({ "alesar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Alesar... Alesar. You know, it pains me to even hear this name. When he left, I lost both my best smith and a personal friend. I don't know which is worse. ...", "And the worst is, to this day I have never managed to figure out why he left. I refuse to believe that {Malor} could bribe him in any way. If only I knew." } })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have often heard of the splendid cities the {humans} have erected on the continent. I would like to visit them one day and send them a message of peace and friendship in the name of my people." })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have often heard of the splendid cities the {humans} have erected on the continent. I would like to visit them one day and send them a message of peace and friendship in the name of my people." })
keywordHandler:addKeyword({ "efreet", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Our fallen brethren claim they are different, but I have not given up hope yet that all {djinn} will be reunited one day! If only they saw the light!" })
keywordHandler:addKeyword({ "scarab", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The scarabs are ancient beings, as ancient as ourselves. We djinns feel a lot of respect for them." })
keywordHandler:addKeyword({ "humans", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "For a long time, we have despised and oppressed your kind. I still feel ashamed for the things we have done in those dark days. The {gods} be praised that they sent {Daraman} to open our eyes. ...", "I know that one day {djinn} and humans will live in peaceful co-existence." } })
keywordHandler:addKeyword({ "gabel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have often thought about changing this name because... Ah well <sighs>. Let us talk about more cheerful things." })
keywordHandler:addKeyword({ "abode", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "This place is a gift of {Daraman} to the {djinn} people. Oh, he did not build it himself, of course. It was us {Marid} who did it. We erected it on the place where once stood my old {palace}. ...", "Its serene majesty is a visual expression of the inner peace and light that are bestowed by the great Daraman's teachings." } })
keywordHandler:addKeyword({ "uthun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's just some heretic drivel. Don't ask me about it." })
keywordHandler:addKeyword({ "malor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The accursed usurper is free! I can't believe it! To think that power-hungry cockroach is once again roaming the world! ...", "I could forgive him his evil schemes if he had not led my people into this tragic fratricidal {war}!" } })
keywordHandler:addKeyword({ "djema", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Poor thing. She's an orphan you know. We took her to us when she was a child, and never regretted it. So fresh and lively - she has really brought some life to this place. ...", "In a way it was an experiment, you see. A human living among {djinn}. I suppose it worked well, but perhaps too well. ...", "Now she has grown on me, and I'm loath to let her go. <sighs> Sometimes I wonder if it was right to make her live in this place after all." } })
keywordHandler:addKeyword({ "tibia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The world of Tibia is like a gemstone carved by the greatest of all craftsmen. It is sad that it took a human to make me realise its perfection." })
keywordHandler:addKeyword({ "edron", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have often heard of the splendid cities the {humans} have erected on the continent. I would like to visit them one day and send them a message of peace and friendship in the name of my people." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have often heard of the splendid cities the {humans} have erected on the continent. I would like to visit them one day and send them a message of peace and friendship in the name of my people." })
keywordHandler:addKeyword({ "djinn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Once we were a mighty race. I like to think that one day we will return to our former glory, but as long as this tragic {war} is not won that is not likely to happen." })
keywordHandler:addKeyword({ "marid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We, the Marid, are the true inheritors of the {djinn} legacy. Those errant fools who call themselves the {Efreet} are nothing but usurpers." })
keywordHandler:addKeyword({ "human", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "For a long time, we have despised and oppressed your kind. I still feel ashamed for the things we have done in those dark days. The {gods} be praised that they sent {Daraman} to open our eyes. ...", "I know that one day {djinn} and humans will live in peaceful co-existence." } })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am known as {Gabel}. I have borne this name for as long as I remember, and believe me - that is quite some time." })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Some call me a king, even though I do not like the title. {Daraman} has taught us to think little of worldly matters such as power or station in life." })
keywordHandler:addKeyword({ "gods", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "For a long time I found it difficult to love them. But {Daraman} has opened my eyes." })
keywordHandler:addKeyword({ "lamp", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We {djinn} use them to sleep. Well, you may find it is a funny notion to sleep in a lamp, but then, for us it seems just as silly to sleep in a longish wooden construction with a fluffy mattress on top." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am the true {leader} of all {djinn}, both in worldly and in spiritual matters. <sighs> Unfortunately, there are those among my kind who disagree." })
keywordHandler:addKeyword({ "god", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "For a long time I found it difficult to love them. But {Daraman} has opened my eyes." })
keywordHandler:addKeyword({ "akh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's just some heretic drivel. Don't ask me about it." })
keywordHandler:addKeyword({ "rah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That's just some heretic drivel. Don't ask me about it." })
keywordHandler:addKeyword({ "war", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "We had thought the war was over for good when {Malor} was finally imprisoned. And now he is free again! How could it ever come so far. ...", "But well - nothing is lost. I have no illusions about Malor's intentions, but I'm not afraid. We have beaten him once and we can beat him again!" } })
npcHandler:setMessage(MESSAGE_FAREWELL, "Farewell, stranger. May Uman open your mind and your heart to Daraman's wisdom!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Farewell, stranger. May Uman open your mind and your heart to Daraman's wisdom!")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
