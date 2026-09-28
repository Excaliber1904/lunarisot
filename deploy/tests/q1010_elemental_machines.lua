-- Q1-010: Elemental Spheres. The Lord of the Elements lever needs the four machines charged with the vocations'
-- elemental soils (it used to charge them itself, and the soils charged keys nothing read).
local E = Storage.Quest.U8_2.ElementalSpheres
local MACHINES = { E.Machine1, E.Machine2, E.Machine3, E.Machine4 }
local SOILS = { { soil = 946, vocation = VOCATION.BASE_ID.SORCERER }, { soil = 947, vocation = VOCATION.BASE_ID.DRUID }, { soil = 942, vocation = VOCATION.BASE_ID.PALADIN }, { soil = 948, vocation = VOCATION.BASE_ID.KNIGHT } }
local DIR = "data-otservbr-global/scripts/quests/elemental_spheres/"

local function charged()
	for _, key in ipairs(MACHINES) do
		if Game.getStorageValue(key) <= 0 then
			return false
		end
	end
	return true
end

return function(t)
	local lever = t.capture(DIR .. "actions_lord_of_elements_lever.lua")[1]
	local soils = t.capture(DIR .. "actions_soils2.lua")[1]
	local saved, vocation = {}, t.player:getVocation():getId()
	for _, key in ipairs(MACHINES) do
		saved[key] = Game.getStorageValue(key)
		Game.setStorageValue(key, -1)
	end
	local here = t.player:getPosition()
	lever.onUse(t.player, { itemid = 2772 }, here, nil, here, false)
	t.check(not charged(), "pulling the lever does not charge the machines")

	local machinePos = Position(33250, 31820, 12)
	for _, s in ipairs(SOILS) do
		t.player:setVocation(Vocation(s.vocation))
		soils.onUse(t.player, { itemid = s.soil, remove = function() end }, here, { itemid = 842 }, machinePos, false)
	end
	t.player:setVocation(Vocation(vocation))
	t.check(charged(), "the four vocations' soils charge the four machines")

	for key, value in pairs(saved) do
		Game.setStorageValue(key, value)
	end
	t.done()
end
