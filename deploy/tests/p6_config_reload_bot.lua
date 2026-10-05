-- p6_config_reload.ps1, after each reload: Bot Tester 1 logged in by its own client (session login: authType kept)
-- and its depot works (depotBoxes kept: a new locker gets all its boxes, a box takes an item).
-- Note: freeDepotLimit / premiumDepotLimit are read but never applied in v3.6.1 (Player::getMaxDepotItems has no
-- caller; DepotChest's limit is the constructor's 2000): recorded in the tracker, nothing to check here.
local DEPOT_CHEST = 3502 -- ITEM_DEPOT: the locker's chest that holds the depot boxes
local ROPE = 3003

return function(t)
	local bot = Player("Bot Tester 1")
	t.check(bot ~= nil, "Bot Tester 1 is online: its client logged in after the reload (authType " .. configManager.getString(configKeys.AUTH_TYPE) .. ")")
	if not bot then
		return t.done()
	end
	local boxes = configManager.getNumber(configKeys.DEPOT_BOXES)
	local town = bot:getTown()
	local locker = town and bot:getDepotLocker(town:getId())
	local chest
	for _, item in ipairs(locker and locker:getItems() or {}) do
		if item:getId() == DEPOT_CHEST then
			chest = item
		end
	end
	t.check(chest ~= nil and chest:getSize() == boxes and boxes > 0, string.format("its depot locker (town %s) has the chest with all %d boxes (%s)", town and town:getName() or "?", boxes, chest and chest:getSize() or "no chest"))

	local box = bot:getDepotChest(1, true)
	local count = box and box:getSize() or -1
	local item = box and box:addItem(ROPE, 1)
	t.check(item ~= nil and box:getSize() == count + 1, "depot box 1 takes an item (a rope)")
	if item then
		item:remove()
	end
	t.check(box ~= nil and box:getSize() == count, "the rope is taken out again")
	t.done()
end
