-- Royal guards (owner, 2026-10-01): swearing while talking to King Tibianus or Queen Eloise makes their bodyguards
-- (Stutch and Harsky, Barbara and Fenbala) say "Take this!", remove harmful conditions and leave 1 hit point
-- (TibiaWiki). "Bot Tester 1" checks: nothing happens before the greeting; after it, a swear word inside a sentence,
-- in capitals, in the NPC channel and in Default chat; a harmless word that starts like one ("assist") does nothing;
-- poison is removed. Everything is put back. Needs 1 bot.
local COURTS = {
	{ ruler = "King Tibianus", title = "king", guards = { "Stutch", "Harsky" } },
	{ ruler = "Queen Eloise", title = "queen", guards = { "Barbara", "Fenbala" } },
}

-- A free square near the ruler within 3 squares of the ruler and of every guard (an NPC hears within 4: Canary's
-- npc:isInTalkRange; 3 leaves a step for the ruler, who walks until the greeting). The ruler walks up to 2 squares from
-- his spawn while his guards stand still, so a square beside the ruler alone could be 5 squares from a guard: the King's
-- guards then never heard the greeting, and the test failed inside the full NPC regression after hours of uptime
-- (finding (97), chat G, 2026-10-16).
local function besideCourt(bot, court)
	local npc = Npc(court.ruler)
	if not npc then
		return false
	end
	local p = npc:getPosition()
	local near = { npc }
	for _, name in ipairs(court.guards) do
		local guard = Npc(name)
		if not guard then
			return false
		end
		near[#near + 1] = guard
	end
	local squares = {}
	for dx = -3, 3 do
		for dy = -3, 3 do
			if dx ~= 0 or dy ~= 0 then
				squares[#squares + 1] = { dx, dy }
			end
		end
	end
	table.sort(squares, function(a, b)
		local da, db = math.max(math.abs(a[1]), math.abs(a[2])), math.max(math.abs(b[1]), math.abs(b[2]))
		if da ~= db then
			return da < db
		end
		return a[2] * 10 + a[1] > b[2] * 10 + b[1]
	end)
	for _, d in ipairs(squares) do
		local pos = Position(p.x + d[1], p.y + d[2], p.z)
		local tile = Tile(pos)
		local inReach = true
		for _, creature in ipairs(near) do
			local c = creature:getPosition()
			if c.z ~= pos.z or math.max(math.abs(c.x - pos.x), math.abs(c.y - pos.y)) > 3 then
				inReach = false
				break
			end
		end
		if inReach and tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:getTopCreature() then
			bot:teleportTo(pos)
			return bot:getPosition() == pos
		end
	end
	return false
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local home = bot:getPosition()

	local heard = {}
	local realSay = NpcHandler.say
	NpcHandler.say = function(self, message, npc, player, ...)
		if player and Player(player) and Player(player):getId() == botId then
			heard[#heard + 1] = { npc = npc and npc:getName() or "?", text = type(message) == "table" and table.concat(message, " ") or tostring(message) }
		end
		return realSay(self, message, npc, player, ...)
	end
	local function heardFrom(name, text)
		for _, h in ipairs(heard) do
			if h.npc == name and h.text == text then
				return true
			end
		end
		return false
	end

	local steps = {}
	local function step(fn)
		steps[#steps + 1] = fn
	end
	local function say(text, channel)
		step(function(b)
			heard = {}
			b:say(text, channel or TALKTYPE_PRIVATE_PN)
		end)
	end
	local function full(b)
		b:addHealth(b:getMaxHealth())
	end

	for _, court in ipairs(COURTS) do
		step(function(b)
			t.check(besideCourt(b, court), "the bot stands near " .. court.ruler .. " and both guards")
			full(b)
		end)
		-- not talking to the ruler yet: the guards ignore it (real Tibia: they only listen to their conversation)
		say("you idiot", TALKTYPE_SAY)
		step(function(b)
			t.check(b:getHealth() == b:getMaxHealth(), court.ruler .. ": swearing before the greeting does nothing (" .. b:getHealth() .. " hp)")
		end)
		say("hail " .. court.title, TALKTYPE_SAY)
		step(function(b)
			t.check(heardFrom(court.ruler, "I greet thee, my loyal subject.") or heardFrom(court.ruler, "I greet thee, my loyal {subject}."), court.ruler .. " answers the greeting")
			for _, guard in ipairs(court.guards) do
				t.check(heardFrom(guard, "HAIL TO THE " .. court.title:upper() .. "!"), guard .. " answers the greeting")
			end
		end)
		say("I need some assistance, my " .. court.title)
		step(function(b)
			t.check(b:getHealth() == b:getMaxHealth() and not heardFrom(court.guards[1], "Take this!"), court.ruler .. ": 'assistance' is no swear word (" .. b:getHealth() .. " hp)")
			-- poisoned just before swearing (the first tick comes after 2 s, the swearing after 1.3 s)
			local poison = Condition(CONDITION_POISON)
			poison:setParameter(CONDITION_PARAM_DELAYED, true)
			poison:addDamage(20, 2000, -5)
			b:addCondition(poison)
		end)
		say("You are a TYRANT!")
		step(function(b)
			t.check(b:getHealth() == 1, court.ruler .. ": swearing in the NPC channel leaves 1 hit point (" .. b:getHealth() .. ")")
			t.check(not b:getCondition(CONDITION_POISON), court.ruler .. ": the poison is removed")
			for _, guard in ipairs(court.guards) do
				t.check(heardFrom(guard, "Take this!"), guard .. ": 'Take this!'")
			end
			full(b)
		end)
		say("fucking hell", TALKTYPE_SAY)
		step(function(b)
			t.check(b:getHealth() == 1, court.ruler .. ": swearing in Default chat during the talk counts too (" .. b:getHealth() .. ")")
			full(b)
		end)
		say("bye")
	end

	local function finish(b)
		NpcHandler.say = realSay
		if b then
			b:removeCondition(CONDITION_POISON)
			full(b)
			b:teleportTo(home)
		end
		t.done()
	end
	local i = 0
	local function nextStep()
		i = i + 1
		local b = Player(botId)
		if not b then
			t.check(false, "Bot Tester 1 stayed online")
			return finish(nil)
		end
		if i > #steps then
			return finish(b)
		end
		local ok, err = pcall(steps[i], b)
		if not ok then
			t.check(false, "step " .. i .. ": " .. tostring(err))
		end
		t.after(1300, nextStep)
	end
	nextStep()
end
