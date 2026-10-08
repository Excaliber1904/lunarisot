-- Astra 02, round 2: the in-game Store and hireling fixes. Bot Tester 1 buys; Bot Tester 2's account receives a coin
-- transfer. Blessing, prey wildcard and reward token counts are stubbed (nothing real is changed for them).
--   A-19: the five-set blessing bundle is refused when 5 of each do not fit (with 4 of each it took 650 coins for one
--         set); the one-set bundle and single blessings as before; through a purchase: refused, nothing taken
--   A-17: prey wildcards and reward tokens are refused before the payment when the whole count would pass the limit
--   A-24: the Store search takes the player's text as plain text ("[" or a "%" at the end raised a script error)
--   B-08: an offer half delivered when a later piece failed is taken back (single items and stacks); a stack already
--         in the inbox is left alone
--   A-18: VIP that could not be added cancels the purchase (the price back, no VIP, nothing counted); a give-back the
--         database refused is reported (an error line in the log is expected); a transfer whose credit failed gives the
--         sender the coins back (and a normal transfer still arrives)
--   Q3:   /vip removedays (Player.removeVipDays) takes days off in one relative update: VIP the website added within
--         the game's cache minute stays
--   A-20: a hireling recall that fails (the lamp not added, the inbox full) leaves the hireling active, standing and
--         recallable, a second recall in the same second is ignored, and a recall that works leaves it inactive with
--         its lamp in the inbox (the hireling is a test one on "A Fluffy Squirrel", never saved)
-- Coins, VIP time and the Store inbox are put back at the end.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 30 p2_store_r2
local RECEIVER = "Bot Tester 2"
local ROPE, MANA_POTION = 3003, 268
local TEST_HIRELING = -7720

local function stubMsg(values)
	local i = 0
	local function nextValue()
		i = i + 1
		return values[i]
	end
	return { getU32 = nextValue, getByte = nextValue, getU16 = nextValue, getString = nextValue }
end

local function setCoins(pl, regular, transferable)
	local tr = pl:getTransferableCoins()
	if tr > transferable then
		pl:removeTransferableCoins(tr - transferable)
	elseif tr < transferable then
		pl:addTransferableCoins(transferable - tr)
	end
	local current = pl:getTibiaCoins()
	if current > regular then
		pl:removeTibiaCoins(current - regular)
	elseif current < regular then
		pl:addTibiaCoins(regular - current)
	end
end

local function accountTransferable(name)
	local resultId = db.storeQuery("SELECT a.`coins_transferable` FROM `accounts` a JOIN `players` p ON p.`account_id` = a.`id` WHERE p.`name` = " .. db.escapeString(name))
	local value = resultId and Result.getNumber(resultId, "coins_transferable") or -1
	if resultId then
		Result.free(resultId)
	end
	return value
end

local function accountVip(accountId)
	local resultId = db.storeQuery("SELECT `vip_until`, `vip_days_bought` FROM `accounts` WHERE `id` = " .. accountId)
	local untilTime, bought = -1, -1
	if resultId then
		untilTime, bought = Result.getNumber(resultId, "vip_until"), Result.getNumber(resultId, "vip_days_bought")
		Result.free(resultId)
	end
	return untilTime, bought
end

local function findOffer(pred)
	for _, category in ipairs(GameStore.Categories) do
		for _, offer in ipairs(category.offers or {}) do
			if pred(offer) then
				return offer
			end
		end
	end
end

local function contains(list, item)
	for _, other in ipairs(list) do
		if other == item then
			return true
		end
	end
	return false
end

return function(t)
	local p = Player("Bot Tester 1")
	if not t.check(p ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local T = GameStore.OfferTypes
	local accountId = p:getAccountId()
	local inbox = p:getStoreInbox()
	local startRegular, startTransferable = p:getTibiaCoins(), p:getTransferableCoins()
	local receiverStart = accountTransferable(RECEIVER)
	local vipStart, boughtStart = accountVip(accountId)
	local inboxStart = {}
	for _, item in ipairs(inbox:getItems()) do
		inboxStart[#inboxStart + 1] = item
	end
	local real = {
		getBlessingCount = Player.getBlessingCount,
		addBlessing = Player.addBlessing,
		getPreyCards = Player.getPreyCards,
		getCollectionTokens = Player.getCollectionTokens,
		addItemStoreInbox = Player.addItemStoreInbox,
		addTibiaCoins = Player.addTibiaCoins,
		containerAddItem = Container.addItem,
		getMaxCapacity = Container.getMaxCapacity,
		query = db.query,
	}
	local hireling

	local function restore()
		Player.getBlessingCount = real.getBlessingCount
		Player.addBlessing = real.addBlessing
		Player.getPreyCards = real.getPreyCards
		Player.getCollectionTokens = real.getCollectionTokens
		Player.addItemStoreInbox = real.addItemStoreInbox
		Player.addTibiaCoins = real.addTibiaCoins
		Container.addItem = real.containerAddItem
		Container.getMaxCapacity = real.getMaxCapacity
		db.query = real.query
	end

	local function finish(t)
		restore()
		if hireling then
			for i = #HIRELINGS, 1, -1 do
				if HIRELINGS[i] == hireling then
					table.remove(HIRELINGS, i)
				end
			end
			local npc = Npc(hireling.cid)
			if npc then
				npc:remove()
			end
		end
		-- the inbox as it was: whatever the test put there goes (lamps, ropes, potions)
		for _, item in ipairs(inbox:getItems()) do
			if not contains(inboxStart, item) then
				item:remove()
			end
		end
		setCoins(p, startRegular, startTransferable)
		if accountTransferable(RECEIVER) ~= receiverStart then
			db.query(string.format("UPDATE `accounts` a JOIN `players` pl ON pl.`account_id` = a.`id` SET a.`coins_transferable` = %d WHERE pl.`name` = %s", receiverStart, db.escapeString(RECEIVER)))
		end
		p:setVipUntil(vipStart)
		db.query(string.format("UPDATE `accounts` SET `vip_days_bought` = %d WHERE `id` = %d", boughtStart, accountId))
		local vipNow, boughtNow = accountVip(accountId)
		t.check(p:getTibiaCoins() == startRegular and p:getTransferableCoins() == startTransferable and accountTransferable(RECEIVER) == receiverStart
			and vipNow == vipStart and boughtNow == boughtStart and #inbox:getItems() == #inboxStart, "coins, VIP time and the Store inbox are back as before")
		t.done()
	end

	local ok, err = pcall(function()
		-- A-19 ----------------------------------------------------------------------------------------------------------
		local fiveSets = findOffer(function(o)
			return o.type == T.OFFER_TYPE_ALLBLESSINGS and o.count == 5
		end)
		local oneSet = findOffer(function(o)
			return o.type == T.OFFER_TYPE_ALLBLESSINGS and (o.count or 1) == 1
		end)
		-- (the Store's only single blessing sold 5 at a time, Twist of Fate, is greyed out on our no-PvP world, so a made-up
		-- offer of 5 Wisdom of Solitude checks that rule)
		local fiveSolitudes = { id = 1, name = "test: 5 Wisdom of Solitude", type = T.OFFER_TYPE_BLESSINGS, blessid = 2, count = 5, price = 1 }
		local oneSolitude = findOffer(function(o)
			return o.type == T.OFFER_TYPE_BLESSINGS and o.blessid == 2 and (o.count or 1) == 1
		end)
		if t.check(fiveSets and oneSet and oneSolitude, "the Store has the blessing bundles (1 and 5 sets) and a single blessing") then
			local counts = {}
			Player.getBlessingCount = function(_, id)
				return counts[id] or 0
			end
			local function setAll(n)
				for i = 1, 8 do
					counts[i] = n
				end
			end
			setAll(4)
			local five, one = p:canBuyOffer(fiveSets), p:canBuyOffer(oneSet)
			t.check(five.disabled == 1 and five.disabledReason == "You can have at most 5 of each blessing." and one.disabled == 0,
				string.format("4 of each: the 5-set bundle refused (\"%s\"), the 1-set bundle allowed", five.disabledReason))
			setAll(0)
			t.check(p:canBuyOffer(fiveSets).disabled == 0, "none yet: the 5-set bundle allowed")
			setAll(1)
			counts[2] = 5
			t.check(p:canBuyOffer(oneSet).disabledReason == "You already have all Blessings.", "one blessing at 5: the bundles refused as before")
			setAll(0)
			counts[2] = 1
			local fiveOverOne = p:canBuyOffer(fiveSolitudes)
			counts[2] = 0
			local fiveFromNone = p:canBuyOffer(fiveSolitudes)
			counts[2] = 5
			local fiveAtMax = p:canBuyOffer(fiveSolitudes)
			t.check(fiveOverOne.disabledReason == "You can have at most 5 of this blessing." and fiveFromNone.disabled == 0 and fiveAtMax.disabledReason == "You reached the maximum amount for this blessing.",
				"5 of one blessing: refused with 1 already, allowed with none, refused at 5 as before")
			counts[2] = 4
			local single4 = p:canBuyOffer(oneSolitude)
			counts[2] = 5
			t.check(single4.disabled == 0 and p:canBuyOffer(oneSolitude).disabled == 1, "a single blessing: allowed at 4, refused at 5 (as before)")

			-- through a purchase: refused before the payment, nothing given
			setAll(4)
			local added = 0
			Player.addBlessing = function()
				added = added + 1
			end
			setCoins(p, fiveSets.price, 0)
			p:kv():set(GameStore.Kv.purchaseCooldown, 0)
			parseBuyStoreOffer(p:getId(), stubMsg({ fiveSets.id, 0 }))
			Player.addBlessing = real.addBlessing
			Player.getBlessingCount = real.getBlessingCount
			t.check(p:getTibiaCoins() == fiveSets.price and added == 0, string.format("buying the 5-set bundle with 4 of each: refused, nothing taken (%d of %d coins left), no blessing given", p:getTibiaCoins(), fiveSets.price))
		end

		-- A-17 ----------------------------------------------------------------------------------------------------------
		local wildcard = findOffer(function(o)
			return o.type == T.OFFER_TYPE_PREYBONUS and (o.count or 1) == 1
		end)
		local wildcards = findOffer(function(o)
			return o.type == T.OFFER_TYPE_PREYBONUS and o.count == 5
		end)
		if t.check(wildcard and wildcards, "the Store has 1 and 5 Prey Wildcards") then
			local cards = 47
			Player.getPreyCards = function()
				return cards
			end
			local five, one = p:canBuyOffer(wildcards), p:canBuyOffer(wildcard)
			cards = 50
			local full = p:canBuyOffer(wildcard)
			Player.getPreyCards = real.getPreyCards
			t.check(five.disabledReason == "You can own at most 50 prey wildcards." and one.disabled == 0 and full.disabledReason == "You already have maximum of prey wildcards.",
				"47 wildcards: 5 more refused before the payment, 1 more allowed; at 50 refused as before")
		end
		local tokens = 88
		Player.getCollectionTokens = function()
			return tokens
		end
		local fiveTokens = { id = 1, name = "test: 5 reward tokens", type = T.OFFER_TYPE_INSTANT_REWARD_ACCESS, count = 5, price = 1 }
		local oneToken = { id = 2, name = "test: 1 reward token", type = T.OFFER_TYPE_INSTANT_REWARD_ACCESS, count = 1, price = 1 }
		local tooMany, oneMore = p:canBuyOffer(fiveTokens), p:canBuyOffer(oneToken)
		tokens = 90
		local tokensFull = p:canBuyOffer(oneToken)
		-- (the reward wall chat, 2026-10-07, owner D98 (2): the Store's own offer is 30 uses since then: at 60 it fits, at
		-- 61 its whole count is refused before the payment)
		local storeTokens = findOffer(function(o)
			return o.type == T.OFFER_TYPE_INSTANT_REWARD_ACCESS
		end)
		tokens = 60
		local storeFits = storeTokens and p:canBuyOffer(storeTokens)
		tokens = 61
		local storeTooMany = storeTokens and p:canBuyOffer(storeTokens)
		Player.getCollectionTokens = real.getCollectionTokens
		t.check(tooMany.disabledReason == "You can own at most 90 reward tokens." and oneMore.disabled == 0 and tokensFull.disabled == 1,
			"88 reward tokens: an offer of 5 refused before the payment, 1 more allowed; at 90 refused as before")
		t.check(storeTokens and storeTokens.count == 30 and storeFits.disabled == 0 and storeTooMany.disabledReason == "You can own at most 90 reward tokens.",
			"the Store's 30 reward tokens: allowed at 60, refused before the payment at 61")

		-- A-24 ----------------------------------------------------------------------------------------------------------
		local searched = {}
		for _, text in ipairs({ "[", "%", "(", "prey wild", "PREY WILDCARD" }) do
			local okSearch, results = pcall(GameStore.fuzzySearchOffer, text)
			searched[text] = okSearch and results or false
		end
		local function found(results, name)
			for _, o in ipairs(results or {}) do
				if o.name == name then
					return true
				end
			end
			return false
		end
		t.check(searched["["] and searched["%"] and searched["("] and found(searched["prey wild"], "Prey Wildcard") and found(searched["PREY WILDCARD"], "Prey Wildcard"),
			"the Store search: \"[\", \"%\" and \"(\" are searched as text (no script error), \"prey wild\" and \"PREY WILDCARD\" find the Prey Wildcard")

		-- B-08 ----------------------------------------------------------------------------------------------------------
		local function inboxCount(id)
			return inbox:getItemCountById(id)
		end
		local ropes = inboxCount(ROPE)
		local calls = 0
		Player.addItemStoreInbox = function(self, ...)
			calls = calls + 1
			if calls == 2 then
				return nil
			end
			return real.addItemStoreInbox(self, ...)
		end
		local okItems, errItems = pcall(GameStore.processItemPurchase, p, ROPE, 3, true, false)
		Player.addItemStoreInbox = real.addItemStoreInbox
		t.check(not okItems and type(errItems) == "table" and errItems.code ~= nil and calls == 2 and inboxCount(ROPE) == ropes,
			string.format("3 ropes, the 2nd fails: the purchase fails (the price is given back) and the 1st rope is taken back (%d in the inbox, want %d)", inboxCount(ROPE), ropes))

		local seed = inbox:addItem(MANA_POTION, 20, INDEX_WHEREEVER, FLAG_IGNOREAUTOSTACK) -- a stack already there
		local potions = inboxCount(MANA_POTION)
		calls = 0
		Container.addItem = function(self, ...)
			calls = calls + 1
			if calls == 2 then
				return false
			end
			return real.containerAddItem(self, ...)
		end
		local okStack, errStack = pcall(GameStore.processStackablePurchase, p, MANA_POTION, 250, "Mana Potion", true, false)
		Container.addItem = real.containerAddItem
		t.check(seed and not okStack and type(errStack) == "table" and errStack.code ~= nil and inboxCount(MANA_POTION) == potions and seed:getCount() == 20,
			string.format("250 mana potions, the 2nd stack fails: the 1st stack is taken back (%d in the inbox, want %d), the 20 already there untouched", inboxCount(MANA_POTION), potions))
		local okFull = pcall(GameStore.processStackablePurchase, p, MANA_POTION, 250, "Mana Potion", true, false)
		t.check(okFull and inboxCount(MANA_POTION) == potions + 250 and seed:getCount() == 20,
			string.format("the same 250 without a failure: all arrive in stacks of their own (%d, want %d; the 20 stay 20)", inboxCount(MANA_POTION), potions + 250))

		-- A-18 ----------------------------------------------------------------------------------------------------------
		local vipOffer = findOffer(function(o)
			return o.type == T.OFFER_TYPE_PREMIUM and o.price and o.price > 0
		end)
		if t.check(vipOffer ~= nil, "the Store has a VIP offer") then
			setCoins(p, vipOffer.price, 0)
			local vipBefore, boughtBefore = accountVip(accountId)
			db.query = function(query)
				if query:find("`vip_until` = GREATEST(`vip_until`,", 1, true) then
					return false -- the database refuses the VIP time
				end
				return real.query(query)
			end
			p:kv():set(GameStore.Kv.purchaseCooldown, 0)
			parseBuyStoreOffer(p:getId(), stubMsg({ vipOffer.id, 0 }))
			db.query = real.query
			local vipAfter, boughtAfter = accountVip(accountId)
			t.check(p:getTibiaCoins() == vipOffer.price and vipAfter == vipBefore and boughtAfter == boughtBefore,
				string.format("%s whose VIP time the database refused: cancelled, the %d coins back (%d), no VIP, not counted for loyalty", vipOffer.name, vipOffer.price, p:getTibiaCoins()))
		end

		Player.addTibiaCoins = function()
			return nil
		end
		local back = p:refundOffer({ price = 25, regular = 25, transferable = 0 })
		Player.addTibiaCoins = real.addTibiaCoins
		t.check(back == false, "a give-back the database refused is reported (an error line for support in the log is expected)")

		setCoins(p, 0, 10)
		db.query = function(query)
			if query:find("`coins_transferable` = `coins_transferable` +", 1, true) then
				return false -- the receiver's credit fails
			end
			return real.query(query)
		end
		parseTransferableCoins(p:getId(), stubMsg({ RECEIVER, 10 }))
		db.query = real.query
		t.check(accountTransferable(RECEIVER) == receiverStart and p:getTransferableCoins() == 10, "a coin transfer whose credit fails: the receiver gets nothing and the sender has the 10 coins back")
		parseTransferableCoins(p:getId(), stubMsg({ RECEIVER, 10 }))
		t.check(accountTransferable(RECEIVER) == receiverStart + 10 and p:getTransferableCoins() == 0, "and a normal transfer still arrives")

		-- Q3 ------------------------------------------------------------------------------------------------------------
		local now = os.time()
		p:setVipUntil(now + 10 * 86400)
		real.query(string.format("UPDATE `accounts` SET `vip_until` = `vip_until` + %d WHERE `id` = %d", 30 * 86400, accountId)) -- the website, meanwhile
		p:removeVipDays(5)
		local vipNow = accountVip(accountId)
		t.check(math.abs(vipNow - (now + 35 * 86400)) <= 5, string.format("10 days of VIP, 30 more bought on the website within the cache minute, then a GM removes 5: %.2f days left (want 35; it wrote back 10 - 5)", (vipNow - os.time()) / 86400))
	end)
	if not ok then
		restore()
		t.check(false, "no script error in the Store cases: " .. tostring(err and (err.message or err)))
	end

	-- A-20 --------------------------------------------------------------------------------------------------------------
	local npc = Game.createNpc("A Fluffy Squirrel", p:getPosition(), true, true)
	if not t.check(npc ~= nil, "a test NPC stands in for the hireling") then
		return finish(t)
	end
	local spot = npc:getPosition()
	hireling = Hireling:new({ id = TEST_HIRELING, player_id = p:getGuid(), name = "Recalltest", active = 1, posx = spot.x, posy = spot.y, posz = spot.z, cid = npc:getId() })
	HIRELINGS[#HIRELINGS + 1] = hireling
	local function lampInInbox()
		for _, item in ipairs(inbox:getItems()) do
			if item:getId() == HIRELING_LAMP and tonumber(item:getCustomAttribute("Hireling")) == TEST_HIRELING then
				return true
			end
		end
		return false
	end

	Container.addItem = function(self, id, ...)
		if id == HIRELING_LAMP then
			return false -- the lamp can't be added
		end
		return real.containerAddItem(self, id, ...)
	end
	hireling:returnToLamp(p:getGuid())
	hireling:returnToLamp(p:getGuid()) -- again in the same second: ignored
	t.check(hireling.active == 1 and hireling.recalling == true, "a recall waits a second, the hireling still active (it was set inactive at once)")
	t.after(1300, function(t)
		Container.addItem = real.containerAddItem
		t.check(hireling.active == 1 and hireling.recalling == nil and Npc(hireling.cid) ~= nil and not lampInInbox(),
			"the lamp could not be added: the hireling stays active and standing, no lamp, and it can be recalled again (it stayed inactive: stranded)")
		Container.getMaxCapacity = function(self)
			if self == inbox then
				return #inbox:getItems() -- the inbox is full
			end
			return real.getMaxCapacity(self)
		end
		hireling:returnToLamp(p:getGuid())
		t.after(1300, function(t)
			Container.getMaxCapacity = real.getMaxCapacity
			t.check(hireling.active == 1 and hireling.recalling == nil and Npc(hireling.cid) ~= nil and not lampInInbox(), "the inbox was full: the same, the hireling stays as it was")
			hireling:returnToLamp(p:getGuid())
			t.after(1300, function(t)
				t.check(hireling.active == 0 and hireling.recalling == nil and Npc(hireling.cid) == nil and lampInInbox() and hireling.posx == 0,
					"with room: the hireling goes into its lamp (in the Store inbox), inactive, gone from the map")
				finish(t)
			end)
		end)
	end)
end
