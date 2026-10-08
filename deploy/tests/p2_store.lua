-- Phase 2 store audit: buys every store offer with "Bot Tester 10" through the real purchase code (parseBuyStoreOffer,
-- fed a stub of the client's buy message) and checks the coins taken, the store history row and what was delivered.
-- Offers the store shows as not buyable must be refused without taking coins. Special flows: the XP boost price ladder
-- and daily limit, sex change, hirelings (with the name/sex change selection windows), name change (last: it logs the
-- bot out). Results per offer: logs/p2_store-results.csv. Run with deploy\tests\p2_store.ps1 (it resets the bot first
-- and renames it back afterwards).
local BOT = "Bot Tester 10"
local NEW_NAME = "Store Renamed"

return function(t)
	local p = Player(BOT)
	if not t.check(p ~= nil, BOT .. " is online") then
		return t.done()
	end
	local T = GameStore.OfferTypes
	local accountId = p:getAccountId()
	-- start in the temple (a protection zone): the name change and the temple teleport are refused outside one while
	-- in fight, and another test may have left the bot elsewhere (2026-10-01: one floor under Thais, both failed)
	p:teleportTo(p:getTown():getTemplePosition())
	t.check(Tile(p:getPosition()):hasFlag(TILESTATE_PROTECTIONZONE), BOT .. " starts in its temple (a protection zone)")
	-- no extra capacity for the level 8 bot: the Store inbox weighs nothing (D19)

	local function stubMsg(values)
		local i = 0
		local function nextValue()
			i = i + 1
			return values[i]
		end
		return { getU32 = nextValue, getByte = nextValue, getU16 = nextValue, getString = nextValue }
	end

	local function coins(pl)
		return pl:getTibiaCoins() + pl:getTransferableCoins()
	end

	local function setCoins(pl, amount)
		local transferable = pl:getTransferableCoins()
		if transferable > 0 then
			pl:removeTransferableCoins(transferable)
		end
		local current = pl:getTibiaCoins()
		if current > amount then
			pl:removeTibiaCoins(current - amount)
		elseif current < amount then
			pl:addTibiaCoins(amount - current)
		end
	end

	local function lastHistoryId()
		local id = 0
		local resultId = db.storeQuery("SELECT MAX(`id`) AS `id` FROM `store_history` WHERE `account_id` = " .. accountId)
		if resultId then
			id = Result.getNumber(resultId, "id")
			Result.free(resultId)
		end
		return id
	end

	local function historySince(id)
		local rows = {}
		local resultId = db.storeQuery("SELECT `description`, `coin_amount` FROM `store_history` WHERE `account_id` = " .. accountId .. " AND `id` > " .. id .. " ORDER BY `id`")
		if resultId then
			repeat
				rows[#rows + 1] = { description = Result.getString(resultId, "description"), amount = Result.getNumber(resultId, "coin_amount") }
			until not Result.next(resultId)
			Result.free(resultId)
		end
		return rows
	end

	local function clearInbox(pl)
		for _, item in ipairs(pl:getStoreInbox():getItems()) do
			item:remove()
		end
	end

	local function inboxItems(pl, itemId)
		local found = {}
		for _, item in ipairs(pl:getStoreInbox():getItems(true)) do
			if item:getId() == itemId then
				found[#found + 1] = item
			end
		end
		return found
	end

	local function countOf(items)
		local n = 0
		for _, item in ipairs(items) do
			n = n + item:getCount()
		end
		return n
	end

	local function kitsFor(pl, unwrapId)
		local n = 0
		for _, item in ipairs(inboxItems(pl, ITEM_DECORATION_KIT)) do
			if item:getCustomAttribute("unWrapId") == unwrapId then
				n = n + 1
			end
		end
		return n
	end

	-- one purchase: returns coins taken and the store history rows it wrote
	local function buy(pl, offer, productType, extra)
		pl:kv():set(GameStore.Kv.purchaseCooldown, 0)
		local values = { offer.id, productType or 0 }
		for _, v in ipairs(extra or {}) do
			values[#values + 1] = v
		end
		local before, historyId = coins(pl), lastHistoryId()
		parseBuyStoreOffer(pl:getId(), stubMsg(values))
		return before - coins(pl), historySince(historyId)
	end

	local results = { "category;offer;id;type;price;result;detail" }
	local function record(category, offer, result, detail)
		results[#results + 1] = string.format("%s;%s;%s;%s;%s;%s;%s", category, offer.name, tostring(offer.id), tostring(offer.type), tostring(offer.price), result, detail or "")
	end

	-- the charge and history row every successful purchase must leave
	local function paid(taken, rows, price, name)
		if taken ~= price then
			return false, string.format("took %d coins, expected %d", taken, price)
		end
		if #rows ~= 1 or rows[1].amount ~= -price or rows[1].description:sub(1, #name) ~= name then
			return false, string.format("store history has %d new rows (first: %s %s)", #rows, rows[1] and rows[1].description or "-", rows[1] and rows[1].amount or "-")
		end
		return true
	end

	-- makes the offer buyable again (the bot may own it from an earlier run)
	local function prepare(pl, offer)
		if offer.type == T.OFFER_TYPE_OUTFIT or offer.type == T.OFFER_TYPE_OUTFIT_ADDON then
			pl:removeOutfit(offer.sexId.male)
			pl:removeOutfit(offer.sexId.female)
		elseif offer.type == T.OFFER_TYPE_MOUNT then
			pl:removeMount(offer.id)
		elseif offer.type == T.OFFER_TYPE_BLESSINGS or offer.type == T.OFFER_TYPE_ALLBLESSINGS then
			for i = 1, 10 do
				local n = pl:getBlessingCount(i)
				if n > 0 then
					pl:removeBlessing(i, n)
				end
			end
		elseif offer.type == T.OFFER_TYPE_CHARMS then
			pl:charmExpansion(false)
		elseif offer.type == T.OFFER_TYPE_PREYSLOT then
			pl:preyThirdSlot(false)
		elseif offer.type == T.OFFER_TYPE_HUNTINGSLOT then
			pl:taskHuntingThirdSlot(false)
		elseif offer.type == T.OFFER_TYPE_INSTANT_REWARD_ACCESS then
			pl:setCollectionTokens(0)
		elseif offer.type == T.OFFER_TYPE_TEMPLE then
			-- LunarisOT (the reward wall chat, 2026-10-08): a free square beside the temple square, in the temple's protection
			-- zone, so the teleport has to move the bot. On the temple square itself no teleport can happen; the Store took
			-- the coins anyway, and this test passed. It now refuses and refunds (purchases.lua).
			local temple = pl:getTown():getTemplePosition()
			for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
				local spot = Position(temple.x + d[1], temple.y + d[2], temple.z)
				local tile = Tile(spot)
				if tile and tile:hasFlag(TILESTATE_PROTECTIONZONE) and tile:queryAdd(pl) == RETURNVALUE_NOERROR and pl:teleportTo(spot) then
					break
				end
			end
		end
	end

	-- what the offer must have delivered; returns ok, detail. `state` holds values read before the purchase.
	local function delivered(pl, offer, state)
		local ty = offer.type
		if ty == T.OFFER_TYPE_ITEM or ty == T.OFFER_TYPE_ITEM_UNIQUE or ty == T.OFFER_TYPE_STACKABLE then
			local n = countOf(inboxItems(pl, offer.itemtype))
			return n == (offer.count or 1), string.format("store inbox has %d x item %d", n, offer.itemtype)
		elseif ty == T.OFFER_TYPE_CHARGES then
			local items = inboxItems(pl, offer.itemtype)
			local charges = items[1] and items[1]:getCharges() or -1
			return #items == 1 and charges == offer.charges, string.format("%d x item %d with %d charges (offer: %d)", #items, offer.itemtype, charges, offer.charges or -1)
		elseif ty == T.OFFER_TYPE_HOUSE or ty == T.OFFER_TYPE_ITEM_BED then
			local ids = type(offer.itemtype) == "table" and offer.itemtype or { offer.itemtype }
			for _, id in ipairs(ids) do
				local isCask = (id >= ITEM_HEALTH_CASK_START and id <= ITEM_HEALTH_CASK_END) or (id >= ITEM_MANA_CASK_START and id <= ITEM_MANA_CASK_END) or (id >= ITEM_SPIRIT_CASK_START and id <= ITEM_SPIRIT_CASK_END)
				local want = isCask and 1 or (offer.count or 1)
				local n = kitsFor(pl, id)
				if n ~= want or ItemType(id):getId() == 0 then
					return false, string.format("%d decoration kits for item %d (want %d, item exists: %s)", n, id, want, tostring(ItemType(id):getId() ~= 0))
				end
			end
			return true
		elseif ty == T.OFFER_TYPE_OUTFIT or ty == T.OFFER_TYPE_OUTFIT_ADDON then
			local lookType = pl:getSex() == PLAYERSEX_MALE and offer.sexId.male or offer.sexId.female
			return pl:hasOutfit(lookType, offer.addon or 0), "outfit " .. tostring(lookType) .. " addon " .. tostring(offer.addon)
		elseif ty == T.OFFER_TYPE_MOUNT then
			return pl:hasMount(offer.id), "mount " .. offer.id
		elseif ty == T.OFFER_TYPE_BLESSINGS then
			local n = pl:getBlessingCount(offer.blessid)
			local bless = Blessings.All[offer.blessid]
			if not bless or bless.name ~= offer.name then
				return false, string.format("blessing %d is '%s', not '%s'", offer.blessid, bless and bless.name or "none", offer.name)
			end
			return n == (offer.count or 1), string.format("blessing %d count %d", offer.blessid, n)
		elseif ty == T.OFFER_TYPE_ALLBLESSINGS then
			for i = 1, 8 do
				if pl:getBlessingCount(i) ~= (offer.count or 1) then
					return false, string.format("blessing %d count %d", i, pl:getBlessingCount(i))
				end
			end
			return true
		elseif ty == T.OFFER_TYPE_PREMIUM then
			if VipPerks and VipPerks.enabled then -- LunarisOT VIP time, not premium days (data/libs/systems/vip.lua)
				local added = (pl:getVipUntil() - math.max(state.vipUntil, os.time())) / 86400
				return math.abs(added - offer.validUntil) < 0.001 and pl:isVip() and pl:getPremiumDays() == state.premiumDays, string.format("%.3f VIP days added (offer: %d), premium days %d -> %d", added, offer.validUntil, state.premiumDays, pl:getPremiumDays())
			end
			local days = pl:getPremiumDays() - state.premiumDays
			return days == offer.validUntil, string.format("%d premium days added (offer: %d)", days, offer.validUntil)
		elseif ty == T.OFFER_TYPE_CHARMS then
			return pl:charmExpansion() == true, "charm expansion"
		elseif ty == T.OFFER_TYPE_PREYSLOT then
			return pl:preyThirdSlot() == true, "third prey slot"
		elseif ty == T.OFFER_TYPE_HUNTINGSLOT then
			return pl:taskHuntingThirdSlot() == true, "third hunting task slot"
		elseif ty == T.OFFER_TYPE_PREYBONUS then
			local n = pl:getPreyCards() - state.preyCards
			return n == offer.count, string.format("%d prey wildcards added", n)
		elseif ty == T.OFFER_TYPE_INSTANT_REWARD_ACCESS then
			return pl:getCollectionTokens() == offer.count, "instant reward tokens " .. pl:getCollectionTokens()
		elseif ty == T.OFFER_TYPE_TEMPLE then
			local temple = pl:getTown():getTemplePosition()
			return pl:getPosition() == temple, "position after temple teleport"
		end
		return false, "no delivery check for offer type " .. tostring(ty)
	end

	-- offers a character can own only once
	local ONCE = {
		[T.OFFER_TYPE_ITEM_UNIQUE] = true,
		[T.OFFER_TYPE_CHARMS] = true,
		[T.OFFER_TYPE_PREYSLOT] = true,
		[T.OFFER_TYPE_HUNTINGSLOT] = true,
		[T.OFFER_TYPE_MOUNT] = true,
		[T.OFFER_TYPE_OUTFIT] = true,
	}

	local SPECIAL = {
		[T.OFFER_TYPE_EXPBOOST] = true,
		[T.OFFER_TYPE_SEXCHANGE] = true,
		[T.OFFER_TYPE_NAMECHANGE] = true,
		[T.OFFER_TYPE_HIRELING] = true,
		[T.OFFER_TYPE_HIRELING_NAMECHANGE] = true,
		[T.OFFER_TYPE_HIRELING_SEXCHANGE] = true,
		[T.OFFER_TYPE_HIRELING_SKILL] = true,
		[T.OFFER_TYPE_HIRELING_OUTFIT] = true,
	}

	-- all offers in store order
	local queue, special = {}, {}
	for _, category in ipairs(GameStore.Categories) do
		for _, offer in ipairs(category.offers or {}) do
			if SPECIAL[offer.type] then
				special[offer.type] = special[offer.type] or {}
				table.insert(special[offer.type], offer)
			else
				queue[#queue + 1] = { category = category.name, offer = offer }
			end
		end
	end
	local specialCount = 0
	for _, list in pairs(special) do
		specialCount = specialCount + #list
	end
	t.log(string.format("%d offers bought one by one, %d in special flows", #queue, specialCount))

	local stats = {}
	local function stat(category, key)
		stats[category] = stats[category] or { bought = 0, refused = 0, failed = 0 }
		stats[category][key] = stats[category][key] + 1
	end

	local function buyGeneric(pl, entry)
		local offer, category = entry.offer, entry.category
		clearInbox(pl)
		prepare(pl, offer)
		local expectRefusal = pl:canBuyOffer(offer).disabled == 1 or offer.type == T.OFFER_TYPE_NONE
		local reason = pl:canBuyOffer(offer).disabledReason
		local state = { premiumDays = pl:getPremiumDays(), preyCards = pl:getPreyCards(), vipUntil = pl.getVipUntil and pl:getVipUntil() or 0 }
		setCoins(pl, offer.price + 100)
		local taken, rows = buy(pl, offer)
		if expectRefusal then
			if taken == 0 and #rows == 0 then
				stat(category, "refused")
				record(category, offer, "not buyable", reason)
			else
				stat(category, "failed")
				record(category, offer, "FAIL", "shown as not buyable but took " .. taken .. " coins")
				t.check(false, string.format("%s / %s: shown as not buyable (%s) but took %d coins", category, offer.name, reason, taken))
			end
			return
		end
		local okPaid, paidDetail = paid(taken, rows, offer.price, offer.name)
		local okDelivered, deliveredDetail = delivered(pl, offer, state)
		if okPaid and okDelivered and ONCE[offer.type] then
			-- owned now: a second purchase must be refused by the server, not only greyed out in the client
			setCoins(pl, offer.price + 100)
			local again = buy(pl, offer)
			if again ~= 0 then
				okDelivered, deliveredDetail = false, "bought a second time for " .. again .. " coins"
			end
		end
		if okPaid and okDelivered then
			stat(category, "bought")
			record(category, offer, "ok", deliveredDetail)
		else
			stat(category, "failed")
			local detail = (okPaid and "" or paidDetail .. "; ") .. (okDelivered and "" or "not delivered: " .. tostring(deliveredDetail))
			record(category, offer, "FAIL", detail)
			t.check(false, string.format("%s / %s (id %s, %d coins): %s", category, offer.name, tostring(offer.id), offer.price, detail))
		end
		if offer.type == T.OFFER_TYPE_PREMIUM then
			if VipPerks and VipPerks.enabled then
				pl:setVipUntil(0)
				pl:onRemoveVip()
			else
				pl:removePremiumDays(offer.validUntil)
			end
		end
	end

	local function finishGeneric(t)
		local names = {}
		for name in pairs(stats) do
			names[#names + 1] = name
		end
		table.sort(names)
		for _, name in ipairs(names) do
			local s = stats[name]
			t.check(s.failed == 0, string.format("%s: %d bought and delivered, %d not buyable (refused, no coins taken), %d failed", name, s.bought, s.refused, s.failed))
		end
	end

	local function offerOf(list, index)
		return list and list[index or 1]
	end

	-- XP boost: 30/45/90/180/360 coins, 5 a day, never while one is active; the shared offer keeps its price
	local function testExpBoost(t)
		local pl = Player(BOT)
		local offer = offerOf(special[T.OFFER_TYPE_EXPBOOST])
		if not offer then
			return t.check(false, "XP Boost offer exists")
		end
		pl:kv():remove(GameStore.Kv.expBoostCount)
		pl:setXpBoostTime(0)
		local prices = {}
		for i = 1, 5 do
			setCoins(pl, 1000)
			local taken, rows = buy(pl, offer)
			prices[#prices + 1] = taken
			local ok = paid(taken, rows, GameStore.ExpBoostValues[i], offer.name)
			if i == 1 then
				t.check(ok and pl:getXpBoostTime() == 3600, "XP boost 1 costs 30 and lasts 1 hour (took " .. taken .. ", boost " .. pl:getXpBoostTime() .. " s)")
				setCoins(pl, 1000)
				local takenActive = buy(pl, offer)
				t.check(takenActive == 0, "a second XP boost is refused while one is active (took " .. takenActive .. ")")
			end
			pl:setXpBoostTime(0)
		end
		t.check(table.concat(prices, "/") == "30/45/90/180/360", "XP boost prices over the day: " .. table.concat(prices, "/"))
		setCoins(pl, 1000)
		local taken = buy(pl, offer)
		t.check(taken == 0 and pl:getXpBoostTime() == 0, "a 6th XP boost the same day is refused (took " .. taken .. ")")
		t.check(offer.price == 30, "the shared XP boost offer still costs 30 for other players (" .. offer.price .. ")")
		pl:kv():remove(GameStore.Kv.expBoostCount)
		pl:setXpBoostTime(0)
		record("Boosts", offer, prices[5] == 360 and "ok" or "FAIL", "prices " .. table.concat(prices, "/"))
	end

	local function testSexChange(t)
		local pl = Player(BOT)
		local offer = offerOf(special[T.OFFER_TYPE_SEXCHANGE])
		local sex = pl:getSex()
		setCoins(pl, 1000)
		local taken, rows = buy(pl, offer)
		local ok = paid(taken, rows, offer.price, offer.name)
		t.check(ok and pl:getSex() ~= sex, "Character Sex Change: took " .. taken .. " coins, sex " .. sex .. " -> " .. pl:getSex())
		setCoins(pl, 1000)
		buy(pl, offer)
		t.check(pl:getSex() == sex, "a second sex change turns the bot back")
		record("Extra Services", offer, ok and "ok" or "FAIL", "")
	end

	-- inbox rules: a full store inbox refuses the purchase without taking coins
	local function testFullInbox(t)
		local pl = Player(BOT)
		local inbox = pl:getStoreInbox()
		local max = inbox:getMaxCapacity()
		if max > 2000 then
			return t.log("store inbox holds " .. max .. " items: full-inbox check skipped")
		end
		clearInbox(pl)
		for _ = 1, max - 1 do
			inbox:addItem(3264, 1, INDEX_WHEREEVER, FLAG_NOLIMIT) -- sword
		end
		local bed
		for _, entry in ipairs(queue) do
			if entry.offer.type == T.OFFER_TYPE_ITEM_BED then
				bed = entry.offer
				break
			end
		end
		setCoins(pl, 1000)
		local taken = buy(pl, bed)
		t.check(taken == 0 and kitsFor(pl, bed.itemtype[1]) == 0, string.format("a bed (2 boxes) with 1 free inbox slot of %d is refused (took %d coins)", max, taken))
		clearInbox(pl)
	end

	local modalHandler
	local function answerModal(pl, buttonId, choiceId)
		local windows = ModalWindows[pl:getId()]
		local id = 0
		for windowId in pairs(windows or {}) do
			id = math.max(id, windowId)
		end
		if id == 0 then
			return false
		end
		modalHandler(pl, id, buttonId, choiceId)
		return true
	end

	local hireling
	local function testHirelings(t)
		local pl = Player(BOT)
		modalHandler = t.capture("data/scripts/creaturescripts/others/modal_window_helper.lua")[1].onModalWindow
		clearInbox(pl)
		local offer = offerOf(special[T.OFFER_TYPE_HIRELING])
		local count = pl:getHirelingsCount()
		setCoins(pl, 1000)
		local taken = buy(pl, offer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_OTHER)
		t.check(taken == 0 and pl:getHirelingsCount() == count, "Hireling Apprentice: the first step only asks for a name (took " .. taken .. ")")
		local rows
		taken, rows = buy(pl, offer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_HIRELING, { "Storehelper", HIRELING_SEX.MALE })
		local hirelings = pl:getHirelings()
		hireling = hirelings[#hirelings]
		local ok = paid(taken, rows, offer.price, offer.name) and pl:getHirelingsCount() == count + 1 and #inboxItems(pl, HIRELING_LAMP) == 1
		t.check(ok, string.format("Hireling Apprentice: took %d coins, %d hirelings, lamp in the store inbox: %d", taken, pl:getHirelingsCount(), #inboxItems(pl, HIRELING_LAMP)))
		record("Hirelings", offer, ok and "ok" or "FAIL", "")

		for _, kind in ipairs({ { T.OFFER_TYPE_HIRELING_SKILL, "hireling-skills", GetHirelingSkillNameById, pl.hasHirelingSkill }, { T.OFFER_TYPE_HIRELING_OUTFIT, "hireling-outfits", GetHirelingOutfitNameById, pl.hasHirelingOutfit } }) do
			for _, o in ipairs(special[kind[1]] or {}) do
				local name = kind[3](o.id)
				pl:kv():scoped(kind[2]):remove(name)
				setCoins(pl, 2000)
				local tk, rw = buy(pl, o)
				local okPaid, detail = paid(tk, rw, o.price, o.name)
				local has = kind[4](pl, name) and true or false
				if not (okPaid and has) then
					t.check(false, string.format("%s: %s, unlocked: %s", o.name, detail or "paid", tostring(has)))
				end
				record(kind[1] == T.OFFER_TYPE_HIRELING_SKILL and "Hirelings" or "Hirelings Dresses", o, (okPaid and has) and "ok" or "FAIL", name)
			end
			t.check(true, #(special[kind[1]] or {}) .. " hireling " .. (kind[1] == T.OFFER_TYPE_HIRELING_SKILL and "skills" or "dresses") .. " checked (failures listed above)")
		end

		-- name change: the purchase asks for the name, then a window picks the hireling; the coins go on "Select"
		local nameOffer = offerOf(special[T.OFFER_TYPE_HIRELING_NAMECHANGE])
		setCoins(pl, 1000)
		buy(pl, nameOffer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE, { "Storehelpertwo" })
		t.after(1500, function(t)
			local p2 = Player(BOT)
			local before, historyId = coins(p2), lastHistoryId()
			t.check(answerModal(p2, 1, 1), "Hireling Name Change opens the hireling selection window")
			local okName = paid(before - coins(p2), historySince(historyId), nameOffer.price, nameOffer.name) and hireling.name == "Storehelpertwo"
			t.check(okName, "Hireling Name Change: took " .. (before - coins(p2)) .. " coins, hireling is now " .. hireling.name)
			record("Hirelings", nameOffer, okName and "ok" or "FAIL", "")

			local sexOffer = offerOf(special[T.OFFER_TYPE_HIRELING_SEXCHANGE])
			local sex = hireling.sex
			setCoins(p2, 1000)
			buy(p2, sexOffer)
			t.after(1500, function(t)
				local p3 = Player(BOT)
				local b, h = coins(p3), lastHistoryId()
				t.check(answerModal(p3, 1, 1), "Hireling Sex Change opens the hireling selection window")
				local okSex = paid(b - coins(p3), historySince(h), sexOffer.price, sexOffer.name) and hireling.sex ~= sex
				t.check(okSex, "Hireling Sex Change: took " .. (b - coins(p3)) .. " coins, sex " .. sex .. " -> " .. hireling.sex)
				record("Hirelings", sexOffer, okSex and "ok" or "FAIL", "")
				t.after(500, t.nextStep)
			end)
		end)
	end

	local function removeHireling(pl)
		if not hireling then
			return
		end
		db.query("DELETE FROM `player_hirelings` WHERE `id` = " .. hireling:getId())
		for list in pairs({ [HIRELINGS] = true, [PLAYER_HIRELINGS[pl:getGuid()] or {}] = true }) do
			for i = #list, 1, -1 do
				if list[i] == hireling then
					table.remove(list, i)
				end
			end
		end
		clearInbox(pl)
	end

	local function writeResults()
		local file = io.open("../logs/p2_store-results.csv", "w")
		if file then
			file:write(table.concat(results, "\n"), "\n")
			file:close()
		end
	end

	-- name change last: it logs the bot out
	local function testNameChange(t)
		local pl = Player(BOT)
		local offer = offerOf(special[T.OFFER_TYPE_NAMECHANGE])
		setCoins(pl, 1000)
		local taken = buy(pl, offer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_OTHER)
		t.check(taken == 0 and pl:getName() == BOT, "Character Name Change: the first step only asks for the name (took " .. taken .. ")")
		for _, bad in ipairs({ "GOD", "Ab?cd", "Name[x]", "Demon", "Zeño" }) do
			taken = buy(pl, offer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE, { bad })
			t.check(taken == 0 and pl:getName() == BOT, "Character Name Change to '" .. bad .. "' is refused (took " .. taken .. ")")
		end
		local guid = pl:getGuid()
		local rows
		taken, rows = buy(pl, offer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE, { NEW_NAME:lower() })
		local okPaid = paid(taken, rows, offer.price, offer.name)
		t.after(3000, function(t)
			local resultId = db.storeQuery("SELECT `name` FROM `players` WHERE `id` = " .. guid)
			local name = resultId and Result.getString(resultId, "name") or "?"
			if resultId then
				Result.free(resultId)
			end
			local ok = okPaid and name == NEW_NAME and not Player(BOT)
			t.check(ok, "Character Name Change: took " .. taken .. " coins, the bot was logged out and is now '" .. name .. "'")
			record("Extra Services", offer, ok and "ok" or "FAIL", name)
			writeResults()
			t.done()
		end)
	end

	-- run the generic offers in batches (one server tick each), then the special flows
	local steps = { testExpBoost, testSexChange, testFullInbox, testHirelings }
	local stepIndex = 0
	function t.nextStep(t)
		local pl = Player(BOT)
		if not pl then
			t.check(false, BOT .. " logged out during the test")
			writeResults()
			return t.done()
		end
		stepIndex = stepIndex + 1
		local step = steps[stepIndex]
		if not step then
			removeHireling(pl)
			setCoins(pl, 0)
			return testNameChange(t)
		end
		step(t)
		if step ~= testHirelings then
			t.after(200, t.nextStep)
		end
	end

	local index = 0
	local function batch(t)
		local pl = Player(BOT)
		if not pl then
			t.check(false, BOT .. " logged out during the test")
			writeResults()
			return t.done()
		end
		for _ = 1, 20 do
			index = index + 1
			local entry = queue[index]
			if not entry then
				clearInbox(pl)
				finishGeneric(t)
				return t.after(200, t.nextStep)
			end
			local ok, err = pcall(buyGeneric, pl, entry)
			if not ok then
				stat(entry.category, "failed")
				record(entry.category, entry.offer, "FAIL", "Lua error: " .. tostring(err))
				t.check(false, entry.category .. " / " .. entry.offer.name .. ": Lua error " .. tostring(err))
			end
		end
		t.after(50, batch)
	end
	batch(t)
end
