-- MAP-006: the three Bounac chests (aid 2000, uid 5000-5002) give their own contents through quest_system1 again, and
-- the three key chests that had taken their uids (Deeper Fibula, Panpipe, Dawnport) still give their keys (uid 5025-5027).
local BOUNAC = { { pos = Position(32411, 32460, 6), uid = 5000, item = 9058 }, { pos = Position(32475, 32493, 7), uid = 5001, item = 9083 }, { pos = Position(32436, 32483, 6), uid = 5002, item = 9058 } }
local FIBULA = { pos = Position(32219, 32401, 10), id = 387, uid = 5025, key = 2972, storage = Storage.Quest.Key.ID3980 }

local function registered(object, uid)
	for _, call in ipairs(object.calls) do
		if call[1] == "uid" and call[2] == uid then
			return true
		end
	end
	return false
end

return function(t)
	local rewards = t.capture("data-otservbr-global/scripts/actions/system/quest_reward_common.lua")[1]
	local system1 = t.capture("data-otservbr-global/scripts/actions/other/others/quest_system1.lua")[1]
	t.check(not registered(rewards, 5000) and not registered(rewards, 5002) and registered(rewards, 5025), "the reward-chest script leaves uids 5000-5002 alone")

	-- a Bounac chest through quest_system1
	local b = BOUNAC[1]
	local chest
	for _, item in ipairs(Tile(b.pos):getItems() or {}) do
		if item:getUniqueId() == b.uid then
			chest = item
		end
	end
	if t.check(chest ~= nil and chest:getActionId() == 2000, "Bounac chest with aid 2000 / uid 5000 found") then
		local savedStorage, before = t.player:getStorageValue(b.uid), t.player:getItemCount(b.item)
		t.player:setStorageValue(b.uid, -1)
		local ok, err = pcall(system1.onUse, t.player, chest, b.pos, nil, b.pos, false)
		t.check(ok and t.player:getItemCount(b.item) == before + 1, "the Bounac chest gives its gold ingot " .. (ok and "" or tostring(err)))
		t.player:removeItem(b.item, t.player:getItemCount(b.item) - before)
		t.player:setStorageValue(b.uid, savedStorage)
	end

	-- the Deeper Fibula key chest keeps working under its new uid
	local fibula = Tile(FIBULA.pos):getItemById(FIBULA.id)
	if t.check(fibula ~= nil and fibula:getUniqueId() == FIBULA.uid, "Deeper Fibula key chest has uid 5025") then
		local savedStorage, before = t.player:getStorageValue(FIBULA.storage), t.player:getItemCount(FIBULA.key)
		t.player:setStorageValue(FIBULA.storage, -1)
		rewards.onUse(t.player, fibula, FIBULA.pos, nil, FIBULA.pos)
		t.check(t.player:getItemCount(FIBULA.key) == before + 1, "and still gives its golden key")
		t.player:removeItem(FIBULA.key, t.player:getItemCount(FIBULA.key) - before)
		t.player:setStorageValue(FIBULA.storage, savedStorage)
	end
	t.done()
end
