-- MON-001: the full moon's final phase spawns one Feroxa, and no timer keeps adding more.
local ARENA = Position(33380, 31537, 11)

local function feroxas()
	local n = 0
	for _, creature in ipairs(Game.getSpectators(ARENA, false, false, 30, 30, 30, 30)) do
		if creature:isMonster() and creature:getName() == "Feroxa" then
			n = n + 1
		end
	end
	return n
end

return function(t)
	dofile("data-otservbr-global/lib/quests/grimvale.lua") -- the fixed lib (its globals are the same functions)
	local savedActive = Game.getStorageValue(GlobalStorage.Feroxa.Active)
	local before = feroxas()
	local scheduled = {}
	local realAddEvent = addEvent
	addEvent = function(fn, delay, ...)
		scheduled[#scheduled + 1] = { fn = fn, delay = delay, args = { ... } }
		return 0
	end
	local ok, err = pcall(function()
		Game.setStorageValue(GlobalStorage.Feroxa.Active, 2)
		grimvaleSpectators()
		local final
		for _, event in ipairs(scheduled) do
			if event.delay == 30 * 60 * 1000 then
				final = event.fn
			end
		end
		assert(final, "the final phase was not scheduled")
		scheduled = {}
		final()
	end)
	addEvent = realAddEvent
	t.check(ok, "final phase: no Lua error " .. (ok and "" or tostring(err)))
	t.check(feroxas() == before + 1, "final phase spawns one Feroxa (" .. feroxas() - before .. ")")
	t.check(#scheduled == 0, "and schedules nothing that adds more (" .. #scheduled .. " events)")

	for _, creature in ipairs(Game.getSpectators(ARENA, false, false, 30, 30, 30, 30)) do
		if creature:isMonster() and creature:getName() == "Feroxa" then
			creature:remove()
		end
	end
	Game.setStorageValue(GlobalStorage.Feroxa.Active, savedActive)
	t.done()
end
