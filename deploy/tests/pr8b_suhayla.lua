-- The Phase Regalia: Suhayla's "regalia" (deploy/quests/phase-regalia.md 10.1; test pr8b_suhayla of 13, with pr8_drop):
-- she tells the player's chance in plain numbers through her real dialogue: 0.2% (0.4% under the full moon, up to 3%)
-- for a character that never fought Antirra, 1.2% after 100 fights without a piece, and her other line once the chance
-- cannot rise any more (3%, 6%). The bot's counter is put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 40 pr8b_suhayla).
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local PR = PhaseRegalia

local before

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

return function(t)
	QW.run(t, {
		npcs = { Suhayla = Almanac.POS.suhayla },
		setup = function(t, bot)
			before = bot:kv():scoped(PR.KV_SCOPE):get("fights") or false
		end,
		finish = function(t, bot)
			local kv = bot:kv():scoped(PR.KV_SCOPE)
			if before == false then
				kv:remove("fights")
			else
				kv:set("fights", before)
			end
			t.check((kv:get("fights") or false) == before, "the bot's counter as before")
		end,
		steps = {
			fights(nil),
			{ npc = "Suhayla", say = "hi" }, -- her greeting (not checked here: al2_reading)
			{ npc = "Suhayla", say = "regalia", expect = string.format(PR.MSG.SUHAYLA, "0.2%", "0.4%", "3%") },
			fights(100),
			{ npc = "Suhayla", say = "regalia", expect = string.format(PR.MSG.SUHAYLA, "1.2%", "2.4%", "3%") },
			fights(280),
			{ npc = "Suhayla", say = "regalia", expect = string.format(PR.MSG.SUHAYLA_CAP, "3%", "6%") },
			{ npc = "Suhayla", say = "bye" },
		},
	})
end
