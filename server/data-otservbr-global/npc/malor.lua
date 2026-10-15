local internalNpcName = "Malor"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 103,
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

local function releasePlayer(npc, creature)
	if not Player(creature) then
		return
	end

	npcHandler:removeInteraction(npc, creature)
	npcHandler:resetNpc(npc, creature)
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

	npcHandler:say("Greetings, human |PLAYERNAME|. My {patience} with your kind is limited, so speak quickly and choose your words well.", npc, creature)
	npcHandler:setInteraction(npc, creature)

	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local missionProgress = player:getStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Mission03)
	if MsgContains(message, "mission") then
		if player:getStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Mission02) == 3 then
			if missionProgress < 1 then
				npcHandler:say({
					"I guess this is the first time I entrust a human with a mission. And such an important mission, too. But well, we live in hard times, and I am a bit short of adequate staff. ...",
					"Besides, Baa'leal told me you have distinguished yourself well in previous missions, so I think you might be the right person for the job. ...",
					"But think carefully, human, for this mission will bring you close to certain death. Are you prepared to embark on this mission?",
				}, npc, creature)
				npcHandler:setTopic(playerId, 1)
			elseif missionProgress == 1 then
				npcHandler:say("You haven't finished your final mission yet. Shall I explain it again to you?", npc, creature)
				npcHandler:setTopic(playerId, 1)
			elseif missionProgress == 2 then
				-- LunarisOT (P0-C1): Gabel's chambers, where the Efreet's lamp goes (TibiaWiki's transcript; it said Malor's)
				npcHandler:say("Have you found Fa'hradin's lamp and placed it in Gabel's personal chambers?", npc, creature)
				npcHandler:setTopic(playerId, 2)
			else
				-- CipSoft's line (s2ward transcript)
				npcHandler:say("We're done with missions, but if you still want to work for us, I might have a task for you.", npc, creature)
			end
		else
			npcHandler:say({
				"So you would like to fight for us. Hmm. ...",
				"You show true courage, human, but I will not accept your offer at this point of time.",
			}, npc, creature)
		end
	elseif npcHandler:getTopic(playerId) == 1 then
		if MsgContains(message, "yes") then
			npcHandler:say({
				"Well, listen. We are trying to acquire the ultimate weapon to defeat Gabel: Fa'hradin's lamp! ...",
				"At the moment it is still in the possession of that good old friend of mine, the Orc King, who kindly released me from it. ...",
				"However, for some reason he is not as friendly as he used to be. You better watch out, human, because I don't think you will get the lamp without a fight. ...",
				"Once you have found the lamp you must enter Ashta'daramai again. Sneak into Gabel's personal chambers and exchange his sleeping lamp with Fa'hradin's lamp! ...",
				"If you succeed, the war could be over one night later!",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Mission03, 1)
			npcHandler:setTopic(playerId, 0)
		elseif MsgContains(message, "no") then
			npcHandler:say("Your choice.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif npcHandler:getTopic(playerId) == 2 then
		if MsgContains(message, "yes") then
			npcHandler:say({
				"Well, well, human. So you really made it - you have smuggled the modified lamp into Gabel's bedroom! ...",
				"I never thought I would say this to a human, but I must confess I am impressed. ...",
				"Perhaps I have underestimated you and your kind after all. ...",
				"I guess I will take this as a lesson to keep in mind when I meet you on the battlefield. ...",
				"But that's in the future. For now, I will confine myself to give you the permission to trade with my people whenever you want to. ...",
				"Farewell, human!",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Mission03, 3)
			player:setStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.DoorToMaridTerritory, 1)
			player:addAchievement("Efreet Ally")
			-- (ids across the event, not the objects: P0-C1, the second review)
			local npcId, talkerId = npc:getId(), player:getId()
			addEvent(function()
				local npcNow, playerNow = Npc(npcId), Player(talkerId)
				if npcNow and playerNow then
					releasePlayer(npcNow, playerNow)
				end
			end, 1000)
		elseif MsgContains(message, "no") then
			npcHandler:say("Just do it!", npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "task") and player:getStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Mission03) == 3 then
		if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.BlueDjinnTask) < 0 or player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.BlueDjinnTask) == 3 then
			-- LunarisOT (P0-C2, quest lane 2, 2026-10-07): CipSoft's lines (s2ward Ankrahmun/Mal'ouquah/Malor), finding (67)
			npcHandler:say({
				"I guess during the last missions you got to know those filthy blue djinns and their wicked ways all too well. By now you must know how false they all are. ...",
				"We can't let a single one of them live. When I'll be the true leader of the djinns, I want them all gone. I guess a start would be for you to kill 500 blue djinns and Marid. Will you assist us?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.BlueDjinnTask) == 0 then
			if player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.BlueDjinnCount) >= 500 then
				npcHandler:say({
					"Well well, human. Not bad. I'm not surprised, since you have done acceptably well in the past. So I suppose I can ask you for another thing. ...",
					"Seek out Fahim the Wise. A name which is utter mockery, since he's one of the stupidest Marid I've ever seen. He hides somewhere in Yalahar, probably afraid to come anywhere near Mal'ouquah. ...",
					"I suggest you teach that joke of a djinn a lesson he won't forget.",
				}, npc, creature)
				player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.BossKillCount.FahimCount, 0)
				player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.BlueDjinnTask, 1)
			else
				npcHandler:say("Is that all you can do? So far you've killed " .. math.max(player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.BlueDjinnCount), 0) .. " out of 500 blue djinns and Marid.", npc, creature)
			end
		elseif player:getStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.BlueDjinnTask) == 2 then
			npcHandler:say({
				"You've met Fahim the Wise? That's good. I'm pretty sure it was easy to give him a nice beating. ...",
				"If you should feel like killing blue djinns in our service again, just talk to me about that task.",
			}, npc, creature)
			player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.BlueDjinnTask, 3)
			player:addExperience(10000, true)
			payKillingInTheNameOfReward(player, 5000) -- LunarisOT (P0-C2): the coins that do not fit go to the bank
		end
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 3 then
		npcHandler:say("Good, then show those pathetic Marid what you're made of.", npc, creature)
		player:setStorageValue(JOIN_STOR, 1)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.BlueDjinnCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.BlueDjinnCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.AltKillCount.MaridCount, 0)
		player:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.BlueDjinnTask, 0)
	end
	return true
end

DjinnWar.greeting(keywordHandler, npcHandler, greetCallback)

npcHandler:setMessage(MESSAGE_FAREWELL, "Farewell, human. When I have taken my rightful place I shall remember those who served me well. Even if they are only humans.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Farewell, human.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/djinn_efreet.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Ankrahmun/Mal'ouquah/Malor.txt; copy in deploy/n3/src/djinn): his topics (P0-C1); the missions stay in his quest code, the task in Killing in the Name of's (P0-C2)
-- highlights of ours (D108, for the owner to confirm): daraman, djinn, efreet, fa'hradin, gabel, god, gods, humans, kha'labal, lamp, malor, marid, pharaoh, war
keywordHandler:addKeyword({ "ashta'daramai", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ashta'daramai is the fortress of our sworn enemies, the oh so powerful {Marid}. The day will come when I see its smouldering walls collapse." })
keywordHandler:addKeyword({ "ab'dendriel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I hear the {humans} have built impressive cities on the great continent. It looks like many things have changed while I was caught in that stupid {lamp}." })
keywordHandler:addKeyword({ "mal'ouquah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Do you like this place? I have built Mal'ouquah as a home for those among my kind who did not fall for {Daraman}'s sugar-covered lies. From here, I shall rule the world when the time has come." })
keywordHandler:addKeyword({ "ascension", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ascension? That does ring a bell. Isn't that an element of the {pharaoh}'s doctrines..." })
keywordHandler:addKeyword({ "fa'hradin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Fa'hradin is {Gabel}'s lieutenant. I have known him for a long time, and I have always respected him. ...", "Unfortunately, he chose the wrong side when the time to choose sides came. I have not given up hope of winning him over for some reason, but if I meet him on the battlefield I will not hesitate to kill him myself." } })
keywordHandler:addKeyword({ "kazordoon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I hear the {humans} have built impressive cities on the great continent. It looks like many things have changed while I was caught in that stupid {lamp}." })
keywordHandler:addKeyword({ "ankrahmun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Even though it has always been a human settlement, I have always had a soft spot for the place. I am even thinking about making it my capital once I have taken over the world." })
keywordHandler:addKeyword({ "kha'labal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Kha'labal. I do not like that desert. Looking at it brings up bad memories." })
keywordHandler:addKeyword({ "zathroth", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Our father. He made us a race of masters, not of servants. We will live to fulfil his promise or die trying." })
keywordHandler:addKeyword({ "orc king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Ah yes. My good old friend the foolish orc. He has rendered me a great service, you know? He released me from that accursed {lamp}! ...", "In return, I have fulfilled three wishes for him, but somehow I can't help the feeling that he is not wonderfully happy about the way things have turned out." } })
keywordHandler:addKeyword({ "melchior", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Melchior! Hah, that fool! Is he still alive? I never thought the old wretch would make it after I gave him my special treatment and sent him out into the {Kha'labal}. ...", "Amazing, really. It has often occurred to me how much {humans} resemble rats - they are just as hard to kill!" } })
keywordHandler:addKeyword({ "baa'leal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I suppose you have met Baa'leal already? The fact that you have survived that encounter shows that you are surprisingly strong for a human. ...", "I almost feel some respect for you... Well, almost." } })
keywordHandler:addKeyword({ "darashia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Darashia is a very rich city. Once this {war} is won I will drop by at the Caliph's palace and pay my respects, if you know what I mean." })
keywordHandler:addKeyword({ "kha'zeel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "They say the Kha'zeel mountains have been made by {gods}. If that is true they must have left long ago, because I have lived here for eons, and I have never met one of them." })
keywordHandler:addKeyword({ "pharaoh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have heard that pompous pharaoh believes himself to be some sort of deity. That pathetic bonehead a {god}? Don't make me laugh!" })
keywordHandler:addKeyword({ "scarabs", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Scarabs are ancient creatures, which is why I respect them. But I will never allow any of these critters to undermine the foundations of my fortress." })
keywordHandler:addKeyword({ "daraman", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Of all human liars and schemers he was the worst. This self-styled prophet single-handedly managed to disunite my race and to spark a bloody civil {war}. ...", "If somebody fulfilled a wish for me for a change, I would bring him back to life and make him pay." } })
keywordHandler:addKeyword({ "efreet", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We are {djinn}! The true djinn! Those who have not let themselves be fooled by the silver-tongued blathering of that perfidious snake called {Daraman}." })
keywordHandler:addKeyword({ "humans", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Your race is weak, but incurably treacherous. I will never forgive humanity the fact that it was one of your kind who spread the seed of dissent among the {djinn}." })
keywordHandler:addKeyword({ "scarab", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Scarabs are ancient creatures, which is why I respect them. But I will never allow any of these critters to undermine the foundations of my fortress." })
keywordHandler:addKeyword({ "alesar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Oh yes, Alesar! I bet {Gabel} went mad when he learned that Alesar had switched sides. If only I had been there to watch his face." })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I hear the {humans} have built impressive cities on the great continent. It looks like many things have changed while I was caught in that stupid {lamp}." })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I hear the {humans} have built impressive cities on the great continent. It looks like many things have changed while I was caught in that stupid {lamp}." })
keywordHandler:addKeyword({ "malor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That is me. I was away for a long time, but now I am back with a vengeance." })
keywordHandler:addKeyword({ "wares", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Gabel} and {Fa'hradin} thought the {war} was over when they managed to trap me in that accursed {lamp}. But they have been a bit rash. After all those years I'm still here, and my thirst for revenge is stronger than ever!" })
keywordHandler:addKeyword({ "uthun", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Another one of that loony {pharaoh}'s bright ideas. Nothing but nonsense and balderdash." })
keywordHandler:addKeyword({ "djinn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "We are strong and proud. One day we will take our rightful place on the throne of creation, and your vulgar race will either serve us, or perish. ...", "Nothing personal, human. It is a natural process. And you {humans} will find that the djinn can be just masters." } })
keywordHandler:addKeyword({ "marid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The so-called Marid have forgotten what it is like to be {djinn}! They are weak!" })
keywordHandler:addKeyword({ "human", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Your race is weak, but incurably treacherous. I will never forgive humanity the fact that it was one of your kind who spread the seed of dissent among the {djinn}." })
keywordHandler:addKeyword({ "gabel", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That fool. He thought he'd got rid of me for good. But I'm back, and this time I will finish what I have begun. That weak-willed wimp has held on to power far too long." })
keywordHandler:addKeyword({ "tibia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The world of Tibia is ours by right. I will not rest until we have conquered it." })
keywordHandler:addKeyword({ "edron", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I hear the {humans} have built impressive cities on the great continent. It looks like many things have changed while I was caught in that stupid {lamp}." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I hear the {humans} have built impressive cities on the great continent. It looks like many things have changed while I was caught in that stupid {lamp}." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Is it true you don't know who I am? Well, then listen. My name is {Malor}. ...", "You should better memorise that name because you are bound to hear it more often in future." } })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I may not have reached my goal yet, but neither has that accursed {Gabel}. As long as the {Marid} and {Efreet} are disunited, neither of us can call himself the king of all {djinn}." })
keywordHandler:addKeyword({ "gods", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Are not the creators reflected in their creations? Look around! What do you see? There is nothing but cowardice and treachery in the world of {humans}. ...", "How low the gods must be who made them. I have no respect for them." } })
keywordHandler:addKeyword({ "lamp", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We {djinn} use them to sleep." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am the true leader of all {djinn} - perhaps not by birth, but certainly by merit. One day all djinn will come to recognise that I alone deserve to be king." })
keywordHandler:addKeyword({ "god", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Are not the creators reflected in their creations? Look around! What do you see? There is nothing but cowardice and treachery in the world of {humans}. ...", "How low the gods must be who made them. I have no respect for them." } })
keywordHandler:addKeyword({ "war", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Gabel} and {Fa'hradin} thought the war was over when they managed to trap me in that accursed {lamp}. But they have been a bit rash. After all those years I'm still here, and my thirst for revenge is stronger than ever!" })
keywordHandler:addKeyword({ "akh", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Another one of that loony {pharaoh}'s bright ideas. Nothing but nonsense and balderdash." })
keywordHandler:addKeyword({ "rah", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Another one of that loony {pharaoh}'s bright ideas. Nothing but nonsense and balderdash." })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
