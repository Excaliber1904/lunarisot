-- The Almanac of the Dark Orders, the moon's road under load (D-AL31: "tuned so three wings at once stay light on the
-- server"): all three wings on the solution (the longest road: 44 squares, 11 straight runs) with five players each (Bot Tester 1 stands
-- in for all fifteen: every effect is sent fifteen times as it would be), 40 frames (10 seconds of light) drawn back to
-- back; the server's time per real second of light is measured with os.clock. The bot is in the gate hall (a
-- protection zone). Needs 1 bot (run.ps1 -Bots 1 -Seconds 30 al5d_road_load).
local A = Almanac

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local home = bot:getPosition()
	bot:teleportTo(A.POS.gateHallBack)
	local realPlayers = A.wingPlayers
	local saved = {}
	local ok, err = pcall(function()
		local solution = { a = "\\", b = "\\", c = "\\", d = "\\", e = "\\", f = "\\", g = "\\", h = "\\", i = "/", j = "/", k = "/", l = "/", m = "\\" }
		local trace = A.trace(solution)
		for w = 1, 3 do
			saved[w] = { team = A.wings[w].team, trace = A.wings[w].trace }
			A.wings[w].team = { [0] = true }
			A.wings[w].trace = trace
		end
		local five = { bot, bot, bot, bot, bot }
		A.wingPlayers = function()
			return five
		end
		local started = os.clock()
		for frame = 1, 40 do
			for w = 1, 3 do
				A.drawRoad(w, frame, false)
			end
		end
		local spent = (os.clock() - started) * 1000
		local perSecond = spent / 10
		t.log(string.format("road of %d squares, %d runs; 3 wings x 5 players, 40 frames: %.1f ms of server time, %.2f ms per second of light (%.3f%% of one core)", #trace.squares, #trace.runs, spent, perSecond, perSecond / 10))
		t.check(perSecond < 20, string.format("three full wings cost %.2f ms per second of light (under 2%% of one core)", perSecond))
	end)
	A.wingPlayers = realPlayers
	for w = 1, 3 do
		if saved[w] then
			A.wings[w].team, A.wings[w].trace = saved[w].team, saved[w].trace
		end
	end
	bot:teleportTo(home)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))
	t.done()
end
