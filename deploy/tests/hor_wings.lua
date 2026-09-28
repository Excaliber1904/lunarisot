-- Hero of Rathleton wings (follow-up to Q2-019 and MAP-001): machines keep their action id when switched off
-- (also after their own decay), and each wing's teleport starts one fight per team, with the wave counter reset.
local DIR = "data-otservbr-global/scripts/quests/hero_of_rathleton/"
local HR = GlobalStorage.HeroRathleton
local WINGS = {
	{ file = "movements_deep_terror.lua", machines = HR.FirstMachines, run = HR.DeepRunning, wave = HR.TentacleWave, room = Position(33740, 31953, 14) },
	{ file = "movements_glooth_horror.lua", machines = HR.SecondMachines, run = HR.HorrorRunning, wave = HR.DevourerWave, room = Position(33555, 31956, 15), access = Storage.HeroRathleton.AccessTeleport1 },
	{ file = "movements_professor_maxxen.lua", machines = HR.ThirdMachines, run = HR.MaxxenRunning, wave = HR.GloothWave, room = Position(33711, 32046, 15), access = Storage.HeroRathleton.AccessTeleport3 },
}

local function roomMonsters(center)
	local found = {}
	for _, creature in ipairs(Game.getSpectators(center, false, false, 13, 13, 13, 13)) do
		if creature:isMonster() then
			found[#found + 1] = creature
		end
	end
	return found
end

return function(t)
	-- why the wave reset had to move: two events with the same delay run in the order they were scheduled
	local order = {}
	addEvent(function()
		order[#order + 1] = "first"
	end, 50)
	addEvent(function()
		order[#order + 1] = "second"
	end, 50)
	t.after(500, function(t)
		t.check(order[1] == "first" and order[2] == "second", "same-delay events run in scheduling order (" .. table.concat(order, ",") .. ")")

		-- a machine keeps its action id when switched off, also after 21744 has decayed back by itself
		local machine = t.capture(DIR .. "actions_machines_professor_maxxen.lua")[1]
		local pos = Position(33607, 32031, 15)
		local saved = Game.getStorageValue(HR.ThirdMachines)
		for _, decayed in ipairs({ false, true }) do
			local item = Tile(pos):getItemById(21743)
			if item and item:getActionId() == 24867 then
				local revert
				local realAddEvent = addEvent
				addEvent = function(fn, delay, ...)
					local args = { ... }
					revert = function()
						fn(unpack(args))
					end
					return 0
				end
				pcall(machine.onUse, t.player, item, pos, nil, pos, false)
				addEvent = realAddEvent
				if decayed then
					Tile(pos):getItemById(21744):transform(21743) -- what the item's own 5-minute decay does
				end
				revert()
			end
			local back = Tile(pos):getItemById(21743)
			t.check(back ~= nil and back:getActionId() == 24867, "machine switched off " .. (decayed and "after decaying " or "") .. "keeps aid 24867")
		end
		Game.setStorageValue(HR.ThirdMachines, saved)

		-- the teleports: two team members enter, one fight is scheduled
		local home = t.player:getPosition()
		for _, wing in ipairs(WINGS) do
			local teleport = t.capture(DIR .. wing.file)[1]
			local savedGlobals = { Game.getStorageValue(wing.machines), Game.getStorageValue(wing.run), Game.getStorageValue(wing.wave) }
			local savedAccess = wing.access and t.player:getStorageValue(wing.access)
			Game.setStorageValue(wing.machines, 8)
			Game.setStorageValue(wing.run, 0)
			Game.setStorageValue(wing.wave, 10) -- the count the last fight ended with
			if wing.access then
				t.player:setStorageValue(wing.access, 1)
			end
			local scheduled, stopped = {}, {}
			local realAddEvent, realStopEvent = addEvent, stopEvent
			addEvent = function(fn, delay)
				scheduled[#scheduled + 1] = { fn = fn, delay = delay }
				return 700000 + #scheduled
			end
			stopEvent = function(id)
				stopped[#stopped + 1] = id
				return true
			end
			local ok, err = pcall(function()
				teleport.onStepIn(t.player, nil, home, home)
				teleport.onStepIn(t.player, nil, home, home)
			end)
			t.check(ok, wing.file .. ": entering, no Lua error " .. (ok and "" or tostring(err)))
			t.check(#scheduled == 2, wing.file .. ": two entrants schedule one start and one time-out (" .. #scheduled .. " events)")
			t.check(Game.getStorageValue(wing.wave) == 0, wing.file .. ": wave counter reset on entry")
			-- the start 3 minutes later spawns the first wave
			if scheduled[1] then
				ok, err = pcall(scheduled[1].fn)
				t.check(ok and #roomMonsters(wing.room) > 0, wing.file .. ": the start spawns the first wave " .. (ok and "" or tostring(err)))
			end
			-- the boss dies before the time-out (running = 0): the next team's entry cancels the old time-out
			Game.setStorageValue(wing.run, 0)
			scheduled = {}
			pcall(teleport.onStepIn, t.player, nil, home, home)
			t.check(stopped[1] == 700002, wing.file .. ": next team's entry stops the old time-out")
			addEvent, stopEvent = realAddEvent, realStopEvent

			for _, monster in ipairs(roomMonsters(wing.room)) do
				monster:remove()
			end
			Game.setStorageValue(wing.machines, savedGlobals[1])
			Game.setStorageValue(wing.run, savedGlobals[2])
			Game.setStorageValue(wing.wave, savedGlobals[3])
			if wing.access then
				t.player:setStorageValue(wing.access, savedAccess)
			end
		end
		t.player:teleportTo(home)
		t.done()
	end)
end
