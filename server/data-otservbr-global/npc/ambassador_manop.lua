local internalNpcName = "Ambassador Manop"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 40/9/63/63, addons 1)
-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks follow-up QA, every frame on the client's own sprites; was 40/10/22/81, addons 1)
npcConfig.outfit = {
	lookType = 1816,
	lookHead = 2,
	lookBody = 10,
	lookLegs = 22,
	lookFeet = 81,
	lookAddons = 1,
}

npcConfig.flags = {
	floorchange = false,
	profession = "sailor",
}
npcConfig.speechBubble = SPEECHBUBBLE_SAILOR

npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{
		text = "Harmony. Enlightenment. Power.",
	},
}

local function addMainItems(player)
	local firstItems = {
		slots = {
			[CONST_SLOT_NECKLACE] = Game.createItem(50195),
			[CONST_SLOT_LEFT] = Game.createItem(50171),
			[CONST_SLOT_ARMOR] = Game.createItem(50257),
			[CONST_SLOT_LEGS] = Game.createItem(3559),
			[CONST_SLOT_FEET] = Game.createItem(3552),
		},
	}
	for slot, item in pairs(firstItems.slots) do
		-- LunarisOT (P0-B): addItemEx answers a ReturnValue (0 when it worked), never false, so a slot that was still taken
		-- lost the item; now it goes into the backpack, or at the player's feet when there is no room
		if player:addItemEx(item, false, slot) ~= RETURNVALUE_NOERROR then
			player:addItemEx(item, true, CONST_SLOT_WHEREEVER)
		end
	end
end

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

-- Basic keywords
keywordHandler:addKeyword({ "three%-fold path" }, StdModule.say, {
	npcHandler = npcHandler,
	text = "Let me know if you are still looking for answers, {seeker}.",
})

keywordHandler:addKeyword({ "pilgrimage" }, StdModule.say, {
	npcHandler = npcHandler,
	text = "The pilgrimage is the sacred {Three-Fold Path} every monk must go. Are you familiar with the {Merudri} ways of the {monks}?",
})

keywordHandler:addKeyword({ "blue valley" }, StdModule.say, {
	npcHandler = npcHandler,
	text = "The Blue Valley is our ancestral home and heart of the {Merudri} culture, or what is left of it. Our ancestors from the Valley have long been separated from the true home of the Merudri.",
})

keywordHandler:addKeyword({ "serenity" }, StdModule.say, {
	npcHandler = npcHandler,
	text = "Harmony, enlightenment and power are the keys and control is the door to true serenity.",
})

keywordHandler:addKeyword({ "monks" }, StdModule.say, {
	npcHandler = npcHandler,
	text = {
		"The warrior monk combines harmony of the soul, enlightenment of the mind and the power of the body. Honing all these skills with focus and following the Merudri ways with dedication will allow a monk to reach true {serenity} of their spirit. ...",
		"A warrior monk is a weapon in itself, trained, dynamic and deadly. Make no mistake, we are using our skills to preserve, defend and protect our legacy. Violence is a means to a terrible end and we'll refrain from using it unless the utmost necessity. ...",
		"Given a monk has to utilise such measures, however, direct opposition will be eradicated.",
	},
})

keywordHandler:addKeyword({ "merudri" }, StdModule.say, {
	npcHandler = npcHandler,
	text = "We are Merudri, warrior monks. Honing {serenity}, preserving our legacy, defending the {Blue Valley} and beyond.",
})

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local hasQuestLine = player:getStorageValue(Storage.Quest.U14_15.TheWayOfTheMonk.QuestLine) > 0
	local hasAtLeastOneShrine = player:getStorageValue(Storage.Quest.U14_15.TheWayOfTheMonk.DawnportFirstShrine) > 0 or player:getStorageValue(Storage.Quest.U14_15.TheWayOfTheMonk.DawnportSecondShrine) > 0 or player:getStorageValue(Storage.Quest.U14_15.TheWayOfTheMonk.DawnportThirdShrine) > 0 or player:getStorageValue(Storage.Quest.U14_15.TheWayOfTheMonk.DawnportFourthShrine) > 0

	-- Heal and help dialog
	local topic = npcHandler:getTopic(playerId)
	local isMonk = player:getVocation():getBaseId() == VOCATION.BASE_ID.MONK
	if MsgContains(message, "invitation") and topic == 0 then
		npcHandler:say("Your path has led you to an ambassador of the {Merudri}. I am Manop and will do my best to explain to you our {purpose}, legacy and your role in it. Shall I continue?", npc, creature)
		npcHandler:setTopic(playerId, 1)
	elseif MsgContains(message, "yes") and topic ~= 0 then
		-- LunarisOT (P0-B review): the question is answered either way, so a "yes" with nothing to do (a seeker already
		-- invited, not a monk) no longer leaves the talk stuck on it
		npcHandler:setTopic(playerId, 0)
		if not isMonk then
			return true
		end
		if topic == 1 and not hasQuestLine then
			npcHandler:say("I am glad to make your acquaintance, {seeker}. You must have a lot of questions for which I would gladly provide answers. If you are interested in joining us as a true warrior {monk}, just ask.", npc, creature)
			player:setStorageValue(Storage.Quest.U14_15.TheWayOfTheMonk.QuestLine, 1)
			player:setStorageValue(Storage.Quest.U14_15.TheWayOfTheMonk.Missions.TreeFoldPath, 1)
			-- (LunarisOT, P0-B review: the Dawnport shrines are no longer set back to 0 here; a shrine honoured before
			-- the invitation gave its experience a second time)
		elseif topic == 2 and hasAtLeastOneShrine and player:getLevel() >= 8 then
			removeMainlandSmugglingItems(player)
			local town = Town(TOWNS_LIST.THAIS)
			player:setTown(town)
			player:teleportTo(Position(33614, 31494, 7)) -- Teleport to Blue Valley
			addMainItems(player)
			player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
			player:setStorageValue(Storage.Dawnport.Mainland, 1)
			-- on the path, the Dawnport shrines counting as the first of eleven; only ever raised (this branch can be
			-- reached again, and a reset would let the shrines be honoured twice)
			TheWayOfTheMonk.start(player)
			npcHandler:say("You are now a pilgrim on the Three-Fold Path. Welcome to the Blue Valley, seeker. ...", npc, creature)
		end
	elseif MsgContains(message, "no") and topic ~= 0 then
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "seeker") and topic == 0 and isMonk then
		-- LunarisOT (P0-B review): level 8 and a Dawnport shrine for every seeker, invited or not (a monk who skipped the
		-- invitation could leave Dawnport at level 2)
		if player:getLevel() < 8 then
			npcHandler:say(TheWayOfTheMonk.TEXT.manopLevel, npc, creature)
		elseif not hasAtLeastOneShrine then
			npcHandler:say("If you want to join our pilgrimage and take on the Three-Fold Path, you should visit at least one of our shrines here in the area. When you are experienced enough, return to me.", npc, creature)
		else
			-- (one list: three separate says in one go cancel each other, the player only saw the last; the first message
			-- as TibiaWiki BR's transcript has it, " ...")
			npcHandler:say({
				"Like an orphan, fate has put your soul gently on the doorstep of a new world. You will view this reality with different eyes. ...",
				"You will change your ways and adapt as you follow the Three-Fold Path. It has guided the most powerful warriors across countless planes of existence to a higher state of consciousness. ...",
				"If you accept, I will send you our temple in the Blue Valley as a MONK. Once you walk this arduous path, there will be NO TURNING BACK. Will you accept this gift and burden like generations of Merudri before you?",
			}, npc, creature)
			npcHandler:setTopic(playerId, 2)
		end
	end
	return true
end

-- LunarisOT (P0-B, 2026-10-05): once invited, a seeker is greeted as one (TibiaWiki BR, The Way of the Monk Quest)
local function greetCallback(npc, creature)
	local player = Player(creature)
	if player:getStorageValue(Storage.Quest.U14_15.TheWayOfTheMonk.QuestLine) >= 1 then
		npcHandler:setMessage(MESSAGE_GREET, TheWayOfTheMonk.TEXT.manopSeeker)
	else
		npcHandler:setMessage(MESSAGE_GREET, "I welcome you, traveller of fate's unsearchable roads. On behalf of the Merudri, let this be an {invitation} from a humble guide along the way of enlightenment.")
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, greetCallback)

npcHandler:setMessage(MESSAGE_FAREWELL, "Safe passage, traveller.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Harmony. Enlightenment. Power.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
