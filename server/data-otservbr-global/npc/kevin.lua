local internalNpcName = "Kevin"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 128,
	lookHead = 76,
	lookBody = 43,
	lookLegs = 38,
	lookFeet = 76,
	lookAddons = 0,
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

-- LunarisOT (P0-C2, quest lane 2, 2026-10-07): The Postman Missions as in real Tibia (TibiaWiki's spoiler, revision
-- 1108605; CipSoft's transcript; truth sheet deploy/quests/truth/the-postman-missions.md). Kevin's answers follow the
-- quest's state in one ordered list, each item is handed out once and no step goes back: OTServBR's list fell through to
-- older missions (another bill, present, letterbag or letter for every "mission", "yes"; mission 5 and 6 back to the
-- start), set mission 2's step before the player's "yes" (a goodbye there left Kevin silent for good), took every bone
-- and big bone at once and gave the horn of sundering for the post horn.
local S = Storage.Quest.U7_24.ThePostmanMissions
local PM = ThePostmanMissions

local function value(player, key)
	return player:getStorageValue(key)
end

-- the "mission" answers in the quest's order, each state at its own step; returns the topic for the next "yes" (0: none)
local BUSY = "First you need to complete your current mission." -- (OTServBR's line: no source; CipSoft's is not recorded)
local function missionAnswer(npc, creature, player)
	local m1, m2, m3, m4 = value(player, S.Mission01), value(player, S.Mission02), value(player, S.Mission03), value(player, S.Mission04)
	local m5, m6, m7, m8 = value(player, S.Mission05), value(player, S.Mission06), value(player, S.Mission07), value(player, S.Mission08)
	local m9, m10, rank = value(player, S.Mission09), value(player, S.Mission10), value(player, S.Rank)
	local say = function(text, topic)
		npcHandler:say(text, npc, creature)
		return topic
	end
	-- a character OTServBR's list sent back (its "mission", "yes" gave mission 5 during mission 6, or mission 9 during
	-- mission 10): the later mission is where it really stands
	if m6 >= 1 and m5 < 4 then
		player:setStorageValue(S.Mission05, 4)
		m5 = 4
	end
	if m10 >= 1 and m9 < 4 then
		player:setStorageValue(S.Mission09, 4)
		m9 = 4
	end

	if m1 < 1 then
		return say("You are not a member of our guild yet! We have high standards for our members. To rise in our guild is a difficult but rewarding task. Are you interested in joining?", 1)
	elseif m1 < 5 then
		return say(BUSY, 0) -- the four passages (mission 1)
	elseif m1 == 5 then
		return say("So you have finally made it! I did not think that you would have it in you ... However: are you ready for another assignment?", 8)
	elseif m2 < 2 then
		return say(BUSY, 0) -- the jammed mailbox on Folda (mission 2)
	elseif rank < 1 then
		return say("Excellent, you got it fixed! This will teach this mailbox a lesson indeed! Are you interested in another assignment?", 9)
	elseif m3 < 1 then
		return say("So are you ready for another mission?", 10)
	elseif m3 == 1 then
		return say(BUSY, 0) -- the bill (mission 3)
	elseif m3 == 2 then
		return say("You truly got him? Quite impressive. You are a very promising candidate! I think I have another mission for you. Are you interested?", 11)
	elseif m4 == 1 then
		return say("Do you bring a bone for our officers' safety fund?", 13)
	elseif rank == 1 then
		return say("You have made it! We have enough bones for the fund! You remind me of myself when I was young! Interested in another mission?", 28)
	elseif m5 < 1 then
		return say("You have made it! We have enough bones for the fund! You remind me of myself when I was young! Interested in another mission?", 15)
	elseif m5 < 3 then
		return say(BUSY, 0) -- the present (mission 5)
	elseif m5 == 3 then
		return say("Splendid, I knew we could trust you. I would like to ask for your help in another matter. Are you interested?", 16)
	elseif m6 == 10 then
		player:setStorageValue(S.Mission06, 11)
		return say("Fine, fine. I think that should do it. Tell Hugo that we order those uniforms. The completed dress pattern will soon arrive in Venore. Report to me when you have talked to him.", 0)
	elseif m6 < 12 then
		return say(BUSY, 0)
	elseif m6 == 12 then
		player:setStorageValue(S.Mission06, 13)
		return say("Excellent! Another job well done! Would you accept another mission?", 28)
	elseif rank == 2 then
		return say("Excellent! Another job well done! Would you accept another mission?", 28)
	elseif m7 < 1 then
		return say("Excellent! Another job well done! Would you accept another mission?", 19)
	elseif m8 < 1 then
		if m7 == PM.ALL or (PM.measuring(player) and PM.measured(player) >= #PM.MEASUREMENTS) then
			return say("Once more you have impressed me! Are you willing to do another job?", 21)
		end
		return say(BUSY, 0) -- the measurements (mission 7)
	elseif m8 == 1 then
		return say(BUSY, 0) -- Waldo (mission 8)
	elseif m8 == 2 then
		return say("So Waldo is dead? This is grave news indeed. Did you recover his posthorn?", 23)
	elseif rank == 3 then
		return say("Your eagerness is a virtue, young one, but first let's talk about advancement.", 0)
	elseif m9 < 1 then
		return say("So are you ready for another mission?", 25)
	elseif m9 < 3 then
		return say(BUSY, 0) -- the letters for Santa Claus (mission 9)
	elseif m9 == 3 then
		return say("You did it? I hope you did not catch a flu in the cold! However, there's another mission for you. Are you interested?", 26)
	elseif m10 < 2 then
		return say(BUSY, 0) -- the letter to Markwin (mission 10)
	elseif m10 == 2 then
		player:setStorageValue(S.Mission10, 3)
		return say("You have delivered that letter? You are a true postofficer. All over the land bards shall praise your name. There are no missions for you left right now.", 0)
	elseif rank == 4 then
		return say("There are no missions for you left right now. But you are worthy indeed. Do you want to advance in our guild?", 27) -- (OTServBR's line: no source)
	end
	return say("You have mastered all our current missions. There's nothing left to be done ... for now.", 0)
end

-- "advancement": after missions 4, 6, 8 and 10 (Kevin: "After every second mission ask me for an ADVANCEMENT")
local function advancementAnswer(player)
	local rank = value(player, S.Rank)
	if rank == 1 and value(player, S.Mission04) == 2 then
		return 14
	elseif rank == 2 and value(player, S.Mission06) == 13 then
		return 20
	elseif rank == 3 and value(player, S.Mission08) == 3 then
		return 24
	elseif rank == 4 and value(player, S.Mission10) == 3 then
		return 27
	end
	return 0
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local topic = npcHandler:getTopic(playerId)
	if MsgContains(message, "mission") then
		npcHandler:setTopic(playerId, missionAnswer(npc, creature, player))
	elseif MsgContains(message, "dress pattern") or MsgContains(message, "dress patterns") then
		local m6 = value(player, S.Mission06)
		if m6 == 2 then
			npcHandler:say("Oh yes, where did we get that from ...? Let's see, first ask the great technomancer in Kazordoon for the technical details. Return here afterwards.", npc, creature)
			player:setStorageValue(S.Mission06, 3)
		elseif m6 == 4 then
			npcHandler:say("The mail with Talphion's instructions just arived. I remember we asked Queen Eloise of Carlin for the perfect colours. Go there, ask her about the UNIFORMS and report back here.", npc, creature)
			player:setStorageValue(S.Mission06, 5)
		elseif m6 == 6 then
			npcHandler:say("The queen has sent me the samples we needed. The next part is tricky. We need the uniforms to emanate some odor that dogs hate. The dog with the best 'taste' in that field is Noodles, the dog of King Tibianus. Do you understand so far?", npc, creature)
			npcHandler:setTopic(playerId, 18)
			return true
		elseif m6 == 10 then
			npcHandler:say("Fine, fine. I think that should do it. Tell Hugo that we order those uniforms. The completed dress pattern will soon arrive in Venore. Report to me when you have talked to him.", npc, creature)
			player:setStorageValue(S.Mission06, 11)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "advancement") then
		local next = advancementAnswer(player)
		if next > 0 then
			npcHandler:say("You are worthy indeed. Do you want to advance in our guild?", npc, creature)
		else
			npcHandler:say("Sorry, but you are not yet ready for advancement.", npc, creature)
		end
		npcHandler:setTopic(playerId, next)
	elseif MsgContains(message, "all") and value(player, S.Mission04) == 1 then
		npcHandler:say("Are you sure you have collected all the 20 bones needed?", npc, creature)
		npcHandler:setTopic(playerId, 30)
	elseif MsgContains(message, "yes") then
		npcHandler:setTopic(playerId, 0)
		if topic == 1 then
			npcHandler:say("Hm, I might consider your proposal, but first you will have to prove your worth by doing some tasks for us. Are you willing to do that?", npc, creature)
			npcHandler:setTopic(playerId, 2)
		elseif topic == 2 then
			npcHandler:say("Excellent! Your first task will be quite simple. But you should better write my instructions down anyways. You can read and write?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif topic == 3 then
			npcHandler:say("So listen, you will check certain tours our members have to take to see if there is some trouble. First travel with Captain Bluebear's ship from Thais to Carlin, understood?", npc, creature)
			npcHandler:setTopic(playerId, 4)
		elseif topic == 4 then
			npcHandler:say("Excellent! Once you have done that you will travel with Uzon to Edron. You will find him in the Femor Hills. Understood?", npc, creature)
			npcHandler:setTopic(playerId, 5)
		elseif topic == 5 then
			npcHandler:say("Fine, fine! Next, travel with Captain Seahorse to the city of Venore. Understood?", npc, creature)
			npcHandler:setTopic(playerId, 6)
		elseif topic == 6 then
			npcHandler:say("Good! Finally, find the technomancer Brodrosch and travel with him to the Isle of Cormaya. After this passage report back to me here. Understood?", npc, creature)
			npcHandler:setTopic(playerId, 7)
		elseif topic == 7 and value(player, S.Mission01) < 1 then
			npcHandler:say("Ok, remember: the Tibian mail service puts trust in you! Don't fail and report back soon. Just tell me about your {mission}.", npc, creature)
			player:setStorageValue(S.Mission01, 1)
		elseif topic == 8 and value(player, S.Mission01) == 5 then
			npcHandler:say("I am glad to hear that. One of our mailboxes was reported to be jammed. It is located on the so called 'mountain' on the isle Folda. Get a crowbar and fix the mailbox. Report about your mission when you have done so.", npc, creature)
			player:setStorageValue(S.Mission01, 6)
			player:setStorageValue(S.Mission02, 1)
		elseif topic == 9 and value(player, S.Mission02) >= 2 and value(player, S.Rank) < 1 then
			-- (>= 2: a character the old code left at mission 2's step 3 without the title gets it now)
			npcHandler:say("For your noble deeds I grant you the title Assistant Postofficer. {All Postofficers will charge you less money from now on}. After every second mission ask me for an ADVANCEMENT. Your next task will be a bit more challenging. Do you feel ready for it?", npc, creature)
			player:setStorageValue(S.Mission02, 3)
			player:setStorageValue(S.Rank, 1)
			npcHandler:setTopic(playerId, 10)
		elseif topic == 10 and value(player, S.Rank) == 1 and value(player, S.Mission03) < 1 then
			npcHandler:say("I need you to deliver a bill to the stage magician David Brassacres. He's hiding from his creditors somewhere in Venore. It's likely you will have to trick him somehow to reveal his identity. Report back when you delivered this bill.", npc, creature)
			player:setStorageValue(S.Mission03, 1)
			player:addItem(3216, 1)
		elseif topic == 11 and value(player, S.Mission03) == 2 then
			npcHandler:say("Ok, listen: we have some serious trouble with agressive dogs lately. We have accumulated some bones as a sort of pacifier but we need more. Collect 20 bones like the one in my room to the left and report here.", npc, creature)
			player:setStorageValue(S.Mission03, 3)
			player:setStorageValue(S.Mission04, 1)
		elseif topic == 13 and value(player, S.Mission04) == 1 then
			-- one bone at a time (TibiaWiki: "He will take them one at a time if you cannot carry all 20 at once")
			if player:removeItem(PM.BONE, 1) then
				local brought = math.max(0, value(player, S.BonesBrought)) + 1
				player:setStorageValue(S.BonesBrought, brought)
				if brought >= PM.BONES then
					player:setStorageValue(S.Mission04, 2)
					npcHandler:say("You have collected 20 bones. Excellent! Now let's talk about further missions if you are interested.", npc, creature)
				else
					npcHandler:say(string.format("Excellent! You have collected %d bones. Just report about your mission again if you find more.", brought), npc, creature)
				end
			else
				npcHandler:say("You don't have it...", npc, creature) -- (OTServBR's line: no source)
			end
		elseif topic == 30 and value(player, S.Mission04) == 1 then
			local missing = PM.BONES - math.max(0, value(player, S.BonesBrought))
			if player:getItemCount(PM.BONE) >= missing and player:removeItem(PM.BONE, missing) then
				player:setStorageValue(S.BonesBrought, PM.BONES)
				player:setStorageValue(S.Mission04, 2)
				npcHandler:say("You have collected 20 bones. Excellent! Now let's talk about further missions if you are interested.", npc, creature)
			else
				npcHandler:say("You don't have it...", npc, creature) -- (OTServBR's line: no source)
			end
		elseif topic == 14 and advancementAnswer(player) == 14 then
			npcHandler:say("I grant you the title of postman. You are now a full member of our guild. Here have your own officers hat and wear it with pride.", npc, creature)
			player:setStorageValue(S.Rank, 2)
			player:addItem(3576, 1)
		elseif topic == 15 and value(player, S.Rank) == 2 and value(player, S.Mission05) < 1 then
			npcHandler:say("Since I am convinced I can trust you, this time you must deliver a valuable present to Dermot on Fibula. Do NOT open it!!! You will find the present behind the door here on the lower right side of this room.", npc, creature)
			player:setStorageValue(S.Mission05, 1)
		elseif topic == 16 and value(player, S.Mission05) == 3 and value(player, S.Mission06) < 1 then
			npcHandler:say("Ok. We need a new set of uniforms, and only the best will do for us. Please travel to Venore and negotiate with Hugo Chief a contract for new uniforms.", npc, creature)
			player:setStorageValue(S.Mission05, 4)
			player:setStorageValue(S.Mission06, 1)
		elseif topic == 18 and value(player, S.Mission06) == 6 then
			npcHandler:say("Good. Go there and find out what taste he dislikes most: moldy cheese, a piece of fur or a banana skin. Tell him to SNIFF, then the object. Show him the object and ask 'Do you like that?'. DON'T let the guards know what you are doing.", npc, creature)
			player:setStorageValue(S.Mission06, 7)
		elseif topic == 19 and value(player, S.Rank) == 3 and value(player, S.Mission07) < 1 then
			npcHandler:say("Good, so listen. Hugo Chief informed me that he needs the measurements of our postofficers. Go and bring me the measurements of Ben, Lokur, Dove, Liane, Chrystal and Olrik.", npc, creature)
			player:setStorageValue(S.Mission07, 1)
		elseif topic == 20 and advancementAnswer(player) == 20 then
			npcHandler:say("From now on it shall be known that you are a grand postman. You are now a privileged member until the end of days. Most captains around the world have an agreement with our guild to transport our privileged members, like you, for less gold.", npc, creature)
			player:setStorageValue(S.Rank, 3)
		elseif topic == 21 and value(player, S.Mission08) < 1 then
			npcHandler:say("Ok but your next assignment might be dangerous. Our Courier Waldo has been missing for a while. I must assume he is dead. Can you follow me so far?", npc, creature)
			npcHandler:setTopic(playerId, 22)
		elseif topic == 22 and value(player, S.Mission08) < 1 then
			npcHandler:say("Find out about his whereabouts and retrieve him or at least his posthorn. He was looking for a new underground passage that is rumoured to be found underneath the troll-infested Mountain east of Thais.", npc, creature)
			player:setStorageValue(S.Mission07, 9)
			player:setStorageValue(S.Mission08, 1)
		elseif topic == 23 and value(player, S.Mission08) == 2 then
			if player:removeItem(3219, 1) then
				npcHandler:say("Thank you. We will honour this. Your next mission will be a very special one. Good thing you are a special person as well. Are you ready?", npc, creature)
				player:setStorageValue(S.Mission08, 3)
				npcHandler:setTopic(playerId, 28)
			else
				npcHandler:say("You don't have it...", npc, creature) -- (OTServBR's line: no source)
			end
		elseif topic == 24 and advancementAnswer(player) == 24 then
			npcHandler:say("From now on you are a grand postman for special operations. You are an honoured member of our guild and earned the privilege of your own post horn. Here, take it.", npc, creature)
			player:setStorageValue(S.Rank, 4)
			player:addItem(PM.POST_HORN, 1)
		elseif topic == 25 and value(player, S.Rank) == 4 and value(player, S.Mission08) == 3 and value(player, S.Mission09) < 1 then
			npcHandler:say("So listen well. Behind the lower left door you will find a bag. The letters in the bag are for none other than Santa Claus! Deliver them to his house on the isle of Vega, {use} the bag on his mailbox and report back here.", npc, creature)
			player:setStorageValue(S.Mission09, 1)
		elseif topic == 26 and value(player, S.Mission09) == 3 and value(player, S.Mission10) < 1 then
			npcHandler:say("Excellent. Here is a letter for you to deliver. Well, to be honest, no one else volunteered. It's a letter from the mother of Markwin, the king of Mintwallin. Deliver that letter to him, but note that you will not be welcome there.", npc, creature)
			player:setStorageValue(S.Mission09, 4)
			player:setStorageValue(S.Mission10, 1)
			player:addItem(3220, 1)
		elseif topic == 27 and advancementAnswer(player) == 27 then
			npcHandler:say("I grant you the title of archpostman. You are a legend in our guild. As privilege of your newly aquired status you are allowed to make use of certain mailboxes in dangerous areas. Just look out for them and you'll see.", npc, creature)
			player:setStorageValue(S.Rank, 5)
			player:setStorageValue(S.Door, 1)
			player:addAchievement("Archpostman")
		elseif topic == 28 then
			npcHandler:say("Your eagerness is a virtue, young one, but first let's talk about advancement.", npc, creature)
		end
	end
	return true
end

-- LunarisOT (P0-C2): CipSoft's greeting, goodbye and topics (s2ward transcript Kazordoon/Kevin.txt)
npcHandler:setMessage(MESSAGE_GREET, "Greetings |PLAYERNAME|, what brings you to the headquarter of the postmaster's guild?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye.")
for _, word in ipairs({ "headquarter", "job" }) do
	keywordHandler:addKeyword({ word, callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am the head of the Tibian Postmaster's Guild." })
end
for _, word in ipairs({ "guild", "postmaster" }) do
	keywordHandler:addKeyword({ word, callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We are a powerful organisation that is a vital part of Tibian society. It's an honour and a privilege to be a member." })
end
keywordHandler:addKeyword({ "member", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You are already a member, |PLAYERNAME|." }, function(player)
	return player:getStorageValue(S.Rank) >= 1
end)
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My name is Kevin. Kevin Postner, that is." })
keywordHandler:addKeyword({ "wally", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Wally is my right hand, so to say. He is the head to our guild's office branch." })
keywordHandler:addKeyword({ "branch", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, there's the depot branch, the office brance, the delivery branch and some officers for special operations." })
keywordHandler:addKeyword({ "special operations", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We have a secret branch, called 'the stamps of the gods'. They secretly supervise our members' reliability and have an eye on certain groups of interest that want to gain influence over our guild." })
keywordHandler:addKeyword({ "academy", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, yes! One day I will found a post officers academy. Perhaps with the help of our most able members. But thats a task for another day." })
keywordHandler:addKeyword({ "first dragon", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "If you'd ask me - what you just did - it's only a myth." })

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
