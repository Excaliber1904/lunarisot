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
		reportMinLevel = 20, -- !report: from this level on
		reportsPerDay = 5, -- per account in 24 hours (the same character once)
		reportDays = 7, -- reports counted for a flag: watch from 1, review from reportReviewPlayers (different IPs)
		reportReviewPlayers = 3,
		reportReasonLength = 100,
		botcheckSeconds = 300, -- /botcheck: time to say !here
		sharedIpMin = 3, -- D23: this many characters from one IP hunting at the same time (each within the last
		sharedIpMinutes = 30, -- activeMinutes) for this long: a "multiclient" watch flag about the IP
		sharedIpReview = 5, -- ... review from this many
		activeMinutes = 5,
		sharedIpRefreshMinutes = 10, -- how often the IPs GMs marked as a home or café are read again
	},
	KIND_HUNTING = "hunting",
	KIND_REPORTS = "reports",
	KIND_BOTCHECK = "botcheck",
	KIND_MULTICLIENT = "multiclient",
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

-- !report (witness = the reporter could see the reported character on screen)
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_player_reports` (
	`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
	`reporter_id` INT NOT NULL,
	`reporter_account` INT NOT NULL,
	`reporter_ip` INT UNSIGNED NOT NULL DEFAULT 0,
	`target_id` INT NOT NULL,
	`target_account` INT NOT NULL,
	`reason` VARCHAR(128) NOT NULL,
	`witness` TINYINT(1) NOT NULL DEFAULT 0,
	`target_online` TINYINT(1) NOT NULL DEFAULT 0,
	`place` VARCHAR(128) NOT NULL DEFAULT '',
	`created_at` INT UNSIGNED NOT NULL,
	PRIMARY KEY (`id`),
	KEY `target` (`target_id`, `created_at`),
	KEY `reporter` (`reporter_account`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- /botcheck (answered_at 0 = not answered; outcome: waiting, answered, hunting, no answer, logged out)
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_bot_checks` (
	`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
	`player_id` INT NOT NULL,
	`account_id` INT NOT NULL,
	`gm_id` INT NOT NULL,
	`sent_at` INT UNSIGNED NOT NULL,
	`answered_at` INT UNSIGNED NOT NULL DEFAULT 0,
	`outcome` VARCHAR(16) NOT NULL DEFAULT 'waiting',
	`exp_during` BIGINT NOT NULL DEFAULT 0,
	PRIMARY KEY (`id`),
	KEY `player` (`player_id`, `sent_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- IPs a GM marked on the website as a known home or café: up to max_chars hunting together raise no flag
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_shared_ips` (
	`ip` INT UNSIGNED NOT NULL,
	`max_chars` TINYINT UNSIGNED NOT NULL,
	`note` VARCHAR(255) NOT NULL DEFAULT '',
	`added_by` INT NOT NULL DEFAULT 0,
	`added_at` INT UNSIGNED NOT NULL,
	PRIMARY KEY (`ip`)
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
	if t.hour * 3600 + t.min * 60 + t.sec < dayStartOffset then
		-- LunarisOT (the Lua fixes chat, 2026-10-16; the sweep of finding (205)): the day before by the calendar, taken at
		-- its noon. time - seconds - 1 counted the seconds by the clock: after the clocks went back (01:00-06:00 EST on
		-- 1 November) that landed on the new day.
		t = os.date("*t", os.time({ year = t.year, month = t.month, day = t.day - 1, hour = 12 }))
	end
	lastTime = time
	lastDay = string.format("%04d-%02d-%02d", t.year, t.month, t.day)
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
		-- LunarisOT (the website stability 2 chat, 2026-10-21; S-01): only while the flag still has the status read above.
		-- A GM's review saved on the website in between ("Banned", "False alarm") was turned back by this write: a ban
		-- read as "cleared" reopened. The GM's review stands; the next hit reads it.
		db.query("UPDATE `lunaris_bot_flags` SET " .. table.concat(set, ", ") .. " WHERE `id` = " .. flagId .. " AND `status` = " .. db.escapeString(status))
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

-- D23, the 2-characters rule: IPs with sharedIpMin+ characters hunting at the same time for sharedIpMinutes get a
-- "multiclient" flag about the IP (a family, a café or a mobile network can share one IP: GMs judge, and can mark the
-- IP as a known home or café with how many play there). Canary's /mc lists every shared IP right now; this only
-- keeps the ones hunting together for a while.
local ipWatch = {} -- ip -> { since, last, raisedDay, raisedCount }
local sharedIps, sharedIpsReadAt = {}, 0 -- ip -> { max, note }

function AntiBot.readSharedIps(now)
	sharedIps, sharedIpsReadAt = {}, now or os.time()
	local resultId = db.storeQuery("SELECT `ip`, `max_chars`, `note` FROM `lunaris_shared_ips`")
	if resultId then
		repeat
			sharedIps[Result.getNumber(resultId, "ip")] = { max = Result.getNumber(resultId, "max_chars"), note = Result.getString(resultId, "note") }
		until not Result.next(resultId)
		Result.free(resultId)
	end
end

local function describeGroup(list)
	local parts, leaders = {}, {}
	for _, entry in ipairs(list) do
		local player = entry.player
		if player then
			local pos, party = player:getPosition(), player:getParty()
			-- (a party between leaders has none for a moment: the quality backlog chat, 2026-10-15, the review's (8))
			local leader = party and party:getLeader()
			leaders[leader and leader:getId() or ("alone" .. player:getId())] = true
			parts[#parts + 1] = string.format("%s (level %d %s at %d,%d,%d)", player:getName(), player:getLevel(), player:getVocation():getName():lower(), pos.x, pos.y, pos.z)
		else
			leaders[entry.party or ("alone" .. entry.guid)] = true
			parts[#parts + 1] = entry.name .. (entry.info and (" (" .. entry.info .. ")") or "")
		end
	end
	local count = 0
	for _ in pairs(leaders) do
		count = count + 1
	end
	return table.concat(parts, ", ") .. (count == 1 and "; all in one party" or "; not in one party")
end

-- groups: ip -> list of { guid, name, player (or info, party in tests) } hunting within the last activeMinutes
function AntiBot.watchIps(groups, now)
	local cfg = AntiBot.settings
	if now - sharedIpsReadAt >= cfg.sharedIpRefreshMinutes * 60 then
		AntiBot.readSharedIps(now)
	end
	for ip, list in pairs(groups) do
		local count = #list
		local shared = sharedIps[ip]
		if count >= cfg.sharedIpMin and (not shared or count > shared.max) then
			local w = ipWatch[ip]
			if not w then
				w = { since = now }
				ipWatch[ip] = w
			end
			w.last = now
			local minutes = math.floor((now - w.since) / 60 + 0.5)
			local day = AntiBot.dayOf(now)
			if minutes >= cfg.sharedIpMinutes and (w.raisedDay ~= day or count > w.raisedCount) then
				w.raisedDay, w.raisedCount = day, count
				local level = count >= cfg.sharedIpReview and AntiBot.LEVEL_REVIEW or AntiBot.LEVEL_WATCH
				local reason = string.format("%d characters from one IP hunting at the same time for %d min", count, minutes)
				local details = describeGroup(list)
				if shared then
					details = details .. string.format("; known shared IP (up to %d): %s", shared.max, shared.note)
				end
				AntiBot.raise(AntiBot.KIND_MULTICLIENT, { playerId = 0, ipKey = ip, ip = ip, name = "IP " .. Game.convertIpToString(ip) }, level, reason, details, now)
			end
		end
	end
	-- a group that fell apart for activeMinutes starts from zero
	for ip, w in pairs(ipWatch) do
		if now - (w.last or w.since) > cfg.activeMinutes * 60 then
			ipWatch[ip] = nil
		end
	end
end

-- every minute: every character online except staff; states of characters offline for an hour are dropped. Each
-- character's part runs under pcall (the quality backlog chat, 2026-10-15; the quality review's (8)): one character's
-- error no longer ends the minute's pass for everyone; each distinct error is logged once a start (at most 20).
local tickErrors, tickErrorCount = {}, 0

function AntiBot.tick(now)
	now = now or os.time()
	local cfg = AntiBot.settings
	local groups = {}
	for _, player in ipairs(Game.getPlayers()) do
		local ok, err = pcall(function()
			if player:getGroup():getAccess() then
				return
			end
			local guid, ip = player:getGuid(), player:getIp()
			AntiBot.observe({ guid = guid, exp = player:getExperience(), ip = ip, player = player }, now)
			local s = states[guid]
			if ip ~= 0 and s and s.lastActive > 0 and now - s.lastActive < cfg.activeMinutes * 60 then
				local list = groups[ip]
				if not list then
					list = {}
					groups[ip] = list
				end
				list[#list + 1] = { guid = guid, player = player }
			end
		end)
		if not ok and not tickErrors[tostring(err)] and tickErrorCount < 20 then
			tickErrors[tostring(err)] = true
			tickErrorCount = tickErrorCount + 1
			logger.error("[AntiBot] the minute's pass, {}: {} (the same error is not logged again until the next start)", player:getName(), tostring(err))
		end
	end
	AntiBot.watchIps(groups, now)
	for guid, s in pairs(states) do
		if now - s.seen > 3600 and next(s.pending) == nil then
			states[guid] = nil
		end
	end
end

-- tests
function AntiBot.resetIpWatch(ip)
	ipWatch[ip] = nil
end

local reportExhaust = {} -- reporter guid -> time of the last !report

AntiBot.REPORT_USAGE = "Usage: !report <name>, <reason>. Example: !report Some Name, hunts all day and never answers."

-- !report <name>, <reason>: records the report, raises or refreshes the reported character's "reports" flag (watch
-- from one report, review from reportReviewPlayers players on different IPs within reportDays) and thanks the
-- reporter; the reported character is never told. Returns true/false and the answer for the reporter.
function AntiBot.report(reporter, text, now)
	now = now or os.time()
	local cfg = AntiBot.settings
	text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local name, reason = text:match("^([^,]-)%s*,%s*(.*)$")
	if not name then
		name, reason = text, ""
	end
	reason = reason:gsub("[%c]", " "):sub(1, cfg.reportReasonLength)
	if name == "" then
		return false, AntiBot.REPORT_USAGE
	end
	local reporterId = reporter:getGuid()
	-- (the quality backlog chat, 2026-10-15; the quality review's (11): an entry matters 2 seconds, the older ones go)
	for id, at in pairs(reportExhaust) do
		if now - at >= 2 then
			reportExhaust[id] = nil
		end
	end
	if now - (reportExhaust[reporterId] or 0) < 2 then
		return false, "Please wait a moment before the next report."
	end
	reportExhaust[reporterId] = now
	if reporter:getLevel() < cfg.reportMinLevel then
		return false, string.format("You can report players from level %d on.", cfg.reportMinLevel)
	end
	local resultId = db.storeQuery("SELECT `id`, `account_id`, `name`, `group_id` FROM `players` WHERE `name` = " .. db.escapeString(name) .. " AND `deletion` = 0")
	if not resultId then
		return false, string.format("There is no character named %s.", name)
	end
	local targetId, targetAccount, groupId = Result.getNumber(resultId, "id"), Result.getNumber(resultId, "account_id"), Result.getNumber(resultId, "group_id")
	name = Result.getString(resultId, "name")
	Result.free(resultId)
	local reporterAccount = reporter:getAccountId()
	if targetAccount == reporterAccount then
		return false, "You cannot report your own characters."
	end
	if groupId >= 4 then
		return false, "Team members cannot be reported here."
	end
	local sent, sameTarget = 0, 0
	resultId = db.storeQuery(string.format("SELECT COUNT(*) AS `n`, COALESCE(SUM(`target_id` = %d), 0) AS `same` FROM `lunaris_player_reports` WHERE `reporter_account` = %d AND `created_at` > %d", targetId, reporterAccount, now - 86400))
	if resultId then
		sent, sameTarget = Result.getNumber(resultId, "n"), Result.getNumber(resultId, "same")
		Result.free(resultId)
	end
	if sameTarget > 0 then
		return false, string.format("You already reported %s today. Thank you!", name)
	end
	if sent >= cfg.reportsPerDay then
		return false, string.format("You can send %d reports a day. Please try again tomorrow.", cfg.reportsPerDay)
	end

	-- where: the reporter's place, and the reported character's if online (a witness could see them on screen)
	local target = Player(targetId)
	local from = reporter:getPosition()
	local place = string.format("reporter at %d,%d,%d", from.x, from.y, from.z)
	local witness = false
	if target then
		local to = target:getPosition()
		place = place .. string.format(", reported at %d,%d,%d", to.x, to.y, to.z)
		witness = to.z == from.z and math.abs(to.x - from.x) <= 8 and math.abs(to.y - from.y) <= 6
	end
	db.query(string.format("INSERT INTO `lunaris_player_reports` (`reporter_id`, `reporter_account`, `reporter_ip`, `target_id`, `target_account`, `reason`, `witness`, `target_online`, `place`, `created_at`) VALUES (%d, %d, %d, %d, %d, %s, %d, %d, %s, %d)", reporterId, reporterAccount, reporter:getIp(), targetId, targetAccount, db.escapeString(reason), witness and 1 or 0, target and 1 or 0, db.escapeString(place), now))
	logger.info("[AntiBot] report: {} reported {}: {}", reporter:getName(), name, reason)

	-- the flag: reporters on different IPs within reportDays, the latest reasons
	local players, witnesses = 1, 0
	resultId = db.storeQuery(string.format("SELECT COUNT(DISTINCT `reporter_ip`) AS `players`, COUNT(DISTINCT CASE WHEN `witness` = 1 THEN `reporter_ip` END) AS `witnesses` FROM `lunaris_player_reports` WHERE `target_id` = %d AND `created_at` > %d", targetId, now - cfg.reportDays * 86400))
	if resultId then
		players, witnesses = Result.getNumber(resultId, "players"), Result.getNumber(resultId, "witnesses")
		Result.free(resultId)
	end
	local latest = {}
	resultId = db.storeQuery(string.format("SELECT `p`.`name`, `r`.`reason`, `r`.`witness` FROM `lunaris_player_reports` `r` LEFT JOIN `players` `p` ON `p`.`id` = `r`.`reporter_id` WHERE `r`.`target_id` = %d ORDER BY `r`.`id` DESC LIMIT 3", targetId))
	if resultId then
		repeat
			local line = (Result.getString(resultId, "name") or "?") .. (Result.getNumber(resultId, "witness") == 1 and " (saw it)" or "")
			local why = Result.getString(resultId, "reason")
			latest[#latest + 1] = why ~= "" and (line .. ": " .. why) or line
		until not Result.next(resultId)
		Result.free(resultId)
	end
	local level = players >= cfg.reportReviewPlayers and AntiBot.LEVEL_REVIEW or AntiBot.LEVEL_WATCH
	local flagReason = string.format("Reported by %d player%s in %d days%s", players, players == 1 and "" or "s", cfg.reportDays, witnesses > 0 and string.format(" (%d saw it)", witnesses) or "")
	local details = "Latest: " .. table.concat(latest, "; ")
	if target then
		details = AntiBot.describe({ player = target }) .. ". " .. details
	end
	AntiBot.raise(AntiBot.KIND_REPORTS, { playerId = targetId, accountId = targetAccount, name = name, ip = target and target:getIp() or 0 }, level, flagReason, details, now)
	return true, string.format("Thank you. Your report on %s was sent to the %s team. Only the team sees it.", name, SERVER_NAME)
end

-- GM presence checks (/botcheck, RubinOT's "manual check"): the character is asked in red on screen to say !here
-- within botcheckSeconds. A character that keeps gaining experience without answering is flagged for review; one
-- that does not answer while not hunting, or logs out, is only recorded. Every check is in `lunaris_bot_checks`.
local checks = {} -- target guid -> { id, gm, gmName, sentAt, exp, name, accountId }

local function tellGm(check, text)
	local gm = Player(check.gm)
	if gm then
		gm:sendTextMessage(MESSAGE_ADMINISTRATOR, "[Anti-bot] " .. text)
	end
	logger.info("[AntiBot] check of {} (by {}): {}", check.name, check.gmName, text)
end

local function secondsText(seconds)
	if seconds < 60 then
		return seconds .. " s"
	end
	return string.format("%d min %d s", math.floor(seconds / 60), seconds % 60)
end

function AntiBot.checkPending(guid)
	return checks[guid]
end

-- the end of a check's time: the outcome, and a review flag when the character kept hunting without answering
function AntiBot.finishCheck(guid, checkId)
	local check = checks[guid]
	if not check or check.id ~= checkId then
		return nil -- answered already
	end
	checks[guid] = nil
	local target = Player(guid)
	local outcome, gained = "logged out", 0
	if target then
		gained = math.max(0, target:getExperience() - check.exp)
		outcome = gained > 0 and "hunting" or "no answer"
	end
	db.query(string.format("UPDATE `lunaris_bot_checks` SET `outcome` = '%s', `exp_during` = %d WHERE `id` = %d", outcome, gained, check.id))
	local wait = secondsText(AntiBot.settings.botcheckSeconds)
	if outcome == "hunting" then
		local reason = string.format("Kept hunting without answering a team check (%s, +%d exp)", wait, gained)
		AntiBot.raise(AntiBot.KIND_BOTCHECK, { playerId = guid, accountId = check.accountId, name = check.name, ip = target:getIp() }, AntiBot.LEVEL_REVIEW, reason, AntiBot.describe({ player = target }) .. ". Checked by " .. check.gmName)
		tellGm(check, string.format("%s did not answer in %s and kept hunting (+%d exp). Flagged for review.", check.name, wait, gained))
	elseif outcome == "no answer" then
		tellGm(check, string.format("%s did not answer in %s (not hunting meanwhile).", check.name, wait))
	else
		tellGm(check, string.format("%s logged out before answering.", check.name))
	end
	return outcome
end

local function remindCheck(guid, checkId)
	local check, target = checks[guid], Player(guid)
	if check and check.id == checkId and target then
		target:sendTextMessage(MESSAGE_GAME_HIGHLIGHT, string.format("Reminder: please say !here in the chat. %s team check.", SERVER_NAME))
	end
end

-- /botcheck <name>: returns true/false and the answer for the GM
function AntiBot.startCheck(gm, name)
	name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if name == "" then
		return false, "Usage: /botcheck <name> - asks the character to say !here within " .. secondsText(AntiBot.settings.botcheckSeconds) .. "."
	end
	local target = Player(name)
	if not target then
		return false, name .. " is not online."
	end
	if target:getGroup():getAccess() then
		return false, "Team members are not checked."
	end
	local guid = target:getGuid()
	if checks[guid] then
		return false, "A check of " .. target:getName() .. " is already running."
	end
	local now = os.time()
	db.query(string.format("INSERT INTO `lunaris_bot_checks` (`player_id`, `account_id`, `gm_id`, `sent_at`) VALUES (%d, %d, %d, %d)", guid, target:getAccountId(), gm:getGuid(), now))
	local checkId = 0
	local resultId = db.storeQuery(string.format("SELECT `id` FROM `lunaris_bot_checks` WHERE `player_id` = %d AND `sent_at` = %d ORDER BY `id` DESC LIMIT 1", guid, now))
	if resultId then
		checkId = Result.getNumber(resultId, "id")
		Result.free(resultId)
	end
	local seconds = AntiBot.settings.botcheckSeconds
	checks[guid] = { id = checkId, gm = gm:getId(), gmName = gm:getName(), sentAt = now, exp = target:getExperience(), name = target:getName(), accountId = target:getAccountId() }
	target:sendTextMessage(MESSAGE_GAME_HIGHLIGHT, string.format("%s team check: please say !here in the chat within %s.", SERVER_NAME, secondsText(seconds)))
	addEvent(remindCheck, math.floor(seconds * 1000 / 2), guid, checkId)
	addEvent(AntiBot.finishCheck, seconds * 1000, guid, checkId)
	logger.info("[AntiBot] {} started a check of {}", gm:getName(), target:getName())
	return true, string.format("Check sent to %s. The answer comes here within %s.", target:getName(), secondsText(seconds))
end

-- !here: the answer to a check; returns the reply for the player
function AntiBot.answerCheck(player)
	local guid = player:getGuid()
	local check = checks[guid]
	if not check then
		return "There is no team check for you right now."
	end
	checks[guid] = nil
	local now = os.time()
	db.query(string.format("UPDATE `lunaris_bot_checks` SET `answered_at` = %d, `outcome` = 'answered', `exp_during` = %d WHERE `id` = %d", now, math.max(0, player:getExperience() - check.exp), check.id))
	tellGm(check, string.format("%s answered the check after %s.", check.name, secondsText(now - check.sentAt)))
	return "Thank you! Enjoy your game."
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
