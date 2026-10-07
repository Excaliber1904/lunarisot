-- The Phase Regalia: the cost on the server (deploy/quests/phase-regalia.md 9, 14; test pr10_load of 13), part 1: the
-- hooks timed per call with real game objects (Bot Tester 1 as a wearer of every perk of each vocation, a demon as the
-- creature), and the server's cost for 100 wearers in a fight worked out from it: each wearer dealing 2 hits a second
-- and taking 3. Also a player without a piece (the cost for everyone else). Part 2, 100 real bots wearing pieces with
-- the server's tick times measured, waits for the owner (100 bot characters, the side-project engine paused): the
-- tracker's row. Needs 1 bot (run.ps1 -Bots 1 -Seconds 30 pr10_load).
local PRT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/pr_lib.lua")
local PR = PhaseRegalia

-- per hook and vocation: os.clock moves in 1 ms steps on Windows, so each loop must last well over 1 ms (a player
-- without a piece: about 4 ms); the whole timing holds the server for about half a second
local CALLS = 20000
-- the perks a wearer of each vocation's four pieces has
local SETS = {
	knight = { "moonfall", "lastLight", "moonward", "moonsRhythm" },
	paladin = { "risingFocus", "huntersCalm", "endlessQuiver", "longLight" },
	sorcerer = { "finalDark", "starlessVeil", "deepReserve", "shadowmark" },
	druid = { "ebbTide", "recedingWounds", "lowTide", "undertow" },
	monk = { "balanceOfLight", "stillWater", "tidalStep", "twinMoons" },
}

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local r = PRT.begin(bot)
	PRT.recordStrikes(r)
	local target
	r.undo[#r.undo + 1] = PRT.fake(bot, "getTarget", function()
		return target
	end)
	local results = {}
	local ok, err = pcall(function()
		PRT.visit(r, bot, function(bot)
			local m = PRT.monster(r, "Demon", PRT.freeAround(bot:getPosition(), 1)[1])
			target = m
			PR.moonOverride = false
			PR.random = function()
				return 50 -- no chance perk fires (the common case)
			end
			-- everyone else: the hook's one lookup
			local hooks = t.capture("data/scripts/systems/phase_regalia.lua")
			local combat
			for _, h in ipairs(hooks) do
				if h.args[1] == "PhaseRegaliaCombat" then
					combat = h
				end
			end
			local dmg = PRT.damage(-500)
			local started = os.clock()
			for _ = 1, CALLS do
				combat.playerOnCombat(t.player, m, nil, dmg)
			end
			results.none = (os.clock() - started) * 1e6 / CALLS
			-- each vocation's wearer: hits dealt and hits taken
			for name, perks in pairs(SETS) do
				local st = PRT.state(bot, perks)
				PR.wearers[bot:getId()] = st
				started = os.clock()
				for i = 1, CALLS do
					local d = PRT.damage(-500, COMBAT_PHYSICALDAMAGE, (i % 2 == 0) and ORIGIN_MELEE or ORIGIN_SPELL)
					PR.onPlayerCombat(bot, st, m, nil, d)
				end
				local dealt = (os.clock() - started) * 1e6 / CALLS
				started = os.clock()
				for i = 1, CALLS do
					st.lowPending, st.shieldPending = true, true -- no next-tick checks queued (bot at full health)
					st.adjacentAt = -1 -- Moonward counts its neighbours every time (the worst case: hits far apart)
					PR.onHealthChange(bot, m, -300, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, (i % 4 == 0) and ORIGIN_CONDITION or ORIGIN_MELEE)
				end
				local taken = (os.clock() - started) * 1e6 / CALLS
				results[name] = { dealt = dealt, taken = taken }
			end
			PR.wearers[bot:getId()] = nil
		end)
	end)
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	else
		t.log(string.format("a player without a piece: %.2f microseconds a hit", results.none))
		local worst = 0
		for name, v in pairs(results) do
			if name ~= "none" then
				-- 100 wearers, 2 hits dealt and 3 taken a second each
				local perSecond = 100 * (2 * v.dealt + 3 * v.taken) / 1000 -- ms of Lua per second of game
				worst = math.max(worst, perSecond)
				t.log(string.format("%s: %.2f us a hit dealt, %.2f us a hit taken -> 100 such wearers in a fight: %.2f ms a second", name, v.dealt, v.taken, perSecond))
			end
		end
		t.check(results.none < 2, string.format("a player without a piece costs %.2f microseconds a hit (one table lookup)", results.none))
		t.check(worst < 10, string.format("100 wearers of the dearest set in a fight: %.2f ms of Lua a second (under 1%% of a second)", worst))
	end
	local fixed = PRT.finish(bot, r)
	t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
	t.done()
end
