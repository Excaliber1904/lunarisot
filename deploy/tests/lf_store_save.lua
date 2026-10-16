-- The Lua fixes chat (2026-10-16, part B5; engine chat M's finding (187); the owner's answer to "Confirm two engine
-- points" (1): keep m10 as built, "save right after"): the Store takes the coins from the account in the database at
-- once, while the goods (the Store inbox's items, a hireling's lamp, skill or outfit as a player key) waited in memory
-- for the player's next save; a crash or a failed save before it lost them with the coins gone. Now the player is saved
-- right after a purchase, and a paid hireling rename or sex change saves the hireling's row too.
-- Bot Tester 1 on server 2 buys a stackable offer of one stack (potions) through the real purchase code (parseBuyStoreOffer, fed a stub of the
-- client's buy message, as p2_store_pay_first does), from a fresh copy of data/libs/gamestore/parsers.lua (dofile: the
-- live server's functions are not touched). Checks:
--   S1 [saved]: right after the purchase the database holds the coins taken AND the item in the Store inbox
--       (player_items), before any other save;
--   S2 (a save that fails): a test trigger refuses Bot Tester 1's players row at a marker balance (as em10_kv_held),
--       so the save after the purchase fails: the coins are taken, the item is still in the inbox in memory (not lost,
--       not given twice, not refunded), the database has no new item; with the trigger gone the next save writes it;
--   S3 [saved]: a paid hireling rename (purchases.lua's selection callback, a stand-in hireling) saves the hireling's
--       row at once.
-- With logs\lf-store-old\parsers.lua and purchases.lua present (copies of the files before the fix, written by the
-- caller), S1 and S3 also run on them and must fail there ("before the fix this fails").
-- Expected [error] lines (S2's failed save, on purpose): MariaDB's "Query:" and "MySQL error [1114]", "Error occurred
-- during transaction", "Error occurred saving player", "Failed to save player Bot Tester 1.".
-- Put back on every path: the trigger dropped (also at the start), the items removed, the coins, the bank balance and
-- the purchase cooldown key as they were, the store history rows of the run deleted, the bot saved.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 30 lf_store_save
local TRIGGER = "lunaris_lf187_refuse"
local MARK = 7770187 -- the bank balance at which the trigger refuses Bot Tester 1's row
local OLD_DIR = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/lf-store-old/"

local function stubMsg(values)
	local i = 0
	local function nextValue()
		i = i + 1
		return values[i]
	end
	return { getU32 = nextValue, getByte = nextValue, getU16 = nextValue, getString = nextValue }
end

local function scalar(query, column)
	local resultId = db.storeQuery(query)
	if not resultId then
		return nil
	end
	local value = Result.getNumber(resultId, column)
	Result.free(resultId)
	return value
end

local function fileExists(path)
	local f = io.open(path, "r")
	if f then
		f:close()
		return true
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
	if not t.check(configManager.getNumber(configKeys.GAME_PORT) == 7272, "on server 2 (its own database): the trigger never reaches server 1") then
		return t.done()
	end
	local p = Player("Bot Tester 1")
	if not t.check(p ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local guid, account = p:getGuid(), p:getAccountId()
	local T = GameStore.OfferTypes
	local offer = findOffer(function(o)
		return o.type == T.OFFER_TYPE_STACKABLE and type(o.itemtype) == "number" and o.price and o.price > 0 and o.price <= 1000 and (o.count or 1) <= ItemType(o.itemtype):getStackSize()
	end)
	if not t.check(offer ~= nil, "found a stackable offer of one stack for 1000 coins or less (one stack, one row)") then
		return t.done()
	end
	local itemtype = offer.itemtype

	local function itemsInDb()
		return scalar(string.format("SELECT COUNT(*) AS `n` FROM `player_items` WHERE `player_id` = %d AND `itemtype` = %d", guid, itemtype), "n") or -1
	end
	local function coinsInDb()
		return scalar(string.format("SELECT `coins` FROM `accounts` WHERE `id` = %d", account), "coins") or -1
	end
	local function inboxCount()
		local inbox = p:getStoreInbox()
		local n = 0
		for _, item in ipairs(inbox and inbox:getItems(true) or {}) do
			if item:getId() == itemtype then
				n = n + 1
			end
		end
		return n
	end
	local function dropTrigger()
		return db.query("DROP TRIGGER IF EXISTS `" .. TRIGGER .. "`")
	end

	-- what is put back
	dropTrigger()
	local startRegular, startTransferable = p:getTibiaCoins(), p:getTransferableCoins()
	local startBalance = p:getBankBalance()
	local startCooldown = p:kv():get(GameStore.Kv.purchaseCooldown)
	local startInbox = inboxCount()
	local realSelection = Player.sendHirelingSelectionModal
	local startHistory = scalar("SELECT COALESCE(MAX(`id`), 0) AS `n` FROM `store_history`", "n") or 0

	local function setCoins(regular)
		local tr = p:getTransferableCoins()
		if tr > 0 then
			p:removeTransferableCoins(tr)
		end
		local current = p:getTibiaCoins()
		if current > regular then
			p:removeTibiaCoins(current - regular)
		elseif current < regular then
			p:addTibiaCoins(regular - current)
		end
	end

	local function removeBought()
		local inbox = p:getStoreInbox()
		local extra = inboxCount() - startInbox
		for _, item in ipairs(inbox and inbox:getItems(true) or {}) do
			if extra <= 0 then
				break
			end
			if item:getId() == itemtype then
				item:remove()
				extra = extra - 1
			end
		end
	end

	local function putBack()
		Player.sendHirelingSelectionModal = realSelection
		dropTrigger()
		removeBought()
		p:setBankBalance(startBalance)
		setCoins(startRegular)
		if startTransferable > 0 then
			p:addTransferableCoins(startTransferable)
		end
		if startCooldown == nil then
			p:kv():remove(GameStore.Kv.purchaseCooldown)
		else
			p:kv():set(GameStore.Kv.purchaseCooldown, startCooldown)
		end
		db.query("DELETE FROM `store_history` WHERE `id` > " .. startHistory .. " AND `account_id` = " .. account)
		p:save()
	end

	-- one purchase of the offer with the parsers module at `path`; returns the database's items and coins right after
	local function buy(path)
		local parsing = dofile(path)
		setCoins(offer.price)
		p:kv():set(GameStore.Kv.purchaseCooldown, 0)
		parsing.parseBuyStoreOffer(p:getId(), stubMsg({ offer.id, 0 }))
		return itemsInDb(), coinsInDb()
	end

	local ok, err = pcall(function()
		local baseItems = itemsInDb()
		t.check(baseItems >= 0, string.format("before: %d such items in the database, %d in the inbox", baseItems, startInbox))

		-- S1 on the files before the fix (when the caller wrote them): no save, the goods not in the database
		if fileExists(OLD_DIR .. "parsers.lua") then
			local items, coins = buy(OLD_DIR .. "parsers.lua")
			t.check(inboxCount() == startInbox + 1 and p:getTibiaCoins() == 0, string.format("S1 on the old code: the purchase went through in memory (inbox %d, coins %d)", inboxCount(), p:getTibiaCoins()))
			t.check(not (items == baseItems + 1 and coins == 0), string.format("before the fix this fails: [saved] S1 right after the purchase the database has the coins taken (%d) and the item (%d of %d)", coins, items, baseItems + 1))
			removeBought()
			p:save()
			baseItems = itemsInDb()
		else
			t.check(true, "NOTE: no copies of the files before the fix in logs\\lf-store-old (the old-code leg is skipped)")
		end

		-- S1 now
		local items, coins = buy("data/libs/gamestore/parsers.lua")
		t.check(inboxCount() == startInbox + 1, string.format("S1: the item is in the Store inbox (%d)", inboxCount()))
		t.check(items == baseItems + 1 and coins == 0, string.format("[saved] S1 right after the purchase the database has the coins taken (%d) and the item (%d of %d)", coins, items, baseItems + 1))

		-- S2: the save after the purchase fails
		t.check(db.query("CREATE TRIGGER `" .. TRIGGER .. "` BEFORE UPDATE ON `players` FOR EACH ROW BEGIN IF NEW.`id` = " .. guid .. " AND NEW.`balance` = " .. MARK .. " THEN SIGNAL SQLSTATE 'HY000' SET MYSQL_ERRNO = 1114, MESSAGE_TEXT = 'lunaris lf187 test: the table is full'; END IF; END"), "S2: the test trigger refuses Bot Tester 1's row at the balance " .. MARK)
		p:setBankBalance(MARK)
		local before = itemsInDb()
		items, coins = buy("data/libs/gamestore/parsers.lua")
		t.check(coins == 0 and items == before, string.format("S2: the save failed: the coins are taken (%d) and the database has no new item (%d of %d)", coins, items, before))
		t.check(inboxCount() == startInbox + 2, string.format("S2: the item is still in the inbox in memory, not lost or given twice (%d, want %d)", inboxCount(), startInbox + 2))
		t.check(p:getTibiaCoins() == 0, "S2: no coins given back for goods the player has")
		dropTrigger()
		p:setBankBalance(startBalance)
		p:save()
		t.check(itemsInDb() == before + 1, string.format("S2: with the trigger gone the next save writes it (%d of %d)", itemsInDb(), before + 1))

		-- S3: a paid hireling rename saves the hireling's row at once
		local renameOffer = findOffer(function(o)
			return o.type == T.OFFER_TYPE_HIRELING_NAMECHANGE
		end)
		if t.check(renameOffer ~= nil, "S3: the store has a Hireling Name Change offer") then
			-- every selection window comes ~550 ms after its purchase, through the stub active then: one stub queues them
			-- in order (the old module's purchase is made first), each with its own module's callback (put back in putBack)
			local windows = {}
			Player.sendHirelingSelectionModal = function(pl, title, message, callback, data)
				windows[#windows + 1] = { callback = callback, data = data }
			end
			local function standIn()
				local h = { active = 0, name = "Old Hireling", id = -1, saved = 0 }
				return setmetatable(h, {
					__index = {
						getId = function(self)
							return self.id
						end,
						getName = function(self)
							return self.name
						end,
						save = function(self)
							self.saved = self.saved + 1
							return true
						end,
					},
				})
			end
			local legs = {}
			if fileExists(OLD_DIR .. "purchases.lua") then
				legs[#legs + 1] = { old = true, module = dofile(OLD_DIR .. "purchases.lua") }
			end
			legs[#legs + 1] = { old = false, module = dofile("data/libs/gamestore/purchases.lua") }
			for _, leg in ipairs(legs) do
				leg.ok = pcall(leg.module.processHirelingChangeNamePurchase, p, renameOffer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE, "Testaroni")
			end
			t.after(900, function(t)
				Player.sendHirelingSelectionModal = realSelection
				local fine, err2 = pcall(function()
					t.check(#windows == #legs, string.format("S3: a selection window per rename (%d of %d)", #windows, #legs))
					for i, leg in ipairs(legs) do
						local hireling = standIn()
						setCoins(renameOffer.price)
						local window = windows[i]
						local okPick, errPick = false, "no selection window"
						if window then
							okPick, errPick = pcall(window.callback, p:getId(), window.data, hireling)
						end
						local renamed = leg.ok and okPick and hireling.name == "Testaroni" and p:getTibiaCoins() == 0
						local what = string.format("[saved] S3 a paid hireling rename saves the hireling's row at once (renamed %s, saved %d time(s))%s", tostring(renamed), hireling.saved, okPick and "" or (": " .. tostring(errPick)))
						if leg.old then
							t.check(renamed, "S3 on the old code: the paid rename went through in memory")
							t.check(not (renamed and hireling.saved == 1), "before the fix this fails: " .. what)
						else
							t.check(renamed and hireling.saved == 1, what)
						end
					end
				end)
				if not fine then
					t.check(false, "no script error in S3: " .. tostring(err2))
				end
				putBack()
				t.check((scalar("SELECT COUNT(*) AS `n` FROM `information_schema`.`TRIGGERS` WHERE `TRIGGER_NAME` = 'lunaris_lf187_refuse'", "n") or -1) == 0 and p:getTibiaCoins() == startRegular and p:getBankBalance() == startBalance and inboxCount() == startInbox, "put back: the trigger dropped, the coins, the bank balance and the inbox as before")
				t.done()
			end)
			return
		end
		putBack()
		t.done()
	end)
	if not ok then
		t.check(false, "no script error: " .. tostring(err and (err.message or err)))
		putBack()
		t.done()
	end
end
