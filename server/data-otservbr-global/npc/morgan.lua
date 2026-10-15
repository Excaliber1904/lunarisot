local internalNpcName = "Morgan"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 134,
	lookHead = 78,
	lookBody = 120,
	lookLegs = 122,
	lookFeet = 132,
	lookAddons = 2,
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

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if MsgContains(message, "firebird") then
		if player:getStorageValue(Storage.Quest.U7_8.PirateOutfits.PirateSabreAddon) == 4 then
			player:setStorageValue(Storage.Quest.U7_8.PirateOutfits.PirateSabreAddon, 5)
			player:addOutfitAddon(151, 1)
			player:addOutfitAddon(155, 1)
			player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
			npcHandler:say("Ahh. So Duncan sent you, eh? You must have done something really impressive. Okay, take this fine sabre from me, mate.", npc, creature)
		end
	elseif MsgContains(message, "mission") then
		-- LunarisOT (P0-D): his mission on his own storage, in any order with the other town missions; the letter is the
		-- letter to Eremo (6113, TibiaWiki); a lost one is written again after 7 days (TibiaWiki BR: "Hi - Mission - No -
		-- Yes"; the two questions are ours, no source records them); lib/quests/the_shattered_isles.lua
		local SI = ShatteredIsles
		SI.migrate(player)
		local step = player:getStorageValue(SI.ST.SabrehavenMorgan)
		npcHandler:setTopic(playerId, 0)
		if not SI.askingAround(player) then
			return true
		elseif step < SI.MORGAN.LETTER_GIVEN then
			npcHandler:say({
				"Hm, if you are that eager to work I have an idea how you could help me out. A distant relative of mine, the old sage Eremo lives on the isle Cormaya, near Edron. ...",
				"He has not heard from me since ages. He might assume that I am dead. Since I don't want him to get into trouble for receiving a letter from a pirate I ask you to deliver it personally. ...",
				"Of course it's a long journey but you asked for it. You will have to prove us your worth. Are you up to that?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 2)
		elseif step == SI.MORGAN.LETTER_GIVEN then
			npcHandler:say("Have you delivered my letter to Eremo yet?", npc, creature)
			npcHandler:setTopic(playerId, 3)
		elseif step == SI.MORGAN.DELIVERED then
			npcHandler:say("Thank you for delivering my letter to Eremo. I have no more missions for you.", npc, creature)
			player:setStorageValue(SI.ST.SabrehavenMorgan, SI.MORGAN.DONE)
			SI.townMissionFinished(player)
		else
			npcHandler:say("Thank you for delivering my letter to Eremo. I have no more missions for you.", npc, creature)
		end
	elseif MsgContains(message, "warrior's sword") then
		if player:hasOutfit(player:getSex() == PLAYERSEX_FEMALE and 142 or 134, 2) then
			npcHandler:say("You already have this outfit!", npc, creature)
			return true
		end

		if player:getStorageValue(Storage.Quest.U7_8.WarriorOutfits.WarriorSwordAddon) < 1 then
			player:setStorageValue(Storage.Quest.U7_8.WarriorOutfits.WarriorSwordAddon, 1)
			npcHandler:say("Great! Simply bring me 100 iron ore and one royal steel and I will happily {forge} it for you.", npc, creature)
		elseif player:getStorageValue(Storage.Quest.U7_8.WarriorOutfits.WarriorSwordAddon) == 1 and npcHandler:getTopic(playerId) == 1 then
			if player:getItemCount(5887) > 0 and player:getItemCount(5880) > 99 then
				player:removeItem(5887, 1)
				player:removeItem(5880, 100)
				player:addOutfitAddon(134, 2)
				player:addOutfitAddon(142, 2)
				player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
				player:setStorageValue(Storage.Quest.U7_8.WarriorOutfits.WarriorSwordAddon, 2)
				player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
				player:addAchievementProgress("Wild Warrior", 2)
				npcHandler:say("Alright! As a matter of fact, I have one in store. Here you go!", npc, creature)
			else
				npcHandler:say("You do not have all the required items.", npc, creature)
			end
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "knight's sword") then
		if player:hasOutfit(player:getSex() == PLAYERSEX_FEMALE and 139 or 131, 1) then
			npcHandler:say("You already have this outfit!", npc, creature)
			return true
		end

		if player:getStorageValue(Storage.Quest.U7_8.KnightOutfits.AddonSword) < 1 then
			player:setStorageValue(Storage.Quest.U7_8.KnightOutfits.AddonSword, 1)
			npcHandler:say("Great! Simply bring me 100 Iron Ore and one Crude Iron and I will happily {forge} it for you.", npc, creature)
		elseif player:getStorageValue(Storage.Quest.U7_8.KnightOutfits.AddonSword) == 1 and npcHandler:getTopic(playerId) == 1 then
			if player:getItemCount(5892) > 0 and player:getItemCount(5880) > 99 then
				player:removeItem(5892, 1)
				player:removeItem(5880, 100)
				player:addOutfitAddon(131, 1)
				player:addOutfitAddon(139, 1)
				player:setStorageValue(Storage.Quest.U7_8.KnightOutfits.AddonSword, 2)
				player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
				npcHandler:say("Alright! As a matter of fact, I have one in store. Here you go!", npc, creature)
			else
				npcHandler:say("You do not have all the required items.", npc, creature)
			end
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "forge") then
		npcHandler:say("What would you like me to forge for you? A {knight's sword} or a {warrior's sword}?", npc, creature)
		npcHandler:setTopic(playerId, 1)
	elseif MsgContains(message, "yes") then
		local SI = ShatteredIsles
		local topic = npcHandler:getTopic(playerId)
		local step = player:getStorageValue(SI.ST.SabrehavenMorgan)
		if topic == 3 then
			npcHandler:setTopic(playerId, 0) -- "delivered?" "yes": Eremo's own talk tells
		elseif topic == 2 or topic == 4 then
			npcHandler:setTopic(playerId, 0)
			local again = topic == 4 and step == SI.MORGAN.LETTER_GIVEN and os.time() >= player:getStorageValue(SI.ST.MorganLetterTime) + SI.LETTER_AGAIN
			if (topic == 2 and step < SI.MORGAN.LETTER_GIVEN) or again then
				npcHandler:say("Alright, we will see. Here, take this letter and deliver it safely to old Eremo on Cormaya.", npc, creature)
				player:addItem(SI.LETTER, 1)
				player:setStorageValue(SI.ST.SabrehavenMorgan, SI.MORGAN.LETTER_GIVEN)
				player:setStorageValue(SI.ST.MorganLetterTime, os.time())
			end
		end
	elseif MsgContains(message, "no") and npcHandler:getTopic(playerId) == 3 then
		-- the letter not delivered: lost? Another one 7 days after the last (ours: TibiaWiki BR gives only the keywords)
		local SI = ShatteredIsles
		npcHandler:setTopic(playerId, 0)
		if os.time() >= player:getStorageValue(SI.ST.MorganLetterTime) + SI.LETTER_AGAIN then
			npcHandler:say("Did you lose it? Shall I write you another one?", npc, creature)
			npcHandler:setTopic(playerId, 4)
		else
			npcHandler:say("Then hurry, old Eremo lives on Cormaya, near Edron.", npc, creature)
		end
	end
	return true
end

keywordHandler:addKeyword({ "addon" }, StdModule.say, {
	npcHandler = npcHandler,
	text = "I can forge the finest {weapons} for knights and warriors. They may wear them proudly and visible to everyone.",
})
keywordHandler:addKeyword({ "weapons" }, StdModule.say, {
	npcHandler = npcHandler,
	text = "Would you rather be interested in a {knight's sword} or in a {warrior's sword}?",
})

-- LunarisOT (P0-D): CipSoft's greeting and goodbye (s2ward transcript)
npcHandler:setMessage(MESSAGE_GREET, "Hello there, |PLAYERNAME|. What can I {do for you}?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye, |PLAYERNAME|.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/shattered_isles.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/.../Morgan.txt; copy in deploy/n3/src/shattered_isles): the plain topics (P0-D); the quest's words stay in the NPC's quest code (lib/quests/the_shattered_isles.lua)
-- highlights of ours (D108, for the owner to confirm): liberty bay, smith, thais
keywordHandler:addKeyword({ "liberty bay", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I miss the city and the people now and then, but fate has other things in mind with me right now." })
keywordHandler:addKeyword({ "do for you", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am glad to serve the community as a humble {smith}." })
keywordHandler:addKeyword({ "plantation", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It is horrible that our people have to work like slaves." })
keywordHandler:addKeyword({ "wyrmslicer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Most of the boys and girls here consider him an worthy enemy, but I doubt he sees us as a combatant." })
keywordHandler:addKeyword({ "charlotta", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I remember her from {Liberty Bay}. She is knowledgeable about herbs and diseases." })
keywordHandler:addKeyword({ "excalibug", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Excalibug must be some formidable weapon indeed. If it really exists, I envy its {smith} for his skills." })
keywordHandler:addKeyword({ "ferumbras", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That was some evil sorcerer in the past." })
keywordHandler:addKeyword({ "governor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Some say it does not matter who is in charge, but to the people, who came here to live their lives in freedom, it matters a lot." })
keywordHandler:addKeyword({ "loveless", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I can say for sure that he is no friend of us. I don't mind if our raids hurt him in particular." })
keywordHandler:addKeyword({ "theodore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I can say for sure that he is no friend of us. I don't mind if our raids hurt him in particular." })
keywordHandler:addKeyword({ "chondur", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, Chondur is a good man for sure, but these things he is dealing with just give me shivers." })
keywordHandler:addKeyword({ "natives", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The mercenaries they brought here to occupy the city started to call us like that. We don't care about it anymore." })
keywordHandler:addKeyword({ "striker", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "For all his youth, he is a fine leader and daring captain." })
keywordHandler:addKeyword({ "tristan", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "A young warrior in service of {Thais}." })
keywordHandler:addKeyword({ "carlin", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Carlin secretly trades with us now and then." })
keywordHandler:addKeyword({ "isolde", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Some noble woman that is one of the leaders of the Thaian contingent." })
keywordHandler:addKeyword({ "pirate", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The tides of fate made us pirates. If we ever succeed in liberating our homes, we will be remembered as heroes." })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Many here see Venore as the source of our misery. I don't know enough about politics to have an opinion about it." })
keywordHandler:addKeyword({ "voodoo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I think it is better to switch the topic." })
keywordHandler:addKeyword({ "smith", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I can forge the finest {weapons} for knights and warriors. They may wear them proudly and visible to everyone." })
keywordHandler:addKeyword({ "quara", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The quara are evil. That's all one needs to know about that disgusting race." })
keywordHandler:addKeyword({ "sugar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It is harvested in incredible numbers from the plantations." })
keywordHandler:addKeyword({ "thank", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My pleasure." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have never been in Thais so I can't tell anything about it." })
keywordHandler:addKeyword({ "cult", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I heard rumours about a cult in {Liberty Bay}. Perhaps another form of resistance, who knows?" })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The king is far away. How could he care about us at all? Indeed, why did he bother about our isles in the first place? Couldn't he not just have left us alone?" })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My name is Morgan." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am glad to serve the community as a humble {smith}." })
keywordHandler:addKeyword({ "rum", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I don't drink when I work. On evenings, that's another matter of course." })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
