-- LunarisOT (N3, 2026-10-01): Isle of Destiny talks that depend on the player's vocation or on the question the NPC
-- asked last, as in CipSoft's transcripts (github.com/s2ward/tibia, data/npcs/text/Isle_of_Destiny): the four vocation
-- masters (a greeting by vocation; a player without a vocation gets their questions, lecture and quiz), Neill's
-- festival welcome, Tylius' and Shanoya's lessons, Willem's apple and Captain Kurt's greeting. Called from the NPC
-- files' generated N3 block (deploy/n3/isle_of_destiny.json "dialogue", tools/npc-audit/n3-apply.php).
-- LunarisOT (2026-10): the island route (Child of Destiny, deploy/quests/isle-of-destiny.md) plugs in through
-- IsleOfDestiny.route[<NPC name>] (lib/quests/child_of_destiny.lua): the festival's stages and gifts, the vocation,
-- the Weaponmaster, Kurt's passage. An NPC without a route talks exactly as N3 made it.
--
-- def.greet    the greeting by the player's vocation: none (no vocation), own (def.vocation), other, all (anyone the
--              others don't cover); a table is several messages, |VOCATION| the player's vocation. A case without a
--              line keeps the NPC's usual greeting.
-- def.start    { none = "state", all = "state" }: the question the greeting asks
-- def.states   name = { answers = { { words = { ... }, text = ..., next = "state", close = true,
--                                     item = id, without = ..., withoutNext = "state" } }, any = { text = ..., next = ... } }
--              answers count right after the NPC asked that question; any = every other word ("bye" still ends the
--              talk); no next = the questions are over; close = the NPC ends the talk; item = the player gives one of
--              these (without: the line when the player has none)
-- def.entries  { { words = { ... }, text = ..., next = ..., none = true } }: words that start the questions at any time
--              (none = only for players without a vocation; others get the NPC's usual answer to that word)
--
-- route.greet(player)       -> text, start, close: a greeting of the route's own (nil: the N3 greeting); close = the
--                              NPC says it and the talk ends
-- route.states[name]        answers tried before the N3 state of the same name (the same shape)
-- route.after[name]         function(npc, player, answer) -> next state (or nil to keep the N3 answer's): runs after an
--                              N3 answer given from that state
-- route.entries             tried before the N3 entries (the same shape)
-- answer fields the route adds: text may be a function(player); need = function(player) (the answer counts only when
-- true); action = function(npc, player) -> text, next (run when the answer is given; a returned text or next replaces
-- the answer's own, e.g. a cooldown line; a returned false says nothing); pass = true (the question is dropped and the message goes on to the NPC's
-- usual keywords: for answers no source records a line for)
IsleOfDestiny = {}
IsleOfDestiny.route = {}

local FAREWELL_WORDS = { "bye", "farewell" }

local function vocationOf(player)
	local base = player:getVocation():getBaseId()
	if base == VOCATION.BASE_ID.NONE then
		return base, ""
	end
	return base, Vocation(base):getName():lower()
end

-- |VOCATION| and |PLAYERNAME| filled in before NpcHandler:say, as StdModule.say does (the greeting is filled in by
-- NpcHandler:greet)
local function fill(text, player)
	local _, vocation = vocationOf(player)
	local function one(part)
		return (part:gsub("|VOCATION|", vocation):gsub("|PLAYERNAME|", player:getName()))
	end
	if type(text) == "table" then
		local out = {}
		for i, part in ipairs(text) do
			out[i] = one(part)
		end
		return out
	end
	return one(text)
end
IsleOfDestiny.fill = fill

local function matches(message, words)
	for _, word in ipairs(words) do
		if MsgContains(message, word) then
			return true
		end
	end
	return false
end

-- the first answer of `list` whose words match and whose need (if any) holds
local function pick(list, message, player)
	for _, a in ipairs(list or {}) do
		if matches(message, a.words) and (not a.need or a.need(player)) then
			return a
		end
	end
	return nil
end

function IsleOfDestiny.dialogue(npcHandler, def)
	local own = def.vocation and VOCATION.BASE_ID[def.vocation:upper()]
	local usualGreeting = npcHandler:getMessage(MESSAGE_GREET)
	local asked = {} -- player id -> the question the NPC asked last (a name in def.states or route.states)

	-- ends the talk once NpcHandler:greet has set it up (it did even when the greeting callback refused; since
	-- 2026-10-15, playtest chat A's A5, a refusal starts no talk, and this finds none)
	local function endAfterGreeting(npc, player)
		addEvent(function(npcId, playerId)
			local n, p = Npc(npcId), Player(playerId)
			if n and p and npcHandler:checkInteraction(n, p) then
				npcHandler:resetNpc(n, p)
				npcHandler:removeInteraction(n, p)
			end
		end, 0, npc:getId(), player:getId())
	end

	npcHandler:setCallback(CALLBACK_GREET, function(npc, creature)
		local player = Player(creature)
		if not player then
			return true
		end
		local route = IsleOfDestiny.route[npc:getName()]
		if route and route.greet then
			local text, start, close = route.greet(player)
			if text then
				if close then
					asked[player:getId()] = nil
					npcHandler:say(fill(text, player), npc, creature)
					endAfterGreeting(npc, player)
					return false
				end
				npcHandler:setMessage(MESSAGE_GREET, fill(text, player))
				asked[player:getId()] = start
				return true
			end
		end
		local base = vocationOf(player)
		local case = base == VOCATION.BASE_ID.NONE and "none" or (base == own and "own" or "other")
		local greet = def.greet and (def.greet[case] or def.greet.all)
		npcHandler:setMessage(MESSAGE_GREET, greet and fill(greet, player) or usualGreeting)
		local start = def.start and (def.start[case] or def.start.all)
		asked[player:getId()] = start
		return true
	end)

	npcHandler:setCallback(CALLBACK_ON_SAY, function(npc, creature, msgtype, message)
		local player = Player(creature)
		-- in a talk the NPC listens to its channel only (NpcHandler:onSay); so do its questions
		if not player or type(message) ~= "string" or msgtype ~= TALKTYPE_PRIVATE_PN or not npcHandler:checkInteraction(npc, creature) or not npcHandler:isInRange(npc, creature) then
			return true
		end
		local playerId = player:getId()
		if matches(message, FAREWELL_WORDS) then
			asked[playerId] = nil
			return true
		end
		local route = IsleOfDestiny.route[npc:getName()]
		local state = asked[playerId] or ""
		local answer, fromN3
		-- the question asked last: the route's answers first, then N3's (and the route's "after" hook)
		local routeQuestion = route and route.states and route.states[state]
		if routeQuestion then
			answer = pick(routeQuestion.answers, message, player) or routeQuestion.any
		end
		local question = def.states and def.states[state]
		if not answer and question then
			answer = pick(question.answers, message, player) or question.any
			fromN3 = answer ~= nil
		end
		-- then words that start something at any time: the route's, then N3's
		if not answer and route then
			answer = pick(route.entries, message, player)
		end
		if not answer then
			local base = vocationOf(player)
			for _, entry in ipairs(def.entries or {}) do
				if (not entry.none or base == VOCATION.BASE_ID.NONE) and matches(message, entry.words) then
					answer = entry
					break
				end
			end
		end
		if not answer then
			return true
		end
		if answer.pass then
			asked[playerId] = answer.next
			return true
		end
		local text, nextQuestion = answer.text, answer.next
		if type(text) == "function" then
			text = text(player)
		end
		if answer.item and not player:removeItem(answer.item, 1) then
			text, nextQuestion = answer.without, answer.withoutNext
		elseif answer.action then
			local replaceText, replaceNext = answer.action(npc, player)
			if replaceText == false then
				text = nil -- the NPC says nothing (e.g. no room for a gift: Canary's own refusal was sent)
			elseif replaceText then
				text = replaceText
			end
			nextQuestion = replaceNext or nextQuestion
		end
		if fromN3 and route and route.after and route.after[state] then
			nextQuestion = route.after[state](npc, player, answer) or nextQuestion
		end
		asked[playerId] = nextQuestion
		if text then
			npcHandler:say(fill(text, player), npc, creature)
		end
		if answer.close then
			npcHandler:resetNpc(npc, creature)
			npcHandler:removeInteraction(npc, creature)
		end
		return false
	end)
end
