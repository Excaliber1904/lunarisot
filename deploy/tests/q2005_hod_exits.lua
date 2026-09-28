-- Q2-005: Heart of Destruction boss levers send players to a walkable exit (Eradicator's was inside rock on floor 11).
local DIR = "data-otservbr-global/scripts/quests/heart_of_destruction/"

return function(t)
	local realBossLever = BossLever
	for _, file in ipairs({ "actions_anomaly.lua", "actions_eradicator.lua", "actions_foreshock.lua", "actions_outburst.lua", "actions_rupture.lua" }) do
		local config
		BossLever = function(c)
			config = c
			return { position = function() end, register = function() end }
		end
		local ok, err = pcall(dofile, DIR .. file)
		BossLever = realBossLever
		if t.check(ok and config and config.exit, file .. ": loaded " .. (ok and "" or tostring(err))) then
			local e = config.exit
			local tile = Tile(e)
			t.check(tile ~= nil and tile:getGround() ~= nil and tile:isWalkable(), string.format("%s: exit %d,%d,%d is walkable", file, e.x, e.y, e.z))
		end
	end
	t.done()
end
