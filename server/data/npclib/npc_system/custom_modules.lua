-- Custom modules used by the NPC system
function registerHealKeyword(keywordHandler, npcHandler, text, condition, effect, minimumHealth)
	keywordHandler:addKeyword({ "heal" }, StdModule.say, { npcHandler = npcHandler, text = text }, function(player)
		return player:getCondition(condition) ~= nil
	end, function(player)
		if minimumHealth then
			local health = player:getHealth()
			if health < minimumHealth then
				player:addHealth(minimumHealth - health)
			end
		end

		player:removeCondition(condition)
		player:getPosition():sendMagicEffect(effect)
	end)
end

local travelDiscounts = {
	["postman"] = { price = 10, storage = Storage.Quest.U7_24.ThePostmanMissions.Rank, value = 3 },
	-- the Farmine steamship (Brodrosch, Gurbasch) after mission 2 of The New Frontier (the key was missing)
	["new frontier"] = { price = 50, storage = Storage.Quest.U8_54.TheNewFrontier.Mission02[1], value = 4 },
}

function StdModule.travelDiscount(npc, player, discounts)
	local discountPrice = 0
	local discount = 0
	if type(discounts) == "string" then
		discount = travelDiscounts[discounts]
		if discount and player:getStorageValue(discount.storage) >= discount.value then
			return discount.price
		end
	else
		for i = 1, #discounts do
			discount = travelDiscounts[discounts[i]]
			if discount and player:getStorageValue(discount.storage) >= discount.value then
				discountPrice = discountPrice + discount.price
			end
		end
	end

	return discountPrice
end

function StdModule.kick(npc, player, message, keywords, parameters, node)
	local npcHandler = parameters.npcHandler
	if npcHandler == nil then
		logger.error("StdModule.travel called without any npcHandler instance.")
	end

	if not npcHandler:checkInteraction(npc, player) then
		return false
	end

	npcHandler:removeInteraction(npc, player)
	npcHandler:say(parameters.text or "Off with you!", npc, player)

	local destination = parameters.destination
	if type(destination) == "table" then
		destination = destination[math.random(#destination)]
	end

	Player(player):teleportTo(destination, true)

	npcHandler:resetNpc(npc, player)
	return true
end

local GreetModule = {}
function GreetModule.greet(npc, player, message, keywords, parameters)
	if not parameters.npcHandler:isInRange(npc, player) then
		return true
	end

	if parameters.npcHandler:checkInteraction(npc, player) then
		NpcDialog.add(player, npc:getId())
		NpcDialog.sendWindow(player)
		return true
	end

	local parseInfo = { [TAG_PLAYERNAME] = Player(player):getName() }
	parameters.npcHandler:say(parameters.npcHandler:parseMessage(parameters.text, parseInfo), npc, player)
	parameters.npcHandler:setInteraction(npc, player)
	NpcDialog.add(player, npc:getId())
	NpcDialog.sendWindow(player)
	return true
end

function GreetModule.farewell(npc, player, message, keywords, parameters)
	if not parameters.npcHandler:checkInteraction(npc, player) then
		return false
	end

	local parseInfo = { [TAG_PLAYERNAME] = Player(player):getName() }
	parameters.npcHandler:say(parameters.npcHandler:parseMessage(parameters.text, parseInfo), npc, player)
	parameters.npcHandler:resetNpc(npc, player)
	-- (LunarisOT, chat G, G3: removeInteraction takes the NPC out of the dialog window's list)
	parameters.npcHandler:removeInteraction(npc, player)
	return true
end

-- The keyword matcher of the greet, farewell and spell keywords below. It was never defined (nil), so these keywords
-- matched as substrings: "hi" matched "hint", "shield" and "fishing", and a Rookgaard NPC already talking to the
-- player swallowed those words. Every keyword must appear as a whole word.
function FocusModule.messageMatcherDefault(keywords, message)
	for _, word in ipairs(keywords) do
		if type(word) == "string" and not MsgContains(message, word) then
			return false
		end
	end
	return true
end
-- Adds a keyword which acts as a greeting word
function KeywordHandler:addGreetKeyword(keys, parameters, condition, action)
	local localKeys = keys
	localKeys.callback = FocusModule.messageMatcherDefault
	return self:addKeyword(localKeys, GreetModule.greet, parameters, condition, action)
end

-- TibiaOT: greeting the king and the queen (TibiaWiki). King Tibianus answers "hail king", "hail to the beloved king",
-- "salutations king" and "hello king"; Queen Eloise "hail (the) queen" and "salutations queen". A plain "hi" or
-- "hello" is ignored by them, and their guards scold it ("MIND YOUR MANNERS COMMONER!"). Whole words only.
RoyalGreeting = {}

function RoyalGreeting.isGreeting(message, title)
	if not MsgContains(message, title) then
		return false
	end
	-- "hello king" / "hello emperor" too (CipSoft transcripts: the royal and the emperor's guards)
	return MsgContains(message, "hail") or MsgContains(message, "salutations") or ((title == "king" or title == "emperor") and MsgContains(message, "hello"))
end

function RoyalGreeting.isRude(message, title)
	return (MsgContains(message, "hi") or MsgContains(message, "hello")) and not RoyalGreeting.isGreeting(message, title)
end

-- a greeting keyword for the ruler (or a guard answering the ruler's greeting)
function KeywordHandler:addRoyalGreetKeyword(title, parameters)
	local keys = {
		callback = function(_, message)
			return RoyalGreeting.isGreeting(message, title)
		end,
	}
	return self:addKeyword(keys, GreetModule.greet, parameters)
end

-- a guard's answer to a plain "hi"/"hello" near the ruler (while the player is not talking to the guard)
function KeywordHandler:addRoyalRudeKeyword(title, text, npcHandler)
	local keys = {
		callback = function(_, message)
			return RoyalGreeting.isRude(message, title)
		end,
	}
	return self:addKeyword(keys, StdModule.say, { npcHandler = npcHandler, onlyFocus = false, onlyUnfocus = true, text = text })
end

-- TibiaOT: the ruler's bodyguards punish swearing (TibiaWiki: Stutch, Harsky, Barbara, Fenbala). A player who swears
-- while talking to the king or queen (the guards answer the royal greeting too, so they are in the conversation) hears
-- "Take this!" from each guard, loses every harmful condition and is left with 1 hit point. The guards used to react
-- only when the whole message was exactly one of the words in lower case, so "fuck you" or "Idiot!" did nothing.
-- Words as in the CipSoft transcripts: fuck, idiot, ass, (slur), tyrant, stupid, shit, lunatic. A word counts when it
-- starts with one of them ("fucking", "idiots"); "ass" and the slur only as whole words ("assist" is fine).
RoyalGuard = {
	swearPrefixes = { "fuck", "idiot", "asshole", "stupid", "tyrant", "shit", "lunatic", "faggot" },
	swearWords = { ["ass"] = true, ["fag"] = true, ["fags"] = true },
	harmfulConditions = {
		CONDITION_POISON, CONDITION_FIRE, CONDITION_ENERGY, CONDITION_BLEEDING, CONDITION_DROWN, CONDITION_FREEZING,
		CONDITION_DAZZLED, CONDITION_CURSED, CONDITION_PARALYZE, CONDITION_DRUNK,
	},
}

function RoyalGuard.isSwearing(message)
	for word in message:lower():gmatch("%a+") do
		if RoyalGuard.swearWords[word] then
			return true
		end
		for _, prefix in ipairs(RoyalGuard.swearPrefixes) do
			if word:sub(1, #prefix) == prefix then
				return true
			end
		end
	end
	return false
end

function RoyalGuard.punish(npc, player, npcHandler)
	for _, conditionType in ipairs(RoyalGuard.harmfulConditions) do
		player:removeCondition(conditionType)
	end
	local health = player:getHealth()
	if health > 1 then
		player:addHealth(1 - health)
	end
	npcHandler:say("Take this!", npc, player)
	player:getPosition():sendMagicEffect(CONST_ME_EXPLOSIONAREA)
	npc:getPosition():sendMagicEffect(CONST_ME_YELLOW_RINGS)
end

-- The guard listens before its keywords (CALLBACK_ON_SAY), so it hears a player talking to the ruler both in the NPC
-- channel and in Default chat (keywords skip Default chat while the player is in the conversation).
-- scoldText: only that line, no punishment (Emperor Kruzak's guards: "How dare you!", no effect recorded)
function RoyalGuard.listen(npcHandler, scoldText)
	npcHandler:setCallback(CALLBACK_ON_SAY, function(npc, creature, msgtype, message)
		local player = Player(creature)
		if player and type(message) == "string" and npcHandler:checkInteraction(npc, creature) and npcHandler:isInRange(npc, creature) and RoyalGuard.isSwearing(message) then
			if scoldText then
				npcHandler:say(scoldText, npc, player)
				return false
			end
			RoyalGuard.punish(npc, player, npcHandler)
			return false
		end
		return true
	end)
end

-- TibiaOT (N3): an NPC too busy to talk (CipSoft transcripts: the Towncryer "Sorry, I'm busy!", Lungelen "Please don't
-- disturb me..."). A greeting gets that one line and no conversation starts, so "bye" or anything else gets no answer.
-- Use it with npcHandler:addModule(FocusModule:new(), npcConfig.name, false, false, false) (no greeting of its own).
function KeywordHandler:addBusyGreetKeyword(text, npcHandler)
	local keys = {
		callback = function(_, message)
			return FocusModule.messageMatcher(FOCUS_GREETWORDS, message)
		end,
	}
	return self:addKeyword(keys, StdModule.say, { npcHandler = npcHandler, onlyFocus = false, onlyUnfocus = true, text = text })
end

-- TibiaOT (N3): an NPC that answers anything said after its greeting with one line and ends the talk (CipSoft
-- transcripts: the Venore workers, "Whatever you say, pal. 'Scuse me now, got work to do."). Use it with
-- npcHandler:addModule(FocusModule:new(), npcConfig.name, true, false, false) (no farewell word: "bye" gets this line).
function NpcHandler:setAnyMessageAnswer(text)
	self:setCallback(CALLBACK_MESSAGE_DEFAULT, function(npc, creature, msgtype, message)
		if not self:checkInteraction(npc, creature) then
			return false
		end
		self:say(text, npc, creature)
		self:resetNpc(npc, creature)
		self:removeInteraction(npc, creature)
		return true
	end)
end

-- TibiaOT (N3): an NPC's answer to a word it knows nothing about (CipSoft transcripts: the Liberty Bay harvesters,
-- "Please, I really gotta work and don't have time for smalltalk."); the talk goes on.
function NpcHandler:setDefaultAnswer(text)
	self:setCallback(CALLBACK_MESSAGE_DEFAULT, function(npc, creature, msgtype, message)
		if not self:checkInteraction(npc, creature) then
			return false
		end
		self:say(text, npc, creature)
		return true
	end)
end

-- TibiaOT (N3; pre-phase finding; A2): a town guard punishes swearing said to it in a conversation (CipSoft transcripts:
-- "Take this!", and the talk goes on: the next word, "bye" too, is answered as usual). The words are the royal guards'
-- (RoyalGuard.isSwearing: whole words and word starts, any case, also in Default chat). TibiaWiki "Burning": insulting a
-- guard NPC burns you; condition = that burn (default 10 damage a second, 10 times; TownGuard.burn(n) for a recorded
-- length), false = only the line (an NPC whose punishment no transcript records). Before, each guard file reacted only
-- to a message that was exactly one lower-case word.
TownGuard = {}

function TownGuard.burn(rounds)
	local condition = Condition(CONDITION_FIRE)
	condition:setParameter(CONDITION_PARAM_DELAYED, 1)
	condition:addDamage(rounds or 10, 1000, -10)
	return condition
end

function TownGuard.listen(npcHandler, condition)
	if condition == nil then
		condition = TownGuard.burn(10)
	end
	npcHandler:setCallback(CALLBACK_ON_SAY, function(npc, creature, msgtype, message)
		local player = Player(creature)
		if player and type(message) == "string" and npcHandler:checkInteraction(npc, creature) and npcHandler:isInRange(npc, creature) and RoyalGuard.isSwearing(message) then
			npcHandler:say("Take this!", npc, creature)
			if condition then
				player:getPosition():sendMagicEffect(CONST_ME_EXPLOSIONAREA)
				player:addCondition(condition)
			end
			return false
		end
		return true
	end)
end

-- Function adapted to be able to create a single call to the NPC and per function
function KeywordHandler:addCustomGreetKeyword(keys, callbackFunction, parameters, condition, action)
	local localKeys = keys
	localKeys.callback = FocusModule.messageMatcherDefault
	return self:addKeyword(localKeys, callbackFunction, parameters, condition, action)
end

-- Adds a keyword which acts as a farewell word
function KeywordHandler:addFarewellKeyword(keys, parameters, condition, action)
	local localKeys = keys
	localKeys.callback = FocusModule.messageMatcherDefault
	return self:addKeyword(localKeys, GreetModule.farewell, parameters, condition, action)
end

-- TibiaOT (owner, 2026-10-01): toggleLearnSpells = false, so nobody has to buy spells. Every spell of a vocation can be
-- cast from its level on; quest and Wheel of Destiny spells (needLearn) are still earned. Teachers explain this
-- instead of taking gold for nothing (with the switch off the engine never looks at the learned list).
SpellTeaching = {}

function SpellTeaching.isAutomatic()
	return not configManager.getBoolean(configKeys.LEARN_SPELLS)
end

-- the teacher's answer about a spell; false = the spell is still taught the normal way (needLearn, unknown spell)
function SpellTeaching.answer(npc, player, npcHandler, spellName)
	local spell = Spell(spellName)
	player = Player(player)
	if not spell or not player or spell:needLearn() then
		return false
	end
	local name = spell:name()
	local vocationName = player:getVocation():getName():lower()
	local forVocation = false
	for _, entry in pairs(spell:vocation() or {}) do
		if type(entry) == "string" and entry:lower() == vocationName then
			forVocation = true
			break
		end
	end
	if not forVocation then
		npcHandler:say(string.format("'%s' is not a spell for your vocation.", name), npc, player)
	elseif player:getLevel() >= spell:level() then
		npcHandler:say(string.format("You already know '%s'. Every spell of your vocation is yours once you reach its level, no teacher needed.", name), npc, player)
	else
		npcHandler:say(string.format("You will know '%s' at level %d, all by yourself. Nobody has to buy spells here.", name, spell:level()), npc, player)
	end
	return true
end

-- a teacher's price list by level, without the prices: "For level 8 I have {Light} for free and {Find Person} for 80
-- gold." becomes "At level 8: {Light} and {Find Person}. Every spell of your vocation is yours once you reach its level,
-- no teacher needed." Any other text comes back unchanged (also a text of several messages, a table).
function SpellTeaching.levelList(text)
	if type(text) ~= "string" then
		return text
	end
	local level, list = text:match("^For level (%d+) I have (.+)$")
	if not level then
		level, list = text:match("^For level (%d+) I can teach you (.+)$")
	end
	if not level then
		return text
	end
	list = list:gsub(" for free", ""):gsub(" for [%d,]+ gold", "")
	return string.format("At level %s: %s Every spell of your vocation is yours once you reach its level, no teacher needed.", level, list)
end

-- Adds a keyword which acts as a spell word
function KeywordHandler:addSpellKeyword(keys, parameters)
	local localKeys = keys
	localKeys.callback = FocusModule.messageMatcherDefault

	local npcHandler, spellName, price, vocationId = parameters.npcHandler, parameters.spellName, parameters.price, parameters.vocation

	-- no offer to sell while spells come with the level (SpellTeaching): the answer says so and the talk moves on
	local function offer(npc, player, message, keywords, params, node)
		if SpellTeaching.isAutomatic() and npcHandler:checkInteraction(npc, player) and SpellTeaching.answer(npc, Player(player), npcHandler, spellName) then
			npcHandler:resetNpc(npc, player)
			return true
		end
		return StdModule.say(npc, player, message, keywords, params, node)
	end

	local spellKeyword = self:addKeyword(localKeys, offer, {
		npcHandler = npcHandler,
		text = string.format("Do you want to learn the spell '%s' for %s?\z ", spellName, price > 0 and price .. " gold" or "free"),
	}, function(player)
		-- This will register for all client id vocations
		local vocationClientId = player:getVocation():getBaseId()
		if type(vocationId) == "table" then
			return table.contains(vocationId, vocationClientId)
		else
			return vocationId == vocationClientId
		end
	end)

	spellKeyword:addChildKeyword({ "yes" }, StdModule.learnSpell, {
		npcHandler = npcHandler,
		spellName = spellName,
		level = parameters.level,
		price = price,
	})
	spellKeyword:addChildKeyword({ "no" }, StdModule.say, {
		npcHandler = npcHandler,
		text = "Maybe next time.",
		reset = true,
	})
end

local hints = {
	[-1] = "If you don't know the meaning of an icon on the right side, move the mouse cursor on it and wait a moment.",
	[0] = "Send private messages to other players by right-clicking on the player or the player's name and \z
               select 'Message to ....'. You can also open a 'private message channel' \z
               and type in the name of the player.",
	[1] = "Use the shortcuts 'SHIFT' to look, 'CTRL' for use and 'ALT' \z
               for attack when clicking on an object or player.",
	[2] = "If you already know where you want to go, click on the automap and your character will walk there \z
               automatically if the location is reachable and not too far away.",
	[3] = "To open or close skills, battle or VIP list, click on the corresponding button to the right.",
	[4] = "'Capacity' restricts the amount of things you can carry with you. It raises with each level.",
	[5] = "Always have a look on your health bar. If you see that you do not regenerate \z
               health points anymore, eat something.",
	[6] = "Always eat as much food as possible. This way, you'll regenerate health points for a longer period of time.",
	[7] = "After you have killed a monster, you have 10 seconds in which the corpse \z
                is not movable and no one else but you can loot it.",
	[8] = "Be careful when you approach three or more monsters because you only can block the attacks of two. \z
                In such a situation even a few rats can do severe damage or even kill you.",
	[9] = "There are many ways to gather food. Many creatures drop food but you can also pick blueberries or bake \z
                your own bread. If you have a fishing rod and worms in your inventory, you can also try to catch a fish.",
	[10] = {
		"Baking bread is rather complex. First of all you need a scythe to harvest wheat. \z
                    Then you use the wheat with a millstone to get flour. ...",
		"This can be be used on water to get dough, which can be used on an oven to bake bread. \z
                    Use milk instead of water to get cake dough.",
	},
	[11] = "Dying hurts! Better run away than risk your life. \z
                You are going to lose experience and skill points when you die.",
	[12] = "When you switch to 'Offensive Fighting', you deal out more damage but you also get hurt more easily.",
	[13] = "When you are on low health and need to run away from a monster, switch to \z
                'Defensive Fighting' and the monster will hit you less severely.",
	[14] = "Many creatures try to run away from you. Select 'Chase Opponent' to follow them.",
	[15] = "The deeper you enter a dungeon, the more dangerous it will be. \z
                Approach every dungeon with utmost care or an unexpected creature might kill you. \z
	            This will result in losing experience and skill points.",
	[16] = "Due to the perspective, some objects in Tibia are not located at the spot they seem to \z
                appear (ladders, windows, lamps). Try clicking on the floor tile the object would lie on.",
	[17] = "If you want to trade an item with another player, right-click on the item and select 'Trade with ...', \z
                then click on the player with whom you want to trade.",
	[18] = "Stairs, ladders and dungeon entrances are marked as yellow dots on the automap.",
	[19] = "You can get food by killing animals or monsters. You can also pick blueberries or bake your own bread. \z
                If you are too lazy or own too much money, you can also buy food.",
	[20] = "Quest containers can be recognised easily. \z
                They don't open up regularly but display a message 'You have found ....'. \z
                They can only be opened once.",
	[21] = "Better run away than risk to die. You'll lose experience and skill points each time you die.",
	[22] = "You can form a party by right-clicking on a player and selecting 'Invite to Party'. \z
                The party leader can also enable 'Shared Experience' by right-clicking on him- or herself.",
	[23] = "You can assign spells, the use of items, or random text to 'hotkeys'. You find them under 'Options'.",
	[24] = "You can also follow other players. Just right-click on the player and select 'Follow'.",
	[25] = "You can found a party with your friends by right-clicking on a player and selecting 'Invite to Party'. \z
                If you are invited to a party, right-click on yourself and select 'Join Party'.",
	[26] = "Only found parties with people you trust. You can attack people in your party without getting a skull. \z
                This is helpful for training your skills, but can be abused to kill people without \z
                having to fear negative consequences.",
	[27] = "The leader of a party has the option to distribute gathered experience among all players in the party. \z
                If you are the leader, right-click on yourself and select 'Enable Shared Experience'.",
	[28] = "There is nothing more I can tell you. If you are still in need of some {hints}, I can repeat them for you.",
}

function StdModule.rookgaardHints(npc, player, message, keywords, parameters, node)
	local npcHandler = parameters.npcHandler
	if npcHandler == nil then
		error("StdModule.say called without any npcHandler instance.")
	end

	if not npcHandler:checkInteraction(npc, player) or not IsRunningGlobalDatapack() then
		return false
	end

	local hintId = player:getStorageValue(Storage.RookgaardHints)
	npcHandler:say(hints[hintId], npc, player)
	if hintId >= #hints then
		player:setStorageValue(Storage.RookgaardHints, -1)
	else
		player:setStorageValue(Storage.RookgaardHints, hintId + 1)
	end
	return true
end
