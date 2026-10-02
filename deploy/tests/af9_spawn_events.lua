-- An Ancient Feud's kill counter on the werehyaenas that spawned when the server started (af5_kills only kills creatures
-- made during the test): ancient_feud_events.lua registers the death event on the two creature types in a startup
-- GlobalEvent; Canary attaches it to the creatures already in the world only outside GAME_STATE_STARTUP, and startup
-- GlobalEvents run in GAME_STATE_INIT, after the spawns. Every werehyaena and werehyaena shaman in the Hyaena Lairs
-- must carry it. Run right after a restart. Needs no bot (run.ps1 -Restart -Seconds 20 af9_spawn_events).
return function(t)
	local AF = AncientFeud
	local lairs = Position(33175, 32460, 11) -- floors 9 to 13 around the lairs
	local found, missing = {}, {}
	for _, creature in ipairs(Game.getSpectators(lairs, true, false, 90, 90, 110, 110)) do
		local monster = creature:getMonster()
		local name = monster and monster:getName():lower()
		if name and table.contains(AF.KILL_CREATURES, name) and not monster:getMaster() then
			found[name] = (found[name] or 0) + 1
			if not table.contains(monster:getEvents(CREATURE_EVENT_DEATH), "AncientFeudWerehyaenaDeath") then
				missing[#missing + 1] = string.format("%s at %d,%d,%d", name, monster:getPosition().x, monster:getPosition().y, monster:getPosition().z)
			end
		end
	end
	local werehyaenas, shamans = found["werehyaena"] or 0, found["werehyaena shaman"] or 0
	t.check(werehyaenas > 0 and shamans > 0, string.format("the lairs' creatures: %d werehyaenas, %d werehyaena shamans", werehyaenas, shamans))
	t.check(#missing == 0, #missing == 0 and "every one carries the kill counter's death event" or ("without the death event: " .. table.concat(missing, "; ")))
	t.done()
end
