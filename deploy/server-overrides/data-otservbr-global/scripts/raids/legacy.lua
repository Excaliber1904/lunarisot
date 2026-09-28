-- TibiaOT: the raids of raids/*.xml, run by the Lua raid system.
-- Canary's own XML raid loop (raids.cpp) computes the start chance wrongly: it overflows to 100% for every raid, so
-- the raids started one after the other in list order and the ones at the end (all the world bosses: Orshabaal,
-- Ghazbaran, Morgaroth, Gaz'haragoth, Omrafir, ...) never came before the daily restart. raids.xml no longer lists
-- them; this file reads the same raid files and keeps the old rules as they were meant:
-- - each minute a raid starts with chance 1/interval2 (interval2 in minutes);
-- - only one of these raids at a time, and the next one no earlier than its margin (minutes) after the last ended;
-- - each raid at most once a day.
-- Start one by hand with /raid <name>.

local raids = {
	-- Ab'Dendriel
	{ name = "Badger", file = "abdendriel/badger.xml", interval2 = 500, margin = 60 },
	{ name = "WarWolf", file = "abdendriel/warwolf.xml", interval2 = 500, margin = 30 },
	{ name = "WaspBear", file = "abdendriel/wasp_bear.xml", interval2 = 500, margin = 40 },
	{ name = "Dragons", file = "abdendriel/dragons.xml", interval2 = 500, margin = 80 },
	-- Ankrahmun
	{ name = "Bonebeast", file = "ankrahmun/bone_beast.xml", interval2 = 500, margin = 70 },
	{ name = "Cobra", file = "ankrahmun/cobra.xml", interval2 = 500, margin = 70 },
	{ name = "Gargoyle", file = "ankrahmun/gargoyle.xml", interval2 = 500, margin = 70 },
	{ name = "Nomad", file = "ankrahmun/nomad.xml", interval2 = 500, margin = 70 },
	{ name = "Scarab", file = "ankrahmun/scarab.xml", interval2 = 500, margin = 60 },
	{ name = "Terramite", file = "ankrahmun/terramite.xml", interval2 = 500, margin = 70 },
	-- Carlin
	{ name = "OrcWoods", file = "carlin/orc.xml", interval2 = 500, margin = 80 },
	-- Chayenne
	{ name = "Chayenne", file = "chayenne/chayenne.xml", interval2 = 1440, margin = 170 },
	-- Darashia
	{ name = "Lions", file = "darashia/lions.xml", interval2 = 500, margin = 70 },
	{ name = "Minos", file = "darashia/minotaurs.xml", interval2 = 500, margin = 100 },
	{ name = "Necropharus", file = "darashia/necropharus.xml", interval2 = 1440, margin = 110 },
	{ name = "Pirates", file = "darashia/pirates.xml", interval2 = 500, margin = 90 },
	{ name = "Priestesses", file = "darashia/priestesses.xml", interval2 = 500, margin = 70 },
	{ name = "Undead Darashia", file = "darashia/undead_darashia.xml", interval2 = 500, margin = 70 },
	-- Edron
	{ name = "Feroxa", file = "edron/feroxa.xml", interval2 = 430, margin = 81 },
	{ name = "GoEdron", file = "edron/goblins.xml", interval2 = 500, margin = 90 },
	{ name = "Mad Mage", file = "edron/mad_mage.xml", interval2 = 360, margin = 30 },
	{ name = "Orcss", file = "edron/orc.xml", interval2 = 500, margin = 100 },
	{ name = "Orshabaal", file = "edron/orshabaal.xml", interval2 = 1440, margin = 100 },
	{ name = "Warlock", file = "edron/warlock.xml", interval2 = 500, margin = 100 },
	-- Farmine
	{ name = "Beetles", file = "farmine/beetles.xml", interval2 = 500, margin = 70 },
	{ name = "Gnarlhounds", file = "farmine/gnarlhounds.xml", interval2 = 500, margin = 20 },
	{ name = "Zevelon Duskbringer", file = "farmine/zevelon_duskbringer.xml", interval2 = 1440, margin = 90 },
	{ name = "Zulazza the Corruptor", file = "farmine/zulazza_the_corruptor.xml", interval2 = 1440, margin = 60 },
	-- Kazordoon
	{ name = "GoFemor", file = "kazordoon/goblins.xml", interval2 = 500, margin = 70 },
	{ name = "Horned Fox", file = "kazordoon/horned.xml", interval2 = 1440, margin = 180 },
	-- Liberty Bay
	{ name = "Morgaroth", file = "liberty_bay/morgaroth.xml", interval2 = 1440, margin = 90 },
	{ name = "Quaras", file = "liberty_bay/quaras.xml", interval2 = 500, margin = 50 },
	{ name = "Tigers", file = "liberty_bay/tigers.xml", interval2 = 500, margin = 100 },
	{ name = "Tortoise", file = "liberty_bay/tortoises.xml", interval2 = 500, margin = 80 },
	-- Port Hope
	{ name = "Kongras", file = "port_hope/kongras.xml", interval2 = 500, margin = 60 },
	{ name = "Lizards", file = "port_hope/lizards.xml", interval2 = 500, margin = 95 },
	{ name = "Sspawn", file = "port_hope/serpent_spawn.xml", interval2 = 500, margin = 60 },
	{ name = "Terror", file = "port_hope/terrorbirds.xml", interval2 = 500, margin = 100 },
	-- Rookgaard
	{ name = "Munster", file = "rookgaard/munster.xml", interval2 = 500, margin = 40 },
	{ name = "Rats", file = "rookgaard/rats.xml", interval2 = 500, margin = 70 },
	{ name = "Rottie The Rotworm katana", file = "rookgaard/rottie1.xml", interval2 = 500, margin = 70 },
	{ name = "Rottie The Rotworm spidercave", file = "rookgaard/rottie2.xml", interval2 = 300, margin = 70 },
	{ name = "Apprentice Sheng", file = "rookgaard/sheng.xml", interval2 = 500, margin = 70 },
	{ name = "Teleskor", file = "rookgaard/teleskor.xml", interval2 = 500, margin = 50 },
	-- Roshamuul
	{ name = "Gaz", file = "roshamuul/gaz_haragoth.xml", interval2 = 1440, margin = 160 },
	{ name = "Omrafir", file = "roshamuul/omrafir.xml", interval2 = 1440, margin = 80 },
	-- Svargrond
	{ name = "BarbaBitter", file = "svargrond/barba_bittermor.xml", interval2 = 500, margin = 40 },
	{ name = "BarbaSvar", file = "svargrond/barba_svar.xml", interval2 = 500, margin = 80 },
	{ name = "Barbarian", file = "svargrond/barbarian.xml", interval2 = 500, margin = 70 },
	{ name = "Ghazbaran", file = "svargrond/ghazbaran.xml", interval2 = 1440, margin = 100 },
	{ name = "IceGolems", file = "svargrond/ice_golems.xml", interval2 = 500, margin = 70 },
	{ name = "Ocyakao", file = "svargrond/ocyakao.xml", interval2 = 1440, margin = 50 },
	{ name = "Zushuka", file = "svargrond/zushuka.xml", interval2 = 6000, margin = 60 },
	-- Thais
	{ name = "Cyclops", file = "thais/cyclops.xml", interval2 = 500, margin = 30 },
	{ name = "OrcsThais", file = "thais/orcs.xml", interval2 = 500, margin = 70 },
	-- Venore
	{ name = "Dharalion", file = "venore/dharalion.xml", interval2 = 500, margin = 70 },
	{ name = "Elves", file = "venore/elves.xml", interval2 = 500, margin = 80 },
	{ name = "Fernfang", file = "venore/fernfang.xml", interval2 = 1440, margin = 80 },
	{ name = "Hunters", file = "venore/hunter.xml", interval2 = 500, margin = 65 },
	{ name = "Orc Backpack", file = "venore/orc_backpack.xml", interval2 = 300, margin = 110 },
	{ name = "Undead Army", file = "venore/undead.xml", interval2 = 500, margin = 100 },
	{ name = "Water Buffalo", file = "venore/water_buffalo.xml", interval2 = 500, margin = 100 },
}

local messageTypes = {
	warning = MESSAGE_GAME_HIGHLIGHT,
	event = MESSAGE_EVENT_ADVANCE,
	default = MESSAGE_EVENT_ADVANCE,
	description = MESSAGE_LOOK,
	smallstatus = MESSAGE_FAILURE,
	redconsole = MESSAGE_GAMEMASTER_CONSOLE,
}

local tries = 10 -- places tried per monster of an area spawn (as raids.cpp)

-- shared by all these raids: the one running and when the last one ended (the server start counts as an end)
LegacyRaids = LegacyRaids or {}
LegacyRaids.lastEnd = os.time()
LegacyRaids.running = nil

local function attributes(text)
	local attrs = {}
	for key, value in text:gmatch('([%w_]+)%s*=%s*"([^"]*)"') do
		attrs[key:lower()] = value
	end
	return attrs
end

-- the events of a raid file, in the order they happen: { delay (ms), kind, ... }
local function readEvents(path)
	local file = io.open(path, "r")
	if not file then
		return nil
	end
	local xml = file:read("*a")
	file:close()
	xml = xml:gsub("<!%-%-.-%-%->", "")

	local events = {}
	for tag, attrText, body in xml:gmatch("<(%a+)(.-)(/?>)") do
		tag = tag:lower()
		if tag == "announce" or tag == "singlespawn" or tag == "areaspawn" then
			local a = attributes(attrText)
			local event = { kind = tag, delay = tonumber(a.delay) or 0, order = #events + 1 }
			if tag == "announce" then
				event.message = a.message
				event.type = messageTypes[(a.type or "event"):lower()] or MESSAGE_EVENT_ADVANCE
			elseif tag == "singlespawn" then
				event.name = a.name
				event.position = Position(tonumber(a.x), tonumber(a.y), tonumber(a.z))
			else
				event.from = Position(tonumber(a.fromx), tonumber(a.fromy), tonumber(a.fromz))
				event.to = Position(tonumber(a.tox), tonumber(a.toy), tonumber(a.toz))
				event.monsters = {}
			end
			events[#events + 1] = event
		elseif tag == "monster" then
			local last = events[#events]
			local a = attributes(attrText)
			if last and last.kind == "areaspawn" then
				last.monsters[#last.monsters + 1] = { name = a.name, amount = tonumber(a.amount) or 1 }
			end
		end
	end
	table.sort(events, function(a, b)
		if a.delay == b.delay then
			return a.order < b.order
		end
		return a.delay < b.delay
	end)
	return events
end

local function areaSpawn(event)
	for _, monster in ipairs(event.monsters) do
		for _ = 1, monster.amount do
			for _ = 1, tries do
				local position = Position(math.random(event.from.x, event.to.x), math.random(event.from.y, event.to.y), math.random(event.from.z, event.to.z))
				-- not forced: no blocked tiles, protection zones or tiles with a creature (as raids.cpp)
				if Tile(position) and Game.createMonster(monster.name, position, false, false) then
					break
				end
			end
		end
	end
end

local function execute(event)
	if event.kind == "singlespawn" then
		if not Game.createMonster(event.name, event.position, false, true) then
			logger.warn("[LegacyRaids] could not place {} at {}", event.name, event.position:toString())
		end
	elseif event.kind == "areaspawn" then
		areaSpawn(event)
	end
end

local function register(config)
	local path = DATA_DIRECTORY .. "/raids/" .. config.file
	local events = readEvents(path)
	if not events or #events == 0 then
		logger.error("[LegacyRaids] raid {}: no events in {}", config.name, path)
		return
	end

	local chance = 100 / config.interval2 -- percent per 1-minute check
	local raid = Raid(config.name, {
		zone = Zone("legacy-raid." .. config.name),
		allowedDays = { "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday" },
		minActivePlayers = 1,
		initialChance = chance,
		targetChancePerDay = chance,
		maxChancePerCheck = chance,
		minGapBetween = "20h",
	})

	-- one of these raids at a time, and the margin after the last one ended
	local margin = config.margin * 60
	function raid:canStart()
		local running = LegacyRaids.running and Raid.registry[LegacyRaids.running]
		if running and running.currentStage ~= Encounter.unstarted then
			return false
		end
		if os.time() - LegacyRaids.lastEnd < margin then
			return false
		end
		return Raid.canStart(self)
	end

	raid:addStage({
		start = function()
			LegacyRaids.running = config.name
		end,
	}):autoAdvance(math.max(events[1].delay, 50))

	for i, event in ipairs(events) do
		local nextDelay = events[i + 1] and events[i + 1].delay or event.delay
		local stage
		if event.kind == "announce" then
			stage = raid:addBroadcast(event.message, event.type)
		else
			stage = raid:addStage({
				start = function()
					execute(event)
				end,
			})
		end
		stage:autoAdvance(math.max(nextDelay - event.delay, 50))
	end

	-- the raid ends right after its last event
	raid:addStage({
		start = function()
			LegacyRaids.running = nil
			LegacyRaids.lastEnd = os.time()
		end,
	}):autoAdvance(50)

	raid:register()
end

for _, config in ipairs(raids) do
	register(config)
end
