local internalNpcName = "Marina"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookTypeEx = 5811,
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

	-- LunarisOT (P0-C1, the second review): an answer to her open question comes before her quest words too ("yes, here
	-- are the honeycombs", "yes, here is the spider silk": the honeycomb or silk answer came instead, and the silk one
	-- dropped the deal)
	if (npcHandler:getTopic(playerId) or 0) ~= 0 and MsgContains(message, "yes") then
		message = "yes"
	end

	-- LunarisOT (P0-C1): The Mermaid Marina Quest (truth sheet deploy/quests/truth/the-mermaid-marina.md). "yarn" asks for her
	-- help (TibiaWiki: "silk yarn"; CipSoft's transcript: "yarn"); "silk" alone and "honeycomb" outside the deal get her own
	-- answers (CipSoft), and so does a "yes" without the spider silk
	if MsgContains(message, "yarn") then
		if player:getStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheMermaidMarina) < 1 then
			npcHandler:say("Um. You mean, you really want me to touch that gooey spider silk just because you need yarn? Well... do you think that I'm pretty?", npc, creature)
			npcHandler:setTopic(playerId, 1)
		elseif player:getStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheMermaidMarina) == 2 then
			npcHandler:say("Okay... a deal is a deal, would you like me to create a {spool of yarn} from {10 pieces of spider silk}?", npc, creature)
			npcHandler:setTopic(playerId, 5)
		end
	elseif MsgContains(message, "silk") then
		npcHandler:say("Spider silk? I used to make yarn from spider silk when I was young - I mean, even younger than I am now, of course!", npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "honey") or MsgContains(message, "honeycomb") or MsgContains(message, "honeycombs") then
		if player:getStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheMermaidMarina) == 1 then
			npcHandler:say("Did you bring me the 50 honeycombs I requested and do you absolutely admire my beauty?", npc, creature)
			npcHandler:setTopic(playerId, 4)
		else
			npcHandler:say("Yummy. Honey is sweet, just like me. Sometimes wasps or bears carry stolen honeycombs with them. Unfortunately both of them are so aggressive.", npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "raymond striker") then
		if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.APoemForTheMermaid) == 1 then
			npcHandler:say("<giggles> I think he has a crush on me. Well, silly man, it is only for his own good. This way he can get accustomed to TRUE beauty. And I won't give him up anymore now that he is mine.", npc, creature)
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.APoemForTheMermaid, 2)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "date") then
		if player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.ADjinnInLove) == 1 then
			npcHandler:say("Is that the best you can do? A true Djinn would have done something more poetic.", npc, creature)
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.ADjinnInLove, 2)
			npcHandler:setTopic(playerId, 0)
		elseif player:getStorageValue(Storage.Quest.U7_8.TheShatteredIsles.ADjinnInLove) == 4 then
			npcHandler:say({
				"This lovely, exotic Djinn is a true poet. And he is asking me for a date? Excellent. Now I can finaly dump this human pirate. He was growing to be boring more and more with each day ...",
				"As a little reward for your efforts I allow you to ride my sea turtles. Just look around at the shores and you will find them.",
			}, npc, creature)
			player:addAchievement("Matchmaker")
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.ADjinnInLove, 5)
			player:setStorageValue(Storage.Quest.U7_8.TheShatteredIsles.AccessToLagunaIsland, 1)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "yes") then
		if npcHandler:getTopic(playerId) == 1 then
			npcHandler:say("Well, everyone would say that in your position. Do you think that I'm really, absolutely the most stunning being that you have ever seen?", npc, creature)
			npcHandler:setTopic(playerId, 2)
		elseif npcHandler:getTopic(playerId) == 2 then
			npcHandler:say({
				"<giggles> It's funny how easy it is to get humans to say what you want. Now, proving it will be even more fun! ...",
				"You want me to touch something gooey, so you have to touch something gooey for me too. <giggles> ...",
				"I love honey and I haven't eaten it in a while, so bring me 50 honeycombs and worship my beauty a little more, then we will see.",
			}, npc, creature)
			if player:getStorageValue(Storage.Quest.U7_8.FriendsAndTraders.DefaultStart) ~= 1 then
				player:setStorageValue(Storage.Quest.U7_8.FriendsAndTraders.DefaultStart, 1)
			end
			player:setStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheMermaidMarina, 1)
			npcHandler:setTopic(playerId, 0)
		elseif npcHandler:getTopic(playerId) == 4 then
			if player:removeItem(5902, 50) then
				npcHandler:say("Oh goodie! Thank you! Okay... I guess since my fingers are sticky now anyway, I will help you. From now on, if you bring me {10 pieces of spider silk}, I will create one {spool of yarn}.", npc, creature)
				npcHandler:setTopic(playerId, 0)
				player:setStorageValue(Storage.Quest.U7_8.FriendsAndTraders.TheMermaidMarina, 2)
			else
				npcHandler:say("You don't have enough honey.", npc, creature)
				npcHandler:setTopic(playerId, 0)
			end
		elseif npcHandler:getTopic(playerId) == 5 then
			if player:removeItem(5879, 10) then
				player:addItem(5886, 1)
				npcHandler:say("Ew... gooey... there you go.", npc, creature)
				npcHandler:setTopic(playerId, 0)
			else
				npcHandler:say("Well, if you want something, you should at least bring the required amount of ingredients.", npc, creature)
				npcHandler:setTopic(playerId, 0)
			end
		end
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Oh, hello |PLAYERNAME|. A {visitor}, how nice!")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- LunarisOT (P0-C1 review L2): her quest comes before her topics (N3, below) in the same message (keywords are matched
-- before the message callback): an answer to her open question ("yes, you are pretty", "yes, I admire your beauty"),
-- and her own highlighted "10 pieces of spider silk" (not her "spider" topic)
keywordHandler:addKeyword({ "yes", callback = FocusModule.messageMatcherDefault }, function(npc, creature, message)
	return creatureSayCallback(npc, creature, TALKTYPE_PRIVATE_PN, message)
end, {}, function(player)
	return (npcHandler:getTopic(player:getId()) or 0) ~= 0
end)
keywordHandler:addKeyword({ "spider silk", callback = FocusModule.messageMatcherDefault }, function(npc, creature, message)
	return creatureSayCallback(npc, creature, TALKTYPE_PRIVATE_PN, message)
end)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/friends_traders.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Liberty_Bay/Meriana/Marina.txt; copy in deploy/n3/src/friends_traders): her topics and goodbye (P0-C1); the yarn, the silk, the honeycombs, the date, Striker and the turtles stay in her quest code (they depend on the player)
-- highlights of ours (D108, for the owner to confirm): beautiful, beauty, calassa, obligation, pretty
keywordHandler:addKeyword({ "magic currents", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Are you suggesting that my {beauty} is not magic and enchanting enough? I don't care for magic currents. I care only for the tides of the sea." })
keywordHandler:addKeyword({ "liberty bay", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Humans are funny and entertaining. Once in a while at least. They are always so possessive and can't understand that my {beauty} is an {obligation}." })
keywordHandler:addKeyword({ "obligation", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My {beauty} is an obligation to grace the world and people with my presence of course." })
keywordHandler:addKeyword({ "wyrmslicer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Some old soldier from the human settlement. Tried to impress me with some boring war stories. As if there were anything more important than fashion, hairstyles and {beauty}. Imagine!" })
keywordHandler:addKeyword({ "beautiful", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, {pretty} does not describe my incredible {beauty} even remotely." })
keywordHandler:addKeyword({ "ferumbras", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Uhm, that one has probably no sense for {beauty} at all." })
keywordHandler:addKeyword({ "eleonore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "She is some fat human maid who lives on one of the isles here. For some stupid reason, she has the foolish illusion that she'd be {pretty}." })
keywordHandler:addKeyword({ "governor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is a rather old and wrinkled guy. I have nothing to do with such beings. Phew!" })
keywordHandler:addKeyword({ "loveless", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I vaguely remember that name. Probably one of my admirers. On the other hand, who isn't an admirer of my {beauty}." })
keywordHandler:addKeyword({ "theodore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I vaguely remember that name. Probably one of my admirers. On the other hand, who isn't an admirer of my {beauty}." })
keywordHandler:addKeyword({ "visitor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am a creature of stunning {beauty} and intellect. I really hate people who think I am dumb just because I am {beautiful}. I even have read at least two books!" })
keywordHandler:addKeyword({ "calassa", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You don't know Calassa? You don't know what you're missing." })
keywordHandler:addKeyword({ "mermaid", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am a creature of stunning {beauty} and intellect. I really hate people who think I am dumb just because I am {beautiful}. I even have read at least two books!" })
keywordHandler:addKeyword({ "pirates", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Pirates are so romantic. Doing all kinds of silly and dangerous things just to impress a woman of {beauty}." })
keywordHandler:addKeyword({ "beauty", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My beauty is an {obligation} to grace the world and people with my presence of course." })
keywordHandler:addKeyword({ "people", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Humans are funny and entertaining. Once in a while at least. They are always so possessive and can't understand that my {beauty} is an {obligation}." })
keywordHandler:addKeyword({ "pirate", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Pirates are so romantic. Doing all kinds of silly and dangerous things just to impress a woman of {beauty}." })
keywordHandler:addKeyword({ "pretty", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, pretty does not describe my incredible {beauty} even remotely." })
keywordHandler:addKeyword({ "spider", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Eek! Where??" })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Some trader from Venore thought he could buy my affection with presents. Although he was on the right path, the gifts he tried to make were rather lousy if you consider how old and ugly he was." })
keywordHandler:addKeyword({ "voodoo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have no need for such nonsense." })
keywordHandler:addKeyword({ "djinn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "<giggles> Oh my, you know what they say about djinns and the size of their sabres? Everything of it is true!" })
keywordHandler:addKeyword({ "quara", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Those frog faced idiots think they rule the seas. I mean, give me a break, what do they think who they are? Mermaids?" })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "A faraway city full of stinking humans. Who cares? I don't, you know." })
keywordHandler:addKeyword({ "comb", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Sorry, I don't have a spare comb. I lost my favourite one when diving around in {Calassa}." })
keywordHandler:addKeyword({ "cult", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Why would anyone waste his time to worship some anonymous powers if they could worship ME and my {beauty}?" })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hmmm a king. I guess a king could be quite entertaining." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Me? A job?? I am {pretty}!!" })
npcHandler:setMessage(MESSAGE_FAREWELL, "Bye for now, |PLAYERNAME|.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
