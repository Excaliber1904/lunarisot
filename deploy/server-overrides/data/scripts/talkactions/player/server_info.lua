-- TibiaOT: !serverinfo shows the whole "rates page" (deploy/SERVER-INFO.md in game), built from the live settings and
-- stage tables so it can never disagree with them. Canary's version showed one number per skill for the player's own
-- level and failed with a nil error for levels outside the stages (an undefined `expstagesrate`).
local function rate(value)
	return value == math.floor(value) and string.format("x%d", value) or string.format("x%.1f", value)
end

local function stagesText(stages)
	local parts = {}
	for _, stage in ipairs(stages or {}) do
		local range = stage.maxlevel and string.format("%d-%d", stage.minlevel, stage.maxlevel) or string.format("%d+", stage.minlevel)
		parts[#parts + 1] = range .. " " .. rate(stage.multiplier)
	end
	return table.concat(parts, ", ")
end

local worldTypes = {
	["no-pvp"] = "Optional PvP: players cannot attack each other (only in arenas)",
	["pvp"] = "Open PvP: players can attack each other, with skulls",
	["pvp-enforced"] = "Retro/Hardcore PvP",
}

function TibiaOTServerInfoText(player)
	local useStages = configManager.getBoolean(configKeys.RATE_USE_STAGES)
	local expFallback = configManager.getNumber(configKeys.RATE_EXPERIENCE)
	local skillFallback = configManager.getNumber(configKeys.RATE_SKILL)
	local magicFallback = configManager.getNumber(configKeys.RATE_MAGIC)
	local lines = { SERVER_NAME .. " - rates and rules", "" }
	local add = function(text)
		lines[#lines + 1] = text
	end

	if useStages then
		add("Experience by level: " .. stagesText(experienceStages))
		add("Skills by skill level: " .. stagesText(skillsStages))
		add("Magic level: " .. stagesText(magicLevelStages))
	else
		add(string.format("Experience %s, skills %s, magic level %s", rate(expFallback), rate(skillFallback), rate(magicFallback)))
	end
	add(string.format("Loot %s, respawn %s.", rate(configManager.getNumber(configKeys.RATE_LOOT)), rate(configManager.getNumber(configKeys.RATE_SPAWN))))
	local lowLevel = configManager.getNumber(configKeys.LOW_LEVEL_BONUS_EXP)
	if lowLevel > 0 then
		add(string.format("Up to level 50: +%d%% experience.", lowLevel))
	end

	local skillRate = function(skill)
		return rate(getRateFromTable(useStages and skillsStages or nil, player:getSkillLevel(skill), skillFallback))
	end
	add("")
	add(string.format("Your rates now: experience %s, magic level %s, sword %s, axe %s, club %s, distance %s, shielding %s, fist %s.", rate(player:getFinalBaseRateExperience()), rate(getRateFromTable(useStages and magicLevelStages or nil, player:getBaseMagicLevel(), magicFallback)), skillRate(SKILL_SWORD), skillRate(SKILL_AXE), skillRate(SKILL_CLUB), skillRate(SKILL_DISTANCE), skillRate(SKILL_SHIELD), skillRate(SKILL_FIST)))

	add("")
	add("World: " .. (worldTypes[configManager.getString(configKeys.WORLD_TYPE)] or configManager.getString(configKeys.WORLD_TYPE)) .. ".")
	if configManager.getBoolean(configKeys.FREE_PREMIUM) then
		add("Premium account: free for everyone.")
	end
	add("Party (shared experience): +20% / +30% / +60% / +100% for 1 / 2 / 3 / 4 or 5 vocations.")
	local blessLevel = configManager.getNumber(configKeys.ADVENTURERSBLESSING_LEVEL) - 1
	if blessLevel > 0 then
		add(string.format("Blessings: all free up to level %d.", blessLevel))
	end
	if configManager.getBoolean(configKeys.STAMINA_SYSTEM) then
		add("Stamina: +50% experience in the first 3 hours (42:00 to 39:00); half experience and no loot at 14:00 and below.")
		local pz = configManager.getBoolean(configKeys.STAMINA_PZ) and string.format(", and while online in a protection zone 1 minute per %d minutes", configManager.getNumber(configKeys.STAMINA_ORANGE_DELAY)) or ""
		add("  It refills while you are logged out (after 10 minutes, 1 minute per 3 minutes)" .. pz .. ".")
	end
	if configManager.getBoolean(configKeys.LOYALTY_ENABLED) then
		add(string.format("Loyalty: +5%% skills for every 360 points, up to +50%%; %d points per day of account age. You: %d points, +%d%%.", configManager.getNumber(configKeys.LOYALTY_POINTS_PER_CREATION_DAY), player:getLoyaltyPoints(), player:getLoyaltyBonus()))
	end
	local upkeep = TibiaOTHouseUpkeep
	local inactivity = configManager.getNumber(configKeys.HOUSE_LOSE_AFTER_INACTIVITY)
	if upkeep then
		add(string.format("Houses: rent every %d days, taken from your bank; a house is lost after %d unpaid server saves%s. Auctions last %d days.", upkeep.RENT_PERIOD_DAYS, upkeep.MAX_WARNINGS, inactivity > 0 and (" or " .. inactivity .. " days without logging in") or "", configManager.getNumber(configKeys.DAYS_TO_CLOSE_BID)))
	end
	if configManager.getBoolean(configKeys.AUTOLOOT) then
		add("Automatic looting: !autoloot on (normal kills) or all (bosses too).")
	end
	add(string.format("Server save: every day at %s (%s)%s.", configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME):sub(1, 5), os.date("%Z"), configManager.getBoolean(configKeys.GLOBAL_SERVER_SAVE_SHUTDOWN) and ", with a restart" or ""))
	return table.concat(lines, "\n")
end

local serverInfo = TalkAction("!serverinfo")

function serverInfo.onSay(player, words, param)
	player:showTextDialog(34266, TibiaOTServerInfoText(player))
	return true
end

serverInfo:separator(" ")
serverInfo:groupType("normal")
serverInfo:register()
