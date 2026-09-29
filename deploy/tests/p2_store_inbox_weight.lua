-- The Store inbox weighs nothing for the player (owner decision D19; Player.syncStoreInboxCapacity in
-- data/libs/functions/player.lua, tibiaot_store_inbox_weight.lua). The engine counts the inbox in the character's
-- weight, so the character gets an equal amount of extra capacity. "Bot Tester 10" (level 8, about 400 oz) buys 250
-- Great Health Potions (775 oz) through the real purchase code. Run through deploy\tests\p2_payments.ps1.
local BOT = "Bot Tester 10"
local GREAT_HEALTH_POTION = 239

return function(t)
	local p = Player(BOT)
	if not t.check(p ~= nil, BOT .. " is online") then
		return t.done()
	end
	local inbox = p:getStoreInbox()
	for _, item in ipairs(inbox:getItems()) do
		item:remove()
	end
	p:syncStoreInboxCapacity()
	local free = p:getFreeCapacity()

	local offer
	for _, category in ipairs(GameStore.Categories) do
		for _, o in ipairs(category.offers or {}) do
			if o.itemtype == GREAT_HEALTH_POTION and o.count == 250 then
				offer = o
			end
		end
	end
	if not t.check(offer ~= nil, "store offer 250 Great Health Potions found") then
		return t.done()
	end
	local weight = ItemType(GREAT_HEALTH_POTION):getWeight(250)
	t.check(weight > free, string.format("250 potions (%d oz) weigh more than the bot can carry (%d oz free)", weight / 100, free / 100))

	p:addTibiaCoins(offer.price)
	local coins = p:getTibiaCoins()
	p:kv():set(GameStore.Kv.purchaseCooldown, 0)
	local values, i = { offer.id, 0 }, 0
	local function nextValue()
		i = i + 1
		return values[i]
	end
	parseBuyStoreOffer(p:getId(), { getU32 = nextValue, getByte = nextValue, getU16 = nextValue, getString = nextValue })
	local potions = 0
	for _, item in ipairs(inbox:getItems(true)) do
		if item:getId() == GREAT_HEALTH_POTION then
			potions = potions + item:getCount()
		end
	end
	t.check(potions == 250 and coins - p:getTibiaCoins() == offer.price, string.format("bought and delivered: %d potions in the Store inbox for %d coins", potions, coins - p:getTibiaCoins()))
	t.check(math.abs(p:getFreeCapacity() - free) < 100, string.format("free capacity unchanged: %d oz before, %d oz after", free / 100, p:getFreeCapacity() / 100))
	t.check(p:getStoreInboxAllowance() >= inbox:getWeight() and p:getStoreInboxAllowance() < inbox:getWeight() + 100, string.format("extra capacity %d = inbox weight %d (whole oz)", p:getStoreInboxAllowance(), inbox:getWeight()))

	-- 10 potions taken out of the inbox into the backpack weigh as usual
	local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
	local stack
	for _, item in ipairs(inbox:getItems(true)) do
		if item:getId() == GREAT_HEALTH_POTION then
			stack = item
		end
	end
	if backpack and stack then
		local moved = stack:split(10)
		if moved then
			moved:moveTo(backpack)
		end
		p:syncStoreInboxCapacity()
		local expected = free - ItemType(GREAT_HEALTH_POTION):getWeight(10)
		t.check(math.abs(p:getFreeCapacity() - expected) < 100, string.format("10 potions moved to the backpack count: %d oz free (expected %d)", p:getFreeCapacity() / 100, expected / 100))
		for _, item in ipairs(backpack:getItems(true)) do
			if item:getId() == GREAT_HEALTH_POTION then
				item:remove()
			end
		end
	end

	for _, item in ipairs(inbox:getItems()) do
		item:remove()
	end
	p:syncStoreInboxCapacity()
	t.check(math.abs(p:getFreeCapacity() - free) < 100 and p:getStoreInboxAllowance() < 100, string.format("inbox emptied: extra capacity gone (%d), %d oz free", p:getStoreInboxAllowance(), p:getFreeCapacity() / 100))
	t.done()
end
