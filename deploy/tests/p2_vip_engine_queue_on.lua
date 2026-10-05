-- p2_vip_engine_queue.ps1, after its restart with maxPlayers = 1: the setting is in, and who is online besides the god
return function(t)
	local maxPlayers = configManager.getNumber(configKeys.MAX_PLAYERS)
	local others = 0
	for _, p in ipairs(Game.getPlayers()) do
		if p:getAccountType() < ACCOUNT_TYPE_GAMEMASTER then
			others = others + 1
		end
	end
	t.check(maxPlayers == 1, "maxPlayers = " .. maxPlayers .. " for the login queue test")
	t.log(others .. " player(s) online besides staff")
	t.done()
end
