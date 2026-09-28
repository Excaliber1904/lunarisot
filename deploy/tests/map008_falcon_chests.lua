-- MAP-008: Falcon Bastion treasure chests refill after their 24 hours (they could be looted once ever).
local STORAGE = Storage.Quest.U11_80.TheSecretLibrary.FalconBastion.ChestsTimer.Coast
local REWARDS = { 9081, 28821, 28823, 9058, 6299, 3052, 3035 }
local POS = Position(33352, 31318, 7)

return function(t)
	local rewards = t.capture("data-otservbr-global/scripts/actions/system/quest_reward_common.lua")[1]
	local chest = Tile(POS):getItemById(23741)
	if not t.check(chest ~= nil and chest:getUniqueId() == 6105, "Falcon Bastion coast chest (uid 6105) found") then
		return t.done()
	end
	local saved, before = t.player:getStorageValue(STORAGE), {}
	for _, id in ipairs(REWARDS) do
		before[id] = t.player:getItemCount(id)
	end
	local function gained()
		local n = 0
		for _, id in ipairs(REWARDS) do
			n = n + (t.player:getItemCount(id) - before[id])
		end
		return n
	end
	t.player:setStorageValue(STORAGE, 1) -- looted before the fix: the old "for good" value
	rewards.onUse(t.player, chest, POS, nil, POS)
	local first = gained()
	t.check(first > 0 and t.player:getStorageValue(STORAGE) > os.time() + 23 * 3600, "an old looted chest refills; opening it sets the next time (24 h)")
	rewards.onUse(t.player, chest, POS, nil, POS)
	t.check(gained() == first, "opened again at once: empty")
	t.player:setStorageValue(STORAGE, os.time() - 1)
	rewards.onUse(t.player, chest, POS, nil, POS)
	t.check(gained() > first, "after the 24 hours: a reward again")
	for _, id in ipairs(REWARDS) do
		t.player:removeItem(id, t.player:getItemCount(id) - before[id])
	end
	t.player:setStorageValue(STORAGE, saved)
	t.done()
end
