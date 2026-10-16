-- TibiaOT: LunarisOT loyalty (owner D78, 2026-10-04; the plan deploy/VIP-LOYALTY-PLAN.md, section 3.2).
--
-- Loyalty points belong to the account, so every character has them:
--   1 for every 30 days of the account's age (accounts.creation, whole days as the engine counts them), and
--   1 for every 30 days of VIP bought (accounts.vip_days_bought: the Store, the website, a Founder pack; counted when
--   bought; a GM's /vip gift doesn't count; data/libs/systems/vip.lua).
-- The highest title reached gives the engine's loyalty title (the Cyclopedia, the look text "He is a ...") and its bonus:
-- a share of the tries and mana spent so far, added to every skill and magic level (the engine, player.cpp).
-- The website shows the same ladder (website/plugins/lunaris-payments/lib/Loyalty.php; a test compares the two).
-- The engine's own loyalty points (player:getLoyaltyPoints(): the account's age in days, loyaltyPointsPerCreationDay = 1)
-- only feed the Cyclopedia's badges; nothing here reads them.
Loyalty = {
	daysPerPoint = 30,
	-- the owner's ladder (D78): moon titles, +4% a title up to Moonsworn Ranger, then +5% a title, up to +50% (owner,
	-- 2026-10-05: "Let's actually do 50 percent for the skill")
	titles = {
		{ name = "Moonlit Wanderer", points = 1, bonus = 4 },
		{ name = "Night Watcher", points = 2, bonus = 8 },
		{ name = "Lantern Bearer", points = 3, bonus = 12 },
		{ name = "Crescent Guardian", points = 5, bonus = 16 },
		{ name = "Moonsworn Ranger", points = 7, bonus = 20 },
		{ name = "Silver Sentinel", points = 9, bonus = 25 },
		{ name = "Keeper of the Tides", points = 12, bonus = 30 },
		{ name = "Starwarden", points = 15, bonus = 35 },
		{ name = "Eclipse Sage", points = 18, bonus = 40 },
		{ name = "Celestial Savant", points = 21, bonus = 45 },
		{ name = "Luminary of Lunaris", points = 24, bonus = 50 },
	},
}

-- the skill bonus a title gives (0 without one), with Canary's loyaltyBonusPercentageMultiplier (1.0: the website's page
-- shows the ladder as it is, so deploy/tests/p2_loyalty_v2.lua requires 1.0)
function Loyalty.bonusOf(title)
	if not title then
		return 0
	end
	return math.floor(title.bonus * configManager.getFloat(configKeys.LOYALTY_BONUS_PERCENTAGE_MULTIPLIER))
end

-- an account's loyalty from its creation time and the VIP days it bought:
-- { ageDays, timePoints, vipPoints, points, title, nextTitle } (title and nextTitle: rows of Loyalty.titles, or nil)
function Loyalty.compute(creation, vipDaysBought, now)
	local ageDays = math.max(0, math.floor(((now or os.time()) - creation) / 86400))
	local timePoints = math.floor(ageDays / Loyalty.daysPerPoint)
	local vipPoints = math.floor(math.max(0, vipDaysBought) / Loyalty.daysPerPoint)
	local loyalty = { ageDays = ageDays, timePoints = timePoints, vipPoints = vipPoints, points = timePoints + vipPoints }
	for _, title in ipairs(Loyalty.titles) do
		if loyalty.points >= title.points then
			loyalty.title = title
		elseif not loyalty.nextTitle then
			loyalty.nextTitle = title
		end
	end
	return loyalty
end

local function pointsText(count)
	return count == 1 and "1 point" or string.format("%d points", count)
end

-- "9 points: 6 from time, 3 from VIP", "6 points from time", "3 points from VIP"
function Loyalty.pointsText(loyalty)
	if loyalty.vipPoints == 0 then
		return pointsText(loyalty.points) .. " from time"
	elseif loyalty.timePoints == 0 then
		return pointsText(loyalty.points) .. " from VIP"
	end
	return string.format("%s: %d from time, %d from VIP", pointsText(loyalty.points), loyalty.timePoints, loyalty.vipPoints)
end

-- the login line, for a character with a title
function Loyalty.loginMessage(loyalty)
	local text = string.format("Loyalty: %s, +%d%% on all skills (%s).", loyalty.title.name, Loyalty.bonusOf(loyalty.title), Loyalty.pointsText(loyalty))
	if loyalty.nextTitle then
		return text .. string.format(" Next: %s at %d points.", loyalty.nextTitle.name, loyalty.nextTitle.points)
	end
	return text .. " The highest title."
end

-- this character's loyalty (the account's row is read at most once a minute, data/libs/systems/vip.lua)
function Player.getLoyalty(self)
	local account = self:getVipAccountData()
	return Loyalty.compute(account.creation, account.vipDaysBought)
end

-- sets the loyalty title and bonus; at login (data/scripts/creaturescripts/player/login.lua) with the login line, while
-- playing (Player.updateLoyalty) silently
function Player.initializeLoyaltySystem(self, silent)
	if not configManager.getBoolean(configKeys.LOYALTY_ENABLED) then
		return true
	end
	-- (the quality backlog chat, 2026-10-15: an account whose row could not be read yet keeps its title: unknown is no
	-- new account; data/libs/systems/vip.lua)
	if self:getVipAccountData().unknown then
		return true
	end
	local loyalty = self:getLoyalty()
	self:setLoyaltyTitle(loyalty.title and loyalty.title.name or "")
	self:setLoyaltyBonus(Loyalty.bonusOf(loyalty.title))
	if not silent and loyalty.title then
		self:sendTextMessage(MESSAGE_STATUS, Loyalty.loginMessage(loyalty))
	end
	return true
end

-- a title reached (or lost) while playing: by the account's age, VIP bought in the Store or on the website, a refunded
-- Founder pack. Called every minute (data/scripts/globalevents/tibiaot_vip_sync.lua) and right after VIP is bought in the
-- game (Player.addVipDaysBought). Returns true when the title changed.
function Player.updateLoyalty(self)
	if not configManager.getBoolean(configKeys.LOYALTY_ENABLED) then
		return false
	end
	-- (the quality backlog chat, 2026-10-15: an account whose row could not be read yet keeps its title: unknown is no
	-- new account; data/libs/systems/vip.lua)
	if self:getVipAccountData().unknown then
		return false
	end
	local loyalty = self:getLoyalty()
	local name = loyalty.title and loyalty.title.name or ""
	if name == self:getLoyaltyTitle() then
		return false
	end
	self:initializeLoyaltySystem(true)
	-- the client's skill window shows the skills with the bonus: send them again
	self:reloadData()
	if loyalty.title then
		self:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Your loyalty title is now %s: +%d%% on all skills.", name, Loyalty.bonusOf(loyalty.title)))
	end
	return true
end

-- every online character of an account, after its VIP days bought changed
function Loyalty.refreshAccount(accountId)
	for _, player in ipairs(Game.getPlayers()) do
		if player:getAccountId() == accountId then
			player:updateLoyalty()
		end
	end
end
