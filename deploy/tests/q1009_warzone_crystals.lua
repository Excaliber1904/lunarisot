-- Q1-009: Dangerous Depths warzone crystals can be harvested once per 5 minutes (the cooldown was never read), and the
-- small crystals on the map (27507) give something.
local W = Storage.Quest.U11_50.DangerousDepths.Crystals

local function crystal(aid, id)
	return { getActionId = function() return aid end, getId = function() return id end }
end

local function loot(t)
	return t.player:getItemCount(20131) + t.player:getItemCount(27509)
end

return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/dangerous_depth/actions_warzone_crystals.lua")[1]
	local saved = { t.player:getStorageValue(W.WarzoneVI.BigCrystal1), t.player:getStorageValue(W.WarzoneV.SmallCrystal1) }
	local counts = { [20131] = t.player:getItemCount(20131), [27509] = t.player:getItemCount(27509) }
	local start = loot(t)
	t.player:setStorageValue(W.WarzoneVI.BigCrystal1, -1)
	action.onUse(t.player, crystal(57351, 27503))
	t.check(loot(t) == start + 1, "first harvest of a big crystal gives a fragment")
	action.onUse(t.player, crystal(57351, 27503))
	action.onUse(t.player, crystal(57351, 27503))
	t.check(loot(t) == start + 1, "harvesting it again within 5 minutes gives nothing")
	t.player:setStorageValue(W.WarzoneV.SmallCrystal1, -1)
	action.onUse(t.player, crystal(57360, 27507))
	t.check(loot(t) == start + 2, "a small crystal (27507) gives something")
	for id, count in pairs(counts) do
		t.player:removeItem(id, t.player:getItemCount(id) - count)
	end
	t.player:setStorageValue(W.WarzoneVI.BigCrystal1, saved[1])
	t.player:setStorageValue(W.WarzoneV.SmallCrystal1, saved[2])
	t.done()
end
