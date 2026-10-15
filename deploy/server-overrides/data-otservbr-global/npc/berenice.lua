local internalNpcName = "Berenice"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 5/87/104/106, addons 0)
npcConfig.outfit = {
	lookType = 140,
	lookHead = 41,
	lookBody = 88,
	lookLegs = 11,
	lookFeet = 106,
	lookAddons = 0,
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

-- LunarisOT (P0-D): The Undersea Kingdom (TibiaWiki's spoiler and transcripts; CipSoft's transcript for the answers after
-- it). Open to relic hunters and above (TibiaWiki: "you must be of relic hunter rank or higher"; it read the questline
-- past the rune writings, an explorer's step). "join" and "rank" as CipSoft's transcript.
local ST = Storage.Quest.U7_6.ExplorerSociety
local TOPIC_CALASSA, TOPIC_DETAILS, TOPIC_RISK, TOPIC_LOGBOOK = 1, 2, 3, 5
local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local calassa = player:getStorageValue(ST.CalassaQuest)
	local topic = npcHandler:getTopic(playerId)
	if MsgContains(message, "yes") and (topic == TOPIC_DETAILS or topic == TOPIC_RISK or topic == TOPIC_LOGBOOK) then
		npcHandler:setTopic(playerId, 0)
		if topic == TOPIC_DETAILS and calassa < 1 then
			npcHandler:say({
				"Since you have already proved to be a valuable member of our society, I will happily entrust you with this mission, but there are a few things which you need to know, so listen carefully. ...",
				"Calassa is an underwater settlement, so you are in severe danger of drowning unless you are well-prepared. ...",
				"We have developed a new device called 'Helmet of the Deep' which will enable you to breathe even in the depths of the ocean. ...",
				"I will instruct Captain Max to bring you to Calassa and to lend one of these helmets to you. These helmets are very valuable, so there is a deposit of 5000 gold pieces on it. ...",
				"While in Calassa, do not take the helmet off under any circumstances. If you have any questions, don't hesitate to ask Captain Max. ...",
				"Your mission there, apart from observing the Quara, is to retrieve a special logbook from one of the shipwrecks buried there. ...",
				"One of our last expeditions there failed horribly and the ship sank, but we still do not know the exact reason. ...",
				"If you could retrieve the logbook, we'd finally know what happened. Have you understood your task and are willing to take this risk?",
			}, npc, creature)
			npcHandler:setTopic(playerId, TOPIC_RISK)
		elseif topic == TOPIC_RISK and calassa < 1 then
			npcHandler:say("Excellent! I will immediately inform Captain Max to bring you to {Calassa} whenever you are ready. Don't forget to make thorough preparations!", npc, creature)
			player:setStorageValue(ST.CalassaQuest, 1)
			player:setStorageValue(ST.CalassaDoor, 1)
		elseif topic == TOPIC_LOGBOOK and calassa == 2 and player:removeItem(6124, 1) then
			-- the damaged logbook is 6124 (TibiaWiki; 21378 is a "torn log book")
			player:setStorageValue(ST.CalassaQuest, 3)
			npcHandler:say("Yes! That's the logbook! However... it seems that the water has already destroyed many of the pages. This is not your fault though, you did your best. Thank you!", npc, creature)
		end
		return true
	end

	if MsgContains(message, "mission") then
		npcHandler:setTopic(playerId, 0)
		if calassa == 2 then
			npcHandler:say("OH! So you have safely returned from Calassa! Congratulations, were you able to retrieve the logbook?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC_LOGBOOK)
		elseif calassa < 1 and ExplorerSociety.rank(player) >= 3 then
			npcHandler:say("The most important mission we currently have is an expedition to {Calassa}.", npc, creature)
			npcHandler:setTopic(playerId, TOPIC_CALASSA)
		elseif calassa >= 3 then
			npcHandler:say("There are no more missions available right now.", npc, creature)
		end
	elseif MsgContains(message, "calassa") then
		npcHandler:setTopic(playerId, 0)
		if calassa < 1 and ExplorerSociety.rank(player) >= 3 then
			npcHandler:say("Ah! So you have heard about our special mission to investigate the Quara race in their natural surrounding! Would you like to know more about it?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC_DETAILS)
		elseif calassa == 1 then
			npcHandler:say("Captain Max will bring you to Calassa whenever you are ready. Please try to retrieve the missing logbook which must be in one of the sunken shipwrecks.", npc, creature)
		elseif calassa == 2 then
			npcHandler:say("OH! So you have safely returned from Calassa! Congratulations, were you able to retrieve the logbook?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC_LOGBOOK)
		elseif calassa >= 3 then
			npcHandler:say("An astonishing place. If you ever want to return there, just ask Captain Max.", npc, creature)
		end
	elseif MsgContains(message, "join") then
		if ExplorerSociety.isMember(player) then
			npcHandler:say("But you are already a member, |PLAYERNAME|.", npc, creature)
		end
	elseif MsgContains(message, "rank") then
		local name = ExplorerSociety.rankName(player)
		if name then
			npcHandler:say("You are " .. (name == "explorer" and "an " or "a ") .. name .. " of the explorer society.", npc, creature)
		end
	end
	return true
end
-- LunarisOT (P0-D): CipSoft's greeting and goodbye (s2ward transcript, data/npcs/text/Liberty_Bay/Berenice.txt)
npcHandler:setMessage(MESSAGE_GREET, "Greetings, what can I do for you? If you're interested in the {explorer society}, just ask {me}.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/explorer_society.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Liberty_Bay/Berenice.txt; copy in deploy/n3/src/explorer_society): her plain topics (P0-D); Calassa, the mission, "join", "rank" and the trade stay in her quest code
-- highlights of ours (D108, for the owner to confirm): outpost, pirates, research
keywordHandler:addKeyword({ "explorer society", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Our noble society is dedicated to explore the unknown. No location is too remote for our members to travel there ...", "No beast is too wild to be hunted. No treasure buried too deep to be unearthed ...", "Only the most dedicated and fearless adventurers may {join} our ranks." } })
keywordHandler:addKeyword({ "raymond striker", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This Striker is one of the most dangerous {pirates}. The society has put an additional bounty on his head." })
keywordHandler:addKeyword({ "liberty bay", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "For an {outpost} it is quite well organised and comfortable. Uhm ... not that a true explorer would give much about comfort." })
keywordHandler:addKeyword({ "plantations", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, there are some plantations in the western part of the isle." })
keywordHandler:addKeyword({ "researches", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The local flora and fauna hold surely some surprises for us. Also, the history of the isles is worth some closer investigation. Finally there is the unknown sea and its depths that hide secrets yet to be discovered." })
keywordHandler:addKeyword({ "plantation", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Well, there are some plantations in the western part of the isle." })
keywordHandler:addKeyword({ "wyrmslicer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The admiral is of little help to us. Instead of providing us troops for protection, he is more concerned that we could draw the attention of imagined enemies on the settlement or destroy something." })
keywordHandler:addKeyword({ "ferumbras", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "This evil wizard once maintained a centre of power here on those isles. After his demise, the Edron academy sealed that place and is extremely secretive about it ...", "Although it is understandable, it is still an unacceptable hindrance to free {research}." } })
keywordHandler:addKeyword({ "charlotta", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "That old woman was of some help in cataloguing the local fauna. Still I think she withholds some vital knowledge about local plants." })
keywordHandler:addKeyword({ "governor", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Sadly the governor is too occupied with other issues, so his support of our noble efforts is only nominal. However, our own resources are large enough to maintain our {researches} here on our own." })
keywordHandler:addKeyword({ "research", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The local flora and fauna hold surely some surprises for us. Also, the history of the isles is worth some closer investigation. Finally there is the unknown sea and its depths that hide secrets yet to be discovered." })
keywordHandler:addKeyword({ "eleonore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This young lady has probably more interest in make-up than in education." })
keywordHandler:addKeyword({ "loveless", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Mr. Loveless is a man of education and style. He certainly knows how to run festivities of all kinds." })
keywordHandler:addKeyword({ "theodore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Mr. Loveless is a man of education and style. He certainly knows how to run festivities of all kinds." })
keywordHandler:addKeyword({ "outpost", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Sadly the governor is too occupied with other issues, so his support of our noble efforts is only nominal. However, our own resources are large enough to maintain our {researches} here on our own." })
keywordHandler:addKeyword({ "pirates", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Pirates are a pain. Constantly we lose supplies and important papers that document our progress here, due to their inroads on our ships. The military really has to eradicate this pest once and for all." })
keywordHandler:addKeyword({ "chondur", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Chondur ... Chondur ... I really don't know where to put that name. Some local celebrity I guess." })
keywordHandler:addKeyword({ "striker", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This Striker is one of the most dangerous {pirates}. The society has put an additional bounty on his head." })
keywordHandler:addKeyword({ "pirate", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Pirates are a pain. Constantly we lose supplies and important papers that document our progress here, due to their inroads on our ships. The military really has to eradicate this pest once and for all." })
keywordHandler:addKeyword({ "venore", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Venore is a centre of commerce. It has only little to offer to our efforts to explore and to gain further knowledge ...", "Sometimes though, the generous tradesmen sponsor some of our missions and now and then we can sell some of our knowledge or recovered artefacts to them." } })
keywordHandler:addKeyword({ "djinns", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Djinns are an extremely interesting topic. Luckily you have just found an expert in djinn lore! To keep matters short, let me only tell you the most notable facts: ...", "Have you known that there are green and blue djinns? Well, that's because there are no less than two types of djinns ...", "<minutes later> Which does mean that some are green and others are blue! ...", "<several minutes later> I can not stress enough the relevance of the fact that djinns have no need for shoes at all. That leads to astounding facts like ...", "<another few minutes later> Without shoes you'd think a society would concentrate on some kinds of gloves, but no! ...", "<after loosing track of time at some point> Which leads to a completely shoeless society that is divided in two colours! ...", "I see the implication of this fact makes you sweat and your face turn greenish, at last someone who can comprehend the significance of my studies! ...", "If you ever want to hear more about djinns, just ask me!" } })
keywordHandler:addKeyword({ "voodoo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The magic of this isle has its twists. That was the easy part for our mages to find out. The more difficult part will be to figure out why it is that way and what it means for users of magic and for ordinary people ...", "In the light of this knowledge, this 'voodoo' merits some closer {research}." } })
keywordHandler:addKeyword({ "quara", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The quara as a race are a phenomenon! There are either different types of quara or they are able to reshape and upgrade their bodies in some way ...", "To discover the secret magic behind such techniques would be invaluable." } })
keywordHandler:addKeyword({ "sugar", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "It is astonishing how fertile the soil here seems to be for sugar canes. There is something special about the isles." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Thais is a great city, but not such a centre of learning and knowledge as Edron." })
keywordHandler:addKeyword({ "djinn", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Djinns are an extremely interesting topic. Luckily you have just found an expert in djinn lore! To keep matters short, let me only tell you the most notable facts: ...", "Have you known that there are green and blue djinns? Well, that's because there are no less than two types of djinns ...", "<minutes later> Which does mean that some are green and others are blue! ...", "<several minutes later> I can not stress enough the relevance of the fact that djinns have no need for shoes at all. That leads to astounding facts like ...", "<another few minutes later> Without shoes you'd think a society would concentrate on some kinds of gloves, but no! ...", "<after loosing track of time at some point> Which leads to a completely shoeless society that is divided in two colours! ...", "I see the implication of this fact makes you sweat and your face turn greenish, at last someone who can comprehend the significance of my studies! ...", "If you ever want to hear more about djinns, just ask me!" } })
keywordHandler:addKeyword({ "base", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Currently we maintain public bases in Port Hope and Northport. We have also established this humble {outpost} here." })
keywordHandler:addKeyword({ "cult", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Sadly the town is full of superstitious rumours. Although we appreciate folklore now and then, we first have to accomplish the scientific part of investigations ...", "So we have no time for rumours about a hidden cult that probably does not exist at all. ...", "But if you should find anything that proves their existence, I'll buy it from you." } })
keywordHandler:addKeyword({ "king", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The king is a great supporter and a honorary member of our society." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am the local representative of the {explorer society} in {Liberty Bay}." })
keywordHandler:addKeyword({ "rum", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "I send some rum to the other bases of our society each month. We like to taste exotic beverages now and then ...", "That is one of the things we have to explore after all." } })
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcConfig.shop = {
	-- LunarisOT (P0-D): the atlas from relic hunter on, the pearls after The Astral Portals (TibiaWiki item pages)
	{ itemName = "atlas", clientId = 6108, buy = 150, storageKey = Storage.Quest.U7_6.ExplorerSociety.QuestLine, storageValue = 35 },
	{ itemName = "first verse of the hymn", clientId = 6087, sell = 100 },
	{ itemName = "fourth verse of the hymn", clientId = 6090, sell = 800 },
	{ itemName = "orichalcum pearl", clientId = 5021, buy = 80, storageKey = Storage.Quest.U7_6.ExplorerSociety.TheAstralPortals, storageValue = 56 },
	{ itemName = "second verse of the hymn", clientId = 6088, sell = 250 },
	{ itemName = "third verse of the hymn", clientId = 6089, sell = 400 },
}
-- On buy npc shop message
npcType.onBuyItem = function(npc, player, itemId, subType, amount, ignore, inBackpacks, totalCost)
	npc:sellItem(player, itemId, amount, subType, 0, ignore, inBackpacks)
end
-- On sell npc shop message
npcType.onSellItem = function(npc, player, itemId, subtype, amount, ignore, name, totalCost)
	player:sendTextMessage(MESSAGE_TRADE, string.format("Sold %ix %s for %i gold.", amount, name, totalCost))
end
-- On check npc shop message (look item)
npcType.onCheckItem = function(npc, player, clientId, subType) end

npcType:register(npcConfig)
