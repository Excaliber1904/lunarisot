-- p6_config_reload.ps1 (VIP engine findings chat, 2026-10-05): Canary's config reload (`/reload config`, Lua
-- Game.reload(RELOAD_TYPE_CONFIG) or RELOAD_TYPE_ALL) keeps every setting config.lua's load() reads only once at startup
-- (configmanager.cpp, the `if (!loaded)` block: ip, the ports, authType, the mysql* settings, toggleMapCustom, the
-- depot settings ...) and takes the file's new value for every other one. ConfigManager::reload clears only the
-- getters' caches; the values live in `configs`, which load() writes and nothing clears. So a change to a read-once
-- setting needs a restart, and nothing comes back empty.
-- The wrapper changes maxPlayers (an ordinary setting) and mapAuthor (a read-once one) in config.lua before the first
-- run and puts the file back byte for byte before the second. The mysql* values are compared, never printed.
local READ_ONCE = {
	{ "BIND_ONLY_GLOBAL_ADDRESS", "getBoolean" },
	{ "DISABLE_LEGACY_RAIDS", "getBoolean" },
	{ "OLD_PROTOCOL", "getBoolean" },
	{ "OPTIMIZE_DATABASE", "getBoolean" },
	{ "RANDOM_MONSTER_SPAWN", "getBoolean" },
	{ "RESET_SESSIONS_ON_STARTUP", "getBoolean" },
	{ "TOGGLE_MAINTAIN_MODE", "getBoolean" },
	{ "TOGGLE_MAP_CUSTOM", "getBoolean" },
	{ "HOUSE_PRICE_RENT_MULTIPLIER", "getFloat" },
	{ "HOUSE_RENT_RATE", "getFloat" },
	{ "DEPOT_BOXES", "getNumber" },
	{ "FREE_DEPOT_LIMIT", "getNumber" },
	{ "GAME_PORT", "getNumber" },
	{ "LOGIN_PORT", "getNumber" },
	{ "MARKET_OFFER_DURATION", "getNumber" },
	{ "MARKET_REFRESH_PRICES", "getNumber" },
	{ "PREMIUM_DEPOT_LIMIT", "getNumber" },
	{ "SQL_PORT", "getNumber", secret = true },
	{ "STATUS_PORT", "getNumber" },
	{ "AUTH_TYPE", "getString" },
	{ "HOUSE_RENT_PERIOD", "getString" },
	{ "IP", "getString" },
	{ "MAINTAIN_MODE_MESSAGE", "getString" },
	{ "MAP_AUTHOR", "getString" },
	{ "MAP_DOWNLOAD_URL", "getString" },
	{ "MAP_NAME", "getString" },
	{ "MYSQL_DB", "getString", secret = true },
	{ "MYSQL_DB_BACKUP", "getBoolean" },
	{ "MYSQL_HOST", "getString", secret = true },
	{ "MYSQL_PASS", "getString", secret = true },
	{ "MYSQL_SOCK", "getString", secret = true },
	{ "MYSQL_USER", "getString", secret = true },
}

-- ordinary settings: after the reload they follow the file (config.lua's line; key = the name in config.lua)
local ORDINARY = {
	{ "MAX_PLAYERS", "getNumber", file = "maxPlayers" },
	{ "SERVER_NAME", "getString", file = "serverName" },
	{ "WORLD_TYPE", "getString", file = "worldType" },
	{ "RATE_SPELL_COOLDOWN", "getFloat", file = "rateSpellCooldown" },
}

local function read(entry)
	local key = configKeys[entry[1]]
	if key == nil then
		return nil, false
	end
	return configManager[entry[2]](key), true
end

-- the value of a plain `name = value` line in config.lua (a number or a quoted string); only the names asked for
local function fileValue(name)
	local f = io.open("config.lua", "r") -- Canary's working folder is server\ (server2\ on server 2)
	if not f then
		return nil
	end
	local value
	for line in f:lines() do
		line = line:gsub("\r$", "")
		local text = line:match("^" .. name .. "%s*=%s*\"(.-)\"%s*$")
		local number = line:match("^" .. name .. "%s*=%s*([%-%d%.]+)%s*$")
		if text then
			value = text
		elseif number then
			value = tonumber(number)
		end
	end
	f:close()
	return value
end

local function same(a, b)
	if type(a) == "number" and type(b) == "number" then
		return math.abs(a - b) < 1e-6
	end
	return a == b
end

return function(t)
	local before, unknown = {}, {}
	for _, entry in ipairs(READ_ONCE) do
		local value, known = read(entry)
		if not known then
			unknown[#unknown + 1] = entry[1]
		end
		before[entry[1]] = value
	end
	t.check(#unknown == 0, string.format("the %d read-once settings have their configKeys%s", #READ_ONCE, #unknown > 0 and (" (missing: " .. table.concat(unknown, ", ") .. ")") or ""))
	for _, entry in ipairs(ORDINARY) do
		before[entry[1]] = read(entry)
	end
	local fileAuthor = fileValue("mapAuthor")

	local ok = Game.reload(RELOAD_TYPE_CONFIG)
	t.check(ok == true, "Game.reload(RELOAD_TYPE_CONFIG) returned true")

	-- every read-once setting keeps its startup value (none empty, none changed)
	local unchanged, changed = 0, {}
	for _, entry in ipairs(READ_ONCE) do
		local after = read(entry)
		if same(after, before[entry[1]]) then
			unchanged = unchanged + 1
		else
			changed[#changed + 1] = entry.secret and (entry[1] .. " CHANGED") or string.format("%s %s -> %s", entry[1], tostring(before[entry[1]]), tostring(after))
		end
	end
	t.check(#changed == 0, string.format("all %d read-once settings unchanged after the reload (%d unchanged%s)", #READ_ONCE, unchanged, #changed > 0 and (": " .. table.concat(changed, ", ")) or ""))
	t.check(configManager.getString(configKeys.AUTH_TYPE) ~= "" and configManager.getNumber(configKeys.GAME_PORT) > 0 and configManager.getString(configKeys.MYSQL_DB) ~= "", "authType, the game port and the database name are not empty (" .. configManager.getString(configKeys.AUTH_TYPE) .. ", " .. configManager.getNumber(configKeys.GAME_PORT) .. ")")

	-- a read-once setting changed in the file is ignored until a restart
	local author = configManager.getString(configKeys.MAP_AUTHOR)
	if fileAuthor ~= nil and fileAuthor ~= before.MAP_AUTHOR then
		t.check(author == before.MAP_AUTHOR, string.format("mapAuthor in config.lua says \"%s\", the server keeps \"%s\" until a restart", fileAuthor, author))
	else
		t.log(string.format("mapAuthor in config.lua is the startup value (\"%s\")", author))
	end

	-- the ordinary settings take the file's value
	for _, entry in ipairs(ORDINARY) do
		local after = read(entry)
		local want = fileValue(entry.file)
		t.check(want ~= nil and same(after, want), string.format("%s follows the file: %s (was %s, config.lua says %s)", entry.file, tostring(after), tostring(before[entry[1]]), tostring(want)))
	end
	t.check(configManager.getBoolean(configKeys.ALLOW_RELOAD) == false, "allowReload is still false (/reload stays off for staff)")
	t.done()
end
