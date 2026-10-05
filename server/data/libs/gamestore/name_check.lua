-- TibiaOT: the names players pick in the game follow the website's rules (owner, 2026-10-04, D77). The Store's
-- Character Name Change (also the free rename after a GM's /namelock) checks a name the way the website's Create Character
-- does (website/system/src/Validator.php: characterName, then newCharacterName), in the same order and with the same
-- words; hireling names keep their own shape and get the same staff and vulgar rules. Owner's answers (D77):
--  - staff-like names only for staff accounts (Gamemaster or higher); vulgar names refused for everyone;
--  - a changed name stays reserved 90 days for other characters, a name changed after a namelock for good (the
--    website's Create Character refuses them too: lunaris_old_names).
-- The staff and vulgar rules: name_rules.lua (a port of the website's NameFilter.php, proven equal by
-- deploy/tests/p5_name_rules_game.php). Create Character's settings come from the website's own table (myaac_settings),
-- or their defaults (name_rules_lists.lua).

local NameRules = dofile(CORE_DIRECTORY .. "/libs/gamestore/name_rules.lua").new(dofile(CORE_DIRECTORY .. "/libs/gamestore/name_rules_lists.lua"))
local SETTINGS_DEFAULTS = NameRules.lists.SETTINGS

local NameCheck = { rules = NameRules }

local RESERVED_DAYS = 90
local NOT_ALLOWED = "This name isn't allowed. Please pick another one."

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_old_names` (
	`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
	`name` VARCHAR(255) NOT NULL,
	`player_id` INT NOT NULL,
	`reason` VARCHAR(16) NOT NULL,
	`changed_at` INT UNSIGNED NOT NULL,
	PRIMARY KEY (`id`),
	KEY `name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8]])

local function tableExists(name)
	local resultId = db.storeQuery("SELECT 1 FROM `information_schema`.`TABLES` WHERE `TABLE_SCHEMA` = DATABASE() AND `TABLE_NAME` = " .. db.escapeString(name))
	if resultId then
		Result.free(resultId)
		return true
	end
	return false
end

-- the website's tables (they exist once its installer ran): a yes is kept, a no asked again after 5 minutes
local websiteTables, websiteAskedAt = {}, {}
local function websiteHas(name)
	if not websiteTables[name] and os.time() - (websiteAskedAt[name] or 0) > 300 then
		websiteTables[name] = tableExists(name)
		websiteAskedAt[name] = os.time()
	end
	return websiteTables[name]
end

-- Create Character's name settings as the website reads them (Admin > Settings, else the default), cached 5 minutes
local settingsCache, settingsAt = {}, 0
local function rawSetting(key)
	if os.time() - settingsAt > 300 then
		settingsCache, settingsAt = {}, os.time()
	end
	if settingsCache[key] == nil then
		local value = SETTINGS_DEFAULTS[key]
		if websiteHas("myaac_settings") then
			local resultId = db.storeQuery("SELECT `value` FROM `myaac_settings` WHERE `name` = 'core' AND `key` = " .. db.escapeString(key))
			if resultId then
				value = Result.getString(resultId, "value")
				Result.free(resultId)
			end
		end
		settingsCache[key] = value or ""
	end
	return settingsCache[key]
end

-- PHP's trim
local function trim(text)
	return (text:gsub("^[ \t\n\r%z\11]+", ""):gsub("[ \t\n\r%z\11]+$", ""))
end

-- MyAAC's getBoolean
local function settingBoolean(key)
	local value = rawSetting(key)
	if tonumber(value) then
		return tonumber(value) > 0
	end
	value = value:lower()
	return value == "yes" or value == "true"
end

-- explode(',', $value), trimmed or not as the setting's own getter does
local function settingList(key, trimmed)
	local result = {}
	for part in (rawSetting(key) .. ","):gmatch("(.-),") do
		result[#result + 1] = trimmed and trim(part) or part
	end
	return result
end

local function isStaffAccount(player)
	return player ~= nil and player:getAccountType() >= (ACCOUNT_TYPE_GAMEMASTER or 4)
end

-- a staff account may use MyAAC's own staff entries too ("gm ", "god ", "admin"): an entry the name rules call staff-like
local function skipsEntry(staffAccount, entry)
	return staffAccount and NameRules:staff(entry)
end

local function isSpellName(lowerName)
	if websiteHas("myaac_spells") then
		local resultId = db.storeQuery("SELECT 1 FROM `myaac_spells` WHERE `name` LIKE " .. db.escapeString(lowerName) .. " OR `words` = " .. db.escapeString(lowerName) .. " LIMIT 1")
		if resultId then
			Result.free(resultId)
			return true
		end
		return false
	end
	return Spell(lowerName) ~= nil
end

-- every creature's name, once (MonsterType(name) would log an error for each name that isn't one)
local monsterNames
local function isMonsterName(lowerName)
	if not monsterNames then
		monsterNames = {}
		for name in pairs(Game.getMonsterTypes()) do
			monsterNames[name:lower()] = true
		end
	end
	if monsterNames[lowerName] then
		return true
	end
	if websiteHas("myaac_monsters") then
		local resultId = db.storeQuery("SELECT 1 FROM `myaac_monsters` WHERE `name` LIKE " .. db.escapeString(lowerName) .. " LIMIT 1")
		if resultId then
			Result.free(resultId)
			return true
		end
	end
	return false
end

-- an NPC's name inside the name as whole words (the website: NPC names as whole words); letters and spaces only here,
-- so whole words are the name's runs of words
local function containsNpcName(lowerName)
	local words = {}
	for word in lowerName:gmatch("[^ ]+") do
		words[#words + 1] = word
	end
	for first = 1, #words do
		for last = first, #words do
			if Npc(table.concat(words, " ", first, last)) then
				return true
			end
		end
	end
	return false
end

-- the reason a name is reserved for this player (nil when it isn't): changed after a namelock (for good), or changed by
-- another character in the last 90 days
function NameCheck.reservedReason(name, playerId)
	local since = os.time() - RESERVED_DAYS * 24 * 60 * 60
	local resultId = db.storeQuery(string.format(
		"SELECT `reason` FROM `lunaris_old_names` WHERE `name` = %s AND (`reason` = 'namelock' OR (`changed_at` > %d AND `player_id` <> %d)) ORDER BY `reason` = 'namelock' DESC LIMIT 1",
		db.escapeString(name), since, playerId or 0))
	if not resultId then
		return nil
	end
	local reason = Result.getString(resultId, "reason")
	Result.free(resultId)
	return reason
end

-- write down a name a character leaves (before player:changeName)
function NameCheck.reserve(oldName, playerId, reason)
	db.query(string.format("INSERT INTO `lunaris_old_names` (`name`, `player_id`, `reason`, `changed_at`) VALUES (%s, %d, %s, %d)",
		db.escapeString(oldName), playerId, db.escapeString(reason), os.time()))
end

-- The message for a refused character name, or nil. The name as the Store hands it over: lower case, trimmed, every word
-- capitalized. Validator::characterName first, then newCharacterName, step by step.
function NameCheck.characterName(name, player)
	local staffAccount = isStaffAccount(player)

	-- Validator::characterName
	if name == "" then
		return "Please enter a name for your character."
	end
	local minLength = tonumber(rawSetting("create_character_name_min_length")) or 3
	local maxLength = tonumber(rawSetting("create_character_name_max_length")) or 29
	if #name < minLength or #name > maxLength then
		return string.format("The name needs %d to %d characters.", minLength, maxLength)
	end
	if name:find("[^A-Za-z ]") then
		return "Use only the letters A-Z and spaces."
	end
	if name:find("  ", 1, true) then
		return "Use only letters and single spaces."
	end

	-- Validator::newCharacterName
	name = trim(name)
	local lowerName = name:lower()
	if name == "" then
		return "Please enter a name."
	end
	local refused = NameRules:check(name)
	if refused == NameRules.STAFF_MESSAGE and staffAccount then
		refused = NameRules:vulgar(name) and NameRules.VULGAR_MESSAGE or nil
	end
	if refused then
		return refused
	end
	local prefixes = { "'", "-" }
	for _, prefix in ipairs(settingList("create_character_name_blocked_prefix", false)) do
		prefixes[#prefixes + 1] = prefix
	end
	for _, prefix in ipairs(prefixes) do
		if lowerName:sub(1, #prefix) == prefix and not skipsEntry(staffAccount, prefix) then
			return NOT_ALLOWED
		end
	end
	if lowerName:sub(2, 2) == " " or lowerName:sub(-2, -2) == " " then
		return "Each word of the name needs at least two letters."
	end
	if name:find("  ", 1, true) then
		return "Use only letters and single spaces."
	end
	if select(2, name:gsub(" ", "")) > 2 then
		return "A name can have at most 3 words."
	end
	if name:sub(1, 1) ~= name:sub(1, 1):upper() then
		return "The first letter of a name has to be a capital letter."
	end
	local requireVowels = settingBoolean("create_character_name_require_vowels")
	for word in (name .. " "):gmatch("(.-) ") do
		if word:sub(2):find("%u") then
			return "In names capital letters are only allowed at the beginning of a word."
		end
		if #word == 1 then
			return "Each word of the name needs at least two letters."
		end
		-- (a staff account may use "GM" or "CM" too: staff-like words need no vowel for it)
		if requireVowels and not word:find("[aeiouAEIOU]") and not skipsEntry(staffAccount, word) then
			return "Each word of the name needs a vowel (a, e, i, o or u)."
		end
	end
	if configManager.getString(configKeys.SERVER_NAME):lower() == lowerName then
		return "The name can't be the server's name."
	end
	for _, blocked in ipairs(settingList("create_character_name_blocked_names", true)) do
		if blocked == lowerName and not skipsEntry(staffAccount, blocked) then
			return NOT_ALLOWED
		end
	end
	local blockedWords = { "--", "''", "' ", " '", "- ", " -", "-'", "'-" }
	for _, word in ipairs(settingList("create_character_name_blocked_words", true)) do
		blockedWords[#blockedWords + 1] = word
	end
	for _, word in ipairs(blockedWords) do
		if lowerName:find(word, 1, true) and not skipsEntry(staffAccount, word) then
			return NOT_ALLOWED
		end
	end
	-- (MyAAC checks its namelock table here; Canary keeps namelocks elsewhere, so: our reserved names)
	local reserved = NameCheck.reservedReason(name, player and player:getGuid())
	if reserved == "namelock" then
		return NOT_ALLOWED
	elseif reserved then
		return "Another character used this name until recently. Please pick another one."
	end
	if settingBoolean("create_character_name_monsters_check") and isMonsterName(lowerName) then
		return "This is a monster's name. Please pick another one."
	end
	if settingBoolean("create_character_name_spells_check") and isSpellName(lowerName) then
		return "This is a spell's name. Please pick another one."
	end
	if settingBoolean("create_character_name_npc_check") and containsNpcName(lowerName) then
		return "This name contains an NPC's name. Please pick another one."
	end
	return nil
end

-- The message for a refused hireling name, or nil: the hireling's own shape (3-18 characters, letters, at most one space),
-- then the staff and vulgar rules as for characters.
function NameCheck.hirelingName(name, player)
	if #name < 3 or #name > 18 then
		return "A hireling's name needs 3 to 18 characters."
	end
	if name:match("^%s") then
		return "A hireling's name can't start with a space."
	end
	if name:find("[^a-zA-Z ]") then
		return "Use only the letters A-Z and spaces."
	end
	local spaces = 0
	for _ in name:gmatch("%s+") do
		spaces = spaces + 1
	end
	if spaces > 1 then
		return "A hireling's name can have at most 2 words."
	end
	local refused = NameRules:check(name)
	if refused == NameRules.STAFF_MESSAGE and isStaffAccount(player) then
		refused = NameRules:vulgar(name) and NameRules.VULGAR_MESSAGE or nil
	end
	return refused
end

return NameCheck
