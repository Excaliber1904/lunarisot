local internalNpcName = "Noodles"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 32,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Grrrrrrr." },
	{ text = "<wiggles>" },
	{ text = "<sniff>" },
	{ text = "Woof! Woof!" },
	{ text = "Wooof!" },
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

-- LunarisOT (P0-C2): the three smells of mission 6 (banana skin 3104, dirty fur 3105, mouldy cheese 3120)
local SMELLS = {
	{ words = { "banana skin", "banana" }, item = 3104 },
	{ words = { "dirty fur", "fur" }, item = 3105 },
	{ words = { "moldy cheese", "mouldy cheese", "cheese" }, item = 3120 },
}

-- Kevin sent the player to find the smell Noodles hates (mission 6, steps 7-9: 8 and 9 were OTServBR's order)
local function sniffing(player)
	local step = player:getStorageValue(Storage.Quest.U7_24.ThePostmanMissions.Mission06)
	return step >= 7 and step <= 9
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	-- LunarisOT (P0-C2, quest lane 2, 2026-10-07): The Postman Missions, mission 6. Kevin: "Tell him to SNIFF, then the
	-- object. Show him the object and ask 'Do you like that?'" (TibiaWiki: "sniff banana skin", "sniff moldy cheese");
	-- in any order until he spits, which "could happen even with the first sniffed item": the smell he hates is picked
	-- for the character at the first "Do you like that?" (S.NoodlesDislikes). OTServBR wanted banana skin, fur, cheese in
	-- that order (always the cheese), knew only "mouldy", and its "sniff banana" keyword answered first.
	if sniffing(player) then
		for index, smell in ipairs(SMELLS) do
			for _, word in ipairs(smell.words) do
				if MsgContains(message, word) then
					if player:getItemCount(smell.item) > 0 then
						npcHandler:say("<sniff><sniff>", npc, creature)
						npcHandler:setTopic(playerId, index)
					end
					return true
				end
			end
		end
		if MsgContains(message, "like") then
			local topic = npcHandler:getTopic(playerId)
			if SMELLS[topic] then
				local S = Storage.Quest.U7_24.ThePostmanMissions
				local hated = player:getStorageValue(S.NoodlesDislikes)
				if not SMELLS[hated] then
					hated = math.random(#SMELLS)
					player:setStorageValue(S.NoodlesDislikes, hated)
				end
				if topic == hated then
					npcHandler:say("Meeep! Grrrrr! <spits>", npc, creature)
					player:setStorageValue(S.Mission06, 10)
				else
					npcHandler:say("Woof!", npc, creature)
				end
				npcHandler:setTopic(playerId, 0)
			end
		end
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "<sniff> Woof! <sniff>")
npcHandler:setMessage(MESSAGE_FAREWELL, "Woof! <wiggle>")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Woof! <wiggle>")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
-- Dialogue keywords the NPC answers on the official server
-- (the three "sniff" answers only outside mission 6's sniffing: there the quest code answers, LunarisOT P0-C2)
local function notSniffing(player)
	return not sniffing(player)
end
keywordHandler:addKeyword({ "sniff banana" }, StdModule.say, { npcHandler = npcHandler, text = "Woof!" }, notSniffing)
keywordHandler:addKeyword({ "sniff cheese" }, StdModule.say, { npcHandler = npcHandler, text = "Woof!" }, notSniffing)
keywordHandler:addKeyword({ "how are you" }, StdModule.say, { npcHandler = npcHandler, text = "Wooooof! <wiggle> <wiggle> <wiggle>" })
keywordHandler:addKeyword({ "ferumbras" }, StdModule.say, { npcHandler = npcHandler, text = "Meeep! Meeep!" })
keywordHandler:addKeyword({ "sniff fur" }, StdModule.say, { npcHandler = npcHandler, text = "Woof!" }, notSniffing)
keywordHandler:addKeyword({ "tibianus" }, StdModule.say, { npcHandler = npcHandler, text = "Wooooof! <wiggle> <wiggle> <wiggle>" })
keywordHandler:addKeyword({ "kingsday" }, StdModule.say, { npcHandler = npcHandler, text = "Wooooof!" })
keywordHandler:addKeyword({ "eloise" }, StdModule.say, { npcHandler = npcHandler, text = "GRRRRRRR! WOOOOOOF! WOOOOOF! WOOOOOF!" })
keywordHandler:addKeyword({ "queen" }, StdModule.say, { npcHandler = npcHandler, text = "GRRRRRRR! WOOOOOOF! WOOOOOF! WOOOOOF!" })
keywordHandler:addKeyword({ "king" }, StdModule.say, { npcHandler = npcHandler, text = "Wooooof! <wiggle> <wiggle> <wiggle>" })
keywordHandler:addKeyword({ "cat" }, StdModule.say, { npcHandler = npcHandler, text = "GRRRRRRR! WOOOOOOF! WOOOOOF! WOOOOOF!" })
keywordHandler:addKeyword({ "go" }, StdModule.say, { npcHandler = npcHandler, text = "Woof! Woof!" })

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
