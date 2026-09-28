-- MAP-010: the Undead Cavebear raid no longer replaces the Draptor raid (both used "farmine.draptor").
return function(t)
	local draptor, cavebear = Raid.registry["farmine.draptor"], Raid.registry["undead-cavebear"]
	t.check(draptor ~= nil and cavebear ~= nil and draptor ~= cavebear, "both raids are registered")
	local spawnsDraptors = false
	for _, stage in ipairs(draptor and draptor.stages or {}) do
		for _, config in ipairs(stage.spawns or stage.monsters or {}) do
			spawnsDraptors = spawnsDraptors or (config.name == "Draptor")
		end
		local info = tostring(stage.description or "")
		spawnsDraptors = spawnsDraptors or info:find("Draptor") ~= nil
	end
	t.log("draptor raid stages: " .. tostring(draptor and #draptor.stages))
	local farmine, cave = Position(33240, 31200, 7), Position(31940, 32565, 7)
	t.check(draptor and draptor:isInZone(farmine) and not draptor:isInZone(cave), "the Draptor raid's zone is Farmine only")
	t.check(cavebear and cavebear:isInZone(cave) and not cavebear:isInZone(farmine), "the Undead Cavebear raid has its own zone")
	t.done()
end
