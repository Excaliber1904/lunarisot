-- A namelocked character's free rename follows the website's name rules too (owner, 2026-10-04, D77), and the name it
-- leaves is reserved for good. With "Bot Tester 10" (no coins): the GM command's effect (the kv "namelock", then
-- CheckNamelock as at a login), a refused name changes nothing, a fine one renames the bot for free, the old name is
-- reserved for good ("This name isn't allowed."), and the namelock is gone. The rename logs the bot out. Run with
-- deploy\tests\p2_name_rules_store.ps1 (after p2_name_rules_store; it renames the bot back and removes what this left).
local BOT = "Bot Tester 10"
local NEW_NAME = "Zorvald Meriton"
local NOT_ALLOWED = "This name isn't allowed. Please pick another one."

return function(t)
	local p = Player(BOT)
	if not t.check(p ~= nil, BOT .. " is online") then
		return t.done()
	end
	local guid = p:getGuid()
	local accountId = p:getAccountId()
	local offer
	for _, category in ipairs(GameStore.Categories) do
		for _, o in ipairs(category.offers or {}) do
			if o.type == GameStore.OfferTypes.OFFER_TYPE_NAMECHANGE then
				offer = o
			end
		end
	end
	if not t.check(offer ~= nil, "the Store sells a Character Name Change") then
		return t.done()
	end
	local function stubMsg(values)
		local i = 0
		local function nextValue()
			i = i + 1
			return values[i]
		end
		return { getU32 = nextValue, getByte = nextValue, getU16 = nextValue, getString = nextValue }
	end
	local function buy(pl, newName)
		pl:kv():set(GameStore.Kv.purchaseCooldown, 0)
		parseBuyStoreOffer(pl:getId(), stubMsg({ offer.id, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE, newName }))
	end
	local function accountCoins()
		local coins = -1
		local id = db.storeQuery("SELECT `coins` + `coins_transferable` AS `c` FROM `accounts` WHERE `id` = " .. accountId)
		if id then
			coins = Result.getNumber(id, "c")
			Result.free(id)
		end
		return coins
	end

	p:removeTibiaCoins(p:getTibiaCoins())
	if p:getTransferableCoins() > 0 then
		p:removeTransferableCoins(p:getTransferableCoins())
	end
	p:kv():set("namelock", "name rules test")
	CheckNamelock(p)
	t.check(Tile(p:getPosition()):hasFlag(TILESTATE_PROTECTIONZONE), "the namelock holds the bot in its temple (a protection zone)")

	buy(p, "fvck")
	t.check(p:getName() == BOT and p:kv():get("namelock") ~= nil, "a namelocked character can't pick a vulgar name either (\"Fvck\"): the name and the namelock stay")
	buy(p, "lunaris support")
	t.check(p:getName() == BOT, "nor a staff-like one (\"Lunaris Support\")")

	buy(p, NEW_NAME:lower())
	t.after(3000, function(t)
		local name, reason = "?", "none"
		local id = db.storeQuery("SELECT `name` FROM `players` WHERE `id` = " .. guid)
		if id then
			name = Result.getString(id, "name")
			Result.free(id)
		end
		id = db.storeQuery("SELECT `reason` FROM `lunaris_old_names` WHERE `name` = " .. db.escapeString(BOT) .. " AND `player_id` = " .. guid .. " ORDER BY `id` DESC LIMIT 1")
		if id then
			reason = Result.getString(id, "reason")
			Result.free(id)
		end
		local lockLeft = false
		id = db.storeQuery("SELECT 1 FROM `kv_store` WHERE `key_name` = " .. db.escapeString("player." .. guid .. ".namelock"))
		if id then
			lockLeft = true
			Result.free(id)
		end
		t.check(name == NEW_NAME and accountCoins() == 0 and not Player(BOT), string.format("the namelocked bot picked \"%s\" for free (no coins needed), renamed and logged out", NEW_NAME))
		t.check(reason == "namelock" and GameStore.reservedNameReason(BOT, 0) == "namelock" and GameStore.reservedNameReason(BOT, guid) == "namelock",
			"the locked name \"" .. BOT .. "\" is reserved for good (" .. reason .. "), for the character itself too (the message: \"" .. NOT_ALLOWED .. "\", p2_name_rules_store)")
		t.check(not lockLeft, "the namelock is gone after the rename")
		t.done()
	end)
end
