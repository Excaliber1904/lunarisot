-- Astra 02 A-01: the Store takes the price before it delivers. It delivered first and charged after, so when the charge
-- failed (the coins spent elsewhere meanwhile, e.g. VIP bought on the website) the goods stayed. Bot Tester 1 buys;
-- Bot Tester 2's account receives the coin transfer. Four cases:
--   1. a hireling rename whose coins were spent while its selection window was open: the name stays, nothing is taken
--      (and the same rename with the coins: the name changes, 250 Lunari taken)
--   2. an offer whose charge fails after the balance check passed: nothing delivered, nothing taken
--   3. an offer whose delivery fails after the charge: the coins come back exactly (Lunari and transferable coins)
--   4. a coin transfer whose debit fails: the receiver gets nothing
-- Coins, transferable coins and mounts are put back at the end.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 20 p2_store_pay_first
local RECEIVER = "Bot Tester 2"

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

local function findOffer(pred)
	for _, category in ipairs(GameStore.Categories) do
		for _, offer in ipairs(category.offers or {}) do
			if pred(offer) then
				return offer
			end
		end
	end
end

return function(t)
	local p = Player("Bot Tester 1")
	if not t.check(p ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local T = GameStore.OfferTypes
	local startRegular, startTransferable = p:getTibiaCoins(), p:getTransferableCoins()
	local receiverStart = accountTransferable(RECEIVER)
	local addedMount
	local realSelection = Player.sendHirelingSelectionModal
	local realCanPay = Player.canPayForOffer
	local realRemoveTransferable = Player.removeTransferableCoinsBalance
	local realMountPurchase = GameStore.processMountPurchase

	local function restore()
		Player.sendHirelingSelectionModal = realSelection
		Player.canPayForOffer = realCanPay
		Player.removeTransferableCoinsBalance = realRemoveTransferable
		GameStore.processMountPurchase = realMountPurchase
	end

	local function finish(t)
		restore()
		if addedMount and p:hasMount(addedMount) then
			p:removeMount(addedMount)
		end
		setCoins(p, startRegular, startTransferable)
		local now = accountTransferable(RECEIVER)
		if now ~= receiverStart then
			db.query(string.format("UPDATE `accounts` a JOIN `players` pl ON pl.`account_id` = a.`id` SET a.`coins_transferable` = %d WHERE pl.`name` = %s", receiverStart, db.escapeString(RECEIVER)))
		end
		t.check(p:getTibiaCoins() == startRegular and p:getTransferableCoins() == startTransferable and accountTransferable(RECEIVER) == receiverStart, "the coins of both accounts are back as before")
		t.done()
	end

	local ok, err = pcall(function()
		-- 2. the charge fails after the balance check passed (the check said yes once, as when the coins were still
		-- there): nothing delivered, nothing taken
		local mountOffer = findOffer(function(o)
			return o.type == T.OFFER_TYPE_MOUNT and o.price and o.price > 0 and not p:hasMount(o.id)
		end)
		if t.check(mountOffer ~= nil, "found a mount offer Bot Tester 1 does not have") then
			setCoins(p, mountOffer.price - 1, 0)
			local said = 0
			Player.canPayForOffer = function(pl, price, coinType)
				said = said + 1
				if said == 1 then
					return true -- the balance check before the purchase
				end
				return realCanPay(pl, price, coinType)
			end
			p:kv():set(GameStore.Kv.purchaseCooldown, 0)
			parseBuyStoreOffer(p:getId(), stubMsg({ mountOffer.id, 0 }))
			Player.canPayForOffer = realCanPay
			if p:hasMount(mountOffer.id) then
				addedMount = mountOffer.id
			end
			t.check(not p:hasMount(mountOffer.id) and p:getTibiaCoins() == mountOffer.price - 1, string.format("%s: the charge failed, so no mount and no coins taken (%d left)", mountOffer.name, p:getTibiaCoins()))

			-- 3. the delivery fails after the charge: the coins come back exactly, from both kinds
			setCoins(p, mountOffer.price - 10, 30)
			GameStore.processMountPurchase = function()
				error({ code = 0, message = "test: the delivery failed" })
			end
			p:kv():set(GameStore.Kv.purchaseCooldown, 0)
			parseBuyStoreOffer(p:getId(), stubMsg({ mountOffer.id, 0 }))
			GameStore.processMountPurchase = realMountPurchase
			t.check(not p:hasMount(mountOffer.id) and p:getTibiaCoins() == mountOffer.price - 10 and p:getTransferableCoins() == 30, string.format("a failed delivery gives back what it took: %d Lunari and %d transferable coins (want %d and 30)", p:getTibiaCoins(), p:getTransferableCoins(), mountOffer.price - 10))

			-- (and the normal purchase still works: the mount, the price taken, Lunari first)
			p:kv():set(GameStore.Kv.purchaseCooldown, 0)
			parseBuyStoreOffer(p:getId(), stubMsg({ mountOffer.id, 0 }))
			if p:hasMount(mountOffer.id) then
				addedMount = mountOffer.id
			end
			t.check(p:hasMount(mountOffer.id) and p:getTibiaCoins() == 0 and p:getTransferableCoins() == 20, string.format("a normal purchase: the mount, %d Lunari then 10 transferable coins taken (%d and %d left)", mountOffer.price - 10, p:getTibiaCoins(), p:getTransferableCoins()))
		end

		-- 4. a coin transfer whose debit fails: the receiver gets nothing
		setCoins(p, 0, 10)
		Player.removeTransferableCoinsBalance = function()
			return false
		end
		parseTransferableCoins(p:getId(), stubMsg({ RECEIVER, 10 }))
		Player.removeTransferableCoinsBalance = realRemoveTransferable
		t.check(accountTransferable(RECEIVER) == receiverStart and p:getTransferableCoins() == 10, "a coin transfer whose debit fails gives the receiver nothing")
	end)
	if not ok then
		t.check(false, "no script error in cases 2-4: " .. tostring(err and (err.message or err)))
	end

	-- 1. the hireling rename: its selection window comes 550 ms after the purchase message
	local renameOffer = findOffer(function(o)
		return o.type == T.OFFER_TYPE_HIRELING_NAMECHANGE
	end)
	if not t.check(renameOffer ~= nil, "the store has a Hireling Name Change offer") then
		return finish(t)
	end
	local captured = {}
	Player.sendHirelingSelectionModal = function(pl, title, message, callback, data)
		captured[#captured + 1] = { callback = callback, data = data }
	end
	local function fakeHireling(name)
		return setmetatable({ active = 0, name = name, id = -1 }, {
			__index = {
				getId = function(self)
					return self.id
				end,
				getName = function(self)
					return self.name
				end,
				save = function() -- (the Lua fixes chat, 2026-10-16: a paid rename saves the hireling's row, finding (187))
					return true
				end,
			},
		})
	end
	setCoins(p, renameOffer.price, 0)
	local okBuy, errBuy = pcall(GameStore.processHirelingChangeNamePurchase, p, renameOffer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE, "Testaroni")
	t.check(okBuy, "the rename purchase opens the selection" .. (okBuy and "" or (": " .. tostring(errBuy and (errBuy.message or errBuy)))))
	t.after(900, function(t)
		local first = captured[1]
		if not t.check(first ~= nil, "the hireling selection window was sent") then
			return finish(t)
		end
		-- the coins are spent while the window is open (here: taken away), then the hireling is picked
		setCoins(p, renameOffer.price - 1, 0)
		local hireling = fakeHireling("Old Hireling")
		local okPick, errPick = pcall(first.callback, p:getId(), first.data, hireling)
		t.check(okPick and hireling.name == "Old Hireling" and p:getTibiaCoins() == renameOffer.price - 1, string.format("coins spent before picking: the hireling keeps its name ('%s'), nothing taken (%d left)%s", hireling.name, p:getTibiaCoins(), okPick and "" or (": " .. tostring(errPick))))
		-- with the coins there: the name changes and the price is taken
		setCoins(p, renameOffer.price, 0)
		local paidHireling = fakeHireling("Old Hireling")
		local okPaid, errPaid = pcall(first.callback, p:getId(), first.data, paidHireling)
		t.check(okPaid and paidHireling.name == "Testaroni" and p:getTibiaCoins() == 0, string.format("with the coins: renamed to '%s', %d Lunari taken%s", paidHireling.name, renameOffer.price, okPaid and "" or (": " .. tostring(errPaid))))
		finish(t)
	end)
end
