-- The Phase Regalia: Suhayla's "regalia" (deploy/quests/phase-regalia.md 10.1; test pr8b_suhayla of 13, with pr8_drop):
-- through her real dialogue, while nothing can drop (every art round off, as the server starts: the owner's R11) she
-- says no piece has come loose yet; with the switches on (in memory only, put back) she tells the player's chance in
-- plain numbers: 0.2% (0.4% under the full moon, up to 3%) for a character that never fought Antirra, 1.2% after 100
-- fights without a piece, and her other line once the chance cannot rise any more (3%, 6%). The bot's counter is put
-- back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 45 pr8b_suhayla).
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local PR = PhaseRegalia

local before, realSwitches
local testTables = {} -- the switch tables this test made (only those are ever put back)

local function act(label, fn)
	return { act = fn, label = label, gap = 300 }
end

local function fights(n)
	return act("fights " .. tostring(n), function(t, bot)
		local kv = bot:kv():scoped(PR.KV_SCOPE)
		if n == nil then
			kv:remove("fights")
		else
			kv:set("fights", n)
		end
	end)
end

local function switches(allOn)
	return act(allOn and "every switch on (in memory)" or "every switch off (in memory)", function(t, bot)
		local list = {}
		if allOn then
			for _, name in ipairs(PR.switchNames()) do
				list[name] = { on = true, at = 0, by = "pr8b_suhayla" }
			end
		end
		testTables[list] = true
		PR.switches = list
	end)
end

return function(t)
	QW.run(t, {
		npcs = { Suhayla = Almanac.POS.suhayla },
		setup = function(t, bot)
			before = bot:kv():scoped(PR.KV_SCOPE):get("fights") or false
			realSwitches = PR.switches
			-- the real switches come back even if the bot leaves early (qw_lib then skips finish)
			addEvent(function()
				if testTables[PR.switches] then
					PR.switches = realSwitches
				end
			end, 50000)
		end,
		finish = function(t, bot)
			if testTables[PR.switches] then
				PR.switches = realSwitches
			end
			local kv = bot:kv():scoped(PR.KV_SCOPE)
			if before == false then
				kv:remove("fights")
			else
				kv:set("fights", before)
			end
			t.check((kv:get("fights") or false) == before and PR.switches == realSwitches, "the bot's counter and the real switches as before")
		end,
		steps = {
			fights(nil),
			switches(false),
			{ npc = "Suhayla", say = "hi" }, -- her greeting (not checked here: al2_reading)
			{ npc = "Suhayla", say = "regalia", expect = PR.MSG.SUHAYLA_NONE },
			switches(true),
			{ npc = "Suhayla", say = "regalia", expect = string.format(PR.MSG.SUHAYLA, "0.2%", "0.4%", "3%") },
			fights(100),
			{ npc = "Suhayla", say = "regalia", expect = string.format(PR.MSG.SUHAYLA, "1.2%", "2.4%", "3%") },
			fights(280),
			{ npc = "Suhayla", say = "regalia", expect = string.format(PR.MSG.SUHAYLA_CAP, "3%", "6%") },
			{ npc = "Suhayla", say = "bye" },
		},
	})
end
