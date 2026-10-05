-- The Ancient Tombs Quest end to end (P0-E, 2026-10-05; P0-E2 the same day: the rules of the sources; the truth sheet
-- deploy/quests/truth/the-ancient-tombs.md, the details in p0e2_tombs.lua). Bot Tester 1 goes through every step of the
-- seven pharaohs and Ashmunrah through the quest's own handlers on the real map items: the eight coal basins (a scarab
-- coin with the bot on the flame), Thalas' eight shared levers, his poison tile (the mark) and the Cobra, Dipthrah's
-- eleven levers, the eight right doors walked and his room, Mahrdis' room, Vashresamun's instruments, Morguthis' seven
-- blue flames, Omruc's maze and rooms, Rahemos' hats (math.random fixed for the test) and his door, each pharaoh's pass
-- item (a 100% drop) on his forcefield to his own treasure room, each sarcophagus once, Ashmunrah's six shared levers
-- (back after each player) and the helmet table: the seven pieces make the Helmet of the Ancients, used on a small ruby
-- it is enchanted. The teleports into the tombs are recorded, not done (the bot never stands among pharaohs); it stands
-- on a coal basin's flame and beside the Cobra for one step each. Puts back: every quest storage and KV key, the items,
-- the levers, the poison tile, the doors, the counter, its place, health, poison and Hidden Powers.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 200 tombs_full
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local S = Storage.Quest.U7_4.TheAncientTombs
local T = TheAncientTombs
local KEYS = {}
for _, v in pairs(S) do
	if type(v) == "number" then
		KEYS[#KEYS + 1] = v
	end
end
for uid = 50949, 50955 do
	KEYS[#KEYS + 1] = uid -- the sarcophagi (quest_system1: the unique id is the storage)
end
local PIECES = { 3222, 3223, 3224, 3225, 3226, 3227, 3228 }
local PASS = { 3235, 3236, 3237, 3238, 3239, 3240, 3241 }
local ITEMS = { 3042, 3030, 3229, 3230, 3595 }
for _, id in ipairs(PIECES) do
	ITEMS[#ITEMS + 1] = id
end
for _, id in ipairs(PASS) do
	ITEMS[#ITEMS + 1] = id
end
local COBRA = Position(33366, 32855, 14)
local THALAS_ROOM = Position(33396, 32836, 14)
local POISON_TILE = Position(33362, 32811, 14)
local COUNTER = Position(33198, 32876, 11)
local HAT_DOOR = Position(33122, 32765, 14)

-- the pharaohs: name, pass item, forcefield (uid, place), treasure room, exit, sarcophagus (uid, place), piece, mission
local PHARAOHS = {
	{ name = "Omruc", pass = 3239, ff = 3953, ffPos = Position(33195, 33002, 14), room = Position(33186, 33012, 14), exit = Position(33025, 32868, 8), sarc = 50953, sarcPos = Position(33186, 33010, 14), piece = 3228, mission = "OmrucsTreasure", done = 2 },
	{ name = "Thalas", pass = 3238, ff = 3951, ffPos = Position(33396, 32852, 14), room = Position(33349, 32827, 14), exit = Position(33282, 32744, 8), sarc = 50951, sarcPos = Position(33349, 32825, 14), piece = 3223, mission = "ThalasTreasure", done = 2 },
	{ name = "Dipthrah", pass = 3241, ff = 3955, ffPos = Position(33103, 32590, 15), room = Position(33126, 32591, 15), exit = Position(33131, 32566, 8), sarc = 50952, sarcPos = Position(33126, 32589, 15), piece = 3226, mission = "DiphtrahsTreasure", done = 3 },
	{ name = "Mahrdis", pass = 3240, ff = 3952, ffPos = Position(33191, 32959, 15), room = Position(33174, 32934, 15), exit = Position(33250, 32832, 8), sarc = 50950, sarcPos = Position(33174, 32932, 15), piece = 3222, mission = "MahrdisTreasure", done = 2 },
	{ name = "Vashresamun", pass = 3236, ff = 3956, ffPos = Position(33116, 32656, 15), room = Position(33145, 32665, 15), exit = Position(33206, 32592, 8), sarc = 50949, sarcPos = Position(33145, 32663, 15), piece = 3225, mission = "VashresamunsTreasure", done = 3 },
	{ name = "Morguthis", pass = 3237, ff = 3950, ffPos = Position(33174, 32694, 14), room = Position(33182, 32714, 14), exit = Position(33231, 32705, 8), sarc = 50954, sarcPos = Position(33182, 32712, 14), piece = 3224, mission = "MorguthisTreasure", done = 2 },
	{ name = "Rahemos", pass = 3235, ff = 3954, ffPos = Position(33073, 32781, 14), room = Position(33041, 32774, 14), exit = Position(33133, 32642, 8), sarc = 50955, sarcPos = Position(33041, 32772, 14), piece = 3227, mission = "RahemosTreasure", done = 2 },
}

local saved
local function storage(bot, key)
	return bot:getStorageValue(S[key] or key)
end

-- calls fn with the bot's teleports recorded instead of done
local function withoutTeleports(bot, fn)
	local real = rawget(Player, "teleportTo")
	local went = {}
	rawset(Player, "teleportTo", function(self, pos, ...)
		if self:getId() == bot:getId() then
			went[#went + 1] = Position(pos.x, pos.y, pos.z)
			return true
		end
		return real(self, pos, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Player, "teleportTo", real)
	if not ok then
		error(err, 2)
	end
	return went
end

-- the server messages the bot got while fn ran
local function messagesOf(bot, fn)
	local got = {}
	local real = rawget(Player, "sendTextMessage")
	rawset(Player, "sendTextMessage", function(self, kind, text, ...)
		if self:getId() == bot:getId() then
			got[#got + 1] = tostring(text)
		end
		return real(self, kind, text, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Player, "sendTextMessage", real)
	if not ok then
		error(err, 2)
	end
	return got
end

local function captured(t, file)
	return t.capture("data-otservbr-global/scripts/quests/the_ancient_tombs/" .. file)[1]
end

-- a MoveEvent's stepIn for the bot on a map item found by unique id (none: by action id) at pos; returns the teleports
local function stepIn(t, bot, file, pos, uid, aid)
	local item
	for _, i in ipairs(Tile(pos) and Tile(pos):getItems() or {}) do
		if (uid and i:getUniqueId() == uid) or (aid and i:getActionId() == aid) then
			item = i
		end
	end
	if not item then
		local ground = Tile(pos) and Tile(pos):getGround()
		if ground and ((uid and ground:getUniqueId() == uid) or (aid and ground:getActionId() == aid)) then
			item = ground
		end
	end
	if not t.check(item ~= nil, string.format("%s: the map item (%s %d) at %d,%d,%d", file, uid and "uid" or "aid", uid or aid, pos.x, pos.y, pos.z)) then
		return {}
	end
	local from = Position(pos.x, pos.y + 1, pos.z)
	local handler = captured(t, file)
	return withoutTeleports(bot, function()
		handler.onStepIn(bot, item, pos, from)
	end)
end

local function leverItem(pos)
	return Tile(pos):getItemById(2772) or Tile(pos):getItemById(2773)
end

local function pullLevers(t, bot, room, count)
	local handler = captured(t, "actions_active_teleport_switches.lua")
	for i = 1, count do
		local lever = leverItem(room.levers[i])
		if lever and lever:getId() == 2772 then
			handler.onUse(bot, lever, room.levers[i], nil, room.levers[i], false)
		end
	end
end

local function leversOff(room)
	for _, pos in ipairs(room.levers) do
		local lever = Tile(pos):getItemById(2773)
		if lever then
			lever:transform(2772)
		end
	end
end

-- a coal basin: the bot on its flame, a scarab coin onto the basin (the real additem event), the teleport recorded
local function coalBasin(uid, flame, to, label, extra)
	return {
		act = function(t, bot)
			local basin
			for x = flame.x - 3, flame.x + 3 do
				for y = flame.y - 3, flame.y + 3 do
					local tile = Tile(Position(x, y, flame.z))
					local b = tile and tile:getItemById(2114)
					if b and b:getUniqueId() == uid then
						basin = b
					end
				end
			end
			if not t.check(basin ~= nil, label .. ": the coal basin (uid " .. uid .. ") beside the flame") then
				return
			end
			bot:teleportTo(flame)
			-- the coin put on the basin: its additem event (the basin's id, 2114) takes it and sends the bot on
			local went = withoutTeleports(bot, function()
				Game.createItem(3042, 1, basin:getPosition())
			end)
			local left = Tile(basin:getPosition()):getItemById(3042)
			t.check(left == nil, label .. ": the basin takes the coin")
			if left then
				left:remove()
			end
			bot:teleportTo(saved.home)
			local ok = #went == 1 and went[1] == to and storage(bot, "DefaultStart") == 1
			if extra then
				ok = ok and storage(bot, extra[1]) == extra[2]
			end
			t.check(ok, string.format("%s: a scarab coin on the basin, the bot on the flame goes to %d,%d,%d%s", label, to.x, to.y, to.z, extra and (" (" .. extra[1] .. " " .. extra[2] .. ")") or ""))
		end,
		label = label,
	}
end

local function act(label, fn)
	return { act = fn, label = label }
end

local steps = {
	-- the coal basins (each tomb's deeper part)
	coalBasin(9033, Position(33097, 32816, 13), Position(33093, 32824, 13), "basin 9033"),
	coalBasin(9034, Position(33293, 32742, 13), Position(33299, 32742, 13), "basin 9034"),
	coalBasin(9035, Position(33073, 32590, 13), Position(33080, 32588, 13), "Dipthrah's basin", { "DiphtrahsTreasure", 1 }),
	coalBasin(9036, Position(33240, 32856, 13), Position(33246, 32850, 13), "Mahrdis' basin", { "MahrdisTreasure", 1 }),
	coalBasin(9037, Position(33276, 32553, 14), Position(33271, 32553, 14), "basin 9037"),
	coalBasin(9038, Position(33234, 32692, 13), Position(33234, 32687, 13), "basin 9038"),
	coalBasin(9039, Position(33135, 32683, 12), Position(33130, 32683, 12), "basin 9039"),
	coalBasin(9040, Position(33162, 32831, 10), Position(33158, 32832, 10), "Ashmunrah's basin"),
	act("a coal basin wants a scarab coin", function(t, bot)
		local flame = Position(33097, 32816, 13)
		bot:teleportTo(flame)
		local went = withoutTeleports(bot, function()
			Game.createItem(3031, 1, Position(33098, 32816, 13))
		end)
		bot:teleportTo(saved.home)
		local gold = Tile(Position(33098, 32816, 13)):getItemById(3031)
		t.check(#went == 0 and gold ~= nil, "a gold coin on the basin does nothing")
		if gold then
			gold:remove()
		end
	end),

	-- Thalas: eight shared levers, the poison tile, the Cobra
	act("Thalas' levers", function(t, bot)
		pullLevers(t, bot, T.THALAS, 7)
		local went = stepIn(t, bot, "movements_enter_thalas_teleport_switches_done.lua", Position(33393, 32802, 14), 50135)
		t.check(#went == 1 and went[1] == Position(33393, 32803, 14), "seven of eight levers: the teleport sends back")
		pullLevers(t, bot, T.THALAS, 8)
		went = stepIn(t, bot, "movements_enter_thalas_teleport_switches_done.lua", Position(33393, 32802, 14), 50135)
		t.check(#went == 1 and went[1] == Position(33367, 32805, 14) and storage(bot, "ThalasTreasure") == 1, "all eight on: the teleport takes the bot on (ThalasTreasure 1)")
		leversOff(T.THALAS)
		went = stepIn(t, bot, "movements_enter_thalas_teleport_switches_done.lua", Position(33393, 32802, 14), 50135)
		t.check(#went == 1 and went[1] == Position(33393, 32803, 14), "the levers fallen back: closed again")
	end),
	act("Thalas' poison tile", function(t, bot)
		stepIn(t, bot, "movements_enter_thalas_poison_tile.lua", POISON_TILE, 50136)
		t.check(bot:getCondition(CONDITION_POISON) ~= nil, "the stone tile poisons (the mark of the cobra)")
		local pressed = Tile(POISON_TILE):getItemById(420)
		if pressed then
			pressed:transform(419)
		end
		-- the Cobra's greeting sends a poisoned player into Thalas' room: recorded, not done
		saved.ownTeleport = rawget(Player, "teleportTo") -- usually nil: teleportTo is a Creature method
		saved.realTeleport = saved.ownTeleport or Creature.teleportTo
		saved.cobraWent = {}
		local real, botId = saved.realTeleport, bot:getId()
		rawset(Player, "teleportTo", function(self, pos, ...)
			if self:getId() == botId and pos == THALAS_ROOM then
				saved.cobraWent[#saved.cobraWent + 1] = pos
				return true
			end
			return real(self, pos, ...)
		end)
	end),
	{ npc = "Cobra", say = "hi", expect = false },
	act("the Cobra's way", function(t, bot)
		rawset(Player, "teleportTo", saved.ownTeleport)
		saved.realTeleport = nil
		t.check(#saved.cobraWent == 1, "poisoned, the Cobra sends the bot to Thalas (\"Venture the path of decay!\")")
		bot:removeCondition(CONDITION_POISON)
	end),
	{ npc = "Cobra", say = "hi", expect = "Begone! Hissssss! You bear not the mark of the cobra!" },

	-- Dipthrah: eleven shared levers, the door riddle walked, his room
	act("Dipthrah's levers, doors and room", function(t, bot)
		pullLevers(t, bot, T.DIPTHRAH, 10)
		local went = stepIn(t, bot, "movements_enter_diprath_teleport_switche_done.lua", Position(33083, 32569, 13), 50137)
		t.check(#went == 1 and went[1] == Position(33083, 32570, 13), "ten of eleven levers right: the teleport sends back")
		pullLevers(t, bot, T.DIPTHRAH, 11)
		went = stepIn(t, bot, "movements_enter_diprath_teleport_switche_done.lua", Position(33083, 32569, 13), 50137)
		t.check(#went == 1 and went[1] == Position(33083, 32568, 14) and storage(bot, "DiphtrahsTreasure") == 2, "all eleven right: through (DiphtrahsTreasure 2)")
		leversOff(T.DIPTHRAH)
		went = stepIn(t, bot, "movements_enter_diprath_room.lua", Position(33073, 32603, 15), 40083)
		t.check(#went == 1 and went[1] ~= Position(33092, 32590, 15), "the room without the door riddle: sent back")
		local doors = captured(t, "movements_dipthrah_riddle_doors.lua")
		local D = T.DOORS
		doors.onStepIn(bot, nil, Position(D.walls[2].x, D.walls[2].y, D.z), Position(D.walls[2].x, D.walls[2].y + 1, D.z))
		t.check(storage(bot, "Diprath_sign2") ~= 1, "the second wall's right door first: no step")
		for _, wall in ipairs(D.walls) do
			local door = Tile(Position(wall.x, wall.y, D.z))
			if t.check(door and (door:getItemById(D.door) or door:getItemById(D.door + 1)) ~= nil, "the right door at " .. wall.x .. "," .. wall.y .. " opens like the others") then
				doors.onStepIn(bot, nil, Position(wall.x, wall.y, D.z), Position(wall.x, wall.y + 1, D.z))
			end
		end
		t.check(storage(bot, "Diprath_sign8") == 1, "the eight right doors walked in their order")
		went = stepIn(t, bot, "movements_enter_diprath_room.lua", Position(33073, 32603, 15), 40083)
		t.check(#went == 1 and went[1] == Position(33092, 32590, 15), "then the room")
	end),

	-- Mahrdis' room (after his coal basin)
	act("Mahrdis' room", function(t, bot)
		local went = stepIn(t, bot, "movements_enter_mahrdis_room.lua", Position(33183, 32757, 15), 40084)
		t.check(#went == 1 and went[1] == Position(33190, 32947, 15), "Mahrdis' room (his basin was used)")
	end),

	-- Vashresamun: the instruments in their order
	act("Vashresamun's instruments and room", function(t, bot)
		local went = stepIn(t, bot, "movements_enter_vashresamun_specific.lua", Position(33117, 32627, 15), 40090)
		t.check(#went == 1 and went[1] == Position(33194, 32665, 15) and storage(bot, "VashresamunsTreasure") == 1, "to the instruments (VashresamunsTreasure 1)")
		local byId = {}
		for _, pos in ipairs({ Position(33188, 32660, 15), Position(33189, 32660, 15), Position(33190, 32660, 15), Position(33191, 32660, 15), Position(33188, 32669, 15), Position(33189, 32669, 15), Position(33190, 32669, 15), Position(33191, 32669, 15) }) do
			for _, item in ipairs(Tile(pos):getItems()) do
				if item:getActionId() == 12106 then
					byId[item:getId()] = { item = item, pos = pos }
				end
			end
		end
		local handler = captured(t, "actions_ruins_instruments.lua")
		local wrong
		for id, entry in pairs(byId) do
			if id ~= 3255 and id ~= 3261 and id ~= 3258 and id ~= 3260 and id ~= 3257 then
				wrong = entry
			end
		end
		if wrong then
			local said = messagesOf(bot, function()
				handler.onUse(bot, wrong.item, wrong.pos, nil, wrong.pos, false)
			end)
			t.check(said[1] == "You played it wrong, now you must begin with the first again!", "a wrong instrument: " .. tostring(said[1]))
		end
		local said = {}
		for _, id in ipairs({ 3255, 3261, 3258, 3260, 3257 }) do
			local entry = byId[id]
			if t.check(entry ~= nil, "instrument " .. id .. " is there") then
				for _, m in ipairs(messagesOf(bot, function()
					handler.onUse(bot, entry.item, entry.pos, nil, entry.pos, false)
				end)) do
					said[#said + 1] = m
				end
			end
		end
		t.check(storage(bot, "VashresamunsDoor") == 1 and storage(bot, "VashresamunsTreasure") == 2 and said[#said] == "You played them in the correct order and got access through the door!", "the five in their order: the door (" .. tostring(said[#said]) .. ")")
		went = stepIn(t, bot, "movements_enter_vashresamun_room.lua", Position(33178, 32664, 15), 40091)
		t.check(#went == 1 and went[1] == Position(33129, 32657, 15), "Vashresamun's room")
	end),

	-- Morguthis: the seven blue flames
	act("Morguthis' flames", function(t, bot)
		local went = stepIn(t, bot, "movements_enter_morguthis_room.lua", Position(33238, 32644, 14), 40085)
		t.check(#went == 1 and went[1] == Position(33259, 32707, 13) and storage(bot, "MorguthisTreasure") == 1, "into the arena (MorguthisTreasure 1)")
		went = stepIn(t, bot, "movements_step_morguthis_blue_flames.lua", Position(33263, 32668, 13), 50146)
		t.check(#went == 1 and went[1] ~= Position(33163, 32694, 14), "the last teleport before the flames: sent back")
		local flames = { { 50139, Position(33252, 32703, 15) }, { 50140, Position(33270, 32667, 15) }, { 50141, Position(33245, 32686, 15) }, { 50142, Position(33275, 32685, 14) }, { 50143, Position(33279, 32682, 14) }, { 50144, Position(33263, 32681, 14) }, { 50145, Position(33269, 32698, 14) } }
		for _, flame in ipairs(flames) do
			stepIn(t, bot, "movements_step_morguthis_blue_flames.lua", flame[2], flame[1])
		end
		went = stepIn(t, bot, "movements_step_morguthis_blue_flames.lua", Position(33263, 32668, 13), 50146)
		t.check(#went == 1 and went[1] == Position(33163, 32694, 14), "all seven flames: to Morguthis")
	end),

	-- Omruc: the maze, his rooms
	act("Omruc's way", function(t, bot)
		local went = stepIn(t, bot, "movements_enter_omruc_specific.lua", Position(33109, 33009, 14), 40086)
		t.check(#went == 1 and went[1] == Position(33205, 32955, 14) and storage(bot, "OmrucsTreasure") == 1, "to the invisible maze (OmrucsTreasure 1)")
		went = stepIn(t, bot, "movements_peninsula_tomb_maze.lua", Position(33147, 32873, 11), nil, 12101)
		t.check(#went == 1, "a wrong square of the maze sends back")
		went = stepIn(t, bot, "movements_enter_omruc_room.lua", Position(33206, 32982, 14), 40087)
		t.check(#went == 1 and went[1] == Position(33207, 33002, 14), "Omruc's room")
	end),

	-- Rahemos: the hats
	act("Rahemos' hats", function(t, bot)
		local went = stepIn(t, bot, "movements_enter_rahemos_levers.lua", Position(33130, 32736, 14), 40088)
		t.check(#went == 1 and went[1] == Position(33124, 32760, 14) and storage(bot, "RahemosTreasure") == 1, "to the hats (RahemosTreasure 1)")
		local handler = t.capture("data-otservbr-global/scripts/quests/the_ancient_tombs/actions_oasis_lever_door.lua")[1]
		local leverPos = Position(33118, 32762, 14)
		local lever = Tile(leverPos):getItemById(2772)
		local realRandom = math.random
		math.random = function()
			return 2
		end
		local said = messagesOf(bot, function()
			handler.onUse(bot, lever, leverPos, nil, leverPos, false)
		end)
		math.random = realRandom
		t.check(said[1] == "You guessed wrong! Take this! Carrot changed now the Hat!", "a wrong hat: " .. tostring(said[1]))
		bot:addHealth(bot:getMaxHealth())
		math.random = function()
			return 1
		end
		said = messagesOf(bot, function()
			handler.onUse(bot, lever, leverPos, nil, leverPos, false)
		end)
		math.random = realRandom
		t.check(said[1] == "You found the carrot! The door is open!" and storage(bot, "RahemosHatsDoor") == 1, "the carrot: the door's key (RahemosHatsDoor 1)")
		local door = Tile(HAT_DOOR):getItemById(1662)
		local questDoor = t.capture("data/scripts/actions/doors/quest_door.lua")[1]
		went = withoutTeleports(bot, function()
			questDoor.onUse(bot, door, HAT_DOOR, nil, HAT_DOOR, false)
		end)
		t.check(Tile(HAT_DOOR):getItemById(1663) ~= nil and #went == 1 and went[1] == HAT_DOOR, "the door opens for the carrot's finder")
		local open = Tile(HAT_DOOR):getItemById(1663)
		if open then
			open:transform(1662)
		end
		went = stepIn(t, bot, "movements_enter_rahemos_room.lua", Position(33120, 32811, 15), 40089)
		t.check(#went == 1 and went[1] == Position(33086, 32781, 14), "Rahemos' room")
	end),

	-- each pharaoh's pass item, his forcefield, his treasure room
	act("the pharaohs' pass items and treasure rooms", function(t, bot)
		local tp = captured(t, "movements_tomb_teleport.lua")
		local sarc = t.capture("data-otservbr-global/scripts/actions/other/others/quest_system1.lua")[1]
		for _, p in ipairs(PHARAOHS) do
			local drop = false
			for _, loot in ipairs(MonsterType(p.name):getLoot()) do
				drop = drop or (loot.itemId == p.pass and loot.chance >= 100000)
			end
			t.check(drop, p.name .. " always drops his " .. ItemType(p.pass):getName())
			local ff = QW.itemByUid(p.ffPos, p.ff)
			if t.check(ff ~= nil, p.name .. "'s forcefield (uid " .. p.ff .. ")") then
				local went = withoutTeleports(bot, function()
					tp.onStepIn(bot, ff, p.ffPos, p.ffPos)
				end)
				t.check(#went == 1 and went[1] == p.exit, p.name .. "'s forcefield without the pass item: out to his tomb's entrance")
				bot:addItem(p.pass, 1)
				went = withoutTeleports(bot, function()
					tp.onStepIn(bot, ff, p.ffPos, p.ffPos)
				end)
				t.check(#went == 1 and went[1] == p.room and bot:getItemCount(p.pass) == saved.items[p.pass], p.name .. "'s forcefield with the " .. ItemType(p.pass):getName() .. ": his own treasure room (" .. p.room.x .. "," .. p.room.y .. "," .. p.room.z .. "), the item taken")
			end
			local box = QW.itemByUid(p.sarcPos, p.sarc)
			if t.check(box ~= nil, p.name .. "'s sarcophagus (uid " .. p.sarc .. ")") then
				local said = messagesOf(bot, function()
					sarc.onUse(bot, box, p.sarcPos, nil, p.sarcPos, false)
				end)
				t.check(bot:getItemCount(p.piece) == saved.items[p.piece] + 1 and said[1] == "You have found " .. QuestChest.describe(p.piece) .. "." and storage(bot, p.mission) == p.done, p.name .. "'s sarcophagus: " .. tostring(said[1]) .. " (" .. p.mission .. " " .. storage(bot, p.mission) .. ")")
				said = messagesOf(bot, function()
					sarc.onUse(bot, box, p.sarcPos, nil, p.sarcPos, false)
				end)
				t.check(said[1] == "The sarcophagus is empty." and bot:getItemCount(p.piece) == saved.items[p.piece] + 1, "once only: " .. tostring(said[1]))
			end
		end
	end),

	-- Ashmunrah: six shared levers, back after each player who passes; the helmet table
	act("Ashmunrah's levers", function(t, bot)
		pullLevers(t, bot, T.ASHMUNRAH, 5)
		local went = stepIn(t, bot, "movements_enter_ashmunrah_teleport_switche_done.lua", Position(33179, 32890, 11), 50138)
		t.check(#went == 1 and went[1] == Position(33179, 32891, 11), "five of six levers: sent back")
		pullLevers(t, bot, T.ASHMUNRAH, 6)
		went = stepIn(t, bot, "movements_enter_ashmunrah_teleport_switche_done.lua", Position(33179, 32890, 11), 50138)
		t.check(#went == 1 and went[1] == Position(33198, 32885, 11), "all six: to the treasure room")
		t.check(T.leversOn(T.ASHMUNRAH) == 0, "the teleport took one player: the six levers are back for the next one")
		went = stepIn(t, bot, "movements_enter_ashmunrah_teleport_switche_done.lua", Position(33179, 32890, 11), 50138)
		t.check(#went == 1 and went[1] == Position(33179, 32891, 11), "the next player must pull them again")
		-- a lever flips back and forth
		local handler = captured(t, "actions_active_teleport_switches.lua")
		local first = T.ASHMUNRAH.levers[1]
		handler.onUse(bot, leverItem(first), first, nil, first, false)
		t.check(leverItem(first):getId() == 2773 and handler.onUse(bot, leverItem(first), first, nil, first, false) and leverItem(first):getId() == 2772, "a lever pulled twice is back")
		leversOff(T.ASHMUNRAH)
	end),
	act("the Helmet of the Ancients", function(t, bot)
		local counter = Tile(COUNTER):getItemById(2344)
		if not t.check(counter ~= nil and counter:getActionId() == 40040, "the small stone table (aid 40040)") then
			return
		end
		for i, id in ipairs(PIECES) do
			bot:removeItem(id, 1)
			Game.createItem(id, 1, COUNTER) -- the table's additem event, as a piece put on it
			if i < #PIECES then
				t.check(Tile(COUNTER):getItemById(3229) == nil, "piece " .. i .. " of 7 on the table: no helmet yet")
			end
		end
		local left = 0
		for _, id in ipairs(PIECES) do
			left = left + (Tile(COUNTER):getItemById(id) and 1 or 0)
		end
		t.check(Tile(COUNTER):getItemById(3229) ~= nil and left == 0, "the seven pieces make the Helmet of the Ancients")
		local ruby = Game.createItem(3030, 1, COUNTER)
		t.check(Tile(COUNTER):getItemById(3230) == nil, "a small ruby laid beside it does nothing")
		local helmet = Tile(COUNTER):getItemById(3229)
		saved.hiddenPowers = bot:hasAchievement("Hidden Powers")
		t.capture("data-otservbr-global/scripts/quests/the_ancient_tombs/actions_helmet_enchant.lua")[1].onUse(bot, helmet, COUNTER, ruby, COUNTER, false)
		local enchanted = Tile(COUNTER):getItemById(3230)
		t.check(enchanted ~= nil and Tile(COUNTER):getItemById(3030) == nil and bot:hasAchievement("Hidden Powers"), "used on a small ruby it is enchanted (Hidden Powers)")
		for _, id in ipairs({ 3229, 3230, 3030 }) do
			local item = Tile(COUNTER):getItemById(id)
			if item then
				item:remove()
			end
		end
		-- the seven pass items (what the table used to ask for) make nothing
		for _, id in ipairs(PASS) do
			Game.createItem(id, 1, COUNTER)
		end
		t.check(Tile(COUNTER):getItemById(3229) == nil, "the seven pass items on the table make nothing")
		for _, id in ipairs(PASS) do
			local item = Tile(COUNTER):getItemById(id)
			if item then
				item:remove()
			end
		end
	end),
	act("the Quest Log", function(t, bot)
		local questId = Game.getQuestIdByName("The Ancient Tombs")
		local open = {}
		for index, mission in ipairs(Game.getQuest(questId).missions) do
			if not bot:missionIsCompleted(questId, index) then
				open[#open + 1] = mission.name
			end
		end
		t.check(#open == 0, "the Quest Log: all seven missions completed" .. (#open > 0 and (" (open: " .. table.concat(open, ", ") .. ")") or ""))
	end),
}

return function(t)
	QW.run(t, {
		npcs = { Cobra = COBRA },
		steps = steps,
		setup = function(t, bot)
			saved = { storages = {}, items = {}, home = bot:getPosition(), kv = {} }
			local kv = bot:kv():scoped("the-ancient-tombs")
			for _, key in ipairs({ "poem-read", "cobra-mark" }) do
				saved.kv[key] = kv:get(key)
			end
			for _, key in ipairs(KEYS) do
				saved.storages[key] = bot:getStorageValue(key)
				bot:setStorageValue(key, -1)
			end
			for _, id in ipairs(ITEMS) do
				saved.items[id] = bot:getItemCount(id)
			end
			leversOff(T.THALAS)
			leversOff(T.DIPTHRAH)
			leversOff(T.ASHMUNRAH)
		end,
		finish = function(t, bot)
			if saved.realTeleport then
				rawset(Player, "teleportTo", saved.ownTeleport)
			end
			for key, value in pairs(saved.storages) do
				bot:setStorageValue(key, value)
			end
			local kv = bot:kv():scoped("the-ancient-tombs")
			for _, key in ipairs({ "poem-read", "cobra-mark" }) do
				if saved.kv[key] == nil then
					kv:remove(key)
				else
					kv:set(key, saved.kv[key])
				end
			end
			if saved.hiddenPowers == false and bot:hasAchievement("Hidden Powers") then
				bot:removeAchievement("Hidden Powers")
			end
			for id, count in pairs(saved.items) do
				local now = bot:getItemCount(id)
				if now > count then
					bot:removeItem(id, now - count)
				end
			end
			bot:removeCondition(CONDITION_POISON)
			bot:addHealth(bot:getMaxHealth())
			leversOff(T.THALAS)
			leversOff(T.DIPTHRAH)
			leversOff(T.ASHMUNRAH)
			local pressed = Tile(POISON_TILE):getItemById(420)
			if pressed then
				pressed:transform(419)
			end
			local door = Tile(HAT_DOOR):getItemById(1663)
			if door then
				door:transform(1662) -- the hats' door, opened without walking through
			end
			for _, id in ipairs({ 3229, 3230, 3030, 3222, 3223, 3224, 3225, 3226, 3227, 3228, 3235, 3236, 3237, 3238, 3239, 3240, 3241 }) do
				local item = Tile(COUNTER):getItemById(id)
				if item then
					item:remove()
				end
			end
			local wrong = {}
			for id, count in pairs(saved.items) do
				if bot:getItemCount(id) ~= count then
					wrong[#wrong + 1] = id .. ":" .. bot:getItemCount(id)
				end
			end
			t.check(#wrong == 0, "the bot is as before (items)" .. (#wrong > 0 and (": " .. table.concat(wrong, " ")) or ""))
		end,
	})
end
