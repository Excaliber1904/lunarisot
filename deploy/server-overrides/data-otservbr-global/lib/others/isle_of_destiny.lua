-- LunarisOT (N3, 2026-10-01): Isle of Destiny talks that depend on the player's vocation or on the question the NPC
-- asked last, as in CipSoft's transcripts (github.com/s2ward/tibia, data/npcs/text/Isle_of_Destiny): the four vocation
-- masters (a greeting by vocation; a player without a vocation gets their questions, lecture and quiz), Neill's
-- festival welcome, Tylius' and Shanoya's lessons, Willem's apple and Captain Kurt's greeting. Called from the NPC
-- files' generated N3 block (deploy/n3/isle_of_destiny.json "dialogue", tools/npc-audit/n3-apply.php). The island
-- route adds the rest later (N4, deploy/LAUNCH-PLAN.md): the vocation itself (the masters' last "yes" stays
-- unanswered), the festival steps and gifts, Kurt's passage.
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
IsleOfDestiny = {}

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

local function matches(message, words)
	for _, word in ipairs(words) do
		if MsgContains(message, word) then
			return true
		end
	end
	return false
end

function IsleOfDestiny.dialogue(npcHandler, def)
	local own = def.vocation and VOCATION.BASE_ID[def.vocation:upper()]
	local usualGreeting = npcHandler:getMessage(MESSAGE_GREET)
	local asked = {} -- player id -> the question the NPC asked last (a name in def.states)

	npcHandler:setCallback(CALLBACK_GREET, function(npc, creature)
		local player = Player(creature)
		if not player then
			return true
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
		local answer
		local question = def.states and def.states[asked[playerId] or ""]
		if question then
			for _, a in ipairs(question.answers or {}) do
				if matches(message, a.words) then
					answer = a
					break
				end
			end
			answer = answer or question.any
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
		local text, nextQuestion = answer.text, answer.next
		if answer.item and not player:removeItem(answer.item, 1) then
			text, nextQuestion = answer.without, answer.withoutNext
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
