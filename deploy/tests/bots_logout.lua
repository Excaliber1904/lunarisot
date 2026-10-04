-- Logs out every test character left in the game without a client ("Bot Tester N", and the wheel and forge suites'
-- "Wheel Tester" and "Forge Tester"): a disconnected character stays in the game until the idle kick. Logging out saves
-- it; one whose client is still connected (IP not 0) is left alone. After an interrupted suite: run.ps1 bots_logout, then
-- the suite's runner with -RestoreOnly (deploy\ltc\feasibility\helper-run.ps1, wheel-run.ps1 or forge-run.ps1).
--   run.ps1 bots_logout
return function(t)
	local names = { "Wheel Tester", "Forge Tester" }
	for i = 1, 10 do
		names[#names + 1] = "Bot Tester " .. i
	end
	local out, kept = 0, 0
	for _, name in ipairs(names) do
		local bot = Player(name)
		if bot then
			if bot:getIp() == 0 then
				t.log(bot:getName() .. ": no client, logged out (saved)")
				bot:remove()
				out = out + 1
			else
				kept = kept + 1
			end
		end
	end
	t.check(true, string.format("%d test character(s) without a client logged out, %d with a client left in the game", out, kept))
	t.done()
end
