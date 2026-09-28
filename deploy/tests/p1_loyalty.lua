-- Phase 1: loyalty (pillar 3: earned with time, never bought). The engine computes points at login as
-- account age in days x loyaltyPointsPerCreationDay (+ premium-day terms, both 0: VIP days must not buy loyalty);
-- data/libs/functions/player.lua turns points into a title and a skill bonus (+5% per 360 points, max +50% at 3600,
-- real Tibia's table). With 7 points a day: first bonus on day 52, the maximum on day 515 (about 17 months).
-- Needs 1 bot.
return function(t)
	local perDay = configManager.getNumber(configKeys.LOYALTY_POINTS_PER_CREATION_DAY)
	t.check(configManager.getBoolean(configKeys.LOYALTY_ENABLED), "loyalty is enabled")
	t.check(perDay == 7, "7 loyalty points per day of account age (" .. perDay .. ")")
	t.check(configManager.getNumber(configKeys.LOYALTY_POINTS_PER_PREMIUM_DAY_SPENT) == 0 and configManager.getNumber(configKeys.LOYALTY_POINTS_PER_PREMIUM_DAY_PURCHASED) == 0, "premium/VIP days give no loyalty points")
	t.check(configManager.getFloat(configKeys.LOYALTY_BONUS_PERCENTAGE_MULTIPLIER) == 1, "bonus multiplier 1.0 (real Tibia's percentages)")
	t.check(math.ceil(360 / perDay) == 52 and math.ceil(3600 / perDay) == 515, string.format("first bonus after %d days, maximum after %d days", math.ceil(360 / perDay), math.ceil(3600 / perDay)))

	-- the engine's points for real accounts of different ages (the god's and a bot's account)
	for _, p in ipairs({ t.player, Player("Bot Tester 1") }) do
		if p then
			local resultId = db.storeQuery("SELECT `creation` FROM `accounts` WHERE `id` = " .. p:getAccountId())
			local creation = resultId and Result.getNumber(resultId, "creation") or 0
			if resultId then
				Result.free(resultId)
			end
			local age = math.floor((os.time() - creation) / 86400)
			t.check(p:getLoyaltyPoints() == age * perDay, string.format("%s: account %d days old -> %d points (engine: %d)", p:getName(), age, age * perDay, p:getLoyaltyPoints()))
		end
	end

	-- the Lua bonus/title table at the boundaries, on a bot with its points replaced for the call
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local realGetPoints = Player.getLoyaltyPoints
	local cases = {
		{ points = 0, bonus = 0 },
		{ points = 359, bonus = 0 },
		{ points = 360, bonus = 5 },
		{ points = 1800, bonus = 25 },
		{ points = 3599, bonus = 45 },
		{ points = 3600, bonus = 50 },
		{ points = 100000, bonus = 50 },
		{ points = 50, title = "Scout of Tibia" },
		{ points = 7000, title = "Enlightened of Tibia" },
	}
	for _, case in ipairs(cases) do
		Player.getLoyaltyPoints = function(p)
			return p:getId() == bot:getId() and case.points or realGetPoints(p)
		end
		local ok, err = pcall(Player.initializeLoyaltySystem, bot)
		Player.getLoyaltyPoints = realGetPoints
		if case.bonus then
			t.check(ok and bot:getLoyaltyBonus() == case.bonus, string.format("%d points -> +%d%% skills (%s)", case.points, case.bonus, ok and tostring(bot:getLoyaltyBonus()) or tostring(err)))
		else
			t.check(ok and bot:getLoyaltyTitle() == case.title, string.format("%d points -> title '%s' (%s)", case.points, case.title, ok and bot:getLoyaltyTitle() or tostring(err)))
		end
	end
	bot:initializeLoyaltySystem()
	t.done()
end
