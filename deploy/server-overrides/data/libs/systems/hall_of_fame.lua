-- TibiaOT: the LunarisOT Hall of Fame (Phase 3 #6): who did something first on this world. Recognition only (owner:
-- no item, no power): a line for everyone in the Server Log, the website's Hall of Fame and character pages, and a
-- look text ("He holds 3 Hall of Fame firsts.").
--
-- What counts, and how it is caught (nothing runs on ordinary kills, steps or hits):
--   levels (overall 100, 150 ... 500, then every 100; per vocation every 100) and skills (magic level 50, 70, 90, 100,
--   then every 10; melee, distance and shielding 80, 90, 100, then every 10): the level/skill advance event;
--   every boss of the Bosstiary: the reward chest's own participant list (reward_chest.lua calls onBossKill), or for
--   the few bosses without a reward chest everyone who damaged it (the monster's post-loot callback);
--   ten classic quests, our own The Almanac of the Dark Orders and Grizzly Adams' Elite Hunter rank: the quest's own
--   last step (a storage update);
--   the Phase Regalia's first piece found and first whole set of each phase: data/libs/systems/phase_regalia.lua;
--   bestiary entries completed (100, 250, 500, all): Canary counts them in C++ without a Lua event, so each player
--   online is checked every bestiarySweepSeconds and at logout (the time recorded is when it was found).
--
-- Records: `lunaris_hof_marks` holds one row per character and mark (level, skill, quest, hunting), unique on
-- (subject, character), so it is written exactly once, survives restarts, and the website derives from the same rows
-- the first overall, the first of each vocation, the 2nd and 3rd, and how many characters reached it. Boss kills:
-- the first bossPlaces kills of each boss in `lunaris_hof_kills`, the team in `lunaris_hof_kill_members`. A GM voids
-- a record on the website (Admin > Hall of Fame, with a reason); the next in line moves up. The website bumps
-- `lunaris_hof_meta.version`, which the game polls every minute before loading the firsts again.
-- Staff (group 4+ or account type 4+) and test accounts (the setup's logins, e-mail starting with "@") never count.
-- Everything recorded before the launch is marked beta (and emptied on launch day: deploy/LAUNCH-PLAN.md).
HallOfFame = {
	settings = {
		levelMarks = { 100, 150, 200, 250, 300, 350, 400, 450, 500 }, -- then every levelStep
		levelStep = 100,
		vocationStep = 100, -- per vocation: every multiple of this
		magicMarks = { 50, 70, 90, 100 }, -- then every skillStep
		skillMarks = { 80, 90, 100 }, -- melee, distance and shielding; then every skillStep
		skillStep = 10,
		bestiaryMarks = { 100, 250, 500 }, -- and the whole bestiary
		bestiarySweepSeconds = 600, -- every player online is checked this often (spread over the interval)
		bossPlaces = 3, -- the first kills kept per boss: a voided first moves the next one up
		launch = os.time({ year = 2026, month = 12, day = 12, hour = 0, min = 0, sec = 0 }), -- before this: beta (the launch: 00:00 US Eastern, owner 2026-10-02)
	},
	-- the quest's last step (TibiaWiki; checked in this datapack's scripts)
	quests = {
		{ key = "annihilator", title = "The Annihilator", storage = Storage.Quest.U7_24.TheAnnihilator.Reward, value = 1, done = "complete The Annihilator" },
		{ key = "demon-oak", title = "The Demon Oak", storage = Storage.Quest.U8_2.TheDemonOak.Done, value = 1, done = "defeat the Demon Oak" },
		{ key = "pits-of-inferno", title = "The Pits of Inferno", storage = Storage.Quest.U7_9.ThePitsOfInferno.RewardChestStaffAvengerArbalest, value = 1, done = "complete The Pits of Inferno" },
		{ key = "inquisition", title = "The Inquisition", storage = Storage.Quest.U8_2.TheInquisitionQuest.Mission07, value = 5, done = "complete The Inquisition" },
		{ key = "yalahar", title = "In Service of Yalahar", storage = Storage.Quest.U8_4.InServiceOfYalahar.Mission10, value = 5, done = "complete In Service of Yalahar" },
		{ key = "wrath-of-the-emperor", title = "Wrath of the Emperor", storage = Storage.Quest.U8_6.WrathOfTheEmperor.Mission12, value = 1, done = "complete Wrath of the Emperor" },
		{ key = "children-of-the-revolution", title = "Children of the Revolution", storage = Storage.Quest.U8_54.ChildrenOfTheRevolution.Mission05, value = 3, done = "complete Children of the Revolution" },
		{ key = "new-frontier", title = "The New Frontier", storage = Storage.Quest.U8_54.TheNewFrontier.Mission10[1], value = 2, done = "complete The New Frontier" },
		{ key = "postman", title = "Archpostman", storage = Storage.Quest.U7_24.ThePostmanMissions.Rank, value = 5, done = "become an Archpostman" }, -- LunarisOT (P0-C2, owner D-C2.4): Rank 5 is the last rank, Archpostman (it was named "Grand Postman", rank 3)
		{ key = "arena-warlord", title = "Svargrond Arena: Warlord", storage = Storage.Quest.U8_0.BarbarianArena.QuestLogWarlord, value = 2, done = "win the Svargrond Arena on Warlord" },
		{ key = "almanac", title = "The Almanac of the Dark Orders", storage = Storage.LunarisOT.Almanac.Questline, value = 12, done = "complete The Almanac of the Dark Orders" }, -- LunarisOT's own (2026-10-05): stage 12 = the Quest Log's completion, Domizian's epilogue (lib/quests/almanac.lua)
	},
	eliteHunter = { storage = Storage.Quest.U8_5.KillingInTheNameOf.PawAndFurRank, value = 7 },
	SKILLS = {
		[SKILL_MAGLEVEL] = { key = "magic", name = "magic level" },
		[SKILL_FIST] = { key = "fist", name = "fist fighting" },
		[SKILL_CLUB] = { key = "club", name = "club fighting" },
		[SKILL_SWORD] = { key = "sword", name = "sword fighting" },
		[SKILL_AXE] = { key = "axe", name = "axe fighting" },
		[SKILL_DISTANCE] = { key = "distance", name = "distance fighting" },
		[SKILL_SHIELD] = { key = "shielding", name = "shielding" },
	},
	VOCATIONS = { [1] = "sorcerer", [2] = "druid", [3] = "paladin", [4] = "knight", [9] = "monk" },
	BESTIARY_STORAGE = 61305000, -- Canary's STORAGEVALUE_BESTIARYKILLCOUNT + race id

	-- state (loaded from the database at start-up and when a GM voids something)
	firsts = {}, -- subject -> player id of the first (not voided)
	vocationFirsts = {}, -- subject .. "/" .. base vocation -> player id
	bossKills = {}, -- race id -> kills kept (not voided)
	bossTeams = {}, -- race id -> { [player id] = true } of the first kill
	counts = {}, -- player id -> firsts held (look text)
	excluded = {}, -- player id -> true (staff or test account) / false; nil until known
	allow = {}, -- tests: player ids that count although they are on a test account
	bosses = {}, -- race id -> { name, class, reward }
	bossByName = {}, -- monster name -> race id, for bosses without a reward chest
	questByStorage = {}, -- storage key -> quest
	bestiaryRaces = {}, -- { race, toKill }
	bestiaryDone = {}, -- player id -> entries completed at the last check
	version = -1,
	nextKillId = 1,
}

local HOF = HallOfFame

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_hof_marks` (
	`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
	`subject` VARCHAR(40) NOT NULL,
	`kind` VARCHAR(8) NOT NULL,
	`player_id` INT NOT NULL,
	`name` VARCHAR(255) NOT NULL,
	`level` INT UNSIGNED NOT NULL,
	`vocation` SMALLINT UNSIGNED NOT NULL,
	`vocation_base` TINYINT UNSIGNED NOT NULL,
	`achieved_at` INT UNSIGNED NOT NULL,
	`beta` TINYINT(1) NOT NULL DEFAULT 0,
	`voided_at` INT UNSIGNED NOT NULL DEFAULT 0,
	`voided_by` INT NOT NULL DEFAULT 0,
	`void_reason` VARCHAR(255) NOT NULL DEFAULT '',
	PRIMARY KEY (`id`),
	UNIQUE KEY `subject_player` (`subject`, `player_id`),
	KEY `player` (`player_id`),
	KEY `kind` (`kind`, `voided_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_hof_kills` (
	`id` INT UNSIGNED NOT NULL,
	`race_id` INT UNSIGNED NOT NULL,
	`boss` VARCHAR(255) NOT NULL,
	`class` VARCHAR(8) NOT NULL,
	`killed_at` INT UNSIGNED NOT NULL,
	`beta` TINYINT(1) NOT NULL DEFAULT 0,
	`voided_at` INT UNSIGNED NOT NULL DEFAULT 0,
	`voided_by` INT NOT NULL DEFAULT 0,
	`void_reason` VARCHAR(255) NOT NULL DEFAULT '',
	PRIMARY KEY (`id`),
	KEY `race` (`race_id`, `voided_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- share: the member's part of the fight in percent (the reward chest's score: damage dealt, damage taken, healing)
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_hof_kill_members` (
	`kill_id` INT UNSIGNED NOT NULL,
	`player_id` INT NOT NULL,
	`name` VARCHAR(255) NOT NULL,
	`level` INT UNSIGNED NOT NULL,
	`vocation` SMALLINT UNSIGNED NOT NULL,
	`share` TINYINT UNSIGNED NOT NULL DEFAULT 0,
	PRIMARY KEY (`kill_id`, `player_id`),
	KEY `player` (`player_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- quest and hunting subjects with their titles, written at start-up for the website (one source for both)
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_hof_subjects` (
	`subject` VARCHAR(40) NOT NULL,
	`kind` VARCHAR(8) NOT NULL,
	`title` VARCHAR(64) NOT NULL,
	`position` SMALLINT UNSIGNED NOT NULL,
	PRIMARY KEY (`subject`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- every creature race of the Bestiary and Bosstiary (names, bestiary kills needed, boss class), for the website
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_monster_races` (
	`race_id` INT UNSIGNED NOT NULL,
	`name` VARCHAR(255) NOT NULL,
	`bestiary_class` VARCHAR(32) NOT NULL DEFAULT '',
	`to_kill` INT UNSIGNED NOT NULL DEFAULT 0,
	`stars` TINYINT UNSIGNED NOT NULL DEFAULT 0,
	`boss_class` VARCHAR(8) NOT NULL DEFAULT '',
	`reward_boss` TINYINT(1) NOT NULL DEFAULT 0,
	PRIMARY KEY (`race_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- version: bumped by the website when a GM voids or restores a record
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_hof_meta` (
	`id` TINYINT UNSIGNED NOT NULL,
	`version` INT UNSIGNED NOT NULL DEFAULT 0,
	PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])
db.query("INSERT IGNORE INTO `lunaris_hof_meta` (`id`, `version`) VALUES (1, 0)")

for _, quest in ipairs(HOF.quests) do
	quest.subject = "quest:" .. quest.key
	HOF.questByStorage[quest.storage] = quest
end

-- ------------------------------------------------------------------------------------------------------ helpers

function HOF.baseVocation(vocationId)
	local map = { [5] = 1, [6] = 2, [7] = 3, [8] = 4, [10] = 9 }
	return map[vocationId] or vocationId
end

function HOF.isBeta(time)
	return (time or os.time()) < HOF.settings.launch
end

--- The level marks crossed going from oldLevel to newLevel: { { level, perVocation } }.
function HOF.levelMarks(oldLevel, newLevel)
	local s, marks = HOF.settings, {}
	local last = s.levelMarks[#s.levelMarks]
	for level = oldLevel + 1, newLevel do
		local listed = level > last and (level - last) % s.levelStep == 0
		if not listed then
			for _, mark in ipairs(s.levelMarks) do
				if mark == level then
					listed = true
					break
				end
			end
		end
		if listed then
			marks[#marks + 1] = { level, level % s.vocationStep == 0 }
		end
	end
	return marks
end

--- The skill marks crossed (magic level or a fighting skill).
function HOF.skillMarks(skill, oldLevel, newLevel)
	local s, marks = HOF.settings, {}
	local list = skill == SKILL_MAGLEVEL and s.magicMarks or s.skillMarks
	local last = list[#list]
	for level = oldLevel + 1, newLevel do
		local listed = level > last and (level - last) % s.skillStep == 0
		if not listed then
			for _, mark in ipairs(list) do
				if mark == level then
					listed = true
					break
				end
			end
		end
		if listed then
			marks[#marks + 1] = level
		end
	end
	return marks
end

--- Staff or a test account: never counts. nil = not known yet (the login check is on its way): not counted either.
function HOF.eligible(player)
	local guid = player:getGuid()
	if HOF.allow[guid] then
		return true
	end
	if player:getGroup():getAccess() or player:getGroup():getId() >= 4 or player:getAccountType() >= 4 then
		return false
	end
	return HOF.excluded[guid] == false
end

--- Looks up the account at login (one small query off the game thread): a test account's e-mail starts with "@".
function HOF.onLogin(player)
	local guid, accountId = player:getGuid(), player:getAccountId()
	if player:getGroup():getAccess() or player:getAccountType() >= 4 then
		HOF.excluded[guid] = true
		return
	end
	db.asyncStoreQuery(string.format("SELECT `type`, `email` FROM `accounts` WHERE `id` = %d", accountId), function(resultId)
		local excluded = true
		if resultId then
			excluded = Result.getNumber(resultId, "type") >= 4 or Result.getString(resultId, "email"):sub(1, 1) == "@"
			Result.free(resultId)
		end
		HOF.excluded[guid] = excluded
	end)
end

function HOF.onLogout(player)
	if HOF.eligible(player) then
		HOF.checkBestiary(player)
	end
	local guid = player:getGuid()
	HOF.excluded[guid] = nil
	HOF.bestiaryDone[guid] = nil
end

-- ------------------------------------------------------------------------------------------------------ loading

local function recount()
	local counts = {}
	for subject, playerId in pairs(HOF.firsts) do
		counts[playerId] = (counts[playerId] or 0) + 1
	end
	for key, playerId in pairs(HOF.vocationFirsts) do
		-- the overall first of a level mark is also its vocation's first: counted once
		local subject = key:match("^(.-)/%d+$")
		if HOF.firsts[subject] ~= playerId then
			counts[playerId] = (counts[playerId] or 0) + 1
		end
	end
	for _, team in pairs(HOF.bossTeams) do
		for playerId in pairs(team) do
			counts[playerId] = (counts[playerId] or 0) + 1
		end
	end
	HOF.counts = counts
end

--- Loads the firsts from the database (start-up, and when the website says a GM changed something).
function HOF.load()
	local firsts, vocationFirsts, bossKills, bossTeams = {}, {}, {}, {}
	local resultId = db.storeQuery("SELECT m.`subject`, m.`player_id` FROM `lunaris_hof_marks` m JOIN (SELECT `subject`, MIN(`id`) AS `id` FROM `lunaris_hof_marks` WHERE `voided_at` = 0 GROUP BY `subject`) f ON f.`id` = m.`id`")
	if resultId then
		repeat
			firsts[Result.getString(resultId, "subject")] = Result.getNumber(resultId, "player_id")
		until not Result.next(resultId)
		Result.free(resultId)
	end
	resultId = db.storeQuery("SELECT m.`subject`, m.`vocation_base`, m.`player_id` FROM `lunaris_hof_marks` m JOIN (SELECT MIN(`id`) AS `id` FROM `lunaris_hof_marks` WHERE `voided_at` = 0 AND `kind` = 'level' GROUP BY `subject`, `vocation_base`) f ON f.`id` = m.`id`")
	if resultId then
		repeat
			vocationFirsts[Result.getString(resultId, "subject") .. "/" .. Result.getNumber(resultId, "vocation_base")] = Result.getNumber(resultId, "player_id")
		until not Result.next(resultId)
		Result.free(resultId)
	end
	resultId = db.storeQuery("SELECT f.`race_id`, f.`n`, m.`player_id` FROM (SELECT `race_id`, COUNT(*) AS `n`, MIN(`id`) AS `first` FROM `lunaris_hof_kills` WHERE `voided_at` = 0 GROUP BY `race_id`) f LEFT JOIN `lunaris_hof_kill_members` m ON m.`kill_id` = f.`first`")
	if resultId then
		repeat
			local race = Result.getNumber(resultId, "race_id")
			bossKills[race] = Result.getNumber(resultId, "n")
			bossTeams[race] = bossTeams[race] or {}
			local playerId = Result.getNumber(resultId, "player_id")
			if playerId > 0 then
				bossTeams[race][playerId] = true
			end
		until not Result.next(resultId)
		Result.free(resultId)
	end
	resultId = db.storeQuery("SELECT COALESCE(MAX(`id`), 0) AS `id` FROM `lunaris_hof_kills`")
	if resultId then
		-- never back (2026-10-06, the Astra 03 chat's scan): a reload right after a kill can run before that kill's
		-- asynchronous INSERT landed, and MAX would hand its id out again
		HOF.nextKillId = math.max(HOF.nextKillId, Result.getNumber(resultId, "id") + 1)
		Result.free(resultId)
	end
	HOF.firsts, HOF.vocationFirsts, HOF.bossKills, HOF.bossTeams = firsts, vocationFirsts, bossKills, bossTeams
	recount()
end

--- Once a minute: reload when the website changed something (a void or an undo).
function HOF.poll()
	db.asyncStoreQuery("SELECT `version` FROM `lunaris_hof_meta` WHERE `id` = 1", function(resultId)
		if not resultId then
			return
		end
		local version = Result.getNumber(resultId, "version")
		Result.free(resultId)
		if version ~= HOF.version then
			HOF.version = version
			HOF.load()
		end
	end)
end

--- Start-up: the boss and bestiary lists from the monster types, the subjects for the website, the firsts.
function HOF.onStartup()
	local started = os.clock()
	local races, rows = {}, {}
	for name, mType in pairs(Game.getMonsterTypes()) do
		local race = mType:raceId()
		if race and race > 0 then
			local bossClass = mType:bossRace() or ""
			local bestiaryClass = mType:Bestiaryclass() or ""
			if bossClass ~= "" or bestiaryClass ~= "" then
				local entry = races[race]
				local display = mType:name()
				-- several monster types can share a race (a boss's forms): the shortest name is the entry's name
				if not entry or #display < #entry.name or (#display == #entry.name and display < entry.name) then
					races[race] = {
						name = display,
						bossClass = bossClass ~= "" and bossClass or (entry and entry.bossClass or ""),
						bestiaryClass = bestiaryClass ~= "" and bestiaryClass or (entry and entry.bestiaryClass or ""),
						toKill = mType:BestiarytoKill() or 0,
						stars = mType:BestiaryStars() or 0,
						reward = mType:isRewardBoss() or (entry and entry.reward) or false,
					}
				elseif bossClass ~= "" and entry.bossClass == "" then
					entry.bossClass = bossClass
				end
				if bossClass ~= "" and not mType:isRewardBoss() then
					HOF.bossByName[mType:name()] = race
				end
			end
		end
	end
	HOF.bosses, HOF.bestiaryRaces = {}, {}
	for race, entry in pairs(races) do
		if entry.bossClass ~= "" then
			HOF.bosses[race] = { name = entry.name, class = entry.bossClass, reward = entry.reward }
		end
		if entry.bestiaryClass ~= "" and entry.bossClass == "" and entry.toKill > 0 then
			HOF.bestiaryRaces[#HOF.bestiaryRaces + 1] = { race = race, toKill = entry.toKill }
		end
		rows[#rows + 1] = string.format("(%d, %s, %s, %d, %d, %s, %d)", race, db.escapeString(entry.name), db.escapeString(entry.bestiaryClass), entry.toKill, entry.stars, db.escapeString(entry.bossClass), entry.reward and 1 or 0)
	end
	table.sort(HOF.bestiaryRaces, function(a, b)
		return a.race < b.race
	end)
	db.query("DELETE FROM `lunaris_monster_races`")
	for i = 1, #rows, 200 do
		db.query("INSERT INTO `lunaris_monster_races` (`race_id`, `name`, `bestiary_class`, `to_kill`, `stars`, `boss_class`, `reward_boss`) VALUES " .. table.concat(rows, ", ", i, math.min(i + 199, #rows)))
	end

	local subjects = {}
	for i, quest in ipairs(HOF.quests) do
		subjects[#subjects + 1] = string.format("(%s, 'quest', %s, %d)", db.escapeString(quest.subject), db.escapeString(quest.title), i)
	end
	subjects[#subjects + 1] = "('hunt:elite-hunter', 'hunt', 'Elite Hunter', 1)"
	for i, mark in ipairs(HOF.settings.bestiaryMarks) do
		subjects[#subjects + 1] = string.format("('bestiary:%d', 'hunt', '%d bestiary entries', %d)", mark, mark, i + 1)
	end
	subjects[#subjects + 1] = string.format("('bestiary:all', 'hunt', 'The whole bestiary', %d)", #HOF.settings.bestiaryMarks + 2)
	-- Moon Hunts' top ranks (data/libs/systems/moon_hunts.lua records them when reached)
	local position = #HOF.settings.bestiaryMarks + 2
	for _, rank in ipairs(MoonHunts and MoonHunts.ranks or {}) do
		if rank.key then
			position = position + 1
			subjects[#subjects + 1] = string.format("('hunt:moon-%s', 'hunt', %s, %d)", rank.key, db.escapeString("Moon Hunts: " .. rank.name), position)
		end
	end
	-- LunarisOT: the Phase Regalia's firsts (data/libs/systems/phase_regalia.lua records them when reached)
	for _, entry in ipairs(PhaseRegalia and PhaseRegalia.hallOfFameSubjects and PhaseRegalia.hallOfFameSubjects() or {}) do
		position = position + 1
		subjects[#subjects + 1] = string.format("(%s, 'hunt', %s, %d)", db.escapeString(entry.subject), db.escapeString(entry.title), position)
	end
	db.query("DELETE FROM `lunaris_hof_subjects`")
	db.query("INSERT INTO `lunaris_hof_subjects` (`subject`, `kind`, `title`, `position`) VALUES " .. table.concat(subjects, ", "))

	HOF.load()
	local resultId = db.storeQuery("SELECT `version` FROM `lunaris_hof_meta` WHERE `id` = 1")
	if resultId then
		HOF.version = Result.getNumber(resultId, "version")
		Result.free(resultId)
	end
	local bosses = 0
	for _ in pairs(HOF.bosses) do
		bosses = bosses + 1
	end
	logger.info("[HallOfFame] {} bosses, {} bestiary entries, {} firsts loaded in {} ms", bosses, #HOF.bestiaryRaces, (function()
		local n = 0
		for _, count in pairs(HOF.counts) do
			n = n + count
		end
		return n
	end)(), math.floor((os.clock() - started) * 1000))
end

-- ------------------------------------------------------------------------------------------------------ telling

--- The line for everyone ("Hall of Fame: X is the first to ...") and the achievers' own line on screen.
function HOF.announce(text, achievers, time)
	local suffix = HOF.isBeta(time) and " (beta)" or ""
	local everyone = "Hall of Fame: " .. text .. suffix
	for _, player in ipairs(Game.getPlayers()) do
		if achievers[player:getGuid()] then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You made the Hall of Fame! " .. text .. suffix)
			player:getPosition():sendMagicEffect(CONST_ME_FIREWORK_YELLOW)
		else
			player:sendTextMessage(MESSAGE_STATUS, everyone)
		end
	end
	logger.info("[HallOfFame] {}", everyone)
end

function HOF.lookText(player, lookDistance)
	local count = HOF.counts[player:getGuid()] or 0
	if count == 0 then
		return nil
	end
	local subject = lookDistance == -1 and "You hold" or (player:getSex() == PLAYERSEX_FEMALE and "She holds" or "He holds")
	return count == 1 and string.format("%s a Hall of Fame first.", subject) or string.format("%s %d Hall of Fame firsts.", subject, count)
end

-- ------------------------------------------------------------------------------------------------------ recording

--- Has this character a record of `subject` already (a voided one too)? Only asked on the rare "nobody yet" path.
local function hasRecord(subject, playerId)
	local resultId = db.storeQuery(string.format("SELECT 1 FROM `lunaris_hof_marks` WHERE `subject` = %s AND `player_id` = %d", db.escapeString(subject), playerId))
	if resultId then
		Result.free(resultId)
		return true
	end
	return false
end

--- Records that `player` reached `subject` (once per character) and tells everyone when it is a first.
--- perVocation: also a first of the player's vocation (level marks). Returns "first", "vocation" or nil.
function HOF.reach(player, subject, kind, text, perVocation, vocationText)
	if not HOF.eligible(player) then
		return nil
	end
	local guid, now = player:getGuid(), os.time()
	local vocation = player:getVocation():getId()
	local base = HOF.baseVocation(vocation)
	local vocationKey = subject .. "/" .. base
	local isFirst = HOF.firsts[subject] == nil
	local isVocationFirst = perVocation and HOF.VOCATIONS[base] ~= nil and HOF.vocationFirsts[vocationKey] == nil
	if (isFirst or isVocationFirst) and hasRecord(subject, guid) then
		-- reached before (a GM voided it, or the level was lost and gained again): no new first
		isFirst, isVocationFirst = false, false
	end
	-- written at once (2026-10-06, lesson L01): an asynchronous INSERT can land after the next HOF.load, which would then
	-- count this first as not there and hand it out again
	db.query(string.format("INSERT IGNORE INTO `lunaris_hof_marks` (`subject`, `kind`, `player_id`, `name`, `level`, `vocation`, `vocation_base`, `achieved_at`, `beta`) VALUES (%s, %s, %d, %s, %d, %d, %d, %d, %d)",
		db.escapeString(subject), db.escapeString(kind), guid, db.escapeString(player:getName()), player:getLevel(), vocation, base, now, HOF.isBeta(now) and 1 or 0))
	local achievers = { [guid] = true }
	if isFirst then
		HOF.firsts[subject] = guid
		if perVocation and HOF.VOCATIONS[base] then
			HOF.vocationFirsts[vocationKey] = HOF.vocationFirsts[vocationKey] or guid
		end
		HOF.counts[guid] = (HOF.counts[guid] or 0) + 1
		HOF.announce(string.format("%s is the first to %s!", player:getName(), text), achievers, now)
		return "first"
	elseif isVocationFirst then
		HOF.vocationFirsts[vocationKey] = guid
		HOF.counts[guid] = (HOF.counts[guid] or 0) + 1
		HOF.announce(string.format("%s is the first %s to %s!", player:getName(), HOF.VOCATIONS[base], vocationText or text), achievers, now)
		return "vocation"
	end
	return nil
end

function HOF.onAdvance(player, skill, oldLevel, newLevel)
	if newLevel <= oldLevel then
		return
	end
	if skill == SKILL_LEVEL then
		for _, mark in ipairs(HOF.levelMarks(oldLevel, newLevel)) do
			HOF.reach(player, "level:" .. mark[1], "level", "reach level " .. mark[1], mark[2])
		end
		return
	end
	local info = HOF.SKILLS[skill]
	if info then
		for _, mark in ipairs(HOF.skillMarks(skill, oldLevel, newLevel)) do
			HOF.reach(player, info.key .. ":" .. mark, "skill", string.format("reach %s %d", info.name, mark))
		end
	end
end

--- A quest's last step or the Elite Hunter rank (the storage-update callback; one table lookup per update).
function HOF.onStorageUpdate(player, key, value, oldValue)
	local quest = HOF.questByStorage[key]
	if quest then
		if value >= quest.value and (oldValue or -1) < quest.value then
			HOF.reach(player, quest.subject, "quest", quest.done)
		end
		return
	end
	if key == HOF.eliteHunter.storage and value >= HOF.eliteHunter.value and (oldValue or -1) < HOF.eliteHunter.value then
		HOF.reach(player, "hunt:elite-hunter", "hunt", "become an Elite Hunter")
	end
end

--- Bestiary entries completed (Canary keeps the kills in storages without a Lua event, so this counts them).
function HOF.bestiaryCount(player)
	local done, key = 0, HOF.BESTIARY_STORAGE
	for _, entry in ipairs(HOF.bestiaryRaces) do
		if player:getStorageValue(key + entry.race) >= entry.toKill then
			done = done + 1
		end
	end
	return done
end

function HOF.checkBestiary(player)
	local total = #HOF.bestiaryRaces
	if total == 0 then
		return
	end
	local guid = player:getGuid()
	local done = HOF.bestiaryCount(player)
	local before = HOF.bestiaryDone[guid] or -1
	HOF.bestiaryDone[guid] = done
	if done <= before then
		return
	end
	for _, mark in ipairs(HOF.settings.bestiaryMarks) do
		if done >= mark and before < mark then
			HOF.reach(player, "bestiary:" .. mark, "hunt", string.format("complete %d bestiary entries", mark))
		end
	end
	if done >= total and before < total then
		HOF.reach(player, "bestiary:all", "hunt", "complete the whole bestiary")
	end
end

--- The bestiary sweep: every call checks the next slice of the players online, so each is checked every
--- bestiarySweepSeconds. Returns how many were checked.
local sweepCursor = 0
function HOF.sweep(intervalSeconds)
	local players = Game.getPlayers()
	local count = #players
	if count == 0 or #HOF.bestiaryRaces == 0 then
		return 0
	end
	local slice = math.ceil(count * intervalSeconds / HOF.settings.bestiarySweepSeconds)
	local checked = 0
	for _ = 1, math.min(slice, count) do
		sweepCursor = sweepCursor % count + 1
		local player = players[sweepCursor]
		if player and HOF.eligible(player) then
			HOF.checkBestiary(player)
			checked = checked + 1
		end
	end
	return checked
end

--- A boss died. members: { { player = Player|nil, guid = n, score = 0..1 } }; the team is who took part.
function HOF.bossKill(race, members, time)
	local boss = HOF.bosses[race]
	if not boss or (HOF.bossKills[race] or 0) >= HOF.settings.bossPlaces then
		return nil
	end
	time = time or os.time()
	-- who counts: not staff, not test accounts; offline members are read from the database
	local team, total = {}, 0
	for _, member in ipairs(members) do
		local player = member.player
		local name, level, vocation
		if player then
			if HOF.eligible(player) then
				name, level, vocation = player:getName(), player:getLevel(), player:getVocation():getId()
			end
		else
			local resultId = db.storeQuery(string.format("SELECT p.`name`, p.`level`, p.`vocation`, p.`group_id`, a.`type`, a.`email` FROM `players` p JOIN `accounts` a ON a.`id` = p.`account_id` WHERE p.`id` = %d", member.guid))
			if resultId then
				local staff = Result.getNumber(resultId, "group_id") >= 4 or Result.getNumber(resultId, "type") >= 4 or Result.getString(resultId, "email"):sub(1, 1) == "@"
				if not staff or HOF.allow[member.guid] then
					name, level, vocation = Result.getString(resultId, "name"), Result.getNumber(resultId, "level"), Result.getNumber(resultId, "vocation")
				end
				Result.free(resultId)
			end
		end
		if name then
			team[#team + 1] = { guid = member.guid, name = name, level = level, vocation = vocation, score = member.score or 0 }
			total = total + (member.score or 0)
		end
	end
	if #team == 0 then
		return nil
	end
	table.sort(team, function(a, b)
		return a.score > b.score
	end)
	local killId = HOF.nextKillId
	HOF.nextKillId = killId + 1
	local first = (HOF.bossKills[race] or 0) == 0
	HOF.bossKills[race] = (HOF.bossKills[race] or 0) + 1
	-- written at once, the kill and its team together (2026-10-06, lesson L01): HOF.load reads both back, and an
	-- asynchronous INSERT still on its way would make the next kill "the first" again
	db.query(string.format("INSERT INTO `lunaris_hof_kills` (`id`, `race_id`, `boss`, `class`, `killed_at`, `beta`) VALUES (%d, %d, %s, %s, %d, %d)", killId, race, db.escapeString(boss.name), db.escapeString(boss.class), time, HOF.isBeta(time) and 1 or 0))
	local rows, achievers = {}, {}
	for _, m in ipairs(team) do
		local share = total > 0 and math.floor(m.score * 100 / total + 0.5) or math.floor(100 / #team)
		rows[#rows + 1] = string.format("(%d, %d, %s, %d, %d, %d)", killId, m.guid, db.escapeString(m.name), m.level, m.vocation, share)
		achievers[m.guid] = true
	end
	db.query("INSERT INTO `lunaris_hof_kill_members` (`kill_id`, `player_id`, `name`, `level`, `vocation`, `share`) VALUES " .. table.concat(rows, ", "))
	if first then
		HOF.bossTeams[race] = achievers
		for guid in pairs(achievers) do
			HOF.counts[guid] = (HOF.counts[guid] or 0) + 1
		end
		local who = #team == 1 and team[1].name or string.format("%s's team of %d", team[1].name, #team)
		HOF.announce(string.format("%s is the first to defeat %s!", who, boss.name), achievers, time)
	end
	return killId, first
end

--- Called by reward_chest.lua with its participant list (score ~= 0 = took part and gets loot).
function HOF.onBossKill(creature, scores)
	local mType = creature:getType()
	local race = mType and mType:raceId() or 0
	if not HOF.bosses[race] then
		return
	end
	local members = {}
	for _, con in ipairs(scores) do
		if con.score and con.score ~= 0 then
			members[#members + 1] = { player = con.player, guid = con.guid, score = con.score }
		end
	end
	HOF.bossKill(race, members)
end

--- Bosses without a reward chest (the post-loot callback): everyone who damaged it.
function HOF.onBossLoot(monster)
	local race = HOF.bossByName[monster:getName()]
	if not race or (HOF.bossKills[race] or 0) >= HOF.settings.bossPlaces then
		return
	end
	local members, damageMap = {}, monster:getDamageMap()
	for creatureId, info in pairs(damageMap or {}) do
		local player = Player(creatureId)
		if player then
			members[#members + 1] = { player = player, guid = player:getGuid(), score = info.total or 0 }
		end
	end
	HOF.bossKill(race, members)
end
