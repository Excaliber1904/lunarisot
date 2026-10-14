-- Dangerous Depths: the three task leaders (P0-H1, quest lane 1, 2026-10-14; truth sheet
-- deploy/quests/truth/dangerous-depths.md; lib/quests/dangerous_depths.lua, npc/gnomus.lua, klom_stonecutter.lua,
-- lardoc_bashsmite.lua, scripts/quests/dangerous_depth/actions_gnome_items.lua, actions_gnomish_chest.lua,
-- actions_gnomish_pesticide.lua, actions_gnome_trignometre.lua, actions_gnome_chart.lua, movements_gnome_ordnance.lua,
-- creaturescripts_lost_exile_task.lua).
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 200 dd1_tasks
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- Bot Tester 1 with CipSoft's lines (DangerousDepthsLines): Gnomus' words, the status at 15 points and at 10 after
-- Bigfoot's Burden's warzones; measurements: the first offer, a "no" that ends it, taken, the trignometre stack (refused
-- before the task, one tool, a lost one replaced), "taken", the five places measured, a full backpack refuses the report
-- and moves nothing, the report (a jar, a point, 20 hours), "not now", the repeat offer after the 20 hours; charting with
-- its bonus (six places: two jars, two points); ordnance (the trail's start, the report); suspicious devices (wrong
-- counts, too few carried, two factions named, two handed in for the dwarves); Klom: home with prisoners (lost exiles counted, at most 20),
-- subterraneans (worms counted, at most 50); Lardoc: growth without and with its bonus, the pesticide chest, the
-- pesticide (a fresh corpse refused, twenty half-decayed ones neutralised once each, the angry Diremaw stubbed, a 21st
-- not counted), diremaws reported. The growth barrels, the ordnance escort's end and the prisoners' border are counted
-- by OTServBR's scripts by creatures near the player: their counters are set here, not walked.
-- Puts back: every Dangerous Depths storage, Bigfoot's Burden's WarzoneStatus, the jars, devices and tools, the stubs
-- (math.random, Game.createMonster for one pesticide use), the items the test placed, the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local BBT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/bb_lib.lua")
local DDT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dd_lib.lua")
local DD = DangerousDepths
local L = DangerousDepthsLines
local K = DDT.K
local QUEST = "Dangerous Depths"
local DIR = "data-otservbr-global/scripts/quests/dangerous_depth/"

local NPCS = {
	Gnomus = Position(33753, 32165, 14),
	["Klom Stonecutter"] = Position(33773, 32200, 14),
	["Lardoc Bashsmite"] = Position(33836, 32125, 14),
}
local JAR, DEVICE, TRIGNOMETRE, CHARTS, PESTICIDE = 27654, 27653, 27307, 27308, 27498
local ITEMS = { JAR, DEVICE, TRIGNOMETRE, CHARTS, PESTICIDE }

local saved
local made = {}

local function act(label, fn, gap)
	return { label = label, act = fn, gap = gap }
end

local function talk(npc, say, expect)
	return { npc = npc, say = say, expect = expect }
end

local function first(lines)
	return lines[1]
end

local function fmt(lines, ...)
	return string.format(lines[1], ...)
end

local function count(bot, id)
	return bot:getItemCount(id) - (saved.items[id] or 0)
end

-- the jars the test was paid so far taken back (the bot's backpack must not fill up with them)
local function pocket(bot)
	local extra = count(bot, JAR)
	if extra > 0 then
		bot:removeItem(JAR, extra)
	end
end

local function heardSince(text)
	return BBT.heardText(text, saved.heardAt)
end

local function mark()
	saved.heardAt = #BBT.heard + 1
end

local function drop(item)
	if item and item:getPosition() and Tile(item:getPosition()) then
		pcall(function()
			item:remove()
		end)
	end
end

local function place(bot, id)
	local at = DDT.freeNear(bot:getPosition()) or bot:getPosition()
	local item = Game.createItem(id, 1, at)
	if item then
		made[#made + 1] = item
	end
	return item
end

-- the bot's bags full (Player.addItemEx refuses for the bot only), put back with BBT.unstub("addItemEx")
local function bagsFull(bot)
	local botId = bot:getId()
	BBT.stub("addItemEx", function(real)
		return function(self, ...)
			if self:getId() == botId then
				return RETURNVALUE_NOTENOUGHROOM
			end
			return real(self, ...)
		end
	end)
end

local function waitLeft(bot, task)
	return bot:getStorageValue(DD.TASKS[task].wait) - os.time()
end

local function twentyHours(t, bot, task)
	local left = waitLeft(bot, task)
	t.check(left >= DD.TASK_WAIT - 10 and left <= DD.TASK_WAIT, task .. ": again in 20 hours (" .. left .. " s)")
end

-- uses a captured handler with the bot "standing" at `at`
local function usedAt(handler, bot, item, at)
	DDT.at = at
	local ok, err = pcall(handler.onUse, bot, item, false)
	DDT.at = nil
	if not ok then
		error(err, 0)
	end
end

local MEASURE = {
	Position(33921, 32141, 14),
	Position(33965, 32139, 14),
	Position(33911, 32176, 14),
	Position(33947, 32206, 14),
	Position(33877, 32173, 14),
}
local CHART = {
	{ Position(33978, 32177, 14), "an ancient gate" },
	{ Position(33946, 32161, 14), "a small ruin" },
	{ Position(33962, 32139, 14), "resembling a stone face" },
	{ Position(33865, 32008, 14), "an outpost" },
	{ Position(33923, 31983, 14), "a bastion" },
	{ Position(33859, 32358, 14), "a broken tower" },
}

-- a square in the lost exiles' box with no makeshift home within 10 squares (such a kill does not count)
local function exileSpot()
	for x = 33775, 33845, 10 do
		for y = 32235, 32345, 10 do
			local p = Position(x, y, 14)
			local near = false
			for _, c in ipairs(Game.getSpectators(p, false, false, 10, 10, 10, 10)) do
				near = near or (c:isMonster() and c:getName():lower() == "makeshift home")
			end
			if not near then
				return p
			end
		end
	end
	return nil
end

local steps = {
	-- Gnomus: his words and the status
	talk("Gnomus", "hi", first(L.gnomus.greet)),
	talk("Gnomus", "help", first(L.gnomus.help)),
	talk("Gnomus", "worthy", first(L.gnomus.worthy)),
	talk("Gnomus", "missions", first(L.gnomus.help)),
	talk("Gnomus", "status", first(L.gnomus.status)),
	talk("Gnomus", "gnomes", fmt(L.gnomus.statusGnomes, 0, 15)),
	act("Bigfoot's Burden's warzones beaten", function(t, bot)
		bot:setStorageValue(Storage.Quest.U9_60.BigfootsBurden.WarzoneStatus, 4)
	end),
	talk("Gnomus", "scouts", fmt(L.gnomus.statusScouts, 0, 10)),
	act("the warzones not beaten", function(t, bot)
		bot:setStorageValue(Storage.Quest.U9_60.BigfootsBurden.WarzoneStatus, -1)
		-- the trignometres before the task: none
		mark()
		t.capture(DIR .. "actions_gnome_items.lua")[1].onUse(bot, { uid = 57236 })
		t.check(heardSince("It is empty.") and count(bot, TRIGNOMETRE) == 0, "no trignometre before the task")
	end),

	-- measurements: the first offer, "no", taken
	talk("Gnomus", "measurements", first(L.gnomus.measurementsFirst)),
	talk("Gnomus", "no", false),
	talk("Gnomus", "yes", false),
	act("not taken after no", function(t, bot)
		t.check(bot:getStorageValue(K.Gnomes.Measurements) == -1, "no task after no, then yes")
	end),
	talk("Gnomus", "measurements", first(L.gnomus.measurementsFirst)),
	talk("Gnomus", "yes", first(L.gnomus.measurementsYes)),
	act("the measurements task", function(t, bot)
		t.check(bot:getStorageValue(K.Gnomes.Measurements) == 1 and bot:getStorageValue(K.Gnomes.LocationCount) == 0, "taken: state 1, count 0")
		t.check(bot:getStorageValue(K.Questline) >= 1, "the quest started (Questline " .. bot:getStorageValue(K.Questline) .. ")")
		local name, text = BBT.mission(bot, QUEST, 3)
		t.check(name == "Gnomes: Gnomal Warming Measurements" and text and text:find("Location A: 0/1", 1, true) ~= nil, "Quest Log: " .. tostring(name) .. ": " .. tostring(text))
		local stack = t.capture(DIR .. "actions_gnome_items.lua")[1]
		mark()
		stack.onUse(bot, { uid = 57236 })
		t.check(heardSince("You have found a gnome trignometre.") and count(bot, TRIGNOMETRE) == 1, "a trignometre from the stack")
		mark()
		stack.onUse(bot, { uid = 57236 })
		t.check(heardSince("It is empty.") and count(bot, TRIGNOMETRE) == 1, "one at a time")
		bot:removeItem(TRIGNOMETRE, 1)
		stack.onUse(bot, { uid = 57236 })
		t.check(count(bot, TRIGNOMETRE) == 1, "a lost trignometre is replaced")
	end),
	talk("Gnomus", "measurements", first(L.gnomus.measurementsTaken)),
	act("five places measured", function(t, bot)
		local probe = t.capture(DIR .. "actions_gnome_trignometre.lua")[1]
		local tool = bot:getItemById(TRIGNOMETRE, true)
		mark()
		for i, at in ipairs(MEASURE) do
			usedAt(probe, bot, tool, at)
			t.check(bot:getStorageValue(K.Gnomes.LocationCount) == i, "place " .. i .. " measured")
		end
		usedAt(probe, bot, tool, MEASURE[1])
		t.check(bot:getStorageValue(K.Gnomes.LocationCount) == 5 and heardSince("You probed the location successfully."), "a place counts once")
		pocket(bot)
		saved.jars, saved.gnomes = count(bot, JAR), DD.points(bot, "gnomes")
		bagsFull(bot)
	end),
	talk("Gnomus", "measurements", DD.TEXT.room),
	act("nothing moved with full bags", function(t, bot)
		BBT.unstub("addItemEx")
		t.check(count(bot, JAR) == saved.jars and DD.points(bot, "gnomes") == saved.gnomes, "no jar, no point")
		t.check(bot:getStorageValue(K.Gnomes.Measurements) == 1 and waitLeft(bot, "measurements") < 0, "the task still open, no 20 hours")
	end),
	talk("Gnomus", "measurements", first(L.gnomus.measurementsDone)),
	act("the measurements reward", function(t, bot)
		t.check(count(bot, JAR) == saved.jars + 1 and DD.points(bot, "gnomes") == 1, "a surprise jar and a point (" .. DD.points(bot, "gnomes") .. ")")
		t.check(bot:getStorageValue(K.Gnomes.Measurements) == 2, "reported")
		twentyHours(t, bot, "measurements")
		local _, text = BBT.mission(bot, QUEST, 3)
		t.check(text == "You brought Gnomus the heat measurements he needed. Return to him later to see if he needs more data.", "Quest Log: " .. tostring(text))
	end),
	talk("Gnomus", "measurements", DD.TEXT.notNow),
	act("the 20 hours over", function(t, bot)
		bot:setStorageValue(K.Gnomes.TimeTaskMeasurements, os.time() - 1)
	end),
	talk("Gnomus", "measurements", first(L.gnomus.measurements)),
	talk("Gnomus", "yes", first(L.gnomus.measurementsYes)),
	act("taken again, its counters from 0", function(t, bot)
		t.check(bot:getStorageValue(K.Gnomes.Measurements) == 1 and bot:getStorageValue(K.Gnomes.LocationCount) == 0 and bot:getStorageValue(K.Gnomes.LocationA) == 0, "state 1, count 0, place A 0")
	end),

	-- charting with its bonus
	talk("Gnomus", "charting", first(L.gnomus.chartingFirst)),
	talk("Gnomus", "yes", first(L.gnomus.chartingYes)),
	act("six places charted", function(t, bot)
		local stack = t.capture(DIR .. "actions_gnome_items.lua")[1]
		mark()
		stack.onUse(bot, { uid = 57235 })
		t.check(heardSince("You have found a gnome charts.") and count(bot, CHARTS) == 1, "charts from the stack")
		local chart = t.capture(DIR .. "actions_gnome_chart.lua")[1]
		local tool = bot:getItemById(CHARTS, true)
		for i, place in ipairs(CHART) do
			mark()
			usedAt(chart, bot, tool, place[1])
			t.check(bot:getStorageValue(K.Gnomes.ChartingCount) == i and heardSince("You charted the location and dimensions of a strange structure, " .. place[2] .. "."), "structure " .. i .. ": " .. place[2])
		end
		pocket(bot)
		saved.jars = count(bot, JAR)
		-- room for one jar only: the first is given, the second refused
		local botId, calls = bot:getId(), 0
		BBT.stub("addItemEx", function(real)
			return function(self, ...)
				if self:getId() == botId then
					calls = calls + 1
					if calls >= 2 then
						return RETURNVALUE_NOTENOUGHROOM
					end
				end
				return real(self, ...)
			end
		end)
	end),
	talk("Gnomus", "charting", DD.TEXT.room),
	act("room for one jar of two: nothing moved", function(t, bot)
		BBT.unstub("addItemEx")
		t.check(count(bot, JAR) == saved.jars and DD.points(bot, "gnomes") == 1, "the first jar taken back, no points (" .. count(bot, JAR) - saved.jars .. " jars, " .. DD.points(bot, "gnomes") .. " points)")
		t.check(bot:getStorageValue(K.Gnomes.Charting) == 1 and waitLeft(bot, "charting") < 0, "the task still open")
	end),
	talk("Gnomus", "charting", first(L.gnomus.chartingDoneBonus)),
	act("the charting reward and bonus", function(t, bot)
		t.check(count(bot, JAR) == saved.jars + 2 and DD.points(bot, "gnomes") == 3, "two jars, two points (" .. DD.points(bot, "gnomes") .. ")")
		twentyHours(t, bot, "charting")
	end),

	-- ordnance
	talk("Gnomus", "ordnance", first(L.gnomus.ordnanceFirst)),
	talk("Gnomus", "yes", first(L.gnomus.ordnanceYes)),
	talk("Gnomus", "ordnance", first(L.gnomus.ordnanceTaken)),
	act("the old trail", function(t, bot)
		mark()
		t.capture(DIR .. "movements_gnome_ordnance.lua")[1].onStepIn(bot, nil, nil, nil)
		t.check(bot:getStorageValue(K.Gnomes.Ordnance) == 2 and heardSince("You started an escort, get everyone to safety!"), "the escort started")
		bot:setStorageValue(K.Gnomes.GnomesCount, 5)
		pocket(bot)
		saved.jars = count(bot, JAR)
	end),
	talk("Gnomus", "ordnance", first(L.gnomus.ordnanceDone)),
	act("the ordnance reward", function(t, bot)
		t.check(count(bot, JAR) == saved.jars + 1 and DD.points(bot, "gnomes") == 4, "a jar, a point (" .. DD.points(bot, "gnomes") .. ")")
		t.check(bot:getStorageValue(K.Gnomes.Ordnance) == 3, "reported (the Quest Log's 3)")
		local _, text = BBT.mission(bot, QUEST, 4)
		t.check(text == "You brought the gnomes' ordnance to safety. Return to Gnomus later to see if he needs more help.", "Quest Log: " .. tostring(text))
		bot:addItem(DEVICE, 2)
	end),

	-- suspicious devices
	talk("Gnomus", "suspicious devices", first(L.gnomus.devices)),
	talk("Gnomus", "-5", DD.TEXT.devicesNone),
	talk("Gnomus", "suspicious devices", first(L.gnomus.devices)),
	talk("Gnomus", "0.5", DD.TEXT.devicesNone),
	talk("Gnomus", "suspicious devices", first(L.gnomus.devices)),
	talk("Gnomus", "3", fmt(L.gnomus.devicesCount, 3)),
	talk("Gnomus", "dwarves", DD.TEXT.devicesMissing),
	act("three asked, two carried", function(t, bot)
		t.check(DD.points(bot, "dwarves") == 0 and count(bot, DEVICE) == 2, "nothing taken, no point")
		mark()
	end),
	talk("Gnomus", "suspicious devices", first(L.gnomus.devices)),
	talk("Gnomus", "2", fmt(L.gnomus.devicesCount, 2)),
	talk("Gnomus", "gnomes or dwarves", fmt(L.gnomus.devicesCount, 2)),
	act("two factions named: asked again", function(t, bot)
		t.check(DD.points(bot, "gnomes") == 4 and DD.points(bot, "dwarves") == 0 and count(bot, DEVICE) == 2, "no points to a faction not chosen, the devices kept")
	end),
	talk("Gnomus", "dwarves", DD.TEXT.devicesDone),
	act("two devices for the dwarves", function(t, bot)
		t.check(DD.points(bot, "dwarves") == 2 and count(bot, DEVICE) == 0, "two dwarf points, the devices taken")
		t.check(heardSince("You earned 2 points on the dwarves mission."), "the server message")
	end),
	talk("Gnomus", "status", first(L.gnomus.status)),
	talk("Gnomus", "gnomes", fmt(L.gnomus.statusGnomes, 4, 15)),
	talk("Gnomus", "dwarves", fmt(L.gnomus.statusDwarves, 2, 15)),

	-- Klom Stonecutter
	talk("Klom Stonecutter", "hi", first(L.klom.greet)),
	talk("Klom Stonecutter", "help", first(L.klom.help)),
	talk("Klom Stonecutter", "worth", first(L.klom.worth)),
	talk("Klom Stonecutter", "mission", first(L.klom.help)),
	talk("Klom Stonecutter", "home", first(L.klom.homeFirst)),
	talk("Klom Stonecutter", "yes", first(L.klom.homeYes)),
	talk("Klom Stonecutter", "home", DD.TEXT.notDone),
	act("twenty lost exiles and three prisoners", function(t, bot)
		local kill = t.capture(DIR .. "creaturescripts_lost_exile_task.lua")[1]
		local spot = exileSpot()
		if not t.check(spot ~= nil, "a square in the exiles' box with no makeshift home near") then
			return
		end
		local exile = {
			getPosition = function()
				return Position(spot.x, spot.y, spot.z)
			end,
		}
		for i = 1, 21 do
			kill.onDeath(exile, nil, bot, bot)
		end
		t.check(bot:getStorageValue(K.Dwarves.LostExiles) == 20, "twenty counted, a 21st not (" .. bot:getStorageValue(K.Dwarves.LostExiles) .. ")")
		bot:setStorageValue(K.Dwarves.Prisoners, 3)
		local _, text = BBT.mission(bot, QUEST, 1)
		t.check(text and text:find("Lost Exiles: 20/20", 1, true) ~= nil and text:find("Prisoners (bonus): 3/3", 1, true) ~= nil, "Quest Log: " .. tostring(text))
		pocket(bot)
		saved.jars = count(bot, JAR)
	end),
	talk("Klom Stonecutter", "home", first(L.klom.homeDoneBonus)),
	act("the home reward and bonus", function(t, bot)
		t.check(count(bot, JAR) == saved.jars + 2 and DD.points(bot, "dwarves") == 4, "two jars, two points (" .. DD.points(bot, "dwarves") .. ")")
		twentyHours(t, bot, "home")
	end),
	talk("Klom Stonecutter", "subterraneans", first(L.klom.subterraneansFirst)),
	talk("Klom Stonecutter", "yes", first(L.klom.subterraneansYes)),
	act("fifty worms", function(t, bot)
		local kill = t.capture(DIR .. "creaturescripts_lost_exile_task.lua")[2]
		for i = 1, 51 do
			kill.onDeath({}, nil, bot, bot)
		end
		t.check(bot:getStorageValue(K.Dwarves.Organisms) == 50, "fifty counted, a 51st not (" .. bot:getStorageValue(K.Dwarves.Organisms) .. ")")
		pocket(bot)
		saved.jars = count(bot, JAR)
	end),
	talk("Klom Stonecutter", "subterraneans", first(L.klom.subterraneansDone)),
	act("the subterraneans reward", function(t, bot)
		t.check(count(bot, JAR) == saved.jars + 1 and DD.points(bot, "dwarves") == 5, "a jar, a point (" .. DD.points(bot, "dwarves") .. ")")
	end),

	-- Lardoc Bashsmite
	talk("Lardoc Bashsmite", "hi", first(L.lardoc.greet)),
	talk("Lardoc Bashsmite", "work", first(L.lardoc.work)),
	talk("Lardoc Bashsmite", "worth", first(L.lardoc.worth)),
	talk("Lardoc Bashsmite", "mission", first(L.lardoc.work)),
	talk("Lardoc Bashsmite", "growth", first(L.lardoc.growthFirst)),
	talk("Lardoc Bashsmite", "yes", first(L.lardoc.growthYes)),
	talk("Lardoc Bashsmite", "growth", DD.TEXT.notDone),
	act("three sponges burnt", function(t, bot)
		bot:setStorageValue(K.Scouts.BarrelCount, 3)
		pocket(bot)
		saved.jars = count(bot, JAR)
	end),
	talk("Lardoc Bashsmite", "growth", first(L.lardoc.growthDone)),
	act("the growth reward", function(t, bot)
		t.check(count(bot, JAR) == saved.jars + 1 and DD.points(bot, "scouts") == 1, "a jar, a point")
		bot:setStorageValue(K.Scouts.TimeTaskGrowth, os.time() - 1)
	end),
	talk("Lardoc Bashsmite", "growth", first(L.lardoc.growth)),
	talk("Lardoc Bashsmite", "yes", first(L.lardoc.growthYes)),
	act("all five sponges burnt", function(t, bot)
		t.check(bot:getStorageValue(K.Scouts.BarrelCount) == 0, "the count from 0")
		bot:setStorageValue(K.Scouts.BarrelCount, 5)
		pocket(bot)
		saved.jars = count(bot, JAR)
	end),
	talk("Lardoc Bashsmite", "growth", DD.TEXT.growthDoneBonus),
	act("the growth bonus", function(t, bot)
		t.check(count(bot, JAR) == saved.jars + 2 and DD.points(bot, "scouts") == 3, "two jars, two points (" .. DD.points(bot, "scouts") .. ")")
		mark()
		t.capture(DIR .. "actions_gnomish_chest.lua")[1].onUse(bot, { uid = 57234 })
		t.check(heardSince("It is empty.") and count(bot, PESTICIDE) == 0, "no pesticide before the task")
	end),
	talk("Lardoc Bashsmite", "diremaws", first(L.lardoc.diremawsFirst)),
	talk("Lardoc Bashsmite", "yes", first(L.lardoc.diremawsYes)),
	act("the pesticide", function(t, bot)
		local chest = t.capture(DIR .. "actions_gnomish_chest.lua")[1]
		mark()
		chest.onUse(bot, { uid = 57234 })
		t.check(heardSince("You have found gnomish pesticides.") and count(bot, PESTICIDE) == 1, "pesticides from the container")
		mark()
		chest.onUse(bot, { uid = 57234 })
		t.check(heardSince("It is empty.") and count(bot, PESTICIDE) == 1, "one at a time")
		local use = t.capture(DIR .. "actions_gnomish_pesticide.lua")[1]
		local spray = bot:getItemById(PESTICIDE, true)
		local fresh = place(bot, 27494)
		mark()
		use.onUse(bot, spray, spray:getPosition(), fresh, fresh:getPosition(), false)
		drop(fresh)
		t.check(heardSince("Only half-decayed diremaw corpses can be neutralised with these pesticides.") and bot:getStorageValue(K.Scouts.DiremawsCount) == 0, "a fresh corpse is refused")
		-- the angry Diremaw: half the time (math.random stubbed; Game.createMonster recorded, nothing made)
		local realRandom, realCreate = math.random, Game.createMonster
		local spawned = {}
		local ok, err = pcall(function()
			for i = 1, 20 do
				math.random = function(a, b)
					if a == 1 and b == 100 then
						return i == 1 and 1 or 100
					end
					return realRandom(a, b)
				end
				Game.createMonster = function(name, pos, ...)
					spawned[#spawned + 1] = name
					return nil
				end
				local corpse = place(bot, ({ 27495, 27496, 27497 })[(i % 3) + 1])
				use.onUse(bot, spray, spray:getPosition(), corpse, corpse:getPosition(), false)
				math.random, Game.createMonster = realRandom, realCreate
				if i == 1 then
					mark()
					use.onUse(bot, spray, spray:getPosition(), corpse, corpse:getPosition(), false)
					saved.again = heardSince("This corpse has already been neutralised.")
				end
				drop(corpse)
			end
		end)
		math.random, Game.createMonster = realRandom, realCreate
		t.check(ok, "the pesticide used" .. (ok and "" or (": " .. tostring(err))))
		t.check(bot:getStorageValue(K.Scouts.DiremawsCount) == 20, "twenty neutralised (" .. bot:getStorageValue(K.Scouts.DiremawsCount) .. ")")
		t.check(saved.again == true, "a neutralised corpse is told")
		t.check(#spawned == 1 and spawned[1] == "Diremaw", "an angry Diremaw on the stubbed roll only")
		local extra = place(bot, 27496)
		t.check(use.onUse(bot, spray, spray:getPosition(), extra, extra:getPosition(), false) == false and bot:getStorageValue(K.Scouts.DiremawsCount) == 20, "a 21st is not counted")
		drop(extra)
		pocket(bot)
		saved.jars = count(bot, JAR)
	end),
	talk("Lardoc Bashsmite", "diremaws", DD.TEXT.diremawsDone),
	act("the diremaws reward", function(t, bot)
		t.check(count(bot, JAR) == saved.jars + 1 and DD.points(bot, "scouts") == 4, "a jar, a point (" .. DD.points(bot, "scouts") .. ")")
		t.check(bot:getStorageValue(K.Scouts.Diremaw) == 2, "reported")
		twentyHours(t, bot, "diremaws")
	end),
	talk("Lardoc Bashsmite", "status", first(L.lardoc.status)),
	talk("Lardoc Bashsmite", "scouts", fmt(L.lardoc.statusScouts, 4, 15)),
}

return function(t)
	QW.run(t, {
		npcs = NPCS,
		steps = steps,
		setup = function(t, bot)
			saved = {
				keys = DDT.saveKeys(bot),
				items = BBT.saveItems(bot, ITEMS),
				heardAt = 1,
			}
			t.check(DangerousDepthsLines ~= nil and DangerousDepths ~= nil and DangerousDepths.taskTalk ~= nil, "the quest's lines and task library are loaded")
			DDT.clearKeys(bot)
			BBT.stubTimer()
			BBT.listen(bot)
			-- the bot's square made up for the trignometre and the charts (it walks to the NPCs as usual)
			DDT.stubPosition(bot)
		end,
		finish = function(t, bot)
			DDT.at = nil
			BBT.unstubAll()
			for _, item in ipairs(made) do
				drop(item)
			end
			DDT.restoreKeys(bot, saved.keys)
			local log = BBT.restoreItems(bot, saved.items)
			t.log("put back: " .. (log ~= "" and log or "items as they were"))
		end,
	})
end
