-- Engine chat J (2026-10-05): shared steps of the Cyclopedia title tests j03_titles_a..e (`j03-cyclopedia-titles`,
-- LAUNCH-PLAN Quests finding (36)). Bot Tester 1's Bestiary and Bosstiary kill counts (storages 61305000 + race id) are
-- set, its client logs out and in again (titles are checked at login), the titles are read from its key-value store
-- (titles.unlocked.<name>). Its kill counts and titles are recorded first and put back at the end.
J03T = J03T or {}

J03T.KILLS = 61305000 -- Canary's STORAGEVALUE_BESTIARYKILLCOUNT
J03T.MASTERY = { [0] = 300, [1] = 60, [2] = 5 } -- Bane, Archfoe, Nemesis: the third level (research: PATCHES j03)
J03T.CLASS_TITLES = {
	[BESTY_RACE_AMPHIBIC] = "Coldblooded", [BESTY_RACE_AQUATIC] = "Sea Bane", [BESTY_RACE_BIRD] = "Death from Below",
	[BESTY_RACE_CONSTRUCT] = "Handyman", [BESTY_RACE_DEMON] = "Demonator", [BESTY_RACE_DRAGON] = "Dragonslayer",
	[BESTY_RACE_ELEMENTAL] = "Elementalist", [BESTY_RACE_EXTRA_DIMENSIONAL] = "Interdimensional Destroyer",
	[BESTY_RACE_FEY] = "Fey Swatter", [BESTY_RACE_GIANT] = "Tumbler", [BESTY_RACE_HUMAN] = "Manhunter",
	[BESTY_RACE_HUMANOID] = "Bipedantic", [BESTY_RACE_LYCANTHROPE] = "Blood Moon Hunter", [BESTY_RACE_MAGICAL] = "Master of Illusion",
	[BESTY_RACE_MAMMAL] = "Huntsman", [BESTY_RACE_PLANT] = "Weedkiller", [BESTY_RACE_REPTILE] = "Snake Charmer",
	[BESTY_RACE_SLIME] = "Ooze Blues", [BESTY_RACE_UNDEAD] = "Ghosthunter", [BESTY_RACE_VERMIN] = "Exterminator",
	[21] = "Ink Eraser",
}
J03T.BOSS_TITLES = { "Boss Hunter", "Boss Veteran", "Boss Slayer", "Boss Destroyer", "Boss Smiter", "Boss Eraser", "Boss Devastator", "Boss Obliterator", "Boss Annihilator", "Boss Executioner", "Executioner" }

-- the Bestiary (race id -> { class, toKill }) and the Bosstiary (race id -> rarity), one per race id, from the monster
-- types the engine loaded (a class: Bestiaryrace() > 0; a Bosstiary boss: bossRace() names its rarity)
function J03T.catalog()
	local entries, bosses = {}, {}
	for _, mType in pairs(Game.getMonsterTypes()) do
		local raceId = mType:raceId()
		if raceId and raceId > 0 then
			local class = mType:Bestiaryrace()
			if class and class > 0 and not entries[raceId] then
				entries[raceId] = { class = class, toKill = mType:BestiarytoKill() }
			end
			if mType:bossRace() and not bosses[raceId] then
				bosses[raceId] = mType:bossRaceId()
			end
		end
	end
	return entries, bosses
end

-- sorted race ids of a set, filtered
function J03T.ids(set, keep)
	local list = {}
	for raceId, value in pairs(set) do
		if not keep or keep(value) then
			table.insert(list, raceId)
		end
	end
	table.sort(list)
	return list
end

function J03T.unlocked(bot)
	local kv, out = bot:kv():scoped("titles"):scoped("unlocked"), {}
	for _, name in ipairs(kv:keys() or {}) do
		out[name] = kv:get(name)
	end
	return out
end

function J03T.has(bot, name)
	return bot:kv():scoped("titles"):scoped("unlocked"):get(name) ~= nil
end

-- records the bot's kill counts of every entry and boss and its titles (once per server run)
function J03T.record(bot)
	local entries, bosses = J03T.catalog()
	local kills = {}
	for raceId in pairs(entries) do
		kills[raceId] = bot:getStorageValue(J03T.KILLS + raceId)
	end
	for raceId in pairs(bosses) do
		kills[raceId] = bot:getStorageValue(J03T.KILLS + raceId)
	end
	J03T.orig = { kills = kills, titles = J03T.unlocked(bot), current = bot:kv():scoped("titles"):get("current-title") }
end

-- sets every entry's and boss's kill count: entryKills(raceId, entry) and bossKills(raceId, rarity) return the count
function J03T.apply(bot, entryKills, bossKills)
	local entries, bosses = J03T.catalog()
	for raceId, entry in pairs(entries) do
		bot:setStorageValue(J03T.KILLS + raceId, entryKills(raceId, entry))
	end
	for raceId, rarity in pairs(bosses) do
		bot:setStorageValue(J03T.KILLS + raceId, bossKills(raceId, rarity))
	end
end

-- puts the kill counts and titles back as recorded
function J03T.restore(t, bot)
	local orig = J03T.orig
	if not orig then
		return t.check(false, "the original state was recorded (run j03_titles_a first)")
	end
	for raceId, value in pairs(orig.kills) do
		bot:setStorageValue(J03T.KILLS + raceId, value)
	end
	local kv = bot:kv():scoped("titles"):scoped("unlocked")
	local now = J03T.unlocked(bot)
	for name in pairs(now) do
		if orig.titles[name] == nil then
			kv:remove(name)
		end
	end
	-- (only a title that changed is written again: a Lua number is stored as a double, the engine's as an integer)
	for name, at in pairs(orig.titles) do
		if now[name] ~= at then
			kv:set(name, at)
		end
	end
	local titles = bot:kv():scoped("titles")
	if titles:get("current-title") ~= orig.current then
		if orig.current then
			titles:set("current-title", orig.current)
		else
			titles:remove("current-title")
		end
	end
	t.log("kill counts and titles put back (the bot's logout saves them)")
end
