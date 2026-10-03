-- Logs out every "Bot Tester N" left in the game without a client (an interrupted run: a disconnected character stays
-- in the game until the idle kick). Logging out saves it; a bot whose client is still connected (IP not 0) is left
-- alone. After an interrupted Helper suite: run.ps1 bots_logout, then deploy\ltc\feasibility\helper-run.ps1 -RestoreOnly.
--   run.ps1 bots_logout
return function(t)
	local out, kept = 0, 0
	for i = 1, 10 do
		local bot = Player("Bot Tester " .. i)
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
	t.check(true, string.format("%d bot(s) without a client logged out, %d with a client left in the game", out, kept))
	t.done()
end
