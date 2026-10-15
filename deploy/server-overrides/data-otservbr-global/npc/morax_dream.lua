-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): the dreaming Morax, in his dream (owner D-RS3: the dream built as
-- world/custom/real-roshamuul.otbm; CipSoft's client data puts him at 33670,32217,15). He takes A Cup of Tea's tea and
-- then trades clusters of solace for essences (lib/quests/roshamuul_tea.lua; truth sheet
-- deploy/quests/truth/roshamuul-quest.md). His lines are CipSoft's (RoshamuulLines.moraxDream, copied from the sources by
-- deploy/n3/p0g2_build.php); his plain topics are the N3 block below (deploy/n3/roshamuul_upper.json).
local internalNpcName = "Morax"
local npcType = Game.createNpcType("Morax (Dream)")
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 0 -- he stands on the pebbles' north lobe, as in TibiaWiki BR's screenshot
npcConfig.walkRadius = 0

-- the awake Morax's look (npc/morax.lua): the screenshot shows the same figure
npcConfig.outfit = {
	lookType = 289,
	lookHead = 19,
	lookBody = 76,
	lookLegs = 0,
	lookFeet = 132,
	lookAddons = 1,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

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

-- Ours, no source having them: his answer to "parched" without the tea, and once the tea is his (tables, as his own
-- lines: a talk that ends cancels them).
local TOPIC = { TRADE = 1, TRICK = 2 }
local OURS = {
	noTea = { "I am parched, child. A cup of strong tea is what I need. Strong, mind you." },
	hadTea = { "Ah, that tea did me good. Now, have you something I should see?" },
}

-- his greeting asks for the tea, or, once he has had it, whether the player has samples for him ("yes" trades); the
-- greeting's line is read right after this callback, the topic is set when the talk begins (setInteraction resets it)
local function greetCallback(npc, creature)
	local player = Player(creature)
	if not player then
		return false
	end
	local L = RoshamuulLines.moraxDream
	npcHandler:setMessage(MESSAGE_GREET, Roshamuul.Tea.state(player) >= Roshamuul.Tea.DONE and L.greet[1] or L.greetParched[1])
	return true
end

local function interactionCallback(npc, creature)
	local player = Player(creature)
	if player and Roshamuul.Tea.state(player) >= Roshamuul.Tea.DONE then
		npcHandler:setTopic(player:getId(), TOPIC.TRADE)
	end
	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not player or not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	local playerId = player:getId()
	local topic = npcHandler:getTopic(playerId)
	local L, T = RoshamuulLines.moraxDream, Roshamuul.Tea

	if MsgContains(message, "parched") then
		local result = T.giveTea(player)
		if result == "done" then
			npcHandler:say(L.parched, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.TRADE)
		elseif result == "had" then
			npcHandler:say(OURS.hadTea, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.TRADE)
		elseif result == "none" then
			npcHandler:say(OURS.noTea, npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "pendulum") then
		npcHandler:say(L.pendulum, npc, creature)
		npcHandler:setTopic(playerId, TOPIC.TRICK)
	elseif MsgContains(message, "trick") then
		npcHandler:say(L.trick, npc, creature)
		npcHandler:setTopic(playerId, TOPIC.TRICK)
	elseif MsgContains(message, "yes") then
		-- once the tea is his, "yes" shows him samples whatever was said before (CipSoft's transcript: "no", then
		-- "yes" trades); during his pendulum trick it is the trick's
		if topic == TOPIC.TRICK then
			npcHandler:say(L.trick, npc, creature)
		elseif T.state(player) >= T.DONE then
			local result = T.trade(player)
			if result == "done" then
				npcHandler:say(L.tradeYes, npc, creature)
				npcHandler:setTopic(playerId, TOPIC.TRADE)
			elseif result == "few" then
				npcHandler:say(L.tradeSmall, npc, creature)
				npcHandler:setTopic(playerId, 0)
			end
		end
	elseif MsgContains(message, "no") then
		if topic ~= TOPIC.TRICK and T.state(player) >= T.DONE then
			npcHandler:say(L.tradeNo, npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_SET_INTERACTION, interactionCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/roshamuul_upper.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Roshamuul/Upper_Roshamuul/Morax_Dream.txt; copy in deploy/n3/src/roshamuul): the dreaming Morax's plain topics (P0-G2); parched, yes, no, pendulum and trick are his quest code
-- highlights of ours (D108, for the owner to confirm): city, help, sandomo
keywordHandler:addKeyword({ "sleepwalking", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Superstitious talk about a perfectly normal phenomenon for a child. I grew out of it when I was your age." })
keywordHandler:addKeyword({ "inquisition", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We have a holy mission. I take these matters very seriously, you know. I need to find out everything about this heretic place - even if SOME people want to stop me. Huh." })
keywordHandler:addKeyword({ "catalogue", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Why, of course. You have to file all new heretic things. It is imperative to know what we are dealing with here." })
keywordHandler:addKeyword({ "roshamuul", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Rosh...? Never heard of it before. It has an interesting ring to it. But let's not forget the essences we have to examine." })
keywordHandler:addKeyword({ "henricus", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Now there is someone who understands the necessity of researching the ways of the enemy! I am looking forward to showing him the results of my field studies. That will show them. <mutters>" })
keywordHandler:addKeyword({ "sandomo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Let's not talk about him, alright? Go find something to analyse." })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, the home of our holy order. I do miss the comforts of civilisation, I confess. And my quiet study." })
keywordHandler:addKeyword({ "mines", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, yes. No doubt they mined some valuable ore or so. But why they abandoned the mines and their {city}, I wonder." })
keywordHandler:addKeyword({ "sleep", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "You know, since I've been here, I feel tired, but have never yet had to sleep! It must be something in the air." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Morax Astrolabius, humble traveller and keeper of the archives of our order." })
keywordHandler:addKeyword({ "city", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "This must have been some settlement of importance, I imagine. I wonder why the demons are here - oh well, the items we're cataloguing will {help} find out." })
keywordHandler:addKeyword({ "help", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, I believe you are the assistant brother {Sandomo} promised me? You can start by cataloguing the artefacts. Fetch some more; all you can find, in fact." })
keywordHandler:addKeyword({ "mine", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, yes. No doubt they mined some valuable ore or so. But why they abandoned the mines and their {city}, I wonder." })
keywordHandler:addKeyword({ "them", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I'm not saying any names, but you must have seen some of my brothers - staying safely in the camp and letting soldiers eradicate all new things to find? Not so very clever, to my mind." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "As researcher and keeper of the archives, I study, record and collect potentially dangerous heretic materials and beliefs. Books, scrolls, music, fil - I am sorry, what was I saying?" })
keywordHandler:addKeyword({ "tea", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Nothing like it to keep me going. Wonderful brew. I've got a special blend around here somewhere... where did I put it now?" })
npcHandler:setMessage(MESSAGE_FAREWELL, "Sweet dreams. Heheh.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
