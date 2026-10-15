local internalNpcName = "Morax"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 0/95/0/113, addons 1)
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

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Zzzz... tea... I'll make a cup of tea...zzzz..." },
	{ text = "Zzzz... tea... Oh... tea...chrrr...zzz..." },
	{ text = "Zzzz.... chrzzz...." },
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

-- LunarisOT (P0-G2, quest lane 1): Morax's tasks (lib/quests/roshamuul_morax.lua; truth sheet
-- deploy/quests/truth/roshamuul-quest.md). His lines are CipSoft's (RoshamuulLines.morax, copied from the sources by
-- deploy/n3/p0g2_build.php); his plain topics are the N3 block below (deploy/n3/roshamuul_upper.json). Ours, no source
-- having them: his answers while a task waits, to too few terrorsleeps, to "spoon", to "guardian" and to "waters" once
-- the waters flow (tables, as his own lines: a talk that ends cancels them).
local TOPIC = { TERRORS = 1, TERRORS_ASK = 2, TERRORS_REPORT = 3, ANCIENT = 4, WATERS = 5 }
local OURS = {
	terrorsWait = { "Not now... <mumble> ...sleep a little... chrzzz..." },
	terrorsFew = { "Not enough... <mumble> ...the terror... still there... zzz..." },
	ancientWait = { "Not now... <mumble> ...later... more dreams... zzz..." },
	spoon = { "A spoon... <mumble> ...stirred... lost it... zzz..." }, -- A Cup of Tea: the lost spoon (no source has a line)
	-- Waters of Life: the report (BR: "guardian", no recorded answer; TibiaWiki: "He will tell you to keep the essence.")
	-- and the task once done
	guardian = { "The guardians... dreaming of wings now... <mumble> ...the essence... keep it... zzz..." },
	watersDone = { "The waters... <mumble> ...flowing again... good... chrzzz..." },
}

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not player or not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	local playerId = player:getId()
	local topic = npcHandler:getTopic(playerId)
	local L, M, W = RoshamuulLines.morax, Roshamuul.Morax, Roshamuul.Waters

	if MsgContains(message, "give") then
		-- first: "give dreams" is the hand-in, not the question about them
		local result = M.giveDreams(player)
		if result == "done" then
			npcHandler:say(L.ancientGive, npc, creature)
		elseif result == "few" then
			npcHandler:say(L.ancientTooFew, npc, creature)
		elseif result == "wait" then
			npcHandler:say(OURS.ancientWait, npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "terrors") or MsgContains(message, "terror") then
		local state = M.terrorsState(player)
		if state == "report" then
			npcHandler:say(L.terrorsReport, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.TERRORS_REPORT)
		elseif state == "offer" then
			npcHandler:say(L.terrorsOffer, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.TERRORS)
		else
			npcHandler:say(OURS.terrorsWait, npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "killed") then
		-- s2ward's recording: asked with the task taken too ("yes" then keeps it taken)
		if M.terrorsState(player) == "wait" then
			npcHandler:say(OURS.terrorsWait, npc, creature)
			npcHandler:setTopic(playerId, 0)
		else
			npcHandler:say(L.terrorsAsk, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.TERRORS_ASK)
		end
	elseif MsgContains(message, "ancient") or MsgContains(message, "dream") or MsgContains(message, "dreams") then
		local state = M.ancientState(player)
		if state == "offer" then
			npcHandler:say(L.ancientOffer, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.ANCIENT)
		elseif state == "report" then
			M.takeAncient(player)
			npcHandler:say(L.ancientReport, npc, creature)
			npcHandler:setTopic(playerId, 0)
		else
			npcHandler:say(OURS.ancientWait, npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "waters") or MsgContains(message, "water") then
		-- Waters of Life (lib/quests/roshamuul_waters.lua): offered once; while it runs, his reminder (BR)
		local state = W.state(player)
		if state == 0 then
			npcHandler:say(L.watersOffer, npc, creature)
			npcHandler:setTopic(playerId, TOPIC.WATERS)
		elseif state < W.DONE then
			npcHandler:say(L.watersTaken, npc, creature)
			npcHandler:setTopic(playerId, 0)
		else
			npcHandler:say(OURS.watersDone, npc, creature)
			npcHandler:setTopic(playerId, 0)
		end
	elseif MsgContains(message, "guardian") then
		-- the report, with the essence found (BR: "guardian"): done, and the player keeps the essence. "guardians" is his
		-- plain topic (the N3 block below), answered before this callback
		if W.report(player) then
			npcHandler:say(OURS.guardian, npc, creature)
		elseif W.state(player) == W.TAKEN then
			npcHandler:say(L.watersTaken, npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "cup") then
		-- a lost tea item's name, before "tea" so the items' own names ("tea cup", "bowl of tea leaves", "tea spoon")
		-- count: the broken pottery gives it again (TibiaWiki BR)
		Roshamuul.Tea.lost(player, "cup")
		npcHandler:say(L.cup, npc, creature)
	elseif MsgContains(message, "leaves") then
		Roshamuul.Tea.lost(player, "leaves")
		npcHandler:say(L.leaves, npc, creature)
	elseif MsgContains(message, "spoon") then
		Roshamuul.Tea.lost(player, "spoon")
		npcHandler:say(OURS.spoon, npc, creature)
	elseif MsgContains(message, "tea") then
		-- A Cup of Tea (lib/quests/roshamuul_tea.lua): asked, it shows in the Quest Log ("Private Investeagator")
		Roshamuul.Tea.start(player)
		npcHandler:say(L.tea, npc, creature)
	elseif MsgContains(message, "pendulum") then
		-- CipSoft's line ("...but you hold it") to a player who carries one; while Waters of Life runs, a lost one comes
		-- back first ("It does that, yes.")
		if W.pendulumBack(player) then
			npcHandler:say(L.pendulum, npc, creature)
		end
	elseif MsgContains(message, "yes") then
		if topic == TOPIC.TERRORS or topic == TOPIC.TERRORS_ASK then
			M.takeTerrors(player)
			npcHandler:say(L.terrorsYes, npc, creature)
		elseif topic == TOPIC.TERRORS_REPORT then
			local result = M.turnInTerrors(player)
			if result == "done" then
				npcHandler:say(L.terrorsDone, npc, creature)
			elseif result == "few" then
				npcHandler:say(OURS.terrorsFew, npc, creature)
			end
		elseif topic == TOPIC.ANCIENT then
			M.takeAncient(player)
			npcHandler:say(L.ancientYes, npc, creature)
		elseif topic == TOPIC.WATERS then
			-- the pendulum with the task (nothing without room: the engine's message says why)
			if W.take(player) then
				npcHandler:say(L.watersYes, npc, creature)
			end
		end
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "no") then
		if topic == TOPIC.TERRORS or topic == TOPIC.TERRORS_ASK then
			npcHandler:say(L.terrorsNo, npc, creature)
		end
		npcHandler:setTopic(playerId, 0)
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/roshamuul_upper.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Roshamuul/Upper_Roshamuul/Morax.txt; copy in deploy/n3/src/roshamuul): his plain topics (P0-G2); tea, cup, leaves, spoon, terrors, killed, ancient, dream, give, waters, water, guardian and pendulum are his quest code
-- highlights of ours (D108, for the owner to confirm): dream, dreams, morax, shiversleeps, tea, terror, waters
keywordHandler:addKeyword({ "essence of wishful thinking", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Purest essence... very powerful... addictive... steers thoughts and enslaves ...", "<mumble> ... used in the great war to deflect... <mumble> ... our doom... <sigh>" } })
keywordHandler:addKeyword({ "essence of dread", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Gist of dark {dreams}... used <mumble> interrogation of test subjects <mumble> strong hallucinations <mumble> poison." })
keywordHandler:addKeyword({ "shiversleeps", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Zzz... Weak... cannot control their brethren. <mumble>" })
keywordHandler:addKeyword({ "shiversleep", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Zzz... Weak... cannot control their brethren. <mumble>" })
keywordHandler:addKeyword({ "inquisition", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Who...?" })
keywordHandler:addKeyword({ "roshamuul", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The Heart of Midnight... <mumble> so beautiful... {dream}." })
keywordHandler:addKeyword({ "nightmare", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I cannot escape them." })
keywordHandler:addKeyword({ "guardians", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Used to ward off pests... Now, without masters... grown wild, feral... multiplied... {Waters} soiled... ...", "Guardian {shiversleeps} must be transformed back. But many others there now... dangerous." } })
keywordHandler:addKeyword({ "mission", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes... zzz {tea}...<mumble> the {terror}... the ancient <mumble>... the {waters}..." })
keywordHandler:addKeyword({ "sandomo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Who...?" })
keywordHandler:addKeyword({ "horror", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Hungry... everdying... souls...<sigh>" })
keywordHandler:addKeyword({ "solace", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah... if only they knew. Zzzz. ...quite versatile... chrzzz... forgotten knowledge... bsss." })
keywordHandler:addKeyword({ "levers", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "The three wheels for the central underground flows are blocked... Off the main pool they go. ...", "The levers are nearby, but guarded by the stair labyrinth... Sections are cut off from one another.... infested with beasts, now." } })
keywordHandler:addKeyword({ "morax", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "<mumble> Me, yes? Yes." })
keywordHandler:addKeyword({ "quest", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes... zzz {tea}...<mumble> the {terror}... the ancient <mumble>... the {waters}..." })
keywordHandler:addKeyword({ "tibia", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Who...?" })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "...{Morax}. ...zzz ...Astrolabius." })
keywordHandler:addKeyword({ "task", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes... zzz {tea}...<mumble> the {terror}... the ancient <mumble>... the {waters}..." })
keywordHandler:addKeyword({ "city", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "The Heart of Midnight... <mumble> so beautiful... {dream}." })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "<mumble> ...zzz walk back...the <mumble> catalogue ..." })
keywordHandler:addKeyword({ "bed", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Temple... bed... a voice...path..." })
npcHandler:setMessage(MESSAGE_GREET, "Chrzzz.... {tea}... hm? Oh - hello...")
npcHandler:setMessage(MESSAGE_FAREWELL, "Bye, yes... chrrr.. Good... bye. ...zzz")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
