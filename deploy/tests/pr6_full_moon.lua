-- The Phase Regalia: the full moon (deploy/quests/phase-regalia.md 4.4, 7; test pr6_full_moon of 13). The calendar:
-- the moon the perks read is the Almanac's (a gamemaster's tester moon first, then the server-save days 12-14), cached
-- 10 seconds; GrimvaleMoon counts days from server save to server save. Every perk's full-moon number, from the table
-- and in play: the hits, the cuts, the strikes and the 90-second cooldowns. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 20 pr6_full_moon).
local PRT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/pr_lib.lua")
local PR = PhaseRegalia

-- the plan's section 7: perk, field, normal, full moon
local TABLE = {
	{ "moonfall", "chance", 10, 15 },
	{ "lastLight", "heal", 12, 18 },
	{ "lastLight", "cooldown", 120, 90 },
	{ "moonward", "each", 1, 1.5 },
	{ "moonward", "max", 5, 7.5 },
	{ "risingFocus", "max", 6, 9 },
	{ "huntersCalm", "cut", 30, 45 },
	{ "endlessQuiver", "chance", 10, 15 },
	{ "finalDark", "bonus", 10, 15 },
	{ "starlessVeil", "cut", 20, 30 },
	{ "starlessVeil", "cooldown", 120, 90 },
	{ "deepReserve", "refill", 10, 15 },
	{ "deepReserve", "cooldown", 120, 90 },
	{ "ebbTide", "bonus", 10, 15 },
	{ "recedingWounds", "cut", 30, 45 },
	{ "lowTide", "cooldown", 120, 90 },
	{ "balanceOfLight", "bonus", 8, 12 },
	{ "stillWater", "cut", 5, 7.5 },
	{ "tidalStep", "bonus", 12, 18 },
	{ "moonsRhythm", "bonus", 20, 30 },
	{ "longLight", "bonus", 5, 7.5 },
	{ "shadowmark", "bonus", 4, 6 },
	{ "undertow", "cut", 5, 7.5 },
	{ "twinMoons", "share", 40, 60 },
}

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local r = PRT.begin(bot)
	local realAlmanacMoon = Almanac and Almanac.isFullMoon
	local strikes = PRT.recordStrikes(r)
	local target
	r.undo[#r.undo + 1] = PRT.fake(bot, "getTarget", function()
		return target
	end)
	r.undo[#r.undo + 1] = PRT.fake(bot, "getHarmony", 5)
	local ok, err = pcall(function()
		-- the calendar
		t.check(GrimvaleMoon.isFull(os.time({ year = 2026, month = 11, day = 13, hour = 12 })) and GrimvaleMoon.isFull(os.time({ year = 2026, month = 11, day = 12, hour = 7 })) and GrimvaleMoon.isFull(os.time({ year = 2026, month = 11, day = 15, hour = 5 })), "GrimvaleMoon: full on the 12th after the save, the 13th, and the 15th before the save")
		t.check(not GrimvaleMoon.isFull(os.time({ year = 2026, month = 11, day = 12, hour = 5 })) and not GrimvaleMoon.isFull(os.time({ year = 2026, month = 11, day = 15, hour = 7 })) and not GrimvaleMoon.isFull(os.time({ year = 2026, month = 11, day = 20, hour = 12 })), "GrimvaleMoon: not on the 12th before the save, the 15th after it, nor the 20th")
		Almanac.isFullMoon = function()
			return true
		end
		PR.resetMoonCache()
		t.check(PR.isFullMoon() == true, "the Almanac's moon full (a tester's moon or the date): the perks' moon is full")
		Almanac.isFullMoon = function()
			return false
		end
		t.check(PR.isFullMoon() == true, "...and kept for 10 seconds (cached)")
		PR.resetMoonCache()
		t.check(PR.isFullMoon() == false, "the Almanac's moon not full: the perks' moon is not full")
		Almanac.isFullMoon = realAlmanacMoon
		PR.resetMoonCache()

		-- every number of the table
		for _, row in ipairs(TABLE) do
			PR.moonOverride = false
			local normal = PR.value(row[1], row[2])
			PR.moonOverride = true
			local full = PR.value(row[1], row[2])
			t.check(normal == row[3] and full == row[4], string.format("%s %s: %s, under the full moon %s", row[1], row[2], tostring(normal), tostring(full)))
		end

		-- in play, under the full moon
		PR.moonOverride = true
		PRT.visit(r, bot, function(bot)
			local free = PRT.freeAround(bot:getPosition(), 6)
			local m = PRT.monster(r, "Demon", free[1])
			target = m
			local function hit(perks, value, origin, item)
				local st = PRT.state(bot, perks)
				local d = PRT.damage(value or -1000, COMBAT_PHYSICALDAMAGE, origin or ORIGIN_SPELL)
				PR.onPlayerCombat(bot, st, m, item, d)
				return d.primary.value, st
			end
			local function taken(perks, setup, origin)
				local st = PRT.state(bot, perks)
				if setup then
					setup(st)
				end
				PR.wearers[bot:getId()] = st
				return math.abs((PR.onHealthChange(bot, m, -1000, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, origin or ORIGIN_MELEE)))
			end
			PR.random = function()
				return 15
			end
			hit({ "moonfall" })
			t.check(#strikes == 1 and strikes[1].amount == 400, "Moonfall: dice 15 strikes under the full moon (400)")
			local st = PRT.state(bot, { "risingFocus" })
			local seen = {}
			for i = 1, 7 do
				local d = PRT.damage(-1000)
				PR.onPlayerCombat(bot, st, m, nil, d)
				seen[i] = d.primary.value
			end
			t.check(seen[1] == -1015 and seen[6] == -1090 and seen[7] == -1090, "Rising Focus: +1.5% a hit, at most +9% (" .. table.concat(seen, ", ") .. ")")
			m:setHealth(math.floor(m:getMaxHealth() * 0.2))
			t.check((hit({ "finalDark" })) == -1150, "Final Dark: 1,150")
			m:setHealth(m:getMaxHealth())
			t.check((hit({ "balanceOfLight" })) == -1120, "Balance of Light: 1,120")
			local _, tidal = hit({ "tidalStep" }, -1000, ORIGIN_FIST)
			local here = bot:getPosition()
			for _ = 1, 3 do
				tidal.walkPos = Position(here.x + 1, here.y, here.z) -- three squares really walked
				PR.onWalk(bot, tidal)
			end
			local d = PRT.damage(-1000, COMBAT_PHYSICALDAMAGE, ORIGIN_FIST)
			PR.onPlayerCombat(bot, tidal, m, nil, d)
			t.check(d.primary.value == -1180, "Tidal Step: 1,180")
			st = PRT.state(bot, { "moonsRhythm" })
			for _ = 1, 5 do
				d = PRT.damage(-1000, COMBAT_PHYSICALDAMAGE, ORIGIN_MELEE)
				PR.onPlayerCombat(bot, st, m, nil, d)
			end
			t.check(d.primary.value == -1300, "Moon's Rhythm: the 5th 1,300")
			st = PRT.state(bot, { "shadowmark" })
			st.marks[m:getId()] = systemTime() + 4000
			d = PRT.damage(-1000)
			PR.onPlayerCombat(bot, st, m, nil, d)
			t.check(d.primary.value == -1060, "Shadowmark: 1,060")
			st = PRT.state(bot, { "twinMoons" })
			for _ = 1, 5 do
				PR.onPlayerCombat(bot, st, m, nil, PRT.damage(-1000, COMBAT_PHYSICALDAMAGE, ORIGIN_FIST))
			end
			t.check(strikes[#strikes].amount == 600, "Twin Moons: the second strike 600")
			for i = 2, 3 do
				PRT.monster(r, "Demon", free[i])
			end
			-- every creature beside the square counts (a wild one may stand there too)
			local here, beside = bot:getPosition(), 0
			for _, c in ipairs(Game.getSpectators(here, false, false, 1, 1, 1, 1)) do
				if PR.isCreature(c) and here:getDistance(c:getPosition()) <= 1 then
					beside = beside + 1
				end
			end
			local mw = taken({ "moonward" })
			t.check(mw == 1000 - math.floor(math.min(7.5, 1.5 * beside) * 10 + 0.5), string.format("Moonward: %d beside: %d (1.5%% each, at most 7.5%%)", beside, mw))
			t.check(taken({ "huntersCalm" }, function(s)
				s.lastTaken = systemTime() - 3001
			end) == 550, "Hunter's Calm: 550")
			t.check(taken({ "starlessVeil" }, function(s)
				s.veilUntil = systemTime() + 1000
			end) == 700, "Starless Veil: 700")
			t.check(taken({ "recedingWounds" }, nil, ORIGIN_CONDITION) == 550, "Receding Wounds: 550")
			t.check(taken({ "stillWater" }, function(s)
				s.movedAt = systemTime() - 2001
			end) == 925, "Still Water: 925")
			t.check(taken({ "undertow" }, function(s)
				s.undertow[m:getId()] = systemTime() + 1000
			end) == 925, "Undertow: 925")
			st = PRT.state(bot, { "ebbTide" })
			bot:setHealth(math.floor(bot:getMaxHealth() * 0.3))
			d = PRT.damage(1000, COMBAT_HEALING, ORIGIN_SPELL)
			PR.onPlayerCombat(bot, st, bot, nil, d)
			t.check(d.primary.value == 1150, "Ebb Tide: 1,150")
			bot:addHealth(bot:getMaxHealth())
		end)
		-- the cooldowns under the full moon: 90 seconds
		PR.startCooldown(bot, "lastLight")
		local readyAt = tonumber(bot:kv():scoped(PR.KV_SCOPE):get("cd-lastLight")) or 0
		t.check(readyAt >= os.time() + 89 and readyAt <= os.time() + 91, "a last stand under the full moon: ready again in 90 seconds (" .. (readyAt - os.time()) .. ")")
	end)
	if Almanac then
		Almanac.isFullMoon = realAlmanacMoon
	end
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	end
	local fixed = PRT.finish(bot, r)
	t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
	t.check(PR.moonOverride == nil and (not Almanac or Almanac.isFullMoon == realAlmanacMoon), "after the test: the moon is the calendar's again")
	t.done()
end
