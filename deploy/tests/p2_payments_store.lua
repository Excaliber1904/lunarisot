-- Phase 2 coins pipeline, game side: Lunari bought on the website (a sandbox payment made by deploy/tests/p2_payments.php
-- just before) are spent in the in-game store by "Bot Tester 10" through the real purchase code, and the item arrives.
-- If the account also bought VIP on the website, the online character gets it without logging out
-- (Player.syncVip, data/scripts/globalevents/tibiaot_vip_sync.lua). Run with deploy\tests\p2_payments.ps1.
local BOT = "Bot Tester 10"

return function(t)
	local p = Player(BOT)
	if not t.check(p ~= nil, BOT .. " is online") then
		return t.done()
	end
	local accountId = p:getAccountId()

	local function query(sql, fn)
		local resultId = db.storeQuery(sql)
		if not resultId then
			return nil
		end
		local value = fn(resultId)
		Result.free(resultId)
		return value
	end

	-- the website payment and its store history row
	local ref, credited = nil, 0
	query("SELECT `order_ref`, `coins_credited` FROM `lunaris_payments` WHERE `account_id` = " .. accountId .. " AND `status` = 'paid' ORDER BY `paid_at` DESC, `id` DESC LIMIT 1", function(r)
		ref, credited = Result.getString(r, "order_ref"), Result.getNumber(r, "coins_credited")
	end)
	t.check(ref ~= nil and credited > 0, string.format("website order %s paid, %d Lunari", tostring(ref), credited))
	local historyCoins = ref and query("SELECT `coin_amount` FROM `store_history` WHERE `account_id` = " .. accountId .. " AND `description` LIKE " .. db.escapeString("%" .. ref .. "%"), function(r)
		return Result.getNumber(r, "coin_amount")
	end)
	t.check(historyCoins == credited, "the in-game store history shows the website purchase (+" .. tostring(historyCoins) .. ")")

	-- buy 100 great health potions (18 coins) with those coins
	local offer
	for _, category in ipairs(GameStore.Categories) do
		for _, o in ipairs(category.offers or {}) do
			if o.itemtype == 239 and o.count == 100 then
				offer = o
			end
		end
	end
	if not t.check(offer ~= nil, "store offer 100 Great Health Potions found") then
		return t.done()
	end
	for _, item in ipairs(p:getStoreInbox():getItems()) do
		item:remove()
	end
	local before = p:getTibiaCoins()
	t.check(before >= offer.price, string.format("the character sees the website coins in the store (%d)", before))
	p:kv():set(GameStore.Kv.purchaseCooldown, 0)
	local capacity = p:getCapacity()
	p:setCapacity(100000000) -- a level 8 character cannot carry 100 potions (the store checks free capacity)
	local values, i = { offer.id, 0 }, 0
	local function nextValue()
		i = i + 1
		return values[i]
	end
	parseBuyStoreOffer(p:getId(), { getU32 = nextValue, getByte = nextValue, getU16 = nextValue, getString = nextValue })
	p:setCapacity(capacity)
	t.check(before - p:getTibiaCoins() == offer.price, string.format("bought %s for %d coins", offer.name, offer.price))
	local potions = 0
	for _, item in ipairs(p:getStoreInbox():getItems(true)) do
		if item:getId() == 239 then
			potions = potions + item:getCount()
		end
	end
	t.check(potions == 100, "100 potions delivered to the store inbox (" .. potions .. ")")
	for _, item in ipairs(p:getStoreInbox():getItems()) do
		item:remove()
	end

	-- VIP bought on the website reaches the online character
	local vipUntil = query("SELECT `vip_until` FROM `accounts` WHERE `id` = " .. accountId, function(r)
		return Result.getNumber(r, "vip_until")
	end) or 0
	local vip = p:syncVip(true)
	if vipUntil > os.time() then
		t.check(vip and p:isVip(), "VIP bought on the website is active without logging out")
		t.check(p:hasOutfit(VipPerks.outfits[1], 3) or p:hasOutfit(VipPerks.outfits[2], 3), "the VIP outfit arrived")
		t.check(p:hasMount(VipPerks.mounts[1]), "the VIP mounts arrived")
		t.check(p:getCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, VipPerks.regenSubId) ~= nil, "VIP regeneration is on")
	else
		t.check(not vip and not p:hasMount(VipPerks.mounts[1]), "no VIP on the account: no VIP perks")
	end
	t.done()
end
