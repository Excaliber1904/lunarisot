-- VIP and Loyalty v2, step 1 (owner D78, 2026-10-04; deploy/VIP-LOYALTY-PLAN.md section 5): LunarisOT's loyalty in the
-- game (data/libs/systems/loyalty.lua). Bot Tester 1's account is set by deploy\tests\p2_loyalty_v2.ps1 before the bot
-- logs in: 95 days old with 30 VIP days bought = 3 + 1 = 4 points, Lantern Bearer (+12%). Checks:
--   the settings, the ladder (D78), the engine's own points (the account's age in days, for the Cyclopedia badges);
--   the login's title and bonus, the look text, !serverinfo, the login line;
--   a Store VIP purchase counts at once; a GM's /vip gift doesn't; a Founder pack's VIP counts at its delivery; VIP
--   bought on the website (a row change) arrives with the minute sync; a lower count (a refunded Founder pack) lowers
--   the title; no points, no title; the top.
-- The test changes the account's row as it goes; the wrapper puts it back.
local BOT = "Bot Tester 1"
local DAY = 86400

local LADDER = { -- the owner's ladder (D78): name, points, bonus
	{ "Moonlit Wanderer", 1, 4 },
	{ "Night Watcher", 2, 8 },
	{ "Lantern Bearer", 3, 12 },
	{ "Crescent Guardian", 5, 16 },
	{ "Moonsworn Ranger", 7, 20 },
	{ "Silver Sentinel", 9, 25 },
	{ "Keeper of the Tides", 12, 30 },
	{ "Starwarden", 15, 35 },
	{ "Eclipse Sage", 18, 40 },
	{ "Celestial Savant", 21, 45 },
	{ "Luminary of Lunaris", 24, 50 },
}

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

local function accountRow(accountId)
	local row
	local resultId = db.storeQuery("SELECT `creation`, `vip_until`, `vip_days_bought` FROM `accounts` WHERE `id` = " .. accountId)
	if resultId then
		row = { creation = Result.getNumber(resultId, "creation"), vipUntil = Result.getNumber(resultId, "vip_until"), vipDaysBought = Result.getNumber(resultId, "vip_days_bought") }
		Result.free(resultId)
	end
	return row or {}
end

-- the account's row as the website would change it; then the character reads it fresh (as at a login)
local function setAccount(pl, creation, vipDaysBought)
	db.query(string.format("UPDATE `accounts` SET `creation` = %d, `vip_days_bought` = %d WHERE `id` = %d", creation, vipDaysBought, pl:getAccountId()))
	pl:syncVip(true)
end

local function infoLines(pl)
	local lines, set = {}, {}
	for line in (TibiaOTServerInfoText(pl) .. "\n"):gmatch("(.-)\n") do
		lines[#lines + 1] = line
		set[line] = true
	end
	return lines, set
end

local function loyaltySection(lines)
	local section, inside = {}, false
	for _, line in ipairs(lines) do
		if line == "Loyalty" then
			inside = true
		elseif inside and line == "" then
			break
		elseif inside then
			section[#section + 1] = line
		end
	end
	return section
end

local function titleIs(t, pl, name, bonus, text)
	return t.check(pl:getLoyaltyTitle() == name and pl:getLoyaltyBonus() == bonus, string.format("%s: '%s' +%d%% (title '%s', bonus %d)", text, name, bonus, pl:getLoyaltyTitle(), pl:getLoyaltyBonus()))
end

return function(t)
	local bot = Player(BOT)
	if not t.check(bot ~= nil, BOT .. " is online") then
		return t.done()
	end
	local accountId = bot:getAccountId()

	-- the settings ----------------------------------------------------------------------------------------------------------
	t.check(configManager.getBoolean(configKeys.LOYALTY_ENABLED), "loyalty is on")
	t.check(configManager.getNumber(configKeys.LOYALTY_POINTS_PER_CREATION_DAY) == 1, "the engine's own points are the account's age in days (loyaltyPointsPerCreationDay 1: the Cyclopedia's Account Age badges count them as days)")
	t.check(configManager.getNumber(configKeys.LOYALTY_POINTS_PER_PREMIUM_DAY_SPENT) == 0 and configManager.getNumber(configKeys.LOYALTY_POINTS_PER_PREMIUM_DAY_PURCHASED) == 0, "Canary's premium-day points stay 0 (free premium days are not VIP)")
	t.check(configManager.getFloat(configKeys.LOYALTY_BONUS_PERCENTAGE_MULTIPLIER) == 1, "bonus multiplier 1.0 (the website's page shows the ladder as it is)")
	local column = db.storeQuery("SHOW COLUMNS FROM `accounts` LIKE 'vip_days_bought'")
	t.check(column ~= false and column ~= nil, "accounts.vip_days_bought exists (data/libs/systems/vip.lua)")
	if column then
		Result.free(column)
	end

	-- the ladder ------------------------------------------------------------------------------------------------------------
	local same = #Loyalty.titles == #LADDER and Loyalty.daysPerPoint == 30
	for i, row in ipairs(LADDER) do
		local title = Loyalty.titles[i]
		same = same and title ~= nil and title.name == row[1] and title.points == row[2] and title.bonus == row[3]
	end
	t.check(same, "the ladder is the owner's (D78): 11 moon titles, 1 point per 30 days, Moonlit Wanderer +4% at 1 point up to Luminary of Lunaris +50% at 24")

	-- the login (the wrapper made the account 95 days old with 30 VIP days bought) --------------------------------------
	local row = accountRow(accountId)
	local ageDays = math.floor((os.time() - row.creation) / DAY)
	t.check(ageDays == 95 and row.vipDaysBought == 30, string.format("the wrapper set the account: %d days old, %d VIP days bought", ageDays, row.vipDaysBought))
	t.check(bot:getLoyaltyPoints() == ageDays, string.format("the engine's own points: the account's age in days (%d)", bot:getLoyaltyPoints()))
	local god = t.player
	local godRow = accountRow(god:getAccountId())
	t.check(god:getLoyaltyPoints() == math.floor((os.time() - godRow.creation) / DAY), string.format("the god's too (%d)", god:getLoyaltyPoints()))
	titleIs(t, bot, "Lantern Bearer", 12, "the login gave 4 points (3 from time, 1 from VIP)")
	local look = bot:getDescription(1)
	t.check(look:find("He is a Lantern Bearer.", 1, true) or look:find("She is a Lantern Bearer.", 1, true), "the look text: " .. look)
	t.check(Loyalty.loginMessage(bot:getLoyalty()) == "Loyalty: Lantern Bearer, +12% on all skills (4 points: 3 from time, 1 from VIP). Next: Crescent Guardian at 5 points.", "the login line: " .. Loyalty.loginMessage(bot:getLoyalty()))
	local lines = infoLines(bot)
	local section = loyaltySection(lines)
	local expected = { "1 point per 30 days", "+1 per 30 days of VIP", "Top: +50% at 24 points", "You: Lantern Bearer, +12%", "4 points (3 + 1 VIP)", "Next title at 5 points" }
	t.check(table.concat(section, "|") == table.concat(expected, "|"), "!serverinfo's Loyalty section: " .. table.concat(section, " / "))
	local longest = 0
	for _, line in ipairs(lines) do
		longest = math.max(longest, #line)
	end
	t.check(longest <= TibiaOTServerInfo.MAX_LINE, string.format("!serverinfo: no line longer than %d letters (%d)", TibiaOTServerInfo.MAX_LINE, longest))

	-- a Store VIP purchase counts at once ---------------------------------------------------------------------------------
	local offer
	for _, category in ipairs(GameStore.Categories) do
		for _, o in ipairs(category.offers or {}) do
			if o.id == 3030 then
				offer = o
			end
		end
	end
	if not t.check(offer ~= nil, "the Store sells 30 days of VIP (offer 3030)") then
		return t.done()
	end
	setCoins(bot, offer.price)
	bot:kv():set(GameStore.Kv.purchaseCooldown, 0)
	local values, i = { offer.id, 0 }, 0
	local function nextValue()
		i = i + 1
		return values[i]
	end
	parseBuyStoreOffer(bot:getId(), { getU32 = nextValue, getByte = nextValue, getU16 = nextValue, getString = nextValue })
	row = accountRow(accountId)
	t.check(bot:getTibiaCoins() == 0 and row.vipDaysBought == 60, string.format("the purchase took %d coins and counted 30 VIP days bought (%d)", offer.price, row.vipDaysBought))
	titleIs(t, bot, "Crescent Guardian", 16, "at once, without logging out: 5 points")

	-- a GM's gift doesn't count -------------------------------------------------------------------------------------------
	local vipBefore = row.vipUntil
	local talk
	for _, object in ipairs(t.capture("data/scripts/talkactions/god/manage_vip.lua")) do
		if object.kind == "TalkAction" then
			talk = object
		end
	end
	talk.onSay(god, "/vip", "adddays, " .. BOT .. ", 30")
	row = accountRow(accountId)
	t.check(math.abs(row.vipUntil - vipBefore - 30 * DAY) <= 5 and row.vipDaysBought == 60, string.format("/vip adddays gave 30 VIP days (%+.1f) but counted none for loyalty (%d)", (row.vipUntil - vipBefore) / DAY, row.vipDaysBought))
	titleIs(t, bot, "Crescent Guardian", 16, "the title stays")

	-- a Founder pack's VIP counts (delivered at the first login after the launch, data/libs/systems/founder.lua) ----------
	local FOUNDER_PAYMENT = 999999001 -- a made-up payment id; the wrapper removes the row too
	local now = os.time()
	db.query("DELETE FROM `lunaris_founders` WHERE `payment_id` = " .. FOUNDER_PAYMENT)
	db.query(string.format("INSERT INTO `lunaris_founders` (`account_id`, `payment_id`, `pack`, `name`, `coins`, `vip_days`, `deliver_after`, `created_at`) VALUES (%d, %d, 'test', 'Loyalty Test', 0, 60, %d, %d)", accountId, FOUNDER_PAYMENT, now - 60, now))
	vipBefore = accountRow(accountId).vipUntil
	bot:checkFounderOnLogin()
	row = accountRow(accountId)
	t.check(math.abs(row.vipUntil - vipBefore - 60 * DAY) <= 5 and row.vipDaysBought == 120, string.format("a Founder pack's 60 VIP days: VIP %+.1f days, counted for loyalty (%d)", (row.vipUntil - vipBefore) / DAY, row.vipDaysBought))
	titleIs(t, bot, "Moonsworn Ranger", 20, "at once: 3 + 4 = 7 points")
	db.query("DELETE FROM `lunaris_founders` WHERE `payment_id` = " .. FOUNDER_PAYMENT)
	bot:checkFounderOnLogin() -- no pack left: the Founder mark goes
	bot:kv():remove(Founder.kvItems)

	-- VIP bought on the website (only the row changes) arrives with the minute sync ---------------------------------------
	db.query(string.format("UPDATE `accounts` SET `vip_days_bought` = %d WHERE `id` = %d", 180, accountId))
	t.log("the account now has 180 VIP days bought, as a website purchase leaves it: waiting 61 s for the minute's cache")
	t.after(61000, function(t)
		bot = Player(BOT)
		if not t.check(bot ~= nil, BOT .. " is still online") then
			return t.done()
		end
		local sync
		for _, object in ipairs(t.capture("data/scripts/globalevents/tibiaot_vip_sync.lua")) do
			if object.kind == "GlobalEvent" then
				sync = object
			end
		end
		sync.onThink(60000)
		titleIs(t, bot, "Silver Sentinel", 25, "the minute sync gave the new title (3 + 6 = 9 points)")
		t.check(not bot:updateLoyalty(), "nothing more to change after that")

		-- a lower count (a refunded Founder pack's VIP days) lowers the title
		setAccount(bot, os.time() - 95 * DAY - 2 * 3600, 0)
		t.check(bot:updateLoyalty(), "a lower count changes the title")
		titleIs(t, bot, "Lantern Bearer", 12, "3 points from time")

		-- no points, no title
		setAccount(bot, os.time() - 10 * DAY, 0)
		bot:updateLoyalty()
		titleIs(t, bot, "", 0, "a 10-day-old account without VIP bought")
		look = bot:getDescription(1)
		local anyTitle = false
		for _, entry in ipairs(LADDER) do
			anyTitle = anyTitle or look:find(entry[1], 1, true) ~= nil
		end
		t.check(not anyTitle, "the look text has no title: " .. look)
		section = loyaltySection((infoLines(bot)))
		expected = { "1 point per 30 days", "+1 per 30 days of VIP", "Top: +50% at 24 points", "You: no title yet", "0 points (0 + 0 VIP)", "Next title at 1 point" }
		t.check(table.concat(section, "|") == table.concat(expected, "|"), "!serverinfo without a title: " .. table.concat(section, " / "))

		-- the top
		setAccount(bot, os.time() - 365 * DAY - 2 * 3600, 360)
		bot:updateLoyalty()
		titleIs(t, bot, "Luminary of Lunaris", 50, "a year old with a year of VIP bought: 12 + 12 = 24 points")
		t.check(Loyalty.loginMessage(bot:getLoyalty()) == "Loyalty: Luminary of Lunaris, +50% on all skills (24 points: 12 from time, 12 from VIP). The highest title.", "the login line: " .. Loyalty.loginMessage(bot:getLoyalty()))
		section = loyaltySection((infoLines(bot)))
		expected = { "1 point per 30 days", "+1 per 30 days of VIP", "Top: +50% at 24 points", "You: Luminary of Lunaris, +50%", "24 points (12 + 12 VIP)" }
		t.check(table.concat(section, "|") == table.concat(expected, "|"), "!serverinfo at the top: " .. table.concat(section, " / "))
		t.done()
	end)
end
