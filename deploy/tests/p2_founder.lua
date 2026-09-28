-- Phase 2 Founder packs, game side (data/libs/systems/founder.lua, owner decision D17). "Bot Tester 10"'s account
-- bought the Full Moon pack on the website (deploy/tests/p2_payments.php founder-buy). Checks that nothing arrives
-- before the launch, then moves the pack's delivery time into the past and checks the delivery: 2700 Lunari once,
-- 30 days of VIP, both mounts, the Lion of War outfit with both addons, the Founder look text. After the website
-- refunds the pack (founder-refund), the same test checks that the outfits, mounts and mark are taken away again.
-- Run with deploy\tests\p2_payments.ps1.
local BOT = "Bot Tester 10"
local MOUNTS = { 145, 146 } -- Jousting Eagle, Cerberus Champion
local OUTFITS = { 1206, 1207 } -- Lion of War (male, female)

return function(t)
	local p = Player(BOT)
	if not t.check(p ~= nil, BOT .. " is online") then
		return t.done()
	end
	local accountId = p:getAccountId()
	local row
	local resultId = db.storeQuery("SELECT `id`, `payment_id`, `deliver_after`, `delivered_at`, `revoked` FROM `lunaris_founders` WHERE `account_id` = " .. accountId .. " AND `pack` = 'f_fullmoon' ORDER BY `id` DESC LIMIT 1")
	if resultId then
		row = { id = Result.getNumber(resultId, "id"), paymentId = Result.getNumber(resultId, "payment_id"), deliverAfter = Result.getNumber(resultId, "deliver_after"), deliveredAt = Result.getNumber(resultId, "delivered_at"), revoked = Result.getNumber(resultId, "revoked") == 1 }
		Result.free(resultId)
	end
	if not t.check(row ~= nil, "the account has a Full Moon Founder pack from the website") then
		return t.done()
	end

	-- a character only holds the look type of its own sex
	local look = p:getSex() == PLAYERSEX_FEMALE and OUTFITS[2] or OUTFITS[1]
	local function hasAll()
		return p:hasMount(MOUNTS[1]) and p:hasMount(MOUNTS[2]), p:hasOutfit(look, 3)
	end

	if row.revoked then
		-- the website refunded it after delivery (the login already ran checkFounderOnLogin)
		t.log(string.format("after login: outfit %s (addons 3: %s), mount %s, items kv %s, wearing %d",
			tostring(p:hasOutfit(look)), tostring(p:hasOutfit(look, 3)), tostring(p:hasMount(MOUNTS[1])), tostring(p:kv():get(Founder.kvItems)), p:getOutfit().lookType))
		p:checkFounderOnLogin()
		t.check(not p:hasMount(MOUNTS[1]) and not p:hasMount(MOUNTS[2]), "refunded pack: the Founder mounts are taken away")
		t.check(not p:hasOutfit(look), "refunded pack: the Lion of War outfit is taken away")
		t.check(p:getFounderName() == nil, "refunded pack: no Founder mark")
		-- the saved outfit list (after a save) no longer holds the refunded outfit, so it can't come back at the next login
		p:save()
		local saved = {}
		resultId = db.storeQuery("SELECT (`value` >> 16) AS `look`, COUNT(*) AS `n` FROM `player_storage` WHERE `player_id` = " .. p:getGuid() .. " AND `key` > 10001000 AND `key` <= 10001500 GROUP BY `look`")
		if resultId then
			repeat
				saved[Result.getNumber(resultId, "look")] = Result.getNumber(resultId, "n")
			until not Result.next(resultId)
			Result.free(resultId)
		end
		t.check(not saved[OUTFITS[1]] and not saved[OUTFITS[2]], "the saved outfits no longer hold the refunded outfit")
		return t.done()
	end

	-- start clean (the store test may have given the bot these mounts before they left the store)
	for _, mount in ipairs(MOUNTS) do
		p:removeMount(mount)
	end
	for _, outfitLook in ipairs(OUTFITS) do
		p:removeOutfit(outfitLook)
	end
	p:kv():remove(Founder.kvItems)
	p:kv():remove(Founder.kvName)

	-- before the launch: nothing
	local coins = p:getTibiaCoins()
	t.check(row.deliverAfter > os.time() and row.deliveredAt == 0, "the pack waits for the launch (deliver_after in the future)")
	p:checkFounderOnLogin()
	t.check(p:getTibiaCoins() == coins and not p:hasMount(MOUNTS[1]) and p:getFounderName() == nil, "before the launch nothing is delivered")

	-- the launch has come
	db.query("UPDATE `lunaris_founders` SET `deliver_after` = " .. (os.time() - 60) .. " WHERE `id` = " .. row.id)
	local vipBefore = p:getVipUntil()
	p:checkFounderOnLogin()
	t.check(p:getTibiaCoins() == coins + 2700, string.format("2700 Lunari delivered (%d -> %d)", coins, p:getTibiaCoins()))
	t.check(p:getVipUntil() >= math.max(vipBefore, os.time()) + 30 * 86400 - 5 and p:isVip(), "30 days of VIP delivered")
	local mounts, outfit = hasAll()
	t.check(mounts, "Jousting Eagle and Cerberus Champion mounts")
	t.check(outfit, "Lion of War outfit with both addons")
	t.check(p:getFounderName() == "Full Moon", 'the Founder mark: "' .. tostring(p:getFounderName()) .. '"')
	local credited, history = 0, 0
	resultId = db.storeQuery("SELECT `coins_credited` FROM `lunaris_payments` WHERE `id` = " .. row.paymentId)
	if resultId then
		credited = Result.getNumber(resultId, "coins_credited")
		Result.free(resultId)
	end
	resultId = db.storeQuery("SELECT `coin_amount` FROM `store_history` WHERE `account_id` = " .. accountId .. " AND `description` = 'Full Moon Founder Pack' ORDER BY `id` DESC LIMIT 1")
	if resultId then
		history = Result.getNumber(resultId, "coin_amount")
		Result.free(resultId)
	end
	t.check(credited == 2700 and history == 2700, "the payment records the delivered coins (the website can take them back) and the store history shows them")

	-- a second login delivers nothing twice
	p:checkFounderOnLogin()
	t.check(p:getTibiaCoins() == coins + 2700, "a second login: no second delivery")
	t.done()
end
