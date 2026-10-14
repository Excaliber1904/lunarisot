local internalNpcName = "Kallimae"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 1199,
	lookHead = 95,
	lookBody = 52,
	lookLegs = 0,
	lookFeet = 71,
	lookAddons = 1,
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

-- LunarisOT (P0-F, 2026-10-08): Midnight Rituals (lib/quests/kilmaresh_rituals.lua, truth sheet
-- deploy/quests/truth/kilmaresh-quest.md). Her lines are CipSoft's (KilmareshLines.kallimae, TibiaWiki BR's transcripts);
-- she offers the mission after Fafnar's Wrath only (TibiaWiki BR; TibiaQA). Ours, where no source says: while a step is
-- open, "yes" without what it needs brings a sentence of her own lines; she says nothing to "mission" before Fafnar's
-- Wrath or after the pilgrimage. OTServBR's lines and its greeting ("How could I help you?", from another quest's NPC
-- template) are gone, and so is its Favor 12, which nothing reads any more.
local R = Kilmaresh.Rituals
local LINES = KilmareshLines.kallimae
local TOPIC_OFFER, TOPIC_HELPED, TOPIC_OMENS = 1, 2, 3

-- a sentence of one of her lines, or the whole line
local function part(line, pattern)
	return line:match(pattern) or line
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

	-- Wanted (lib/quests/kilmaresh_wanted.lua; P0-F K11): the ritual
	if Kilmaresh.Wanted.kallimaeSay(npcHandler, npc, creature, player, message) then
		return true
	end

	if MsgContains(message, "mission") then
		local step = R.step(player)
		if step < 1 then
			if Kilmaresh.Fafnar.done(player) then
				npcHandler:say(LINES.offer, npc, creature)
				npcHandler:setTopic(playerId, TOPIC_OFFER)
			end
		elseif step == 1 then
			npcHandler:say(LINES.helpedAsk, npc, creature)
			npcHandler:setTopic(playerId, TOPIC_HELPED)
		elseif step == 2 then
			npcHandler:say(LINES.omensAsk, npc, creature)
			npcHandler:setTopic(playerId, TOPIC_OMENS)
		end
		return true
	end

	local topic = npcHandler:getTopic(playerId)
	if topic == 0 then
		return true
	end
	npcHandler:setTopic(playerId, 0)
	if not MsgContains(message, "yes") then
		return true
	end
	local step = R.step(player)
	if topic == TOPIC_OFFER and step < 1 and Kilmaresh.Fafnar.done(player) then
		R.accept(player)
		npcHandler:say(LINES.accepted, npc, creature)
	elseif topic == TOPIC_HELPED and step == 1 then
		if R.helpedCount(player) < 4 then
			npcHandler:say(part(LINES.accepted[1], "(Please seek them out.*)$"), npc, creature)
		else
			R.startPilgrimage(player)
			npcHandler:say(LINES.pilgrimage, npc, creature)
		end
	elseif topic == TOPIC_OMENS and step == 2 then
		local missing = R.missing(player)
		if missing == "omens" then
			npcHandler:say(part(LINES.pilgrimage[4], "(Find the owl and the tree.-%.)"), npc, creature)
		elseif missing == "hide" then
			npcHandler:say(part(LINES.pilgrimage[5], "^(Bring me.-%.)"), npc, creature)
		elseif R.reward(player) then
			npcHandler:say(LINES.reward, npc, creature)
		end
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, LINES.greet)
-- (a gryphon rider is greeted otherwise: the spoiler; lib/quests/kilmaresh_regalia.lua)
npcHandler:setCallback(CALLBACK_GREET, function(npc, creature)
	return Kilmaresh.Regalia.greet(npcHandler, creature, LINES.greet, LINES.greetRider)
end)
npcHandler:setMessage(MESSAGE_WALKAWAY, "Well, bye then.")
npcHandler:setCallback(CALLBACK_SET_INTERACTION, onAddFocus)
npcHandler:setCallback(CALLBACK_REMOVE_INTERACTION, onReleaseFocus)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
