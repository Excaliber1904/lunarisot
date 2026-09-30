-- TibiaOT: LunarisOT anti-bot flags (Phase 3 #9, owner decision D22). Flags only: nothing here kicks, bans or limits
-- anyone. GMs review the flags on the website (Admin > Anti-Bot, plugin lunaris-gm) and act in game themselves.
--
-- Hunting tracker: once a minute (data/scripts/globalevents/tibiaot_anti_bot.lua) every character online that gained
-- experience since the minute before counts as hunting that minute. A break is BREAK minutes in a row without
-- experience, so refill trips do not end a stretch. Per character and server day (from one server save to the next)
-- the minutes hunted, the longest stretch and the experience go into `lunaris_activity`, in one batched write every
-- few minutes. A flag is one row per character (or IP) and kind in `lunaris_bot_flags`; every raise adds a line to
-- `lunaris_bot_flag_log`. Nothing runs on hits, steps, spells or potions: the cost is one pass over the players online
-- per minute. Staff (group with access) are not tracked.
AntiBot = {
	settings = {
		breakMinutes = 20, -- this many minutes in a row without experience end a hunting stretch
		stretchWatchHours = 8, -- hunting without a break: watch / review
		stretchReviewHours = 12,
		dayWatchHours = 14, -- hunting in one server day: watch / review
		dayReviewHours = 18,
		streakDays = 3, -- review: this many server days in a row with streakHours or more of hunting
		streakHours = 12,
		paceMinHours = 4, -- the pace note (supporting only): experience per 10 minutes over a stretch this long
		paceEvenPercent = 15, -- "very even" when it varies less than this
		saveMinutes = 15, -- how often the tracked minutes are written (one query)
		keepDays = 90, -- activity rows older than this are deleted at start-up
		reopenDays = 7, -- a flag a GM cleared comes back at a higher level, or at the same level after this many days
	},
	KIND_HUNTING = "hunting",
	LEVEL_WATCH = 1,
	LEVEL_REVIEW = 2,
	LEVEL_NAMES = { "watch", "review" },
}

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_activity` (
	`player_id` INT NOT NULL,
	`day` DATE NOT NULL,
	`hunt_minutes` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
	`longest_stretch` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
	`experience` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	PRIMARY KEY (`player_id`, `day`),
	KEY `day` (`day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- player_id 0 = a flag about an IP (ip_key = that IP); otherwise ip is the character's IP when last raised
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_bot_flags` (
	`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
	`kind` VARCHAR(16) NOT NULL,
	`player_id` INT NOT NULL DEFAULT 0,
	`account_id` INT NOT NULL DEFAULT 0,
	`ip_key` INT UNSIGNED NOT NULL DEFAULT 0,
	`ip` INT UNSIGNED NOT NULL DEFAULT 0,
	`level` TINYINT UNSIGNED NOT NULL,
	`status` VARCHAR(10) NOT NULL DEFAULT 'open',
	`reason` VARCHAR(255) NOT NULL,
	`details` VARCHAR(1024) NOT NULL DEFAULT '',
	`hits` INT UNSIGNED NOT NULL DEFAULT 1,
	`first_at` INT UNSIGNED NOT NULL,
	`last_at` INT UNSIGNED NOT NULL,
	`reviewed_by` INT NOT NULL DEFAULT 0,
	`reviewed_at` INT UNSIGNED NOT NULL DEFAULT 0,
	`reviewed_level` TINYINT UNSIGNED NOT NULL DEFAULT 0,
	`note` VARCHAR(1024) NOT NULL DEFAULT '',
	PRIMARY KEY (`id`),
	UNIQUE KEY `subject` (`kind`, `player_id`, `ip_key`),
	KEY `status` (`status`, `level`),
	KEY `account` (`account_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_bot_flag_log` (
	`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
	`flag_id` INT UNSIGNED NOT NULL,
	`level` TINYINT UNSIGNED NOT NULL,
	`text` VARCHAR(512) NOT NULL,
	`created_at` INT UNSIGNED NOT NULL,
	PRIMARY KEY (`id`),
	KEY `flag` (`flag_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

local states = {} -- player guid -> hunting state (kept an hour after logout, so a quick relog continues a stretch)

-- seconds after midnight when the server day starts (the server save)
local dayStartOffset
do
	local h, m = configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME):match("^(%d+):(%d+)")
	dayStartOffset = (tonumber(h) or 0) * 3600 + (tonumber(m) or 0) * 60
end

-- the server day (YYYY-MM-DD) that `time` belongs to: a day runs from one server save to the next
local lastTime, lastDay
function AntiBot.dayOf(time)
	if time == lastTime then
		return lastDay -- the minute tick asks once per player
	end
	local t = os.date("*t", time)
	local seconds = t.hour * 3600 + t.min * 60 + t.sec
	lastTime = time
	lastDay = os.date("%Y-%m-%d", seconds < dayStartOffset and (time - seconds - 1) or time)
	return lastDay
end

local function hoursText(hours)
	return string.format("%.1f h", math.floor(hours * 10) / 10)
end

local function loadDayMinutes(guid, day)
	local minutes = 0
	local resultId = db.storeQuery(string.format("SELECT `hunt_minutes` FROM `lunaris_activity` WHERE `player_id` = %d AND `day` = '%s'", guid, day))
	if resultId then
		minutes = Result.getNumber(resultId, "hunt_minutes")
		Result.free(resultId)
	end
	return minutes
end

-- tells the staff online (GMs and up); returns how many were told
function AntiBot.notifyStaff(text)
	local told = 0
	for _, player in ipairs(Game.getPlayers()) do
		if player:getGroup():getAccess() then
			player:sendTextMessage(MESSAGE_ADMINISTRATOR, "[Anti-bot] " .. text)
			told = told + 1
		end
	end
	return told
end

-- what a GM needs to find the character: level, vocation, place, stamina, party, IP
function AntiBot.describe(entry)
	local player = entry.player
	if not player then
		return entry.info or ""
	end
	local pos = player:getPosition()
	local stamina = player:getStamina()
	local party = player:getParty()
	local members = party and (#party:getMembers() + 1) or 1
	return string.format("Level %d %s at %d,%d,%d, stamina %d:%02d, %s, IP %s", player:getLevel(), player:getVocation():getName():lower(), pos.x, pos.y, pos.z, math.floor(stamina / 60), stamina % 60, members > 1 and ("party of " .. members) or "alone", Game.convertIpToString(player:getIp()))
end

-- Raises or refreshes a flag. subject = { playerId, accountId, name, ip, ipKey }. A cleared flag comes back only at a
-- higher level than it was cleared at, or after reopenDays; a banned one is only refreshed. Returns the flag id and
-- how many staff members were told (only when a flag newly reaches "review").
function AntiBot.raise(kind, subject, level, reason, details, now)
	now = now or os.time()
	local cfg = AntiBot.settings
	local playerId, ipKey = subject.playerId or 0, subject.ipKey or 0
	local where = string.format("`kind` = %s AND `player_id` = %d AND `ip_key` = %d", db.escapeString(kind), playerId, ipKey)
	local resultId = db.storeQuery("SELECT `id`, `level`, `status`, `reviewed_at`, `reviewed_level` FROM `lunaris_bot_flags` WHERE " .. where)
	local flagId, told, alert = 0, 0, false
	reason = reason:sub(1, 255)
	details = (details or ""):sub(1, 1024)
	if not resultId then
		db.query(string.format("INSERT INTO `lunaris_bot_flags` (`kind`, `player_id`, `account_id`, `ip_key`, `ip`, `level`, `status`, `reason`, `details`, `hits`, `first_at`, `last_at`) VALUES (%s, %d, %d, %d, %d, %d, 'open', %s, %s, 1, %d, %d)", db.escapeString(kind), playerId, subject.accountId or 0, ipKey, subject.ip or 0, level, db.escapeString(reason), db.escapeString(details), now, now))
		resultId = db.storeQuery("SELECT `id` FROM `lunaris_bot_flags` WHERE " .. where)
		if resultId then
			flagId = Result.getNumber(resultId, "id")
			Result.free(resultId)
		end
		alert = level >= AntiBot.LEVEL_REVIEW
	else
		flagId = Result.getNumber(resultId, "id")
		local oldLevel = Result.getNumber(resultId, "level")
		local status = Result.getString(resultId, "status")
		local reviewedAt = Result.getNumber(resultId, "reviewed_at")
		local reviewedLevel = Result.getNumber(resultId, "reviewed_level")
		Result.free(resultId)
		local set = { "`hits` = `hits` + 1", "`last_at` = " .. now, "`ip` = " .. (subject.ip or 0) }
		if status == "cleared" and (level > reviewedLevel or now - reviewedAt >= cfg.reopenDays * 86400) then
			set[#set + 1] = "`status` = 'open'"
			set[#set + 1] = "`level` = " .. level
			alert = level >= AntiBot.LEVEL_REVIEW
		elseif status == "open" or status == "watching" then
			set[#set + 1] = "`level` = " .. math.max(level, oldLevel)
			alert = level >= AntiBot.LEVEL_REVIEW and oldLevel < AntiBot.LEVEL_REVIEW
		end
		if level >= oldLevel or status == "cleared" then
			set[#set + 1] = "`reason` = " .. db.escapeString(reason)
			set[#set + 1] = "`details` = " .. db.escapeString(details)
		end
		db.query("UPDATE `lunaris_bot_flags` SET " .. table.concat(set, ", ") .. " WHERE `id` = " .. flagId)
	end
	if flagId > 0 then
		db.query(string.format("INSERT INTO `lunaris_bot_flag_log` (`flag_id`, `level`, `text`, `created_at`) VALUES (%d, %d, %s, %d)", flagId, level, db.escapeString((reason .. (details ~= "" and (". " .. details) or "")):sub(1, 512)), now))
	end
	local who = subject.name or (subject.ip and Game.convertIpToString(subject.ip)) or "?"
	logger.info("[AntiBot] {} flag ({}) for {}: {}", kind, AntiBot.LEVEL_NAMES[level] or level, who, reason)
	if alert then
		told = AntiBot.notifyStaff(string.format("%s: %s. See Admin > Anti-Bot.", who, reason))
	end
	AntiBot.last = { flagId = flagId, level = level, told = told } -- for tests
	return flagId, told
end

local function paceNote(s, cfg, stretchMinutes)
	if stretchMinutes < cfg.paceMinHours * 60 or s.paceCount < 12 then
		return nil
	end
	local mean = s.paceSum / s.paceCount
	if mean <= 0 then
		return nil
	end
	local variance = math.max(0, s.paceSquares / s.paceCount - mean * mean)
	local percent = math.floor(math.sqrt(variance) / mean * 100 + 0.5)
	return string.format("experience per 10 minutes varied %d%%%s", percent, percent < cfg.paceEvenPercent and " (very even)" or "")
end

local function streakReached(guid, now, cfg)
	local days = {}
	for i = 1, cfg.streakDays - 1 do
		days[#days + 1] = "'" .. AntiBot.dayOf(now - i * 86400) .. "'"
	end
	if #days == 0 then
		return true
	end
	local count = 0
	local resultId = db.storeQuery(string.format("SELECT COUNT(*) AS `n` FROM `lunaris_activity` WHERE `player_id` = %d AND `day` IN (%s) AND `hunt_minutes` >= %d", guid, table.concat(days, ", "), cfg.streakHours * 60))
	if resultId then
		count = Result.getNumber(resultId, "n")
		Result.free(resultId)
	end
	return count >= #days
end

local function checkHunting(entry, s, now, stretchMinutes)
	local cfg = AntiBot.settings
	local stretchHours = stretchMinutes / 60
	local dayHours = (s.dayBase + s.dayNew) / 60
	local level, reason = 0, nil
	local function consider(l, text)
		if l > level then
			level, reason = l, text
		end
	end
	if stretchHours >= cfg.stretchReviewHours then
		consider(AntiBot.LEVEL_REVIEW, hoursText(stretchHours) .. " of hunting without a break")
	elseif stretchHours >= cfg.stretchWatchHours then
		consider(AntiBot.LEVEL_WATCH, hoursText(stretchHours) .. " of hunting without a break")
	end
	if dayHours >= cfg.dayReviewHours then
		consider(AntiBot.LEVEL_REVIEW, hoursText(dayHours) .. " of hunting today")
	elseif dayHours >= cfg.dayWatchHours then
		consider(AntiBot.LEVEL_WATCH, hoursText(dayHours) .. " of hunting today")
	end
	if dayHours >= cfg.streakHours and not s.streakChecked then
		s.streakChecked = true
		if streakReached(entry.guid, now, cfg) then
			s.streak = true
		end
	end
	if s.streak then
		consider(AntiBot.LEVEL_REVIEW, string.format("%d+ h of hunting %d days in a row", cfg.streakHours, cfg.streakDays))
	end
	if level <= (s.raised or 0) then
		return
	end
	s.raised = level
	local details = AntiBot.describe(entry)
	local pace = paceNote(s, cfg, stretchMinutes)
	if pace then
		details = details .. "; " .. pace
	end
	details = string.format("%s; today %s hunted, this stretch since %s", details, hoursText(dayHours), os.date("%d %b %H:%M", s.stretchStart))
	AntiBot.raise(AntiBot.KIND_HUNTING, { playerId = entry.guid, accountId = s.accountId, name = s.name, ip = entry.ip }, level, reason, details, now)
end

local function newState(entry, day)
	local player = entry.player
	return {
		exp = entry.exp,
		name = entry.name or (player and player:getName()) or tostring(entry.guid),
		accountId = entry.accountId or (player and player:getAccountId()) or 0,
		day = day,
		dayBase = loadDayMinutes(entry.guid, day),
		dayNew = 0,
		lastActive = 0,
		stretchStart = 0,
		pending = {},
		paceCount = 0,
		paceSum = 0,
		paceSquares = 0,
		bucketStart = 0,
		bucketExp = 0,
	}
end

-- One minute of one character. entry = { guid, exp, ip, player } (tests pass name, accountId, info instead of player).
-- The first sight of a character only takes its experience as the starting point.
function AntiBot.observe(entry, now)
	local cfg = AntiBot.settings
	local day = AntiBot.dayOf(now)
	local s = states[entry.guid]
	if not s then
		states[entry.guid] = newState(entry, day)
		states[entry.guid].seen = now
		return
	end
	s.seen = now
	if day ~= s.day then
		s.day, s.dayBase, s.dayNew = day, 0, 0
		s.raised, s.streakChecked, s.streak = nil, nil, nil
	end
	local gained = entry.exp - s.exp
	s.exp = entry.exp
	if gained <= 0 then
		return
	end
	-- minutes in a row without experience since the last active minute
	local idle = s.lastActive > 0 and math.floor((now - s.lastActive) / 60 + 0.5) - 1 or cfg.breakMinutes
	if idle >= cfg.breakMinutes then
		s.stretchStart = now - 60
		s.paceCount, s.paceSum, s.paceSquares, s.bucketStart, s.bucketExp = 0, 0, 0, s.stretchStart, 0
	end
	s.lastActive = now
	s.dayNew = s.dayNew + 1
	-- pace: experience per 10-minute bucket within the stretch (only buckets with experience)
	if now - s.bucketStart >= 600 then
		if s.bucketExp > 0 then
			s.paceCount = s.paceCount + 1
			s.paceSum = s.paceSum + s.bucketExp
			s.paceSquares = s.paceSquares + s.bucketExp * s.bucketExp
		end
		s.bucketStart, s.bucketExp = now - 60, 0
	end
	s.bucketExp = s.bucketExp + gained
	local stretchMinutes = math.floor((now - s.stretchStart) / 60 + 0.5)
	local p = s.pending[day]
	if not p then
		p = { minutes = 0, exp = 0, longest = 0 }
		s.pending[day] = p
	end
	p.minutes = p.minutes + 1
	p.exp = p.exp + gained
	p.longest = math.max(p.longest, stretchMinutes)
	checkHunting(entry, s, now, stretchMinutes)
end

-- writes the minutes counted since the last write (async unless sync); returns the number of rows
function AntiBot.flush(sync)
	local rows = {}
	for guid, s in pairs(states) do
		for day, p in pairs(s.pending) do
			rows[#rows + 1] = string.format("(%d, '%s', %d, %d, %d)", guid, day, p.minutes, math.min(p.longest, 65535), p.exp)
		end
		s.pending = {}
	end
	for first = 1, #rows, 500 do
		local query = "INSERT INTO `lunaris_activity` (`player_id`, `day`, `hunt_minutes`, `longest_stretch`, `experience`) VALUES " .. table.concat(rows, ", ", first, math.min(first + 499, #rows)) .. " ON DUPLICATE KEY UPDATE `hunt_minutes` = LEAST(1440, `hunt_minutes` + VALUES(`hunt_minutes`)), `longest_stretch` = GREATEST(`longest_stretch`, VALUES(`longest_stretch`)), `experience` = `experience` + VALUES(`experience`)"
		if sync then
			db.query(query)
		else
			db.asyncQuery(query)
		end
	end
	return #rows
end

-- every minute: every character online except staff; states of characters offline for an hour are dropped
function AntiBot.tick(now)
	now = now or os.time()
	for _, player in ipairs(Game.getPlayers()) do
		if not player:getGroup():getAccess() then
			AntiBot.observe({ guid = player:getGuid(), exp = player:getExperience(), ip = player:getIp(), player = player }, now)
		end
	end
	for guid, s in pairs(states) do
		if now - s.seen > 3600 and next(s.pending) == nil then
			states[guid] = nil
		end
	end
end

-- start-up: activity older than keepDays goes
function AntiBot.onStartup()
	db.query(string.format("DELETE FROM `lunaris_activity` WHERE `day` < '%s'", os.date("%Y-%m-%d", os.time() - AntiBot.settings.keepDays * 86400)))
end

-- tests
function AntiBot.state(guid)
	return states[guid]
end

function AntiBot.forget(guid)
	states[guid] = nil
end
