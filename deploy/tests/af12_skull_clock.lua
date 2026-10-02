-- An Ancient Feud's talking skulls with the real clock (AF.isNight is NOT forced here; af2_investigation forces it).
-- A Skull talks only at Tibian night, 18:00-06:00 (TibiaWiki: real xx:45-xx:15). AF.isNight reads getWorldTime(), the
-- engine's Tibian clock: set once at startup from the real minute (minute x 24) and moved 4 Tibian minutes every 10
-- seconds after that (game.cpp, never re-synced); Game::gameIsDay counts 06:00 and 18:00 as day. Measured 2026-10-02:
-- the startup drops the real seconds (up to 1 real minute late) and the clock loses about 10 s an hour after that,
-- so the window is up to about 5 minutes late before the 06:00 restart (night run 9/9 at 08:55, day run 9/9 at 09:25). The test logs the
-- engine's time, the real time and the drift between them, then greets a skull (both moved next to Bot Tester 1 for
-- the talk and put back): at night it answers and "undead" counts, by day it stays silent. Run it twice:
--   at real xx:55-xx:05 (night)  and  at real xx:25-xx:35 (day):  run.ps1 -Bots 1 -Seconds 20 af12_skull_clock
-- Bot Tester 1's quest storages are reset before and after.
local AF = AncientFeud
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

local SKULL_SPOT = Position(33164, 32492, 11)
local UNDEAD = "Listen: The undead of Drefia are working together with the werehyaenas. I overheard a secret conversation between the werehyaena leader and a lich right here!"

local state = { night = nil, restore = function() end }

local function clockText()
	local w = getWorldTime()
	return string.format("Tibian %02d:%02d", math.floor(w / 60), w % 60)
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "a Skull", lines = {
		{ "hi", function(answers)
			if state.night then
				return #answers == 1 and answers[1] == "Greetings, traveller!", "night (" .. clockText() .. "): " .. table.concat(answers, " | ")
			end
			return #answers == 0, "day (" .. clockText() .. "): no greeting (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "undead", function(answers, bot)
			if state.night then
				return #answers == 1 and answers[1] == UNDEAD and AF.flag(bot, "Skull"), "night: the undead line, the skull counts (" .. clockText() .. ")"
			end
			return #answers == 0 and not AF.flag(bot, "Skull"), "day: no answer, nothing counted (" .. clockText() .. ")"
		end },
		{ "bye", function(answers, bot)
			state.restore()
			state.restore = function() end
			AFT.reset(bot)
			local still = AF.isNight() == state.night
			return still, string.format("%s (the skulls back in the lairs, the storages reset; still %s at the end: %s)", table.concat(answers, " | "), state.night and "night" or "day", tostring(still))
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	AFT.reset(bot)
	AF.setStage(bot, AF.STAGE.INVESTIGATE)

	-- the clocks
	local world = getWorldTime()
	local now = os.date("*t")
	local realMinutes = now.min + now.sec / 60
	local expectedWorld = math.floor(realMinutes * 24) % 1440
	local drift = ((world - expectedWorld + 720) % 1440) - 720 -- Tibian minutes, -720..719
	state.night = AF.isNight()
	local gameDay = world >= 360 and world <= 1080
	t.log(string.format("real time %02d:%02d:%02d; the engine's clock %s (getWorldTime %d); minute x 24 now would be %d: drift %+d Tibian minutes = %+.1f real seconds", now.hour, now.min, now.sec, clockText(), world, expectedWorld, drift, drift * 2.5))
	t.check(state.night == not gameDay, string.format("AncientFeud.isNight (%s) agrees with the engine's day (06:00-18:00 inclusive: %s)", tostring(state.night), tostring(gameDay)))
	local sureNight = now.min >= 50 or now.min < 10
	local sureDay = now.min >= 20 and now.min < 40
	if sureNight or sureDay then
		t.check(state.night == sureNight, string.format("real minute %d is inside the %s window (night = real xx:45-xx:15): AF.isNight = %s", now.min, sureNight and "night" or "day", tostring(state.night)))
	else
		t.log(string.format("real minute %d is near a boundary (xx:10-xx:20 or xx:40-xx:50): the window is not checked, only the skull against the clock", now.min))
	end

	local skulls = AFT.npcsNear(SKULL_SPOT, "a Skull", 2)
	local row = AFT.freeRow(bot:getPosition(), 2)
	if not t.check(#skulls == 2 and row ~= nil, string.format("both talking skulls are spawned (%d) and a free row next to the bot", #skulls)) then
		AFT.reset(bot)
		return t.done()
	end
	state.restore = AFT.moveNpcs(skulls, row)
	addEvent(function()
		state.restore()
		state.restore = function() end
	end, 15 * 1000)
	t.after(1200, dialogue)
end
