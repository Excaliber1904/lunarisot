local internalNpcName = "Oressa"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 148,
	lookHead = 114,
	lookBody = 78,
	lookLegs = 96,
	lookFeet = 114,
	lookAddons = 2,
}

npcConfig.flags = {
	floorchange = false,
}
-- LunarisOT (P0-A2, 2026-10-05): the temple healer's bubble (it was a ship captain's)
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

-- LunarisOT (P0-A2): TibiaWiki "Oressa" (Sound List)
npcConfig.voices = {
	interval = 15000,
	chance = 50,
	{ text = "Poisoned? Bleeding? Wounded? I can help!" },
	{ text = "Choose your vocation and explore the Mainland!" },
	{ text = "Undecided on your vocation? I can help you decide!" },
	{ text = "Come to me if you need healing!" },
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

-- Healing, the vocations and the choice of the definite one (P0-A2 Dawnport start, 2026-10-05; truth sheet
-- deploy/quests/truth/dawnport-quest.md "Leaving Dawnport"). CipSoft's lines from the s2ward transcript and two players'
-- logs (deploy/n3/src/dawnport); OTServBR's lines where no source has hers (marked). Her plain topics are the N3 block.
-- Fixed: "knight" said nothing at all, "monk" at level 8+ was a Lua error, and "bow"/"spear" offered the paladin's
-- vocation at any level and topic (a level 3 character could choose it and leave). No more 10 platinum coins at the
-- choice (no source has them).
local KNIGHT, PALADIN, DRUID, SORCERER = 5, 6, 7, 8
local TOPIC = { decide = 2, distance = 3, magic = 4 }

local VOCATION_TEXT = {
	"A vocation is your profession and destiny, determining your skills and way of fighting. There are four vocations in Tibia: {knight}, {sorcerer}, {paladin} or {druid}. Each one has its unique special abilities. ...",
	"When you leave the outpost through one of the four gates upstairs, you will be equipped with training gear of a specific vocation in order to defend yourself against the monsters outside. ...",
	"You can try them out as often as you wish to. When you have gained enough experience to reach level 8, you are ready to choose the definite vocation that is to become your destiny. ...",
	"Think carefully, as you can't change your vocation later on! You will have to choose your vocation in order to leave Dawnport for the main continent through one of these {doors} behind me. ...",
	"Talk to me again when you are ready to choose your vocation, and I will set you on your way.",
}

-- each vocation: CipSoft's description (s2ward), its last line said only below level 8 (at 8 the question takes its
-- place: a knight's log), the question, and her words after "yes" (the knight's and the paladin's from players' logs)
local VOCATIONS = {
	[KNIGHT] = {
		id = VOCATION.ID.KNIGHT,
		words = { "knight", "knights" },
		about = {
			"Knights are stalwart melee fighters, the toughest of all vocations. They can take more damage and carry more items than the other vocations, but they will deal less damage than paladins, druids or sorcerers. ...",
			"Knights can wield one- or two-handed swords, axes and clubs, and they can cast a few spells to draw a monster's attention to them. ...",
		},
		consider = "If you want to be a tough melee fighter who can resist much longer than anyone else, you should consider choosing the knight vocation.",
		question = "So tell me: DO YOU WISH TO BECOME A VALIANT KNIGHT? Answer with a proud {YES} if that is your choice!",
		door = "Go through the second door from the right.",
		farewell = "Take the ship to reach the Mainland. Farewell, friend and good luck in all you undertake!",
		others = "{paladin}, {sorcerer} or {druid}",
	},
	[PALADIN] = {
		id = VOCATION.ID.PALADIN,
		words = { "paladin", "paladins" },
		about = {
			"Paladins are sturdy distance fighters. They are tougher than druids or sorcerers and can carry more items, but they are less tough than a knight. ...",
			"Paladins have the longest attack range, and can deal the most damage on a single target. ...",
			"They can also use holy magic to slay the unholy and undead in particular. ...",
		},
		consider = "If you like to keep a distance to your enemy, shooting while you outdistance him, you should consider choosing the paladin vocation.",
		-- OTServBR's (the knight's log shows the pattern): no source has the other three questions
		question = "So tell me: DO YOU WISH TO BECOME A DARING PALADIN? Answer with a proud {YES} if that is your choice!",
		door = "Go through the second door on the left.",
		farewell = "Take the ship to reach the Mainland. Farewell, friend and may the winds always blow your way!",
		others = "{knight}, {sorcerer} or {druid}",
	},
	[DRUID] = {
		id = VOCATION.ID.DRUID,
		words = { "druid", "druids" },
		about = {
			"Druids are healers and powerful masters of ice and earth magic. They can also do a little energy, fire or death damage as well. ...",
			"Druids cannot take much damage or carry many items, but they deal more damage than paladins or knights, and can target several enemies. ...",
		},
		consider = "If you wish to be a healer and wielder of powerful natural magic, you should consider choosing the druid vocation.",
		question = "So tell me: DO YOU WISH TO BECOME A SAGACIOUS DRUID? Answer with a proud {YES} if that is your choice!",
		-- ours (the doors from the west: sorcerer, paladin, knight, druid; the knight's and paladin's lines show the pattern)
		door = "Go through the first door from the right.",
		farewell = "Take the ship to reach the Mainland. Farewell, friend and good luck in all you undertake!",
		others = "{knight}, {paladin} or {sorcerer}",
	},
	[SORCERER] = {
		id = VOCATION.ID.SORCERER,
		words = { "sorcerer", "sorcerers" },
		about = {
			"Sorcerers are powerful casters of death, energy and fire magic. They can do a little ice or earth damage as well. ...",
			"Sorcerers cannot take much damage or carry many items, but they deal more damage than paladins or knights, and can target several enemies. ...",
		},
		consider = "If you wish to be a caster of fire and energy, hurling death magic at your foes, you should consider choosing the sorcerer vocation.",
		question = "So tell me: DO YOU WISH TO BECOME A POWERFUL SORCERER? Answer with a proud {YES} if that is your choice!",
		door = "Go through the first door on the left.",
		farewell = "Take the ship to reach the Mainland. Farewell, friend and good luck in all you undertake!",
		others = "{knight}, {paladin} or {druid}",
	},
}

-- OTServBR's lines for her advice ("choose"; no source has them)
local GUIDE = {
	[KNIGHT] = {
		"Then you should choose the {vocation} of a knight and become a valiant fighter with sword and shield. ...",
		"Knights are the toughest of all vocations. They can take more damage and carry more items than the other vocations, but they will deal less damage than paladins, druids or sorcerers. ...",
		"Knights can wield one- or two-handed swords, axes and clubs, and they can cast a few spells to draw a monster's attention to them. ...",
	},
	[PALADIN] = {
		"Then you should join the ranks of the paladins, noble hunters and rangers of the wild, who rely on the swiftness of movement and ranged attacks. ...",
		"Paladins are jacks of all trades. They are tougher than the magically gifted and can carry more items than druids or sorcerers, but they can take not as much damage as a knight can. ...",
		"Paladins deal more damage than knights but less than druids or sorcerers, and have the longest range in their distance attacks. ...",
		"They can also use holy magic to slay the unholy and undead in particular. ...",
	},
	[DRUID] = {
		"Then you should learn the ways of the druids, healers and powerful masters of natural magic. ...",
		"Druids can heal their friends and allies, but they can also cast powerful ice and earth magic to kill their enemies. They can do a little energy, fire or death damage as well. ...",
		"Druids cannot take much damage or carry many items, but they deal much more damage than paladins or knights. ...",
	},
	[SORCERER] = {
		"Then you should become a sorcerer, a mighty wielder of deathly energies and arcane fire. ...",
		"Sorcerers are powerful casters of magic. They use fire, energy and death magic to lay low their enemies. They can do a little ice or earth damage as well. ...",
		"Sorcerers cannot take much damage or carry many items, but they deal much more damage than paladins or knights. ...",
	},
}

local vocationRoomPositions = {
	[KNIGHT] = { x = 32068, y = 31884, z = 6 },
	[PALADIN] = { x = 32059, y = 31884, z = 6 },
	[DRUID] = { x = 32073, y = 31884, z = 6 },
	[SORCERER] = { x = 32054, y = 31884, z = 6 },
}

local function copy(list, extra)
	local out = {}
	for _, text in ipairs(list) do
		out[#out + 1] = text
	end
	if extra then
		out[#out + 1] = extra
	end
	return out
end

local function canChoose(player)
	return player:getLevel() >= 8 and player:getStorageValue(Storage.Dawnport.DoorVocation) == -1
end

-- a question counts only for the very next message
npcHandler:setCallback(CALLBACK_ON_SAY, function(npc, creature, type, message)
	local player = Player(creature)
	if player and npcHandler:checkInteraction(npc, player) then
		local topic = npcHandler:getTopic(player:getId())
		local answers = {
			[TOPIC.decide] = { "distance", "close" },
			[TOPIC.distance] = { "bow", "spear", "magic" },
			[TOPIC.magic] = { "heal", "death" },
		}
		local keep = topic >= KNIGHT and (MsgContains(message, "yes") or MsgContains(message, "no"))
		for _, word in ipairs(answers[topic] or {}) do
			keep = keep or MsgContains(message, word)
		end
		if topic ~= 0 and not keep then
			npcHandler:setTopic(player:getId(), 0)
		end
	end
	return true
end)

-- TibiaWiki "Oressa": she heals up to 65 health and removes harmful conditions (TibiaWiki BR: poison, fire, energy)
local function heal(npc, creature, player)
	local hurt = player:getHealth() < 65
	local conditions = { CONDITION_POISON, CONDITION_FIRE, CONDITION_ENERGY, CONDITION_BLEEDING }
	local cured = false
	for _, condition in ipairs(conditions) do
		if player:getCondition(condition) then
			player:removeCondition(condition)
			cured = true
		end
	end
	if hurt then
		player:addHealth(65 - player:getHealth())
	end
	if hurt or cured then
		player:getPosition():sendMagicEffect(CONST_ME_MAGIC_RED)
		-- OTServBR's lines (no source has hers)
		npcHandler:say("You are hurt, my child. I will heal your wounds.", npc, creature)
	else
		npcHandler:say("You do not need any healing right now.", npc, creature)
	end
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local topic = npcHandler:getTopic(playerId)
	npcHandler:setTopic(playerId, 0)

	-- the answer to her question "DO YOU WISH TO BECOME ...?"
	if topic >= KNIGHT and topic <= SORCERER then
		local vocation = VOCATIONS[topic]
		if MsgContains(message, "yes") and not MsgContains(message, "no") then
			if not canChoose(player) then
				return true
			end
			player:changeVocation(vocation.id)
			player:setStorageValue(Storage.Dawnport.DoorVocation, vocation.id)
			removeMainlandSmugglingItems(player)
			if configManager.getBoolean(configKeys.TELEPORT_PLAYER_TO_VOCATION_ROOM) then
				player:teleportTo(Position(vocationRoomPositions[topic]))
				player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
			end
			npcHandler:say({
				"SO BE IT. CAST OFF YOUR TRAINING GEAR AND RISE, NOBLE " .. player:getVocation():getName():upper() .. "! ...",
				vocation.door .. " Open the chest and take the equipment inside before you leave to the north. ...",
				vocation.farewell,
			}, npc, creature)
		elseif MsgContains(message, "no") then
			-- OTServBR's line
			npcHandler:say("As you wish. If you wish to learn something about the " .. vocation.others .. " vocation, tell me.", npc, creature)
		end
		return true
	end

	-- her advice ("choose"), step by step
	if topic == TOPIC.decide and (MsgContains(message, "distance") or MsgContains(message, "close")) then
		if MsgContains(message, "close") then
			npcHandler:say(copy(GUIDE[KNIGHT], VOCATIONS[KNIGHT].question), npc, creature)
			npcHandler:setTopic(playerId, KNIGHT)
		else
			npcHandler:say("Tell me: Do you prefer to fight with {bow} and {spear}, or do you want to cast {magic}?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC.distance)
		end
		return true
	elseif topic == TOPIC.distance and (MsgContains(message, "bow") or MsgContains(message, "spear") or MsgContains(message, "magic")) then
		if MsgContains(message, "magic") then
			npcHandler:say("Tell me: Do you prefer to {heal} and cast the power of nature and ice, or do you want to rain fire and {death} on your foes?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC.magic)
		else
			npcHandler:say(copy(GUIDE[PALADIN], VOCATIONS[PALADIN].question), npc, creature)
			npcHandler:setTopic(playerId, PALADIN)
		end
		return true
	elseif topic == TOPIC.magic and (MsgContains(message, "heal") or MsgContains(message, "death")) then
		local choice = MsgContains(message, "death") and SORCERER or DRUID
		npcHandler:say(copy(GUIDE[choice], VOCATIONS[choice].question), npc, creature)
		npcHandler:setTopic(playerId, choice)
		return true
	end

	if MsgContains(message, "heal") or MsgContains(message, "healing") or MsgContains(message, "help") then
		heal(npc, creature, player)
	elseif MsgContains(message, "choose") or MsgContains(message, "choosing") then
		if canChoose(player) then
			-- OTServBR's line
			npcHandler:say("I'll help you decide. Tell me: Do you like to keep your {distance}, or do you like {close} combat?", npc, creature)
			npcHandler:setTopic(playerId, TOPIC.decide)
		else
			npcHandler:say(VOCATION_TEXT, npc, creature)
		end
	elseif MsgContains(message, "decided") and canChoose(player) then
		-- OTServBR's line
		npcHandler:say("So tell me, which {vocation} do you want to choose: {knight}, {sorcerer}, {paladin} or {druid}?", npc, creature)
	elseif MsgContains(message, "vocation") or MsgContains(message, "vocations") then
		npcHandler:say(VOCATION_TEXT, npc, creature)
	elseif MsgContains(message, "monk") or MsgContains(message, "monks") then
		-- OTServBR's line (15.00: a monk chooses the vocation on the Monk Pedestal and leaves through Ambassador Manop)
		npcHandler:say("If you are interested in becoming a monk, please speak to Ambassador Manop.", npc, creature)
	else
		for index, vocation in pairs(VOCATIONS) do
			local asked = false
			for _, word in ipairs(vocation.words) do
				asked = asked or MsgContains(message, word)
			end
			if asked then
				if canChoose(player) then
					npcHandler:say(copy(vocation.about, vocation.question), npc, creature)
					npcHandler:setTopic(playerId, index)
				else
					npcHandler:say(copy(vocation.about, vocation.consider), npc, creature)
				end
				break
			end
		end
	end
	return true
end

local function greetCallback(npc, creature)
	local player = Player(creature)
	if player:getLevel() >= 8 then
		-- a knight's log (level 8)
		npcHandler:setMessage(MESSAGE_GREET, "Welcome, young adventurer. Tell me if you need help in {choosing} your {vocation}, or if you have {decided} on the {vocation} you want to choose.")
	else
		npcHandler:setMessage(MESSAGE_GREET, "Welcome to the temple of Dawnport, child. If you need {healing}, I can help you. Ask me about a {vocation} if you need counsel.")
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye, child.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye.")

-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/dawnport.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Oressa.txt) and TibiaWiki BR "Oressa" (copies in deploy/n3/src/dawnport); healing, the vocations and the choice are the code above (P0-A2)
-- highlights of ours (D108, for the owner to confirm): choosing, dawnport, decided, garamond, heal, healer, healing, help, magic, mr morris, oressa, ser tybald, spell, vocation
keywordHandler:addKeyword({ "plunderpurse", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He underwent an astonishing change a few years ago, when he quit his old... profession." })
keywordHandler:addKeyword({ "ser tybald", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He seems to like the strange company he's in now, but he never talks about himself. He is particularly silent in my company, though very chivalrous." })
keywordHandler:addKeyword({ "coltrayne", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ah. Some wounds never {heal}. <sighs> Shipwrecked in body and mind. Nowhere to go, so he doesn't leave." })
keywordHandler:addKeyword({ "mr morris", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He broods over problems he won't share. But maybe you can {help} him with a little quest or two." })
keywordHandler:addKeyword({ "rookgaard", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I have heard of it, yes." })
keywordHandler:addKeyword({ "dawnport", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "This is a strange place. Many beings are called to it. I dreamed of it long before I came here. ...", "Something spoke to me, telling me I had to be its voice; a voice of the Oracle here for the sake of the adventurers that would come to defend Tibia against evil and need to choose their destiny." } })
keywordHandler:addKeyword({ "garamond", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He was known far and wide as a very able {spell} teacher, but some day he {decided} not to lead a quiet life anymore." })
keywordHandler:addKeyword({ "richard", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Found a new way of living and took to it like a fish to water." })
keywordHandler:addKeyword({ "menesto", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He is injured? Then I should see to his wounds. I will pack some Dawnfire herbs and be off presently. Thank you." })
keywordHandler:addKeyword({ "healer", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "If you are hurt my child, I will {heal} your wounds." })
keywordHandler:addKeyword({ "morris", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He broods over problems he won't share. But maybe you can {help} him with a little quest or two." })
keywordHandler:addKeyword({ "hamish", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He lives only for his experiments and potions." })
keywordHandler:addKeyword({ "oressa", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes, that is my name. Please tell me if you need {healing} or {help} in {choosing} a {vocation}." })
keywordHandler:addKeyword({ "spells", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Spells are {magic} cast. Each {vocation} has their own unique spells to boost their attack or increase their defense. Sorcerers and druids have more spells at the ready than paladins or knights. ...", "You can learn spells at a spell teacher. Normally, you have to buy your spells at a teacher on the mainland. ...", "Here on {Dawnport}, you can try out some spells for free - you only need the required vocation and the minimum level for the spell of your choice. Talk to {Garamond} for sorcerer and druid spells, and to {Ser Tybald} for knight and paladin spells. ...", "Once you choose your definite vocation, you will forget these tryout spells. In order to really learn a spell, you will have to visit a spell teacher of your vocation in one of the major cities on the mainland." } })
keywordHandler:addKeyword({ "tybald", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He seems to like the strange company he's in now, but he never talks about himself. He is particularly silent in my company, though very chivalrous." })
keywordHandler:addKeyword({ "portal", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Yes, you said you came through it? It sounds so strange when you talk about your world, almost as if you told a dream." })
keywordHandler:addKeyword({ "doors", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Behind each of those doors, the equipment and skills of one {vocation} lies - sorcerer, paladin, knight or druid. ...", "When you have reached level 8, you can choose your definite vocation. You have to talk to me to receive it, and then you may open one of the doors, take up your vocation's gear, and leave the island. But be aware: ...", "Once you have chosen your vocation and stepped through a door, you cannot go back or choose a different vocation. So choose well!" } })
keywordHandler:addKeyword({ "inigo", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "He has seen much, and likes to {help} the younger ones. If you have questions about what to do, or whom to ask for anything, go to Inigo." })
keywordHandler:addKeyword({ "spell", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Spells are {magic} cast. Each {vocation} has their own unique spells to boost their attack or increase their defense. Sorcerers and druids have more spells at the ready than paladins or knights. ...", "You can learn spells at a spell teacher. Normally, you have to buy your spells at a teacher on the mainland. ...", "Here on {Dawnport}, you can try out some spells for free - you only need the required vocation and the minimum level for the spell of your choice. Talk to {Garamond} for sorcerer and druid spells, and to {Ser Tybald} for knight and paladin spells. ...", "Once you choose your definite vocation, you will forget these tryout spells. In order to really learn a spell, you will have to visit a spell teacher of your vocation in one of the major cities on the mainland." } })
keywordHandler:addKeyword({ "name", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I am {Oressa} Fourwinds, the {healer}." })
keywordHandler:addKeyword({ "door", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = { "Behind each of those doors, the equipment and skills of one {vocation} lies - sorcerer, paladin, knight or druid. ...", "When you have reached level 8, you can choose your definite vocation. You have to talk to me to receive it, and then you may open one of the doors, take up your vocation's gear, and leave the island. But be aware: ...", "Once you have chosen your vocation and stepped through a door, you cannot go back or choose a different vocation. So choose well!" } })
keywordHandler:addKeyword({ "job", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I can {heal} you if you are hurt. I can also {help} you choose your {vocation}." })
keywordHandler:addKeyword({ "key", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "I believe it has been lost. You should ask {Mr Morris} or some of the others about it." })
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye, child.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
