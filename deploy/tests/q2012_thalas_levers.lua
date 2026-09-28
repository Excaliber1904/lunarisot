-- Q2-012: The Ancient Tombs, Thalas: pulling all 8 levers (aid 12121) opens his teleport.
local T = Storage.Quest.U7_4.TheAncientTombs
local DIR = "data-otservbr-global/scripts/quests/the_ancient_tombs/"

return function(t)
	local positions = LeverAction[12121] and LeverAction[12121].itemPos or {}
	t.check(#positions == 8, "8 Thalas levers in the startup table (" .. #positions .. ")")
	local action = t.capture(DIR .. "actions_active_teleport_switches.lua")[1]
	local teleport = t.capture(DIR .. "movements_enter_thalas_teleport_switches_done.lua")[1]
	local saved = { t.player:getStorageValue(T.ThalasSwitchesGlobalStorage), t.player:getStorageValue(T.ThalasTreasure) }
	local home = t.player:getPosition()
	t.player:setStorageValue(T.ThalasSwitchesGlobalStorage, -1)

	local resets = {}
	local realAddEvent = addEvent
	addEvent = function(fn, delay, ...)
		local args = { ... }
		resets[#resets + 1] = function()
			fn(unpack(args))
		end
		return 0
	end
	local pulled = 0
	local ok, err = pcall(function()
		for _, p in ipairs(positions) do
			local pos = Position(p)
			local tile = Tile(pos)
			local lever = tile and (tile:getItemById(2772) or tile:getItemById(2773))
			if lever and lever:getActionId() == 12121 then
				if lever:getId() == 2773 then
					lever:transform(2772)
				end
				action.onUse(t.player, lever, pos, nil, pos, false)
				pulled = pulled + 1
			end
		end
	end)
	addEvent = realAddEvent
	t.check(ok and pulled == 8, "pulled 8 levers " .. (ok and "" or tostring(err)))
	t.check(t.player:getStorageValue(T.ThalasSwitchesGlobalStorage) == 8, "counter reaches 8 (" .. t.player:getStorageValue(T.ThalasSwitchesGlobalStorage) .. ")")

	teleport.onStepIn(t.player, nil, Position(33356, 32809, 14), home)
	t.check(t.player:getPosition() == Position(33367, 32805, 14), "Thalas' teleport lets the player through")

	for _, reset in ipairs(resets) do
		reset()
	end
	t.check(t.player:getStorageValue(T.ThalasSwitchesGlobalStorage) == 0, "20 minutes later the levers reset (counter 0)")
	t.player:setStorageValue(T.ThalasSwitchesGlobalStorage, saved[1])
	t.player:setStorageValue(T.ThalasTreasure, saved[2])
	t.after(1500, function(t)
		t.player:teleportTo(home)
		t.done()
	end)
end
