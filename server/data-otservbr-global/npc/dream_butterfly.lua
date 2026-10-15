local internalNpcName = "Dream Butterfly"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks follow-up, every frame on the client's own sprites; was outfit 140, 60/24/38/0, addons 0)
npcConfig.outfit = {
	lookType = 589,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Soothe, mend, dance, defend; ah, horror and fear, too near, too near." },
	{ text = "Whirring, whirling, meandering, lost, lost, lost..." },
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

-- LunarisOT (P0-G2, quest lane 1): the Dream Butterfly's tasks (lib/quests/roshamuul_butterfly.lua; truth sheet
-- deploy/quests/truth/roshamuul-quest.md). Its lines are CipSoft's (RoshamuulLines.butterfly, copied from the sources by
-- deploy/n3/p0g2_build.php); its plain topics are the N3 block below (deploy/n3/roshamuul_upper.json). "horrors" or
-- "fears" takes a task at once (TibiaWiki BR); asked again, it asks whether the creatures were killed: "kill" or "yes"
-- hands it in; "no" gets its answer and anything else its mumbling, and in both cases the question stays open (s2ward's
-- transcript: "no", then "yes" still hands in). After a hand-in, "fears" offers the task again once the 3 hours are
-- over: "again" takes it ("no" ends that offer), and a "yes" after it hands it in, as recorded. Ours, no source having
-- them: the answers to "horrors" during the wait and to too few fears; "horrors" after the wait taking the task again
-- at once with its first line; "yes" to its "You are here to help?"; a task word said during a question answered as
-- such (as its plain topics are) (tables, as its own lines: a talk that ends cancels them).
-- Mend What's Broken (lib/quests/roshamuul_mend.lua): "mend" then "free" takes it (BR); again after the wait, "mend" then
-- "yes"; with three freed "mend" reports it (the pond open). A player who killed a shimmying butterfly is cursed
-- (TibiaWiki: "when you next speak to it"; BR: a chance at the report). Ours: the curse at the greeting, every time;
-- "yes" taking the task as "free" does; "mend" while the chest waits (the second half of its report) and during the
-- wait.
-- Soothing Bad Dreams (lib/quests/roshamuul_soothe.lua): "soothe" then "yes" takes it and a delicate pan (BR); while it
-- runs "soothe" gets its help, and "pan" or "mission" the pan's lines (s2ward); five soothed: "soothe" reports it.
-- Ours: the report's line by book (no source records it; TibiaWiki: it sends the player to the tar lake's room), its
-- reminder and its rest line, the answer to "lost" (BR: "lost" lets the player learn the song again).
local TOPIC = { MISSION = 1, HORRORS_REPORT = 2, FEARS_REPORT = 3, FEARS_AGAIN = 4, MEND_OFFER = 5, MEND_AGAIN = 6, SOOTHE_OFFER = 7 }
local OURS = {
	horrorsRest = { "You killed many a horror, many a horror. Rest now, rest, come back later, later!" },
	fearsFew = { "Not enough, not enough! More fears to clear, my dear, my dear!" },
	mendRest = { "My brethren dance free, free, thanks to you. Rest now, come back later, later!" },
	sootheStrange = { "They sleep, they sleep, so sweet, so deep! Go down the stairs among the tar, the tar, and take what we keep, we keep!" },
	sootheEerie = { "They sleep, they sleep, so sweet, so deep! Go up the stairs in the aqueduct, up, up, and take what we keep, we keep!" },
	sootheRest = { "The bad dreams sleep, sleep. Come back later, later, when they stir again!" },
	lost = { "Lost, lost, the song is lost? Listen to the humming blossoms again, again!" },
}

-- "pan" (or "mission" while soothing): the pan's lines (s2ward's transcript)
local function panTalk(npc, creature, player)
	local L = RoshamuulLines.butterfly
	local result = Roshamuul.Soothe.pan(player)
	if result == "have" then
		npcHandler:say(L.panHave, npc, creature)
	elseif result == "wait" then
		npcHandler:say(L.panWait, npc, creature)
	elseif result == "new" then
		npcHandler:say(L.panNew, npc, creature)
	end
	return result ~= false
end

local function greetCallback(npc, creature)
	local player = Player(creature)
	if player then
		Roshamuul.Mend.curse(player)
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
	local L, B = RoshamuulLines.butterfly, Roshamuul.Butterfly

	if MsgContains(message, "horrors") or MsgContains(message, "horror") then
		-- A Retched Beginning
		local state = B.taskState(player, "horrors")
		if state == "report" then
			npcHandler:say(L.horrorsReport, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.HORRORS_REPORT)
		elseif state == "rest" then
			npcHandler:say(OURS.horrorsRest, npc, creature)
			npcHandler:setTopic(playerId, 0)
		else
			B.take(player, "horrors")
			npcHandler:say(L.horrorsStart, npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "fears") or MsgContains(message, "fear") then
		-- Face Your Fears
		local state = B.taskState(player, "fears")
		if state == "report" then
			npcHandler:say(L.fearsReport, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.FEARS_REPORT)
		elseif state == "again" then
			npcHandler:say(L.fearsAgain, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.FEARS_AGAIN)
		elseif state == "rest" then
			npcHandler:say(L.fearsRest, npc, creature)
			npcHandler:setTopic(playerId, 0)
		else
			B.take(player, "fears")
			npcHandler:say(L.fearsStart, npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "mend") then
		-- Mend What's Broken
		local D = Roshamuul.Mend
		local state = D.talkState(player)
		if state == "offer" then
			npcHandler:say(L.mendStart, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.MEND_OFFER)
		elseif state == "again" then
			npcHandler:say(L.mendAgain, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.MEND_AGAIN)
		else
			if state == "notyet" then
				npcHandler:say(L.mendNotYet, npc, creature)
			elseif state == "report" then
				D.report(player)
				npcHandler:say(L.mendDone, npc, creature)
			elseif state == "reward" then
				npcHandler:say({ L.mendDone[2] }, npc, creature)
			else
				npcHandler:say(OURS.mendRest, npc, creature)
			end
			npcHandler:setTopic(playerId, 0)
		end
	elseif topic == TOPIC.MEND_OFFER and (MsgContains(message, "free") or MsgContains(message, "yes")) then
		Roshamuul.Mend.take(player)
		npcHandler:say(L.mendFree, npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif topic == TOPIC.MEND_AGAIN and MsgContains(message, "yes") then
		Roshamuul.Mend.take(player)
		npcHandler:say(L.mendAgainYes, npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "soothe") then
		-- Soothing Bad Dreams
		local S = Roshamuul.Soothe
		local state = S.talkState(player)
		if state == "offer" then
			npcHandler:say(L.sootheStart, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.SOOTHE_OFFER)
		elseif state == "again" then
			npcHandler:say(L.sootheAgain, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.SOOTHE_OFFER)
		else
			if state == "help" then
				npcHandler:say(L.sootheHelp, npc, creature)
			elseif state == "report" or state == "reward" then
				if state == "report" then
					S.report(player)
				end
				npcHandler:say(S.book(player) == "eerie" and OURS.sootheEerie or OURS.sootheStrange, npc, creature)
			else
				npcHandler:say(OURS.sootheRest, npc, creature)
			end
			npcHandler:setTopic(playerId, 0)
		end
	elseif topic == TOPIC.SOOTHE_OFFER and MsgContains(message, "yes") then
		-- the task and the pan (nothing without room for the pan: the engine's message says why)
		if Roshamuul.Soothe.take(player) then
			npcHandler:say(L.sootheYes, npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "pan") then
		panTalk(npc, creature, player)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "lost") then
		if Roshamuul.Soothe.lost(player) then
			npcHandler:say(OURS.lost, npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "mission") then
		-- while soothing, the pan's lines (s2ward); else its question
		if not panTalk(npc, creature, player) then
			npcHandler:say(L.mission, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.MISSION)
		else
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "help") or (topic == TOPIC.MISSION and MsgContains(message, "yes")) then
		npcHandler:say(L.help, npc, creature)
		npcHandler:setTopic(playerId, 0)
	elseif topic == TOPIC.HORRORS_REPORT and (MsgContains(message, "kill") or MsgContains(message, "yes")) then
		local result = B.turnIn(player, "horrors")
		if result == "done" then
			npcHandler:say(L.horrorsDone, npc, creature)
		elseif result == "few" then
			npcHandler:say(L.horrorsFew, npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif topic == TOPIC.FEARS_REPORT and MsgContains(message, "yes") then
		local result = B.turnIn(player, "fears")
		if result == "done" then
			npcHandler:say(L.fearsDone, npc, creature)
		elseif result == "few" then
			npcHandler:say(OURS.fearsFew, npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif topic == TOPIC.FEARS_AGAIN and MsgContains(message, "again") then
		B.take(player, "fears")
		npcHandler:say(L.fearsAgainYes, npc, creature)
		npcHandler:setTopic(playerId, TOPIC.FEARS_REPORT)
	elseif MsgContains(message, "no") then
		-- at a report question its answer, and the question stays open; the offer of the fears again ends
		if topic == TOPIC.HORRORS_REPORT then
			npcHandler:say(L.horrorsNo, npc, creature)
		elseif topic == TOPIC.FEARS_REPORT then
			npcHandler:say(L.fearsAgainNo, npc, creature)
		elseif topic == TOPIC.FEARS_AGAIN then
			npcHandler:say(L.fearsAgainNo, npc, creature)
			npcHandler:setTopic(playerId, 0)
		else
			npcHandler:setTopic(playerId, 0)
		end
	elseif topic == TOPIC.HORRORS_REPORT then
		-- anything else while it waits for "yes" or "no": its mumbling, and the question stays
		npcHandler:say(L.horrorsMumble, npc, creature)
	elseif topic == TOPIC.FEARS_REPORT or topic == TOPIC.FEARS_AGAIN then
		npcHandler:say(L.fearsMumble, npc, creature)
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/roshamuul_upper.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Roshamuul/Upper_Roshamuul/Dream_Butterfly.txt; copy in deploy/n3/src/roshamuul): its plain topics (P0-G2); the words of its four tasks (mission, help, horrors, fears, fear, again, mend, free, soothe, pan) are not among them
-- highlights of ours (D108, for the owner to confirm): dance, dream, lost, sing
keywordHandler:addKeyword({ "sleepwalking", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Dancing between the heartbeats of time, time, time." })
keywordHandler:addKeyword({ "pendulum", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, ah! It swings sideways to the heart beat, so it does, so it does... it alters the melody, the dancers, yes, yes. Be careful with it!" })
keywordHandler:addKeyword({ "blossoms", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Listen! The blossoms like fine water spray, they live alone near a water or bay, and a strange thing, an eerie song they {sing}!" })
keywordHandler:addKeyword({ "blossom", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Listen! The blossoms like fine water spray, they live alone near a water or bay, and a strange thing, an eerie song they {sing}!" })
keywordHandler:addKeyword({ "dream", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We dream you dream us, what goes around comes around, around, around." })
keywordHandler:addKeyword({ "dance", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes, yes... all that is dances all that is." })
keywordHandler:addKeyword({ "morax", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah, ah, {lost} his way, gone astray, fell a prey, fell a prey to the dark." })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "A {dream} we are, all are, dear dream; dear, dream." })
keywordHandler:addKeyword({ "sing", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Secret, secret... the melody we hum, we hum, for the {dance}, the dance. You cannot hear it, alas, alas." })
keywordHandler:addKeyword({ "sand", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The {dream} sand, the sand, is in the waters, the waters of the mountain river, quiver, shiver ..." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Dancing the end to the beginning to the end, endless ending beginning again." })
npcHandler:setMessage(MESSAGE_GREET, "Hello, stranger, stranger, stranger...")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
