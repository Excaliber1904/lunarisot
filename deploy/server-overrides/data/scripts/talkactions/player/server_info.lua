-- TibiaOT: !serverinfo shows the whole "rates page" (deploy/SERVER-INFO.md in game), built from the live settings and
-- stage tables so it can never disagree with them. Canary's version showed one number per skill for the player's own
-- level and failed with a nil error for levels outside the stages (an undefined `expstagesrate`).
-- Layout: short sections with a Title Case heading and a blank line between them, one value per line, and no line
-- longer than MAX_LINE letters (the client's text window is narrow; a wrapped line loses its indent).
TibiaOTServerInfo = { MAX_LINE = 30 }

local function times(value)
	return (value == math.floor(value) and string.format("%d", value) or string.format("%.1f", value)) .. "x"
end

-- word-wraps `text` to MAX_LINE letters; the first line starts with `firstIndent`, the others with `indent`
function TibiaOTServerInfo.wrap(text, indent, firstIndent)
	indent = indent or ""
	local width, lines, line = TibiaOTServerInfo.MAX_LINE, {}, ""
	for word in text:gmatch("%S+") do
		if line == "" then
			line = (#lines > 0 and indent or (firstIndent or "")) .. word
		elseif #line + 1 + #word > width then
			lines[#lines + 1] = line
			line = indent .. word
		else
			line = line .. " " .. word
		end
	end
	if line ~= "" then
		lines[#lines + 1] = line
	end
	return lines
end

local function stageLines(stages, label)
	local lines = {}
	for _, stage in ipairs(stages or {}) do
		local range = stage.maxlevel and string.format("%d-%d", stage.minlevel, stage.maxlevel) or string.format("%d+", stage.minlevel)
		lines[#lines + 1] = string.format("%s %s: %s", label, range, times(stage.multiplier))
	end
	return lines
end

local worldTypes = {
	["no-pvp"] = { "Optional PvP", "Nobody can attack you", "(except in arenas)." },
	["pvp"] = { "Open PvP", "Players can attack each", "other, with skulls." },
	["pvp-enforced"] = { "Retro PvP" },
}

-- "Eastern Daylight Time" (Windows) -> "EDT"; Linux already gives "EDT"
local function timeZone()
	local zone = os.date("%Z")
	if #zone > 5 then
		zone = zone:gsub("(%a)%a*%s*", "%1")
	end
	return zone
end
TibiaOTServerInfo.timeZone = timeZone
function TibiaOTServerInfoText(player)
	local lines = {}
	local function add(text)
		for _, line in ipairs(TibiaOTServerInfo.wrap(text, "  ")) do
			lines[#lines + 1] = line
		end
	end
	local function section(title)
		if #lines > 0 then
			lines[#lines + 1] = ""
		end
		lines[#lines + 1] = title
	end
	local useStages = configManager.getBoolean(configKeys.RATE_USE_STAGES)
	local expFallback = configManager.getNumber(configKeys.RATE_EXPERIENCE)
	local skillFallback = configManager.getNumber(configKeys.RATE_SKILL)
	local magicFallback = configManager.getNumber(configKeys.RATE_MAGIC)

	lines[1] = SERVER_NAME .. ": Rates and Rules"

	section("Experience")
	if useStages then
		for _, line in ipairs(stageLines(experienceStages, "Level")) do
			add(line)
		end
	else
		add("All levels: " .. times(expFallback))
	end
	local lowLevel = configManager.getNumber(configKeys.LOW_LEVEL_BONUS_EXP)
	if lowLevel > 0 then
		add("Plus " .. lowLevel .. "% until level 50.")
	end
	-- LunarisOT (Part D, 2026-10-01): the livestream bonus (owner: +5%, streams without a password)
	local streamBonus = math.floor((configManager.getFloat(configKeys.LIVESTREAM_EXPERIENCE_MULTIPLIER) - 1) * 100 + 0.5)
	if streamBonus > 0 then
		add("Plus " .. streamBonus .. "% while you stream")
		add("(!livestream, level " .. configManager.getNumber(configKeys.LIVESTREAM_CASTER_MIN_LEVEL) .. "+).")
	end

	section("Skills")
	if useStages then
		for _, line in ipairs(stageLines(skillsStages, "Skill")) do
			add(line)
		end
	else
		add("All skills: " .. times(skillFallback))
	end

	section("Magic Level")
	if useStages then
		for _, line in ipairs(stageLines(magicLevelStages, "Level")) do
			add(line)
		end
	else
		add("All levels: " .. times(magicFallback))
	end

	section("Loot and Respawn")
	add("Loot: " .. times(configManager.getNumber(configKeys.RATE_LOOT)) .. " (normal)")
	add("Respawn: " .. times(configManager.getNumber(configKeys.RATE_SPAWN)) .. " (normal)")

	section("Your Rates Right Now")
	add("Experience: " .. times(player:getFinalBaseRateExperience()))
	add("Magic level: " .. times(getRateFromTable(useStages and magicLevelStages or nil, player:getBaseMagicLevel(), magicFallback)))
	local skillNames = { { SKILL_SWORD, "Sword" }, { SKILL_AXE, "Axe" }, { SKILL_CLUB, "Club" }, { SKILL_DISTANCE, "Distance" }, { SKILL_SHIELD, "Shielding" }, { SKILL_FIST, "Fist" } }
	local skillRates, same = {}, true
	for i, skill in ipairs(skillNames) do
		skillRates[i] = getRateFromTable(useStages and skillsStages or nil, player:getSkillLevel(skill[1]), skillFallback)
		same = same and skillRates[i] == skillRates[1]
	end
	if same then
		add("All fighting skills: " .. times(skillRates[1]))
	else
		for i, skill in ipairs(skillNames) do
			add(skill[2] .. ": " .. times(skillRates[i]))
		end
	end

	section("World")
	for _, line in ipairs(worldTypes[configManager.getString(configKeys.WORLD_TYPE)] or { configManager.getString(configKeys.WORLD_TYPE) }) do
		add(line)
	end
	if configManager.getBoolean(configKeys.FREE_PREMIUM) then
		add("Premium: free for everyone.")
	end

	-- D29 (TibiaOT A4): spells come with the level (toggleLearnSpells = false); spells marked needLearn stay earned
	if not configManager.getBoolean(configKeys.LEARN_SPELLS) then
		section("Spells")
		add("Every spell of your vocation is yours at its level.")
		add("No teacher, no gold.")
		add("Wheel of Destiny and quest spells are still earned.")
	end

	section("Party")
	add("Shared experience bonus:")
	add("1 vocation: +20%")
	add("2 vocations: +30%")
	add("3 vocations: +60%")
	add("4 or 5 vocations: +100%")

	local blessLevel = configManager.getNumber(configKeys.ADVENTURERSBLESSING_LEVEL) - 1
	if blessLevel > 0 then
		section("Blessings")
		add("All free until level " .. blessLevel .. ".")
		add("From then on: !bless")
	end

	if configManager.getBoolean(configKeys.STAMINA_SYSTEM) then
		section("Stamina")
		add("Full: 42 hours")
		add("First 3 hours: +50% exp")
		add("Under 14 hours: half exp")
		add("Under 14 hours: no loot")
		add("Offline: +1 minute per 3")
		add("(after the first 10 min.)")
		if configManager.getBoolean(configKeys.STAMINA_PZ) then
			add(string.format("In safe zones: +1 per %d min.", configManager.getNumber(configKeys.STAMINA_ORANGE_DELAY)))
		end
	end

	-- TibiaOT (D78): LunarisOT's loyalty, data/libs/systems/loyalty.lua
	if configManager.getBoolean(configKeys.LOYALTY_ENABLED) and Loyalty then
		local loyalty = player:getLoyalty()
		local top = Loyalty.titles[#Loyalty.titles]
		section("Loyalty")
		add(string.format("1 point per %d days", Loyalty.daysPerPoint))
		add(string.format("+1 per %d days of VIP", Loyalty.daysPerPoint))
		add(string.format("Top: +%d%% at %d points", Loyalty.bonusOf(top), top.points))
		if loyalty.title then
			add(string.format("You: %s, +%d%%", loyalty.title.name, Loyalty.bonusOf(loyalty.title)))
		else
			add("You: no title yet")
		end
		local function points(count)
			return count == 1 and "1 point" or string.format("%d points", count)
		end
		add(string.format("%s (%d + %d VIP)", points(loyalty.points), loyalty.timePoints, loyalty.vipPoints))
		if loyalty.nextTitle then
			add("Next title at " .. points(loyalty.nextTitle.points))
		end
	end

	local upkeep = TibiaOTHouseUpkeep
	if upkeep then
		section("Houses")
		add(upkeep.RENT_PERIOD_DAYS == 7 and "Rent: weekly, from your bank" or string.format("Rent: every %d days", upkeep.RENT_PERIOD_DAYS))
		add(string.format("Unpaid for %d days: lost", upkeep.MAX_WARNINGS))
		local inactivity = configManager.getNumber(configKeys.HOUSE_LOSE_AFTER_INACTIVITY)
		if inactivity > 0 then
			add(string.format("Offline for %d days: lost", inactivity))
			if VipPerks and VipPerks.enabled and upkeep.VIP_INACTIVITY_DAYS > inactivity then
				add(string.format("(VIP: %d days)", upkeep.VIP_INACTIVITY_DAYS))
			end
		end
		add(string.format("Auctions: %d days", configManager.getNumber(configKeys.DAYS_TO_CLOSE_BID)))
	end

	-- TibiaOT: the VIP perks (data/libs/systems/vip.lua) and the player's own VIP time
	if VipPerks and VipPerks.enabled then
		section("VIP")
		local vipExp = VipPerks.expPercent
		if vipExp > 0 then
			add(vipExp .. "% more experience")
		end
		add("Exercise " .. VipPerks.exerciseSpeedPercent .. "% faster")
		add(string.format("+%d health and +%d mana", VipPerks.regenHealth, VipPerks.regenMana))
		add(string.format("every %d seconds", VipPerks.regenTicks / 1000))
		add(string.format("House: %d days offline", VipPerks.houseDays))
		add(VipPerks.outfitName .. " outfit")
		add(string.format("and %d VIP-only mounts", #VipPerks.mounts))
		-- D78: the Lua perks of VIP and Loyalty v2
		add(string.format("+%s%% critical hit chance", (VipPerks.critChance / 100 == math.floor(VipPerks.critChance / 100)) and string.format("%d", VipPerks.critChance / 100) or string.format("%.1f", VipPerks.critChance / 100)))
		add(string.format("Familiar: +%d%% damage", VipPerks.familiarDamagePercent))
		add("Henricus: all 7 blessings,")
		add("no surcharge")
		-- D78: the engine's perks (deploy/canary/fixes g02-g05)
		add(string.format("+%d%% weapon proficiency", VipPerks.proficiencyPercent))
		add("Gift of Life, Avatar spells:")
		add(string.format("-%d%% cooldown", VipPerks.wheelCooldownPercent))
		add("Imbuements pause in")
		add("protection zones")
		add("First in the login queue")
		add("Buy: store or website")
		if player:isVip() then
			local days = math.max(1, math.ceil((player:getVipTime() - os.time()) / 86400))
			add(string.format("You: VIP, %d day%s left", days, days == 1 and "" or "s"))
		else
			add("You: no VIP")
		end
	end

	if configManager.getBoolean(configKeys.AUTOLOOT) then
		section("Autoloot")
		add("!autoloot on: normal kills")
		add("!autoloot all: bosses too")
		add("!autoloot off: stop")
	end
	section("Server Save")
	add(string.format("Daily at %s %s", configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME):sub(1, 5), timeZone()))
	if configManager.getBoolean(configKeys.GLOBAL_SERVER_SAVE_SHUTDOWN) then
		add("The server restarts then.")
	end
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
