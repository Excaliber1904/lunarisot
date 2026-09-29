-- Raid names are those of the Lua raids (Raid.registry): scripts/raids/* and the raids.xml raids of
-- scripts/raids/legacy.lua. (The names used here did not exist, so only "Orc Backpack" ever started; "Titanica" and
-- "Halloween Hare" have no raid at all and were removed.)
-- TibiaOT: the timetable is a global list with player-facing names (title, place) so !events and the website's Events
-- page show it too; the website reads it from the table lunaris_raid_schedule, rewritten at every start. Times are
-- server time (US Eastern).
RaidSchedule = {
	{ day = "Tuesday", time = "16:00", raid = "tiquanda.midnight-panther", title = "Midnight Panther", place = "Tiquanda" },
	{ day = "Wednesday", time = "12:00", raid = "farmine.draptor", title = "Draptors", place = "Zao (Farmine)" },
	{ day = "Thursday", time = "19:00", raid = "undead-cavebear", title = "Undead Cavebears", place = "Lich Hell" },
	{ day = "Saturday", time = "20:00", raid = "farmine.draptor", title = "Draptors", place = "Zao (Farmine)" },
	{ day = "Sunday", time = "13:00", raid = "Orc Backpack", title = "Orc Backpack", place = "Venore" },
	{ day = "Sunday", time = "15:00", raid = "tiquanda.midnight-panther", title = "Midnight Panther", place = "Tiquanda" },
}

local DAY_ORDER = { Monday = 1, Tuesday = 2, Wednesday = 3, Thursday = 4, Friday = 5, Saturday = 6, Sunday = 7 }

-- the timetable in week order (Monday first)
function RaidSchedule.sorted()
	local list = {}
	for _, entry in ipairs(RaidSchedule) do
		list[#list + 1] = entry
	end
	table.sort(list, function(a, b)
		local da, db = DAY_ORDER[a.day] or 8, DAY_ORDER[b.day] or 8
		return da < db or (da == db and a.time < b.time)
	end)
	return list
end

local started = {}

local spawnRaidsEvent = GlobalEvent("SpawnRaidsEvent")

function spawnRaidsEvent.onThink(interval, lastExecution, thinkInterval)
	local today, now = os.date("%A"), getRealTime()
	for _, entry in ipairs(RaidSchedule) do
		local key = os.date("%Y%m%d") .. "|" .. entry.time .. "|" .. entry.raid
		if entry.day == today and entry.time == now and not started[key] then
			started[key] = true
			local raid = Raid.registry[entry.raid]
			if raid then
				raid:tryStart(true)
			else
				logger.error("[SpawnRaidsEvent] no raid named {}", entry.raid)
			end
		end
	end
	return true
end

spawnRaidsEvent:interval(60000)
spawnRaidsEvent:register()

-- the website's copy of the timetable (Events page)
local exportRaidSchedule = GlobalEvent("TibiaOTExportRaidSchedule")

function exportRaidSchedule.onStartup()
	db.query("CREATE TABLE IF NOT EXISTS `lunaris_raid_schedule` (`position` INT NOT NULL PRIMARY KEY, `day` VARCHAR(10) NOT NULL, `time` CHAR(5) NOT NULL, `title` VARCHAR(60) NOT NULL, `place` VARCHAR(60) NOT NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4")
	db.query("DELETE FROM `lunaris_raid_schedule`")
	for position, entry in ipairs(RaidSchedule.sorted()) do
		db.query(string.format("INSERT INTO `lunaris_raid_schedule` (`position`, `day`, `time`, `title`, `place`) VALUES (%d, %s, %s, %s, %s)", position, db.escapeString(entry.day), db.escapeString(entry.time), db.escapeString(entry.title), db.escapeString(entry.place)))
	end
	return true
end

exportRaidSchedule:register()
