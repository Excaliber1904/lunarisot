-- The Revenge of the Ogres, Saideh's mission of the Kilmaresh Quest (P0-F, quest lane 2, 2026-10-08; truth sheet
-- deploy/quests/truth/kilmaresh-quest.md; lib/quests/kilmaresh.lua). Bot Tester 1 walks the mission end to end:
--   * the map at startup: the crypt's 16 teleports and 9 quest doors carry their ids (none had one; four doors had the
--     placeholder 65535), the basins, the Scorpion Grave on its floor, the key's box fixed in place;
--   * Saideh's lines as CipSoft wrote them (TibiaWiki BR), her mission on its own (OTServBR gave it after Alyxo's);
--   * floor 8: the wooden cage key from the box, the cage gate it opens for good;
--   * the six tests, each with a right and a wrong answer by a real step (the crypt is full of creatures: every visit
--     is one tick, the bot is home again before anything can act), a monk on the first test, the Scorpion Grave's two
--     sides, the doors that open from one side, the labyrinth's sparkles, its lever and its sealed door;
--   * Grave Danger's grave hall: its two doors open for Grave Danger only;
--   * the report: the Golden Bijou and 20,000 experience once, then Saideh's short greeting;
--   * the Quest Log's mission at every step.
-- Everything is put back (storages, items, experience, health, the doors). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 150 km1_ogres
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

local O = Kilmaresh.Ogres
local S = O.S
local LINES = KilmareshLines.saideh
local SAIDEH_HOME = Position(33844, 31638, 7)
local GD_QUESTLINE = Storage.Quest.U12_20.GraveDanger.Questline
local QUESTLINE = Storage.Quest.U12_20.KilmareshQuest.Questline
local KEYS = { S.Mission, S.CageGate, S.PathDoor, S.ScorpionShortcut, S.BoardShortcut, S.LabyrinthShortcut, S.Labyrinth, S.LabyrinthFailed, S.LabyrinthSolved, QUESTLINE, GD_QUESTLINE }

local DOORS = { -- position, closed id, open id, action id
	saideh = { Position(33845, 31635, 7), 5289, 5290, S.Mission },
	gate = { Position(33835, 31666, 8), 5287, 5288, S.CageGate },
	path = { Position(33824, 31603, 9), 31568, 31569, S.PathDoor },
	scorpion = { Position(33824, 31596, 9), 9567, 9568, S.ScorpionShortcut },
	board = { Position(33792, 31627, 9), 9558, 9559, S.BoardShortcut },
	labyrinth = { Position(33817, 31651, 9), 9567, 9568, S.LabyrinthShortcut },
	sealed = { Position(33812, 31655, 9), 9558, 9559, S.LabyrinthSolved },
	hallSouth = { Position(33812, 31639, 10), 9558, 9559, GD_QUESTLINE },
	hallNorth = { Position(33812, 31613, 10), 9558, 9559, GD_QUESTLINE },
}

local TELEPORTS = {
	{ 57531, Position(33829, 31642, 9) }, { 57532, Position(33831, 31642, 9) }, { 57533, Position(33833, 31642, 9) }, { 57534, Position(33835, 31642, 9) },
	{ 57539, Position(33829, 31630, 9) }, { 57540, Position(33831, 31630, 9) }, { 57541, Position(33833, 31630, 9) }, { 57542, Position(33835, 31630, 9) },
	{ 57535, Position(33829, 31620, 9) }, { 57536, Position(33831, 31620, 9) }, { 57537, Position(33833, 31620, 9) }, { 57538, Position(33835, 31620, 9) },
	{ 57545, Position(33792, 31617, 9) }, { 57546, Position(33792, 31618, 9) }, { 57547, Position(33792, 31620, 9) }, { 57548, Position(33792, 31621, 9) },
}

local function doorItem(name)
	local d = DOORS[name]
	local tile = Tile(d[1])
	return tile and (tile:getItemById(d[2]) or tile:getItemById(d[3])), d
end

local function closeDoor(name)
	local door, d = doorItem(name)
	if door and door:getId() == d[3] then
		door:transform(d[2])
	end
end

-- the Quest Log as the client gets it: the mission's text, completed or not (by its name: the catalog's order changes as
-- the quest's missions are added)
local CATALOG = dofile(DATA_DIRECTORY .. "/lib/core/quests/catalog/059_kilmaresh_quest.lua")
local MISSION = "The Revenge of the Ogres"
local OGRES_LOG = { states = {} }
for _, mission in ipairs(CATALOG.missions) do
	if mission.name == MISSION then
		OGRES_LOG = mission
	end
end
local function questLog(bot)
	local text, done = KM.questLog(bot, CATALOG, MISSION)
	return text, done, MISSION
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local spot = KM.quietSpot(Position(32369, 32241, 7))
	if not t.check(spot ~= nil, "a quiet square for the talks") then
		return t.done()
	end

	local saved, savedExp, savedBijou, savedKeys, savedVocation, captures
	local questDoor, cage, ogres, graveLeft, graveRight
	local heard = {}

	local function home(b)
		b:teleportTo(spot)
		b:addHealth(b:getMaxHealth())
	end

	local function useDoor(b, name, from)
		local door, d = doorItem(name)
		if not door then
			return nil, "no door"
		end
		if from then
			b:teleportTo(from)
		end
		local oneSided = name == "path" or name == "scorpion" or name == "board" or name == "labyrinth"
		local handler = oneSided and ogres or questDoor
		if not handler then
			-- (the script is missing: the old code before P0-F had no handler for these doors)
			return false, d
		end
		handler.onUse(b, door, d[1], { uid = 0, itemid = 0, actionid = 0, type = 0 }, d[1], false)
		return Tile(d[1]):getItemById(d[3]) ~= nil, d
	end

	-- a script's objects (t.capture), or {} when the file is missing (the old code's run must fail in its steps, not here)
	local function captureOr(path)
		local ok, objects = pcall(t.capture, path)
		if not ok then
			t.log("cannot load " .. path .. ": " .. tostring(objects))
			return {}
		end
		return objects
	end

	-- a handler's onUse, or false when it is missing
	local function use(handler, ...)
		if not handler or type(handler.onUse) ~= "function" then
			return false
		end
		handler.onUse(...)
		return true
	end

	-- runs fn while the engine refuses every teleport (as its rate limit does: teleportTo returns false), then puts
	-- teleportTo back (finish puts it back too, should anything go wrong in between)
	local teleportStubbed, savedTeleport = false, nil
	local function refusingTeleports(fn)
		savedTeleport, teleportStubbed = rawget(Player, "teleportTo"), true
		rawset(Player, "teleportTo", function()
			return false
		end)
		local ok, err = pcall(fn)
		rawset(Player, "teleportTo", savedTeleport)
		teleportStubbed = false
		if not ok then
			t.log("refusingTeleports: " .. tostring(err))
		end
		return ok
	end

	QW.run(t, {
		bring = true,
		npcs = { Saideh = SAIDEH_HOME },
		setup = function(t, b)
			saved = KM.saveStorages(b, KEYS)
			savedExp = b:getExperience()
			savedBijou = b:getItemCount(O.REWARD_ITEM)
			savedKeys = b:getItemCount(O.CAGE_KEY)
			for _, key in ipairs(KEYS) do
				b:setStorageValue(key, -1)
			end
			questDoor = captureOr("data/scripts/actions/doors/quest_door.lua")[1]
			cage = captureOr("data-otservbr-global/scripts/quests/kilmaresh_quest/actions_cagekey.lua")
			captures = captureOr("data-otservbr-global/scripts/quests/kilmaresh_quest/revenge_of_the_ogres.lua")
			ogres = KM.captured(captures, "Action", "aid", S.PathDoor)
			graveLeft = captureOr("data-otservbr-global/scripts/quests/kilmaresh_quest/actions_tumulo.lua")[1]
			graveRight = captureOr("data-otservbr-global/scripts/quests/kilmaresh_quest/actions_tumuloerro.lua")[1]
			heard = KM.listen(b)
			home(b)
		end,
		steps = {
			-- ------------------------------------------------ the map at startup
			{
				label = "the map at startup",
				act = function(t, b)
					local bad = {}
					for _, tp in ipairs(TELEPORTS) do
						local item = Tile(tp[2]) and Tile(tp[2]):getItemById(1949)
						if not item or item:getActionId() ~= tp[1] then
							bad[#bad + 1] = tp[2]:toString()
						end
					end
					t.check(#bad == 0, "the 16 teleports of the tests carry their action ids (" .. (#bad == 0 and "all" or ("missing: " .. table.concat(bad, " "))) .. ")")
					local doorsBad = {}
					for name, d in pairs(DOORS) do
						local door = doorItem(name)
						if not door or door:getActionId() ~= d[4] then
							doorsBad[#doorsBad + 1] = name .. "=" .. tostring(door and door:getActionId())
						end
					end
					t.check(#doorsBad == 0, "the 9 quest doors carry their storage keys as action ids (" .. (#doorsBad == 0 and "all" or table.concat(doorsBad, " ")) .. ")")
					t.check(O.litBasins() ~= nil, "the second test's three basins stand between the statues")
					local left = Tile(O.GRAVE_LEFT.pos):getItemById(O.GRAVE_LEFT.id)
					local right = Tile(O.GRAVE_RIGHT.pos):getItemById(O.GRAVE_RIGHT.id)
					t.check(left ~= nil and right ~= nil, "the Scorpion Grave stands beside the fourth test (33811-33812,31598,9)")
					local tp = Tile(O.BOARD_TELEPORTS[57545].pos):getItemById(1949)
					t.check(tp ~= nil and tp:getDestination() == Position(0, 0, 0), "the fifth test's white marble teleport has no map destination left")
					local box = QW.itemByUid(O.KEY_BOX, O.KEY_BOX_UID)
					t.check(box ~= nil and box:getActionId() == IMMOVABLE_ACTION_ID, "the key's box carries unique id 57530 and cannot be moved")
					t.check(O.indicatorKind(1) and O.indicatorKind(2) and O.indicatorKind(3) and O.indicatorKind(4), "the fourth test's four indicators each show a kind")
					t.check(O.boardWinner() ~= nil, "the fifth test's board has one kind clearly ahead")
				end,
			},
			{
				label = "Saideh's door before the mission",
				act = function(t, b)
					local open = useDoor(b, "saideh")
					t.check(not open and b:getStorageValue(S.Mission) < 1, "Saideh's door stays shut before her mission")
					home(b)
				end,
			},
			-- ------------------------------------------------ Saideh
			{
				npc = "Saideh",
				say = "hi",
				expect = function(answers)
					-- (qw_lib joins a table answer into one line)
					local text = table.concat(answers, " ")
					return text:find(LINES.greet[1], 1, true) ~= nil and text:find(LINES.greet[2], 1, true) ~= nil, text:sub(1, 120)
				end,
			},
			{ npc = "Saideh", say = "job", expect = LINES.job[1] },
			{ npc = "Saideh", say = "ogres", expect = LINES.ogres[1] },
			{ npc = "Saideh", say = "hero", expect = LINES.hero[1] },
			{ npc = "Saideh", say = "dayyan", expect = LINES.dayyan[1] },
			{ npc = "Saideh", say = "help", expect = LINES.help[1] },
			{ npc = "Saideh", say = "grave", expect = LINES.grave[1] },
			{ npc = "Saideh", say = "mission", expect = LINES.missionOffer[1] },
			{ npc = "Saideh", say = "no", expect = false },
			{ npc = "Saideh", say = "mission", expect = LINES.missionOffer[1] },
			{ npc = "Saideh", say = "yes", expect = LINES.missionAccepted[1] },
			{
				label = "the mission taken",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == O.MISSION_ACCEPTED, "the mission is taken (Ogres.Mission 1)")
					local text, done, name = questLog(b)
					t.check(b:getStorageValue(QUESTLINE) == 1 and text == OGRES_LOG.states[1] and not done, "the Quest Log: \"" .. tostring(name) .. "\": " .. tostring(text))
				end,
			},
			{ npc = "Saideh", say = "mission", expect = "I would like you to visit the grave of our beloved hero Dayyan." },
			-- ------------------------------------------------ floor 7 and 8
			{
				label = "Saideh's door, the key and the cage gate",
				act = function(t, b)
					local open = useDoor(b, "saideh")
					t.check(open, "Saideh's door opens once her mission is taken")
					closeDoor("saideh")
					home(b)
					local box = QW.itemByUid(O.KEY_BOX, O.KEY_BOX_UID)
					local before = #heard
					local used = box ~= nil and use(cage[1], b, box, O.KEY_BOX, nil, O.KEY_BOX, false)
					t.check(used and b:getItemCount(O.CAGE_KEY) == 1 and heard[before + 1] == "You have found a wooden cage key.", "the box beside the fire pit gives a wooden cage key (" .. tostring(heard[before + 1]) .. ")")
					used = box ~= nil and use(cage[1], b, box, O.KEY_BOX, nil, O.KEY_BOX, false)
					t.check(used and b:getItemCount(O.CAGE_KEY) == 1 and heard[#heard] == "The box is empty.", "a second key only once the first is gone (" .. tostring(heard[#heard]) .. ")")
				end,
			},
			{
				label = "the cage gate",
				act = function(t, b)
					local gateShut = useDoor(b, "gate")
					t.check(not gateShut, "the cage gate stays shut without the key")
					local gate = doorItem("gate")
					local key = b:getItemById(O.CAGE_KEY, true)
					local used = key ~= nil and gate ~= nil and use(cage[2], b, key, b:getPosition(), gate, DOORS.gate[1], false)
					t.check(used and b:getStorageValue(S.CageGate) == 1 and b:getItemCount(O.CAGE_KEY) == 0, "the key opens the cage gate for good and is used up")
					t.check(Tile(DOORS.gate[1]):getItemById(5288) ~= nil and b:getPosition() == DOORS.gate[1], "the gate stands open, the bot in it")
					closeDoor("gate")
					home(b)
					local again = useDoor(b, "gate")
					t.check(again, "the gate opens for the bot again, without a key")
					closeDoor("gate")
					home(b)
				end,
			},
			{
				label = "the cage gate, when the engine refuses the teleport",
				act = function(t, b)
					-- (adversarial review: the gate opened and stayed open with nobody in it)
					local key = b:addItem(O.CAGE_KEY, 1)
					local gate = doorItem("gate")
					local ok = key ~= nil and gate ~= nil and refusingTeleports(function()
						cage[2].onUse(b, key, b:getPosition(), gate, DOORS.gate[1], false)
					end)
					t.check(ok and Tile(DOORS.gate[1]):getItemById(5287) ~= nil, "the gate closes again when the bot cannot be moved into it")
					closeDoor("gate")
					if b:getItemCount(O.CAGE_KEY) > 0 then
						b:removeItem(O.CAGE_KEY, b:getItemCount(O.CAGE_KEY))
					end
				end,
			},
			-- ------------------------------------------------ the first test
			{
				label = "the first test",
				act = function(t, b)
					KM.stepOnto(b, TELEPORTS[1][2])
					t.check(b:getPosition() == O.TEST_TWO, "a knight's teleport (under the bone club) leads to the second test (" .. b:getPosition():toString() .. ")")
					home(b)
				end,
			},
			{
				label = "the first test, wrong",
				act = function(t, b)
					KM.stepOnto(b, TELEPORTS[2][2])
					t.check(b:getPosition() == O.OUTSIDE, "the druid's teleport throws a knight out to the river bank (" .. b:getPosition():toString() .. ")")
					home(b)
				end,
			},
			{
				label = "the first test, a monk",
				act = function(t, b)
					local botId = b:getId()
					local realVocation = Player.getVocation
					savedVocation = rawget(Player, "getVocation")
					rawset(Player, "getVocation", function(self)
						local voc = realVocation(self)
						if self:getId() == botId then
							return { getBaseId = function()
								return VOCATION.BASE_ID.MONK
							end }
						end
						return voc
					end)
					local ok, err = pcall(function()
						KM.stepOnto(b, TELEPORTS[3][2])
					end)
					rawset(Player, "getVocation", savedVocation)
					savedVocation = nil
					t.check(ok and b:getPosition() == O.TEST_TWO, "a monk passes any of the four (" .. b:getPosition():toString() .. (ok and "" or (", " .. tostring(err))) .. ")")
					home(b)
				end,
			},
			-- ------------------------------------------------ the second test
			{
				label = "the second test",
				act = function(t, b)
					local states = { O.BASIN_LIT, O.BASIN_UNLIT, O.BASIN_LIT }
					for i, pos in ipairs(O.BASINS) do
						local basin = Tile(pos):getItemById(O.BASIN_LIT) or Tile(pos):getItemById(O.BASIN_UNLIT)
						if basin then
							basin:transform(states[i])
						end
					end
					t.check(O.litBasins() == 2, "two of three basins lit")
					KM.stepOnto(b, TELEPORTS[7][2])
					t.check(b:getPosition() == O.TEST_THREE, "the third teleport (two lit) leads to the third test (" .. b:getPosition():toString() .. ")")
					home(b)
				end,
			},
			{
				label = "the second test, wrong",
				act = function(t, b)
					local states = { O.BASIN_LIT, O.BASIN_UNLIT, O.BASIN_LIT }
					for i, pos in ipairs(O.BASINS) do
						local basin = Tile(pos):getItemById(O.BASIN_LIT) or Tile(pos):getItemById(O.BASIN_UNLIT)
						if basin then
							basin:transform(states[i])
						end
					end
					KM.stepOnto(b, TELEPORTS[6][2])
					t.check(b:getPosition() == O.TEST_ONE, "the second teleport (one lit) with two lit leads back to the first test (" .. b:getPosition():toString() .. ")")
					home(b)
				end,
			},
			-- ------------------------------------------------ the third test
			{
				label = "the third test",
				act = function(t, b)
					local mummies = {}
					for _, c in ipairs(Game.getSpectators(Position(33831, 31624, 9), false, false, 8, 8, 3, 3)) do
						if c:isMonster() and c:getName() == "Mummy" then
							mummies[#mummies + 1] = c
						end
					end
					if #mummies == 0 then
						mummies[1] = Game.createMonster("Mummy", Position(33829, 31624, 9), false, true)
					end
					t.check(#mummies >= 1, "a mummy in the room behind the glass (" .. #mummies .. ")")
					for i = 2, #mummies do
						mummies[i]:teleportTo(Position(33827, 31622 + i, 9))
					end
					mummies[1]:teleportTo(Position(33829, 31624, 9))
					t.check(O.mummyOnStripe(2) and not O.mummyOnStripe(1), "a mummy on the second stripe, none on the first")
					KM.stepOnto(b, TELEPORTS[10][2])
					t.check(b:getPosition() == O.TEST_FOUR, "the second teleport leads to the fourth test (" .. b:getPosition():toString() .. ")")
					home(b)
				end,
			},
			{
				label = "the third test, wrong",
				act = function(t, b)
					t.check(not O.mummyOnStripe(1), "still no mummy on the first stripe")
					KM.stepOnto(b, TELEPORTS[9][2])
					t.check(b:getPosition() == O.TEST_ONE, "the first teleport without a mummy on its stripe leads back to the first test (" .. b:getPosition():toString() .. ")")
					home(b)
				end,
			},
			-- ------------------------------------------------ the fourth test
			{
				label = "the fourth test",
				act = function(t, b)
					local tile = Tile(O.INDICATORS[1])
					for _, id in ipairs(O.INDICATOR_IDS) do
						local indicator = tile:getItemById(id)
						if indicator then
							indicator:transform(O.INDICATOR_IDS[3])
						end
					end
					t.check(O.indicatorKind(1) == 3, "the first row's indicator shows the orange tile")
					local safe = Position(O.PATH_X[3], O.PATH_ROWS[1], 9)
					KM.stepOnto(b, safe, DIRECTION_NORTH)
					t.check(b:getPosition() == safe, "the orange tile of the first row is safe (" .. b:getPosition():toString() .. ")")
					home(b)
				end,
			},
			{
				label = "the fourth test, wrong",
				act = function(t, b)
					-- (the indicators change every few seconds: set again)
					local tile = Tile(O.INDICATORS[1])
					for _, id in ipairs(O.INDICATOR_IDS) do
						local indicator = tile:getItemById(id)
						if indicator then
							indicator:transform(O.INDICATOR_IDS[3])
						end
					end
					t.check(O.indicatorKind(1) == 3, "the first row's indicator shows the orange tile")
					KM.stepOnto(b, Position(O.PATH_X[1], O.PATH_ROWS[1], 9), DIRECTION_NORTH)
					t.check(b:getPosition() == O.TEST_ONE, "the dark tile of the first row leads back to the first test (" .. b:getPosition():toString() .. ")")
					home(b)
				end,
			},
			{
				label = "the doors after the fourth test",
				act = function(t, b)
					local open = useDoor(b, "path", Position(33825, 31603, 9))
					t.check(open and b:getStorageValue(S.PathDoor) == 1, "the door after the fourth test opens")
					closeDoor("path")
					home(b)
				end,
			},
			{
				label = "the shortcut door of the Scorpion Grave's room",
				act = function(t, b)
					local shut = useDoor(b, "scorpion", Position(33825, 31596, 9))
					t.check(not shut and b:getStorageValue(S.ScorpionShortcut) < 1, "the shortcut door stays shut from outside")
					local fromInside = useDoor(b, "scorpion", Position(33823, 31596, 9))
					t.check(fromInside and b:getStorageValue(S.ScorpionShortcut) == 1, "it opens from the Scorpion Grave's room, for good")
					closeDoor("scorpion")
					local later = useDoor(b, "scorpion", Position(33825, 31596, 9))
					t.check(later, "and from outside afterwards")
					closeDoor("scorpion")
					home(b)
				end,
			},
			{
				label = "a door that opens from one side, when the engine refuses the teleport",
				act = function(t, b)
					-- (adversarial review: the door opened and stayed open with nobody in it)
					local door, d = doorItem("scorpion")
					b:teleportTo(Position(33825, 31596, 9))
					local ok = door ~= nil and ogres ~= nil and refusingTeleports(function()
						ogres.onUse(b, door, d[1], { uid = 0, itemid = 0, actionid = 0, type = 0 }, d[1], false)
					end)
					t.check(ok and Tile(d[1]):getItemById(d[2]) ~= nil, "the door closes again when the bot cannot be moved into it")
					closeDoor("scorpion")
					home(b)
				end,
			},
			-- ------------------------------------------------ the Scorpion Grave
			{
				label = "the Scorpion Grave",
				act = function(t, b)
					-- used from the square in front of it (the room is no protection zone), back home in the same tick
					local left = Tile(O.GRAVE_LEFT.pos):getItemById(O.GRAVE_LEFT.id)
					local right = Tile(O.GRAVE_RIGHT.pos):getItemById(O.GRAVE_RIGHT.id)
					local before = #heard
					b:teleportTo(Position(33811, 31599, 9))
					local usedLeft = left ~= nil and use(graveLeft, b, left, O.GRAVE_LEFT.pos, nil, O.GRAVE_LEFT.pos, false)
					b:addHealth(b:getMaxHealth())
					local full = b:getHealth()
					local usedRight = right ~= nil and use(graveRight, b, right, O.GRAVE_RIGHT.pos, nil, O.GRAVE_RIGHT.pos, false)
					local lost = full - b:getHealth()
					t.check(usedLeft and usedRight, "the Scorpion Grave stands there and both sides can be used")
					local beside = b:getPosition()
					home(b)
					t.check(beside == Position(33811, 31599, 9), "the bot stood in front of the grave (" .. beside:toString() .. ")")
					t.check(heard[before + 1] == O.GRAVE_MESSAGE, "the left side: \"" .. tostring(heard[before + 1]) .. "\"")
					t.check(b:getStorageValue(S.Mission) == O.MISSION_GRAVE, "Saideh's mission moves on (Ogres.Mission 2)")
					t.check(questLog(b) == OGRES_LOG.states[2], "the Quest Log: " .. tostring(questLog(b)))
					t.check(lost > 0 and lost <= math.floor(b:getMaxHealth() / 2), "the right side burns up to half the health (" .. lost .. " of " .. b:getMaxHealth() .. ")")
				end,
			},
			-- ------------------------------------------------ the fifth test
			{
				label = "the fifth test",
				act = function(t, b)
					local winner = O.boardWinner()
					local pos
					for _, tp in pairs(O.BOARD_TELEPORTS) do
						if tp.kind == winner then
							pos = tp.pos
						end
					end
					t.check(pos ~= nil, "the board's leading kind has a teleport (" .. tostring(winner) .. ")")
					KM.stepOnto(b, pos)
					t.check(b:getPosition() == O.AFTER_BOARD, "its teleport leads past the board (" .. b:getPosition():toString() .. ")")
					home(b)
				end,
			},
			{
				label = "the fifth test, wrong",
				act = function(t, b)
					local winner = O.boardWinner()
					local pos
					for _, tp in pairs(O.BOARD_TELEPORTS) do
						if tp.kind ~= winner then
							pos = tp.pos
						end
					end
					KM.stepOnto(b, pos)
					t.check(b:getPosition() == O.TEST_ONE, "another kind's teleport leads back to the first test (" .. b:getPosition():toString() .. ")")
					home(b)
				end,
			},
			{
				label = "the door after the fifth test",
				act = function(t, b)
					local shut = useDoor(b, "board", Position(33792, 31626, 9))
					t.check(not shut and b:getStorageValue(S.BoardShortcut) < 1, "the door after the fifth test stays shut from the board's side")
					local open = useDoor(b, "board", Position(33792, 31628, 9))
					t.check(open and b:getStorageValue(S.BoardShortcut) == 1, "the door after the fifth test opens from the south, for good")
					closeDoor("board")
					home(b)
				end,
			},
			-- ------------------------------------------------ the sixth test
			{
				label = "the sixth test: a sparkle",
				act = function(t, b)
					KM.stepOnto(b, O.SPARKLES[1], DIRECTION_EAST)
					t.check(b:getPosition() == O.SPARKLES[1] and b:getStorageValue(S.Labyrinth) == 1, "a first sparkle counts (" .. b:getStorageValue(S.Labyrinth) .. ")")
					home(b)
				end,
			},
			-- (each step moves the bot at most four times: the engine refuses more than 10 teleports a second)
			{
				label = "the sixth test: a sparkle twice",
				act = function(t, b)
					KM.stepOnto(b, O.SPARKLES[1], DIRECTION_EAST)
					t.check(b:getStorageValue(S.LabyrinthFailed) == 1, "the same sparkle again fails the test")
					home(b)
					local lever = Tile(O.LABYRINTH_LEVER):getItemById(9110) or Tile(O.LABYRINTH_LEVER):getItemById(9111)
					local leverAction = KM.captured(captures, "Action", "position", nil)
					local ok = leverAction ~= nil and lever ~= nil
					if ok then
						leverAction.onUse(b, lever, O.LABYRINTH_LEVER, nil, O.LABYRINTH_LEVER, false)
					end
					t.check(ok and b:getStorageValue(S.Labyrinth) == 0 and b:getStorageValue(S.LabyrinthFailed) == 0, "the lever starts the test over")
					-- a login on a sparkle fires its step-in from the same square: no step
					O.onSparkle(b, O.SPARKLES[2], O.SPARKLES[2])
					t.check(b:getStorageValue(S.Labyrinth) == 0 and b:getStorageValue(S.LabyrinthFailed) == 0, "a login on a sparkle is no step")
					-- the quest door's own script: refused without the storage (the bot is not moved)
					local shut = useDoor(b, "sealed")
					t.check(not shut, "the sealed door stays shut")
				end,
			},
			{
				label = "the sixth test: every sparkle once",
				act = function(t, b)
					for _, pos in ipairs(O.SPARKLES) do
						O.onSparkle(b, pos)
					end
					t.check(b:getStorageValue(S.LabyrinthSolved) == 1 and b:getStorageValue(S.LabyrinthFailed) == 0, "every sparkle once solves the labyrinth")
					O.onSparkle(b, O.SPARKLES[1], O.SPARKLES[2])
					t.check(b:getStorageValue(S.LabyrinthSolved) == 1 and b:getStorageValue(S.LabyrinthFailed) == 0, "after that a sparkle changes nothing (no red notes)")
					local open = useDoor(b, "sealed")
					t.check(open, "then the sealed door opens")
					closeDoor("sealed")
					home(b)
				end,
			},
			{
				label = "the stair room's door",
				act = function(t, b)
					local shut = useDoor(b, "labyrinth", Position(33818, 31651, 9))
					t.check(not shut and b:getStorageValue(S.LabyrinthShortcut) < 1, "the stair room's door stays shut from the corridor")
					local shortcut = useDoor(b, "labyrinth", Position(33816, 31651, 9))
					t.check(shortcut and b:getStorageValue(S.LabyrinthShortcut) == 1, "it opens from inside, for good")
					closeDoor("labyrinth")
					home(b)
				end,
			},
			-- ------------------------------------------------ Grave Danger's grave hall
			{
				label = "Grave Danger's grave hall, without the quest",
				act = function(t, b)
					local shut = useDoor(b, "hallSouth")
					local shutNorth = useDoor(b, "hallNorth")
					t.check(not shut and not shutNorth, "the grave hall's doors stay shut without Grave Danger")
				end,
			},
			{
				label = "Grave Danger's grave hall, with the quest",
				act = function(t, b)
					b:setStorageValue(GD_QUESTLINE, 1)
					local south = useDoor(b, "hallSouth")
					closeDoor("hallSouth")
					home(b)
					local north = useDoor(b, "hallNorth")
					closeDoor("hallNorth")
					home(b)
					b:setStorageValue(GD_QUESTLINE, -1)
					t.check(south and north, "both of its doors open for Grave Danger")
				end,
			},
			-- ------------------------------------------------ the report
			{ npc = "Saideh", say = "hi", expect = LINES.greet[1] },
			{
				npc = "Saideh",
				say = "mission",
				expect = function(answers, b)
					local text = table.concat(answers, " ")
					return text:find(LINES.missionReport[1], 1, true) ~= nil and text:find(LINES.missionReport[3], 1, true) ~= nil, text:sub(1, 120)
				end,
			},
			{
				label = "the reward",
				act = function(t, b)
					t.check(b:getStorageValue(S.Mission) == O.MISSION_DONE, "the mission is done (Ogres.Mission 3)")
					local text, done = questLog(b)
					t.check(text == OGRES_LOG.states[3] and done, "the Quest Log: the mission completed: " .. tostring(text))
					t.check(b:getItemCount(O.REWARD_ITEM) == savedBijou + 1, "the Golden Bijou")
					t.check(b:getExperience() - savedExp == O.REWARD_EXPERIENCE, "20,000 experience (" .. (b:getExperience() - savedExp) .. ")")
				end,
			},
			{ npc = "Saideh", say = "mission", expect = false },
			{ npc = "Saideh", say = "bye", expect = nil },
			{ npc = "Saideh", say = "hi", expect = LINES.welcome[1] },
			{
				label = "nothing more",
				act = function(t, b)
					t.check(b:getItemCount(O.REWARD_ITEM) == savedBijou + 1 and b:getExperience() - savedExp == O.REWARD_EXPERIENCE, "the reward came once")
				end,
			},
		},
		finish = function(t, b)
			KM.stopListening()
			if savedVocation ~= nil then
				rawset(Player, "getVocation", savedVocation)
			end
			if teleportStubbed then
				rawset(Player, "teleportTo", savedTeleport)
			end
			for name in pairs(DOORS) do
				closeDoor(name)
			end
			local extra = b:getItemCount(O.REWARD_ITEM) - savedBijou
			if extra > 0 then
				b:removeItem(O.REWARD_ITEM, extra)
			end
			local keys = b:getItemCount(O.CAGE_KEY) - savedKeys
			if keys > 0 then
				b:removeItem(O.CAGE_KEY, keys)
			end
			local exp = b:getExperience() - savedExp
			if exp > 0 then
				b:removeExperience(exp, false)
			end
			KM.restoreStorages(b, saved)
			b:addHealth(b:getMaxHealth())
			b:addMana(b:getMaxMana())
			t.check(b:getItemCount(O.REWARD_ITEM) == savedBijou and b:getItemCount(O.CAGE_KEY) == savedKeys and b:getExperience() == savedExp, "items and experience as before")
		end,
	})
end
