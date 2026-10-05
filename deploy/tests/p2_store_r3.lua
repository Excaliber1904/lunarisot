-- Astra 02, round 3: the game's fixes. Bot Tester 1; GOD runs the staff commands (captured, not registered). Failures
-- are stood in for by stubbing one engine call at a time (an inbox that refuses, a coin write the database refuses).
--   A-29: /vip removedays with 30 days in the game's cache and 120 in the database (the website added 90): 60 removed,
--         60 left (it removed everything), and "all removed" only when the VIP really ended
--   A-30: an item the Store inbox refuses is not counted as delivered (the helper said it was): nil, a Store purchase
--         fails (its price comes back), a split amount comes back whole, the Moon Hunts shop keeps its Moon Marks, the
--         GM's /inbox add says so; and new stacks no longer merge into old ones
--   A-31: a give-back where one coin kind failed logs only what is still missing (it named both amounts)
--   A-32: a split payment whose give-back failed says so (to the buyer and in the log); a hireling purchase whose
--         give-back failed tells the buyer to contact support (it said "try again later")
--   A-33: a new hireling whose lamp can't be delivered leaves no row behind (it was loaded at the next start, with no
--         lamp); the start-up return of a hireling whose owner lost the house changes nothing unless the lamp arrived
-- Coins, VIP time, the Store inbox, the hireling rows and the Moon Hunts state are put back at the end.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 30 p2_store_r3
local ROPE, MANA_POTION = 3003, 268
local TEST_HIRELING = -7730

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

local function number(query)
	local resultId = db.storeQuery(query)
	local n = -1
	if resultId then
		n = Result.getNumber(resultId, "n")
		Result.free(resultId)
	end
	return n
end

local function contains(list, item)
	for _, other in ipairs(list) do
		if other == item then
			return true
		end
	end
	return false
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
	local god, p = t.player, Player("Bot Tester 1")
	if not t.check(p ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local MH = MoonHunts
	local name, guid, accountId = p:getName(), p:getGuid(), p:getAccountId()
	local inbox = p:getStoreInbox()
	local startRegular, startTransferable = p:getTibiaCoins(), p:getTransferableCoins()
	local vipStart = number("SELECT `vip_until` AS `n` FROM `accounts` WHERE `id` = " .. accountId)
	local boughtStart = number("SELECT `vip_days_bought` AS `n` FROM `accounts` WHERE `id` = " .. accountId)
	local hirelingRowsStart = number("SELECT COUNT(*) AS `n` FROM `player_hirelings` WHERE `player_id` = " .. guid)
	local inboxStart = {}
	for _, item in ipairs(inbox:getItems()) do
		inboxStart[#inboxStart + 1] = item
	end
	local real = {
		addItemEx = Container.addItemEx,
		containerAddItem = Container.addItem,
		addTibiaCoins = Player.addTibiaCoins,
		addTransferableCoins = Player.addTransferableCoins,
		removeTransferableCoins = Player.removeTransferableCoins,
		addNewHireling = Player.addNewHireling,
		sendText = Player.sendTextMessage,
		sendCancel = Player.sendCancelMessage,
		loggerError = logger.error,
	}
	local said, logged, added = {}, {}, {}
	Player.sendTextMessage = function(self, kind, text, ...)
		if self:getId() == god:getId() and type(text) == "string" then
			said[#said + 1] = text
		end
		return real.sendText(self, kind, text, ...)
	end
	Player.sendCancelMessage = function(self, text, ...)
		if self:getId() == god:getId() and type(text) == "string" then
			said[#said + 1] = text
		end
		return real.sendCancel(self, text, ...)
	end
	logger.error = function(fmt, ...)
		local args, i = { ... }, 0
		logged[#logged + 1] = (tostring(fmt):gsub("{}", function()
			i = i + 1
			return tostring(args[i])
		end))
		return real.loggerError(fmt, ...)
	end
	local function lastSaid()
		return said[#said] or "(nothing)"
	end
	local function lastLogged()
		return logged[#logged] or "(nothing)"
	end
	local function talk(file, words)
		for _, c in ipairs(t.capture(file)) do
			for _, arg in ipairs(c.args) do
				if arg == words then
					return c
				end
			end
		end
	end
	local function inboxCount(id)
		return inbox:getItemCountById(id)
	end
	local function wipeHunts()
		db.query("DELETE FROM `lunaris_hunts_progress` WHERE `player_id` = " .. guid)
		db.query("DELETE FROM `lunaris_hunts_players` WHERE `player_id` = " .. guid)
		db.query("DELETE FROM `lunaris_hunts_log` WHERE `player_id` = " .. guid)
		MH.players[guid] = nil
	end
	local function restore()
		Container.addItemEx = real.addItemEx
		Container.addItem = real.containerAddItem
		Player.addTibiaCoins = real.addTibiaCoins
		Player.addTransferableCoins = real.addTransferableCoins
		Player.removeTransferableCoins = real.removeTransferableCoins
		Player.addNewHireling = real.addNewHireling
		Player.sendTextMessage = real.sendText
		Player.sendCancelMessage = real.sendCancel
		logger.error = real.loggerError
	end
	-- an inbox that refuses: every item ("all"), or only the nth addItemEx call from now on
	local function refuse(mode)
		local calls = 0
		Container.addItemEx = function(self, item, ...)
			calls = calls + 1
			if self == inbox and (mode == "all" or calls == mode) then
				return RETURNVALUE_NOTPOSSIBLE
			end
			return real.addItemEx(self, item, ...)
		end
	end
	local function refuseLamps()
		Container.addItem = function(self, id, ...)
			if id == HIRELING_LAMP then
				return false
			end
			return real.containerAddItem(self, id, ...)
		end
	end

	local ok, err = pcall(function()
		-- A-29 -------------------------------------------------------------------------------------------------------------
		local vip = talk("data/scripts/talkactions/god/manage_vip.lua", "/vip")
		local now = os.time()
		p:setVipUntil(now + 30 * 86400) -- the game's cache: 30 days
		db.query(string.format("UPDATE `accounts` SET `vip_until` = `vip_until` + %d WHERE `id` = %d", 90 * 86400, accountId)) -- the website, meanwhile
		vip.onSay(god, "/vip", "removedays, " .. name .. ", 60")
		local left = number("SELECT `vip_until` AS `n` FROM `accounts` WHERE `id` = " .. accountId) - os.time()
		t.check(math.abs(left - 60 * 86400) <= 5 and p:isVip(), string.format("30 days in the cache, 120 in the database, a GM removes 60: %.2f days left (want 60; it removed all) (%s)", left / 86400, lastSaid()))
		vip.onSay(god, "/vip", "removedays, " .. name .. ", 100")
		t.check(not p:isVip() and lastSaid() == "You removed all VIP days from " .. name .. ".", "removing more than is left ends the VIP and says so (" .. lastSaid() .. ")")

		-- A-30 -------------------------------------------------------------------------------------------------------------
		local ropes = inboxCount(ROPE)
		refuse("all")
		local refused = p:addItemStoreInbox(ROPE, 1, true, false)
		local okBuy, errBuy = pcall(GameStore.processItemPurchase, p, ROPE, 1, true, false)
		Container.addItemEx = real.addItemEx
		t.check(refused == nil and not okBuy and type(errBuy) == "table" and inboxCount(ROPE) == ropes,
			"an inbox that refuses: the helper says nil (it returned the item), and a Store purchase fails, so its price comes back (it was kept)")

		local potions = inboxCount(MANA_POTION)
		refuse(2)
		local split = p:addItemStoreInbox(MANA_POTION, 250, true, false)
		Container.addItemEx = real.addItemEx
		t.check(split == nil and inboxCount(MANA_POTION) == potions, string.format("250 mana potions, the 2nd stack refused: nothing stays (%d, want %d; the 1st stack stayed)", inboxCount(MANA_POTION), potions))
		local seed = inbox:addItem(MANA_POTION, 20, INDEX_WHEREEVER, FLAG_IGNOREAUTOSTACK)
		local whole = p:addItemStoreInbox(MANA_POTION, 250, true, false)
		t.check(whole ~= nil and inboxCount(MANA_POTION) == potions + 270 and seed and seed:getCount() == 20,
			"the same without a refusal: all 250 arrive in stacks of their own (the 20 already there stay 20)")

		wipeHunts()
		MH.load(p)
		local s = MH.state(p)
		s.earned, s.marks = 100000, 100
		local packs = inboxCount(9604)
		refuse("all")
		local bought, text = MH.buy(p, "moon-backpack")
		Container.addItemEx = real.addItemEx
		t.check(not bought and s.marks == 100 and inboxCount(9604) == packs, string.format("the Moon Hunts shop with an inbox that refuses: no backpack, the 100 Moon Marks kept (%d; they were taken) (%s)", s.marks, tostring(text)))
		bought = MH.buy(p, "moon-backpack")
		t.check(bought and s.marks == 50 and inboxCount(9604) == packs + 1, "and once the inbox takes it: the backpack for 50 Moon Marks")

		local inboxCmd = talk("data/scripts/talkactions/god/inbox_command.lua", "/inbox")
		refuse("all")
		inboxCmd.onSay(god, "/inbox", name .. ", add, " .. ROPE)
		Container.addItemEx = real.addItemEx
		t.check(lastSaid() == name .. "'s Store inbox refused rope (" .. ROPE .. ")." and inboxCount(ROPE) == ropes, "/inbox add when the inbox refuses: the GM is told (" .. lastSaid() .. ")")

		-- A-31 -------------------------------------------------------------------------------------------------------------
		setCoins(p, 0, 0)
		Player.addTransferableCoins = function()
			return nil
		end
		local back = p:refundOffer({ price = 50, regular = 40, transferable = 10 })
		Player.addTransferableCoins = real.addTransferableCoins
		t.check(back == false and lastLogged():find("could not give back 0 coins and 10 transferable coins", 1, true) and p:getTibiaCoins() == 40,
			"40 Lunari given back, 10 transferable coins refused: the log names only the 10 (" .. lastLogged() .. ")")
		Player.addTibiaCoins = function()
			return nil
		end
		back = p:refundOffer({ price = 50, regular = 40, transferable = 10 })
		Player.addTibiaCoins = real.addTibiaCoins
		t.check(back == false and lastLogged():find("could not give back 40 coins and 0 transferable coins", 1, true) and p:getTransferableCoins() == 10,
			"the other way round: only the 40 Lunari (" .. lastLogged() .. ")")

		-- A-32 -------------------------------------------------------------------------------------------------------------
		setCoins(p, 10, 20)
		local offer = { id = 1, name = "test offer", price = 25, coinType = GameStore.CoinType.Coin, type = GameStore.OfferTypes.OFFER_TYPE_ITEM }
		Player.removeTransferableCoins = function()
			return nil
		end
		Player.addTibiaCoins = function()
			return nil
		end
		local paid, lost = p:payForOffer(offer)
		Player.removeTransferableCoins = real.removeTransferableCoins
		Player.addTibiaCoins = real.addTibiaCoins
		t.check(paid == nil and lost == true and lastLogged():find("took 10 coins and could not give them back", 1, true),
			"10 Lunari taken, the transferable part refused, the 10 not given back: reported (it said only \"not enough coins\") (" .. lastLogged() .. ")")
		local hirelingOffer = findOffer(function(o)
			return o.type == GameStore.OfferTypes.OFFER_TYPE_HIRELING
		end)
		if t.check(hirelingOffer ~= nil, "the Store sells hirelings") then
			setCoins(p, hirelingOffer.price, 0)
			Player.addNewHireling = function()
				return false
			end
			Player.addTibiaCoins = function()
				return nil
			end
			local okHire, errHire = pcall(GameStore.processHirelingPurchase, p, hirelingOffer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_HIRELING, "Testaroni", 0)
			Player.addNewHireling = real.addNewHireling
			Player.addTibiaCoins = real.addTibiaCoins
			local message = type(errHire) == "table" and errHire.message or tostring(errHire)
			t.check(not okHire and message:find("contact support", 1, true) ~= nil, "a hireling whose lamp failed and whose price could not be given back: \"contact support\" (it said \"try again later\") (" .. message .. ")")
		end

		-- A-33 -------------------------------------------------------------------------------------------------------------
		refuseLamps()
		local hired = p:addNewHireling("Mirabel", 0)
		Container.addItem = real.containerAddItem
		local rowsAfter = number("SELECT COUNT(*) AS `n` FROM `player_hirelings` WHERE `player_id` = " .. guid)
		t.check(hired == false and rowsAfter == hirelingRowsStart and #p:getHirelings() == hirelingRowsStart, string.format("a new hireling whose lamp the inbox refuses: no row left behind (%d rows, want %d)", rowsAfter, hirelingRowsStart))
		hired = p:addNewHireling("Mirabel", 0)
		local newest = number("SELECT MAX(`id`) AS `n` FROM `player_hirelings` WHERE `player_id` = " .. guid)
		t.check(hired and hired.id == newest, "and with the lamp: the hireling gets its own new row's id (" .. tostring(hired and hired.id) .. ")")
		if hired then
			db.query("DELETE FROM `player_hirelings` WHERE `id` = " .. tonumber(hired.id))
			for list in pairs({ [HIRELINGS] = true, [PLAYER_HIRELINGS[guid] or {}] = true }) do
				for i = #list, 1, -1 do
					if list[i] == hired then
						table.remove(list, i)
					end
				end
			end
		end

		local spot
		for _, house in ipairs(Game.getHouses()) do
			if house:getOwnerGuid() ~= guid then
				local tiles = house:getTiles()
				if tiles and tiles[1] then
					spot = tiles[1]:getPosition()
					break
				end
			end
		end
		if t.check(spot ~= nil, "found a house tile the bot does not own") then
			local lost = Hireling:new({ id = TEST_HIRELING, player_id = guid, name = "Houselost", active = 1, posx = spot.x, posy = spot.y, posz = spot.z })
			refuseLamps()
			local spawned = Hireling.checkHouseAccess(lost)
			Container.addItem = real.containerAddItem
			t.check(not spawned and lost.active == 1 and lost.posx == spot.x, "the owner lost the house and the lamp is refused: nothing changes, it tries again at the next start (it went inactive, no lamp)")
			spawned = Hireling.checkHouseAccess(lost)
			local lamp = false
			for _, item in ipairs(inbox:getItems()) do
				if item:getId() == HIRELING_LAMP and tonumber(item:getCustomAttribute("Hireling")) == TEST_HIRELING then
					lamp = true
				end
			end
			t.check(not spawned and lost.active == 0 and lost.posx == 0 and lamp, "and when the lamp arrives: into the lamp, in the Store inbox")
		end
	end)
	restore()
	if not ok then
		t.check(false, "no script error: " .. tostring(err and (err.message or err)))
	end

	-- the bot as it was
	wipeHunts()
	for _, item in ipairs(inbox:getItems()) do
		if not contains(inboxStart, item) then
			item:remove()
		end
	end
	setCoins(p, startRegular, startTransferable)
	p:setVipUntil(vipStart)
	db.query(string.format("UPDATE `accounts` SET `vip_days_bought` = %d WHERE `id` = %d", boughtStart, accountId))
	t.check(p:getTibiaCoins() == startRegular and p:getTransferableCoins() == startTransferable and #inbox:getItems() == #inboxStart
		and number("SELECT COUNT(*) AS `n` FROM `player_hirelings` WHERE `player_id` = " .. guid) == hirelingRowsStart, "coins, VIP time, the Store inbox and the hireling rows are back as before")
	t.done()
end
