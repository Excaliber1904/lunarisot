-- Q3-012: the timed Mad Mage and Pits of Inferno boss spawns add no new boss while the one they spawned is alive.
local Q = "data-otservbr-global/scripts/quests/"

return function(t)
	for _, file in ipairs({ "their_masters_voice/globalevents_their_master_voice_mad_mage.lua", "the_pits_of_inferno_quest/globalevents_pits_of_inferno_bosses.lua" }) do
		local event = t.capture(Q .. file)[1]
		local spawned = {}
		local realCreate = Game.createMonster
		Game.createMonster = function(...)
			local m = realCreate(...)
			spawned[#spawned + 1] = m
			return m
		end
		local ok, err = pcall(function()
			event.onThink(0, 0)
			event.onThink(0, 0)
			event.onThink(0, 0)
		end)
		Game.createMonster = realCreate
		t.check(ok and #spawned == 1, string.format("%s: three runs, one boss (%d) %s", file, #spawned, ok and "" or tostring(err)))
		for _, m in ipairs(spawned) do
			m:remove()
		end
		Game.createMonster = function(...)
			local m = realCreate(...)
			spawned[#spawned + 1] = m
			return m
		end
		event.onThink(0, 0)
		Game.createMonster = realCreate
		t.check(#spawned == 2, file .. ": after the boss is gone, the next run spawns one")
		if spawned[2] then
			spawned[2]:remove()
		end
	end
	t.done()
end
