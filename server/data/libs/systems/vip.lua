-- TibiaOT: LunarisOT VIP (owner decisions D10, D12, Phase 2).
--
-- Premium is free for everyone (freePremium), and every account is kept at a year of premium days: Canary sends the
-- client "premium until now + (premium days + 1) days", so accounts without days showed "1 day left" on the character
-- list. Because of that, VIP cannot be Canary's own VIP (vipSystemEnabled = premium days > 0: everyone would be VIP,
-- look at everyone as "is VIP" and see "(VIP bonus)" in exp messages). vipSystemEnabled stays false and VIP is kept
-- here, in its own account column `accounts.vip_until` (unix time), which the website reads and sells too.
-- Player:isVip() / getVipDays() / getVipTime() are replaced below for every Lua caller (events and scripts share this
-- Lua state).
--
-- Perks (all in one place):
--   expPercent more experience (data/events/scripts/player.lua, Player.updateBaseXpGain for the client display)
--   houseDays offline before losing a house instead of houseLoseAfterInactivity (tibiaot_house_upkeep.lua)
--   exercise weapons train exerciseSpeedPercent faster (data/scripts/actions/items/exercise_training_weapons.lua)
--   regenHealth / regenMana every regenTicks ms (a regeneration condition, reapplied at every login)
--   VIP-only outfit (full addons) and mounts, taken away again when VIP ends
--   D78 (owner, 2026-10-04): critChance more critical hit chance (an attributes condition, kept like the regeneration);
--   familiarDamagePercent more damage from the VIP's familiar (data/scripts/eventcallbacks/creature/
--   tibiaot_vip_familiar.lua); Full Protection at Henricus (data/libs/systems/blessing.lua)
--   D78 in the engine (deploy/canary/fixes g01-g05, the VIP time from Player.updateEngineVip): +8% weapon proficiency
--   experience, Gift of Life and Avatar cooldowns -20%, every imbuement paused in protection zones, VIP first in the
--   login queue
VipPerks = {
	enabled = true,
	expPercent = 10,
	houseDays = 10,
	exerciseSpeedPercent = 10,
	regenHealth = 10,
	regenMana = 20,
	regenTicks = 3000, -- ms
	regenSubId = 7301, -- own regeneration condition, separate from food (sub id 0)
	outfits = { 1725, 1726 }, -- Celestial Avenger (male, female)
	outfitName = "Celestial Avenger",
	mounts = { 224, 225, 226 }, -- Dawnbringer, Wrathfire and Skybreaker Pegasus
	mountNames = { "Dawnbringer Pegasus", "Wrathfire Pegasus", "Skybreaker Pegasus" },
	freePremiumDays = 365, -- the login server reports the same (deploy/login-server-overrides)
	cacheSeconds = 60, -- VIP bought on the website shows up in game within this time
	critChance = 250, -- +2.5% critical hit chance (the engine counts hundredths of a percent: combat.cpp)
	critSubId = 7302, -- own attributes condition, separate from food (0) and concoctions (their item ids)
	familiarDamagePercent = 25, -- the VIP's familiar hits 25% harder
	-- D78's engine perks, for the texts (!serverinfo, the Store): the engine has its own constants (deploy/canary/fixes
	-- g02 LUNARIS_VIP_PROFICIENCY_MULTIPLIER, g03 LUNARIS_VIP_WHEEL_COOLDOWN_PERCENT), deploy/tests/p5_vip_loyalty_page.php
	-- checks these against them
	proficiencyPercent = 8, -- +8% weapon proficiency experience
	wheelCooldownPercent = 20, -- Gift of Life and the Avatar spells: 20% shorter cooldowns
}

db.query("ALTER TABLE `accounts` ADD COLUMN IF NOT EXISTS `vip_until` INT UNSIGNED NOT NULL DEFAULT 0")
-- TibiaOT (D78): the VIP days the account bought, for loyalty (data/libs/systems/loyalty.lua); the website adds the column
-- too (Payments::migrate)
db.query("ALTER TABLE `accounts` ADD COLUMN IF NOT EXISTS `vip_days_bought` INT UNSIGNED NOT NULL DEFAULT 0")

local vipCache = {} -- account id -> { vipUntil, vipDaysBought, creation, loadedAt[, unknown] }

-- LunarisOT (the quality backlog chat, 2026-10-15; the quality review's (4), lesson L14): the accounts' rows are read in
-- one query for many accounts: the minute's sync reads every online account at once (it read them one by one, about
-- 700 queries in one burst at launch), and between two syncs nothing else reads (a login and a write read their own
-- account at once; an entry is read alone only when it is missing, or older than three minutes should the sync stop).
-- A read that fails keeps the last known values (before, it read as "no VIP" for a minute, and the sync took the VIP
-- outfit and mounts away; reads failing for an hour are logged once). An account never read has `unknown` set until a
-- read works: Player.syncVip and loyalty then give and take nothing. Entries not read for an hour go.
local function readAccounts(ids, now)
	if #ids == 0 then
		return true
	end
	local resultId = db.storeQuery("SELECT `id`, `vip_until`, `vip_days_bought`, `creation` FROM `accounts` WHERE `id` IN (" .. table.concat(ids, ", ") .. ")")
	local read = {}
	if resultId then
		repeat
			local id = Result.getNumber(resultId, "id")
			read[id] = true
			vipCache[id] = {
				vipUntil = Result.getNumber(resultId, "vip_until"),
				vipDaysBought = Result.getNumber(resultId, "vip_days_bought"),
				creation = Result.getNumber(resultId, "creation"),
				loadedAt = now,
				readAt = now,
			}
		until not Result.next(resultId)
		Result.free(resultId)
	end
	-- (the accounts of characters in the game exist: an account without its row is a read that failed)
	for _, id in ipairs(ids) do
		if not read[id] then
			local entry = vipCache[id]
			if entry then
				entry.loadedAt = now -- (the last known values stay; asked again in a minute)
				if entry.readAt and now - entry.readAt > 3600 and not entry.staleLogged then
					entry.staleLogged = true
					logger.warn("[VIP] the account {} could not be read for an hour: its last known VIP values stay", id)
				end
			else
				vipCache[id] = { vipUntil = 0, vipDaysBought = 0, creation = now, loadedAt = now, unknown = true }
			end
		end
	end
	return resultId and true or false
end

-- the account's VIP time, the VIP days it bought and its creation time (loyalty), as the minute's sync last read them;
-- force: read it now (a login, a write; a failed read keeps the last known values)
local function accountData(accountId, force)
	local entry = vipCache[accountId]
	local now = os.time()
	if force or not entry or now - entry.loadedAt >= 3 * VipPerks.cacheSeconds then
		readAccounts({ accountId }, now)
		entry = vipCache[accountId]
	end
	return entry
end

-- Reads the accounts of these players in one query, and drops the entries not read for an hour (the minute's sync:
-- data/scripts/globalevents/tibiaot_vip_sync.lua).
function VipPerks.refreshAccounts(players)
	local now = os.time()
	local ids, seen = {}, {}
	for _, player in ipairs(players) do
		local id = player:getAccountId()
		if not seen[id] then
			seen[id] = true
			ids[#ids + 1] = id
		end
	end
	readAccounts(ids, now)
	for id, entry in pairs(vipCache) do
		if now - entry.loadedAt > 3600 then
			vipCache[id] = nil
		end
	end
end

-- { vipUntil, vipDaysBought, creation } of this character's account (read only: the cache's own table)
function Player.getVipAccountData(self)
	return accountData(self:getAccountId())
end

function Player.getVipUntil(self)
	return accountData(self:getAccountId()).vipUntil
end

function Player.setVipUntil(self, untilTime)
	untilTime = math.max(0, math.floor(untilTime))
	db.query(string.format("UPDATE `accounts` SET `vip_until` = %d WHERE `id` = %d", untilTime, self:getAccountId()))
	accountData(self:getAccountId()).vipUntil = untilTime
	self:updateEngineVip() -- (the account's other online character follows at the minute sync)
	return untilTime
end

-- TibiaOT (D78): the engine keeps its own copy of the VIP time for the perks built in C++ (deploy/canary/fixes g01-g05:
-- +8% weapon proficiency, Gift of Life and Avatar cooldowns -20%, imbuements paused in protection zones, VIP first in
-- the login queue). Set here whenever VIP changes and at every sync; an engine without it (a rollback to an older
-- canary.exe) just skips it.
function Player.updateEngineVip(self)
	if self.setEngineVipUntil then
		self:setEngineVipUntil(self:isVip() and self:getVipUntil() or 0)
	end
end

-- TibiaOT (D78): VIP days bought count for loyalty, 1 point per 30 days (data/libs/systems/loyalty.lua). Added by the
-- Store (gamestore/purchases.lua), a Founder pack (founder.lua) and the website (Payments::buyVip), never by a GM's /vip
-- gift. Every online character of the account gets its new title at once.
function Player.addVipDaysBought(self, days)
	days = math.floor(tonumber(days) or 0)
	if days <= 0 then
		return
	end
	local accountId = self:getAccountId()
	db.query(string.format("UPDATE `accounts` SET `vip_days_bought` = `vip_days_bought` + %d WHERE `id` = %d", days, accountId))
	accountData(accountId, true) -- (read again now; a failed read keeps the last known values)
	if Loyalty then
		Loyalty.refreshAccount(accountId)
	end
end

-- adds VIP days after the current VIP time (or from now). TibiaOT (Astra 02 A-03): one relative update in the database,
-- as the website's; writing back the cached time (up to a minute old) erased VIP bought on the website meanwhile.
-- bought: the days also count for loyalty (D78), in the same update, so the two never disagree (A-18). Returns the new
-- VIP end, or nil when the database refused it (A-18: the Store then gives the price back).
function Player.addVipDays(self, days, bought)
	local seconds = math.floor((tonumber(days) or 0) * 86400)
	if seconds <= 0 then
		return self:getVipUntil()
	end
	local accountId = self:getAccountId()
	local boughtDays = bought and math.floor(tonumber(days) or 0) or 0
	if not db.query(string.format("UPDATE `accounts` SET `vip_until` = GREATEST(`vip_until`, %d) + %d, `vip_days_bought` = `vip_days_bought` + %d WHERE `id` = %d", os.time(), seconds, boughtDays, accountId)) then
		return nil
	end
	accountData(accountId, true) -- (read again now; a failed read keeps the last known values)
	self:updateEngineVip() -- (the account's other online character follows at the minute sync)
	if boughtDays > 0 and Loyalty then
		Loyalty.refreshAccount(accountId)
	end
	return self:getVipUntil()
end

-- takes VIP days off the VIP time left, the same way (Astra 02 question 3: the GM's /vip removedays wrote back the cached
-- time minus the days). Returns the new VIP end, or nil when the database refused it.
function Player.removeVipDays(self, days)
	local seconds = math.floor((tonumber(days) or 0) * 86400)
	if seconds <= 0 then
		return self:getVipUntil()
	end
	local accountId = self:getAccountId()
	if not db.query(string.format("UPDATE `accounts` SET `vip_until` = GREATEST(0, CAST(`vip_until` AS SIGNED) - %d) WHERE `id` = %d", seconds, accountId)) then
		return nil
	end
	accountData(accountId, true) -- (read again now; a failed read keeps the last known values)
	self:updateEngineVip()
	return self:getVipUntil()
end

function Player.isVip(self)
	return VipPerks.enabled and self:getVipUntil() > os.time()
end

function Player.getVipTime(self)
	return self:getVipUntil()
end

function Player.getVipDays(self)
	local left = self:getVipUntil() - os.time()
	return left > 0 and math.ceil(left / 86400) or 0
end

-- keeps the account at a year of premium while premium is free (see the top of this file); resends the client's
-- premium time when it changed
function Player.keepFreePremium(self)
	if not configManager.getBoolean(configKeys.FREE_PREMIUM) then
		return false
	end
	local days = self:getPremiumDays()
	-- whole days, rounded down: right after a top-up it already reads one day less
	if days >= VipPerks.freePremiumDays - 1 then
		return false
	end
	self:addPremiumDays(VipPerks.freePremiumDays - days)
	self:reloadData()
	return true
end

local function vipRegeneration()
	local condition = Condition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
	condition:setParameter(CONDITION_PARAM_SUBID, VipPerks.regenSubId)
	condition:setParameter(CONDITION_PARAM_TICKS, -1) -- not saved on logout: reapplied at login while VIP
	condition:setParameter(CONDITION_PARAM_HEALTHGAIN, VipPerks.regenHealth)
	condition:setParameter(CONDITION_PARAM_HEALTHTICKS, VipPerks.regenTicks)
	condition:setParameter(CONDITION_PARAM_MANAGAIN, VipPerks.regenMana)
	condition:setParameter(CONDITION_PARAM_MANATICKS, VipPerks.regenTicks)
	return condition
end

-- TibiaOT (D78): +2.5% critical hit chance, shown in the client's skill window
local function vipCritical()
	local condition = Condition(CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT)
	condition:setParameter(CONDITION_PARAM_SUBID, VipPerks.critSubId)
	condition:setParameter(CONDITION_PARAM_TICKS, -1) -- not saved on logout: reapplied at login while VIP
	condition:setParameter(CONDITION_PARAM_SKILL_CRITICAL_HIT_CHANCE, VipPerks.critChance)
	return condition
end

-- gives or removes the VIP regeneration and critical hit chance to match the account's VIP status (and the engine's
-- copy of the VIP time)
function Player.updateVipPerks(self)
	self:updateEngineVip()
	local has = self:getCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, VipPerks.regenSubId) ~= nil
	local vip = self:isVip()
	if vip and not has then
		self:addCondition(vipRegeneration())
	elseif not vip and has then
		self:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, VipPerks.regenSubId)
	end
	local hasCrit = self:getCondition(CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT, VipPerks.critSubId) ~= nil
	if vip and not hasCrit then
		self:addCondition(vipCritical())
	elseif not vip and hasCrit then
		self:removeCondition(CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT, VipPerks.critSubId)
	end
end

-- gives or takes the VIP outfit, mounts and regeneration when the account's VIP status changed (VIP bought on the
-- website or in the store, or VIP that ran out); fresh = read the VIP time from the database now. Returns isVip.
-- Called at login and every minute for everyone online (data/scripts/globalevents/tibiaot_vip_sync.lua).
function Player.syncVip(self, fresh)
	if not VipPerks.enabled then
		self:updateEngineVip() -- (VIP switched off: none of the engine's perks either)
		return false
	end
	if accountData(self:getAccountId(), fresh).unknown then
		-- (the account's row could not be read yet: nothing is given or taken until it can, and no VIP message)
		return false
	end
	local isCurrentlyVip = self:isVip()
	local storedVipStatus = self:kv():scoped("account"):get("vip-system")
	local hadVipStatus = storedVipStatus or false
	-- LunarisOT (cloud T2-01): a character that was never VIP has no key, and Canary keeps no "missing" in memory: the
	-- minute's sync read the database once for each of them (lesson L14). The "no" is kept (a removed key stays known).
	if storedVipStatus == nil and not isCurrentlyVip then
		self:kv():scoped("account"):set("vip-system", false)
	end
	if hadVipStatus ~= isCurrentlyVip then
		if hadVipStatus then
			self:onRemoveVip()
		else
			self:onAddVip(self:getVipDays())
		end
	elseif fresh and not isCurrentlyVip then
		-- at login: VIP outfits the engine brought back from old saved keys (Player.removeOutfitsForever)
		self:removeVipOutfits()
	end
	self:updateVipPerks()
	return isCurrentlyVip
end

-- takes the VIP outfit away for good, and out of the character's current look
function Player.removeVipOutfits(self)
	if self:removeOutfitsForever(VipPerks.outfits) == 0 then
		return
	end
	local playerOutfit = self:getOutfit()
	if table.contains(VipPerks.outfits, playerOutfit.lookType) then
		playerOutfit.lookType = self:getSex() == PLAYERSEX_FEMALE and 136 or 128
		playerOutfit.lookAddons = 0
		self:setOutfit(playerOutfit)
	end
end

-- the VIP part of login (called from data/scripts/creaturescripts/player/login.lua)
function Player.checkVipOnLogin(self)
	if self:syncVip(true) then -- read the VIP time fresh (the website may have added days)
		self:sendVipStatus()
	end
end

function Player.onRemoveVip(self)
	self:sendTextMessage(MESSAGE_ADMINISTRATOR, "Your VIP status has expired. All VIP benefits have been removed.")

	self:removeVipOutfits()

	for _, mount in ipairs(VipPerks.mounts) do
		self:removeMount(mount)
	end

	self:kv():scoped("account"):remove("vip-system")
	self:updateVipPerks()
end

function Player.onAddVip(self, days, silent)
	if not silent then
		self:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("You have been granted %s days of VIP status.", days))
	end

	for _, outfit in ipairs(VipPerks.outfits) do
		self:addOutfitAddon(outfit, 3)
	end

	for _, mount in ipairs(VipPerks.mounts) do
		self:addMount(mount)
	end

	self:kv():scoped("account"):set("vip-system", true)
	self:updateVipPerks()
end

function Player.sendVipStatus(self)
	local playerVipTime = self:getVipTime()
	if playerVipTime < os.time() then
		self:sendTextMessage(MESSAGE_STATUS, "Your VIP status is currently inactive.")
		return true
	end

	self:sendTextMessage(MESSAGE_LOGIN, string.format("You have %s of VIP time remaining.", getFormattedTimeRemaining(playerVipTime)))
end
