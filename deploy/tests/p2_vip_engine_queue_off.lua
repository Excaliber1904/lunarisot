-- p2_vip_engine_queue.ps1, after its second restart with config.lua put back: no player limit again
return function(t)
	local maxPlayers = configManager.getNumber(configKeys.MAX_PLAYERS)
	t.check(maxPlayers == 0, "maxPlayers = " .. maxPlayers .. " again (no limit)")
	t.done()
end
