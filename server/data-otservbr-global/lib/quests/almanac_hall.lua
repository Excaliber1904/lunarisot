-- LunarisOT (2026-10-05): The Almanac of the Dark Orders, the Hall of Phases (mission 5; the design
-- deploy/quests/almanac-of-the-dark-orders.md 3.7, 3.8, 7.3-7.6, 10.8; the map world/custom/lunaris-hall-of-phases.otbm
-- and deploy/quests/almanac-map-notes.md). Extends `Almanac` (lib/quests/almanac.lua, loaded before): the moon's road
-- (the tracer, a pure function), the wings and their locks, the mirrors, the light players see (D-AL31), the success,
-- the four fires and every way in and out, the doors, the lectern and Antirra's echo. Scripts:
-- scripts/quests/almanac/almanac_items.lua and almanac_places.lua.
local A = Almanac

-- ------------------------------------------------------------------------------------------------- the tracer

-- the wing as the design draws it (3.8), the same grid as deploy/maps/hall-of-phases/beam-squares.php and
-- hop_build.lua: x east 0-20, y south 0-20; # wall, . floor, S statue, a-m mirrors, F W N X reliefs, > v < slits, @ seal
A.ROAD = {
	GRID = {
		"#####################",
		"#.........#.........#",
		"#.SS......#..l...m..#",
		"#.SS..F.a.#.........#",
		"#.........#.........#",
		"#....c..b.>..d......#",
		"#.........#.........#",
		"#.........#..W......#",
		"#.........#..e.f....#",
		"#.........#.........#",
		"#####v#########v#v###",
		"#.........#.........#",
		"#.........#.........#",
		"#.........#....g.h..#",
		"#.........#.........#",
		"#.....j...<...N..i..#",
		"#.........#.........#",
		"@..X..k...#.........#",
		"#.........#.........#",
		"#.........#.........#",
		"#####################",
	},
	START = { 4, 3 }, -- the light leaves the statue here, going east
	DOORS = { { 10, 9 }, { 18, 10 }, { 10, 12 }, { 8, 10 } }, -- the players' doors between the chambers
	RELIEF = { F = "full", W = "waning", N = "new", X = "waxing" },
	SLIT = { [">"] = true, ["v"] = true, ["<"] = true },
	-- which relief each chamber holds, and the phase that must be lit before the light may enter it
	CHAMBER_PHASE = { FULL = "full", WANING = "waning", NEW = "new", WAXING = "waxing" },
	BEFORE = { NEW = "waning", WAXING = "new" },
}
local GRID = A.ROAD.GRID

local function cell(x, y)
	local row = GRID[y + 1]
	return row and row:sub(x + 1, x + 1) or "#"
end
A.ROAD.cell = cell

function A.ROAD.chamber(x, y)
	if y < 10 then
		return x < 10 and "FULL" or "WANING"
	end
	return x < 10 and "WAXING" or "NEW"
end

-- "/" turns east->north, north->east, west->south, south->west; "\" east->south, south->east, west->north, north->west
local function turn(mirror, dx, dy)
	if mirror == "/" then
		return -dy, -dx
	end
	return dy, dx
end

--- Traces the light through a wing for the given mirror settings (letter -> "/" or "\"). Returns:
---   squares   every floor square the light crosses, in order ({ x, y })
---   runs      the straight runs ({ x1, y1, x2, y2 }: from the start or a mirror to the next mirror or the last square)
---   reliefs   the reliefs it crosses, in order ("full", ...)
---   chambers  the chambers it enters, in order ("FULL", ...); litBefore[chamber] = the reliefs lit before it entered
---   outOfOrder the first chamber entered before its phase may be ("NEW" before the waning relief, "WAXING" before
---             the new one), or nil
---   result    "seal" (it reaches the seal), "wall" or "loop"; last = the last floor square; doorHits = beam squares
---             on a players' door (the design: never)
function A.trace(settings)
	local x, y, dx, dy = A.ROAD.START[1], A.ROAD.START[2], 1, 0
	local out = { squares = {}, runs = {}, reliefs = {}, chambers = { "FULL" }, litBefore = {}, result = "wall", doorHits = 0 }
	local runStart = { x, y }
	local seen = {}
	for _ = 1, 400 do
		local c = cell(x, y)
		if c == "#" then
			out.hit = { x, y }
			break
		end
		if c == "@" then
			out.result = "seal"
			out.hit = { x, y }
			break
		end
		out.squares[#out.squares + 1] = { x, y }
		out.last = { x, y }
		for _, d in ipairs(A.ROAD.DOORS) do
			if d[1] == x and d[2] == y then
				out.doorHits = out.doorHits + 1
			end
		end
		local chamber = A.ROAD.chamber(x, y)
		if out.chambers[#out.chambers] ~= chamber and not A.ROAD.SLIT[c] then
			out.chambers[#out.chambers + 1] = chamber
			if not out.litBefore[chamber] then
				local lit = {}
				for i, r in ipairs(out.reliefs) do
					lit[i] = r
				end
				out.litBefore[chamber] = lit
				local need = A.ROAD.BEFORE[chamber]
				if need and not out.outOfOrder and not table.contains(lit, need) then
					out.outOfOrder = chamber
				end
			end
		end
		if A.ROAD.RELIEF[c] then
			out.reliefs[#out.reliefs + 1] = A.ROAD.RELIEF[c]
		end
		local setting = settings[c]
		if setting then
			out.runs[#out.runs + 1] = { runStart[1], runStart[2], x, y }
			runStart = { x, y }
			dx, dy = turn(setting, dx, dy)
		end
		x, y = x + dx, y + dy
		local key = x .. "," .. y .. "," .. dx .. "," .. dy
		if seen[key] then
			out.result = "loop"
			break
		end
		seen[key] = true
	end
	if out.last then
		out.runs[#out.runs + 1] = { runStart[1], runStart[2], out.last[1], out.last[2] }
	end
	return out
end

--- How many reliefs the light lit in the moon's order (the first n of A.PHASES, in order).
function A.litInOrder(trace)
	local n = 0
	for i, phase in ipairs(A.PHASES) do
		if trace.reliefs[i] == phase then
			n = i
		else
			break
		end
	end
	return n
end

--- The 13 mirror letters, a-m.
A.ROAD.LETTERS = { "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m" }

-- ------------------------------------------------------------------------------------------------- the messages

-- design 3.8 and 5.9 (all ours, D-AL20); the three marked "ours, C3" are short lines the design leaves open (to confirm)
A.MSG.TURN = "You turn the mirror."
A.MSG.RELIEF_LIT = "Moonlight falls on the relief of the %s moon. The carving begins to glow."
A.MSG.OUT_OF_ORDER = {
	waxing = "The relief of the waxing moon flickers and goes dark. The moon cannot wax before she has waned.",
	new = "The relief of the new moon flickers and goes dark. The moon must wane before she is new.",
}
A.MSG.WALL = "The moonlight spills against the wall and fades."
A.MSG.SUCCESS = "The light runs along the moon's road. One after another the reliefs blaze: the full moon, the waning moon, the new moon, the waxing moon."
A.MSG.SEAL_OPENS = "Silver light floods the seal of the inner hall. With a sound like a held breath let go, the stone slides aside."
A.MSG.GATE_COLD = "The Gate of Phases is cold. Others walk the moon's road now. Come back in a little while."
A.MSG.WING_TIMEOUT = "The moonlight fades. The hall sends you back to its gate."
A.MSG.DOOR_REMEMBERS = "The moon's road remembers you."
A.MSG.DOOR_SEALED = "The door seems to be sealed against unwanted intruders." -- CipSoft's quest door line (quest_door.lua)
A.MSG.GATE_STONES = "Stand on one of the five stones before the gate." -- ours, C3
A.MSG.SEAL_STILL = "The seal does not move." -- ours, C3
A.VOICE = {
	road = "Who walks the moon's road in my house?",
	echo = { "So the reader has come to read.", "Read on, little reader. The next binding night is tonight. And tomorrow night. And every night after." },
}

-- ------------------------------------------------------------------------------------------------- moving players

local function sendAll(players, text)
	for _, p in ipairs(players) do
		p:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
	end
end
A.sendAll = sendAll

--- Moves a player on the next dispatcher cycle (a player can arrive on a field by teleport, and the engine refuses a
--- teleport started while another is processed: An Ancient Feud's mosaics do the same).
function A.movePlayer(player, destination, text)
	local playerId = player:getId()
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	addEvent(function()
		local p = Player(playerId)
		if p and p:teleportTo(destination) then
			destination:sendMagicEffect(CONST_ME_TELEPORT)
			if text then
				p:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
			end
		end
	end, 0)
end

-- ------------------------------------------------------------------------------------------------- the wings

A.WING_TIME = 15 * 60 -- seconds a team may walk the moon's road (design 3.8)
A.ROAD_TICK = 250 -- milliseconds between two frames of the light
A.wings = {}
for w = 1, #A.POS.wings do
	A.wings[w] = { id = w, announced = {} }
end

--- A wing's squares with its passage (wing squares -4..20 x 0..20).
function A.wingArea(w)
	local o = A.POS.wings[w]
	return { from = Position(o.x - 4, o.y, o.z), to = Position(o.x + 20, o.y + 20, o.z) }
end

function A.wingAt(pos)
	for w = 1, #A.POS.wings do
		if A.inArea(pos, A.wingArea(w)) then
			return w
		end
	end
	return nil
end

--- The players in a wing (its zone: almanac_places.lua makes it).
function A.wingPlayers(w)
	local zone = Zone("almanac.wing" .. w)
	return zone and zone:getPlayers() or {}
end

local function mirrorItem(w, letter)
	return A.itemsOn(A.wingPos(w, A.WING.mirrors[letter]), { A.ITEM.MIRROR_BACKSLASH, A.ITEM.MIRROR_SLASH })[1]
end

local function sealItem(w)
	return A.itemsOn(A.wingPos(w, A.WING.seal), { A.ITEM.SEAL_CLOSED, A.ITEM.SEAL_OPEN })[1]
end
A.sealItem = sealItem

--- The mirror settings of a wing, read from its mirrors on the map.
function A.wingSettings(w)
	local settings = {}
	for letter in pairs(A.WING.mirrors) do
		local item = mirrorItem(w, letter)
		settings[letter] = item and A.MIRROR_SETTING[item:getId()] or A.WING.start[letter]
	end
	return settings
end

-- a transform keeps an item's attributes within one type (the standing mirror, the quest door): set again to be sure
local function redressMirror(item)
	item:setActionId(A.AID.MIRROR)
	item:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, A.LOOK.mirror)
end

local function setSeal(item, open)
	if not item then
		return
	end
	item:transform(open and A.ITEM.SEAL_OPEN or A.ITEM.SEAL_CLOSED)
	item:setActionId(A.AID.SEAL)
	A.dressObject(item, "seal of the inner hall", "the", A.LOOK.seal)
	if open then
		item:removeAttribute(ITEM_ATTRIBUTE_DESCRIPTION)
	end
end

--- A wing back to its start: the mirrors in the start settings, the seal closed, no team (design 3.8 "How it resets").
function A.wingReset(w)
	local state = A.wings[w]
	for letter in pairs(A.WING.mirrors) do
		local item = mirrorItem(w, letter)
		local want = A.MIRROR_ID[A.WING.start[letter]]
		if item and item:getId() ~= want then
			item:transform(want)
			redressMirror(item)
		end
	end
	local seal = sealItem(w)
	if seal and seal:getId() == A.ITEM.SEAL_OPEN then
		setSeal(seal, false)
	end
	if state.timer then
		stopEvent(state.timer)
	end
	state.team, state.timer, state.startedAt, state.trace, state.solved = nil, nil, nil, nil, false
	state.announced = {}
end

--- A free wing: one without a team, or whose team is gone (nobody in it any more).
function A.freeWing()
	for w = 1, #A.POS.wings do
		local state = A.wings[w]
		if state.team and #A.wingPlayers(w) == 0 then
			A.wingReset(w)
		end
		if not state.team then
			return w
		end
	end
	return nil
end

--- Is this player part of the team that holds a wing?
function A.inWingTeam(w, player)
	local state = A.wings[w]
	return state.team ~= nil and state.team[player:getGuid()] == true
end

--- The Gate of Phases (aid 41105): the team on its five stones to a free wing (design 3.7, 10.8; the beta: D-AL32).
function A.onGate(player, item)
	local pos = player:getPosition()
	local onStone = false
	for _, stone in ipairs(A.POS.gateStones) do
		onStone = onStone or stone == pos
	end
	if not onStone then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.GATE_STONES)
		return true
	end
	local team = {}
	for _, stone in ipairs(A.POS.gateStones) do
		local tile = Tile(stone)
		local creature = tile and tile:getTopCreature()
		local member = creature and creature:getPlayer()
		if member then
			team[#team + 1] = member
		end
	end
	for _, member in ipairs(team) do
		if not A.betaAllowed(member) then
			sendAll({ player }, A.MSG.BETA_CLOSED)
			if member:getId() ~= player:getId() then
				member:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.BETA_CLOSED)
			end
			item:getPosition():sendMagicEffect(CONST_ME_POFF)
			return true
		end
	end
	local w = A.freeWing()
	if not w then
		sendAll(team, A.MSG.GATE_COLD)
		item:getPosition():sendMagicEffect(CONST_ME_POFF)
		return true
	end
	A.wingStart(w, team)
	return true
end

--- A team enters a wing: the wing reset, the team in FULL, 15 minutes, the light.
function A.wingStart(w, team)
	A.wingReset(w)
	local state = A.wings[w]
	state.team = {}
	for _, member in ipairs(team) do
		state.team[member:getGuid()] = true
	end
	state.startedAt = os.time()
	local startedAt = state.startedAt
	for i, member in ipairs(team) do
		local destination = A.wingPos(w, A.WING.arrival[i])
		member:getPosition():sendMagicEffect(CONST_ME_ICEAREA)
		member:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_ICEAREA)
	end
	state.timer = addEvent(A.wingTimeout, A.WING_TIME * 1000, w, startedAt)
	A.wingRetrace(w, nil)
	A.roadStart()
	return true
end

--- 15 minutes are up: whoever is still in the wing goes back to the gate; the wing resets.
function A.wingTimeout(w, startedAt)
	local state = A.wings[w]
	if state.startedAt ~= startedAt then
		return
	end
	state.timer = nil
	local players = A.wingPlayers(w)
	sendAll(players, A.MSG.WING_TIMEOUT)
	for _, p in ipairs(players) do
		p:teleportTo(A.POS.gateHallBack)
		A.POS.gateHallBack:sendMagicEffect(CONST_ME_TELEPORT)
	end
	A.wingReset(w)
end

--- The last player left a wing (its zone's afterLeave): the wing is free again.
function A.onWingLeft(w)
	if A.wings[w].team and #A.wingPlayers(w) == 0 then
		A.wingReset(w)
	end
end

--- Traces a wing's light again and tells its players what changed (design 3.8 "Every action and its feedback").
--- `turned` = a mirror was turned (the wall's and the out-of-order lines come only then).
function A.wingRetrace(w, turned)
	local state = A.wings[w]
	local trace = A.trace(A.wingSettings(w))
	state.trace = trace
	local players = A.wingPlayers(w)
	for i = 1, A.litInOrder(trace) do
		local phase = A.PHASES[i]
		if not state.announced[phase] then
			state.announced[phase] = true
			sendAll(players, string.format(A.MSG.RELIEF_LIT, phase))
		end
	end
	if turned then
		if trace.outOfOrder then
			local phase = A.ROAD.CHAMBER_PHASE[trace.outOfOrder]
			local pos = A.wingPos(w, A.WING.reliefs[phase])
			for _, p in ipairs(players) do
				pos:sendMagicEffect(CONST_ME_POFF, p)
			end
			sendAll(players, A.MSG.OUT_OF_ORDER[phase])
		end
		if trace.result == "wall" then
			sendAll(players, A.MSG.WALL)
		end
	end
	if trace.result == "seal" and not state.solved then
		A.wingSolved(w)
	end
	return trace
end

--- Antirra speaks where she is not: an unseen echo says the line at `pos` and is gone in the same moment (the
--- players near `pos` read "Antirra Grayhound says: ...").
function A.antirraSays(text, pos)
	local echo = Game.createMonster(A.ECHO, pos, true, true)
	if not echo then
		logger.warn("[Almanac] no room for Antirra's voice near {}", pos:toString())
		return false
	end
	local invisible = Condition(CONDITION_INVISIBLE)
	invisible:setParameter(CONDITION_PARAM_TICKS, 2000)
	echo:addCondition(invisible)
	echo:say(text, TALKTYPE_MONSTER_SAY, false, nil, pos)
	echo:remove()
	return true
end

--- The seal opens (design 3.8 "Success sequence"): the reliefs blaze in order, the statue, two seconds later the
--- seal slides aside and Antirra's voice; every player in the wing on stage 4 moves to stage 5, every one gets Seal 2.
function A.wingSolved(w)
	local state = A.wings[w]
	state.solved = true
	local startedAt = state.startedAt
	sendAll(A.wingPlayers(w), A.MSG.SUCCESS)
	local function still()
		return A.wings[w].startedAt == startedAt
	end
	for i, phase in ipairs(A.PHASES) do
		addEvent(function()
			if still() then
				A.wingPos(w, A.WING.reliefs[phase]):sendMagicEffect(CONST_ME_HOLYAREA)
			end
		end, (i - 1) * 500)
	end
	addEvent(function()
		if still() then
			A.wingPos(w, A.WING.statue):sendMagicEffect(CONST_ME_HOLYAREA)
		end
	end, 2000)
	addEvent(function()
		if not still() then
			return
		end
		local seal = sealItem(w)
		setSeal(seal, true)
		A.wingPos(w, A.WING.seal):sendMagicEffect(CONST_ME_HOLYAREA)
		local players = A.wingPlayers(w)
		sendAll(players, A.MSG.SEAL_OPENS)
		A.antirraSays(A.VOICE.road, A.wingPos(w, { -1, 17 }))
		for _, p in ipairs(players) do
			A.setSeal(p, 2)
			if A.stage(p) == A.STAGE.CHART then
				A.setStage(p, A.STAGE.ROAD)
			end
		end
	end, 4000)
end

--- A standing mirror of a wing turned (Use, or the client's Rotate through the guard): the other setting, the light
--- drawn again at once.
function A.onMirror(player, item)
	local pos = item:getPosition()
	local next = item:getId() == A.ITEM.MIRROR_BACKSLASH and A.ITEM.MIRROR_SLASH or A.ITEM.MIRROR_BACKSLASH
	item:transform(next)
	redressMirror(item)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.TURN)
	local w = A.wingAt(pos)
	if w and A.wings[w].team then
		A.wingRetrace(w, true)
		A.drawRoad(w, 0, true)
	end
	return true
end

-- ------------------------------------------------------------------------------------------------- the light (D-AL31)

-- The whole road as the website's hero picture shows it (owner, D-AL31): a glint of ice on every square the light
-- crosses (each square once a second, a quarter of them each frame, so the light seems to flow), every 2 seconds the
-- beam along each straight run, the reliefs lit in order glowing, the place where the light ends. Only the players in
-- the wing are sent it (no spectator search: three wings at once stay light on the server), and a square a creature
-- stands on gets no glint (players in the road stay visible).
A.roadEvent = nil
A.roadFrame = 0

function A.drawRoad(w, frame, full)
	local state = A.wings[w]
	local trace = state.trace
	local players = A.wingPlayers(w)
	if not trace or #players == 0 then
		return
	end
	local function fx(pos, effect)
		for _, p in ipairs(players) do
			pos:sendMagicEffect(effect, p)
		end
	end
	for i, sq in ipairs(trace.squares) do
		if full or (i + frame) % 4 == 0 then
			local pos = A.wingPos(w, sq)
			local tile = Tile(pos)
			if not (tile and tile:getTopCreature()) then
				fx(pos, CONST_ME_ICEATTACK)
			end
		end
	end
	if full or frame % 8 == 0 then
		for _, r in ipairs(trace.runs) do
			local from, to = A.wingPos(w, { r[1], r[2] }), A.wingPos(w, { r[3], r[4] })
			for _, p in ipairs(players) do
				from:sendDistanceEffect(to, CONST_ANI_SMALLICE, p)
			end
		end
		for i = 1, A.litInOrder(trace) do
			fx(A.wingPos(w, A.WING.reliefs[A.PHASES[i]]), CONST_ME_MAGIC_BLUE)
		end
		if trace.hit then
			fx(A.wingPos(w, trace.hit), CONST_ME_ICEAREA)
		end
	end
end

function A.roadTick()
	A.roadEvent = nil
	A.roadFrame = A.roadFrame + 1
	local any = false
	for w, state in ipairs(A.wings) do
		if state.team then
			any = true
			local ok, err = pcall(A.drawRoad, w, A.roadFrame, false)
			if not ok then
				logger.error("[Almanac] the light of wing {}: {}", w, tostring(err))
			end
		end
	end
	if any then
		A.roadEvent = addEvent(A.roadTick, A.ROAD_TICK)
	end
end

function A.roadStart()
	if not A.roadEvent then
		A.roadEvent = addEvent(A.roadTick, A.ROAD_TICK)
	end
end

-- ------------------------------------------------------------------------------------------------- the four fires, the ways

--- The four fires of the ritual room in Drefia (aid 41104, design 3.7): with Antaly's chart on stage 4+ they flare
--- north, east, south, west and the floor gives way to the crypt (Seal 1); a player the crypt knows needs no chart;
--- anyone else sees an ordinary fire.
function A.onFires(player, item)
	if A.seal(player) >= 1 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.FIRES_REMEMBER)
		item:getPosition():sendMagicEffect(CONST_ME_HOLYAREA)
		A.movePlayer(player, A.POS.vestibule)
		return true
	end
	if A.stage(player) < A.STAGE.CHART or not A.carries(player, A.ITEMS.chart.aid) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.FIRES_PLAIN)
		return true
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.FIRES_CHART)
	for i, fire in ipairs(A.POS.fires) do
		addEvent(function()
			for x = fire.from.x, fire.to.x do
				for y = fire.from.y, fire.to.y do
					Position(x, y, fire.from.z):sendMagicEffect(CONST_ME_HOLYAREA)
				end
			end
		end, (i - 1) * 300)
	end
	local playerId = player:getId()
	addEvent(function()
		local p = Player(playerId)
		if not p then
			return
		end
		A.setSeal(p, 1)
		A.POS.ritualRoom:sendMagicEffect(CONST_ME_HOLYAREA)
		if p:teleportTo(A.POS.vestibule) then
			A.POS.vestibule:sendMagicEffect(CONST_ME_TELEPORT)
		end
	end, 1300)
	return true
end

--- The crypt's ways in and out (each a "magic field" with a step-in script by action id: map notes 6).
A.WAYS = {
	[41106] = function(player) -- the vestibule's moonlight down to the Gate of Phases (Seal 1+)
		if A.seal(player) >= 1 then
			A.movePlayer(player, A.POS.gateHall, A.MSG.MOONLIGHT_DOWN)
		end
	end,
	[41130] = function(player) -- the gate hall's moonlight back up
		A.movePlayer(player, A.POS.vestibule, A.MSG.MOONLIGHT_UP)
	end,
	[41131] = function(player) -- the vestibule's way out to the four fires
		A.movePlayer(player, A.POS.ritualRoom, A.MSG.WAY_OUT)
	end,
	[41112] = function(player) -- a wing's passage into the inner hall (one way)
		A.movePlayer(player, A.POS.innerHall)
	end,
	[41114] = function(player) -- the inner hall's way to the gate hall
		A.movePlayer(player, A.POS.gateHallBack)
	end,
	[41132] = function(player) -- the binding circle's way out
		A.movePlayer(player, A.POS.gateHallBack)
	end,
	[41133] = function(player) -- a wing's way back to the gate hall (gives up the attempt)
		A.movePlayer(player, A.POS.gateHallBack)
	end,
}

function A.onWay(player, item)
	local way = A.WAYS[item:getActionId()]
	if way then
		way(player)
	end
	return true
end

-- ------------------------------------------------------------------------------------------------- the doors

--- A wing's seal (aid 41109): the light opens it, never a hand. Open, it stays open for the team until the wing resets.
function A.onSeal(player, item)
	if item:getId() == A.ITEM.SEAL_CLOSED then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.SEAL_STILL)
	end
	return true
end

--- The Door of Phases (aid 41113, a quest door): for those who walked the moon's road (Seal 2; the beta: D-AL32).
function A.doorAllowed(player)
	return A.seal(player) >= 2 and A.betaAllowed(player)
end

function A.onDoor(player, item, toPosition)
	if item:getId() ~= A.ITEM.SEAL_CLOSED then
		return true
	end
	if not A.doorAllowed(player) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, (A.seal(player) >= 2 and not A.betaAllowed(player)) and A.MSG.BETA_CLOSED or A.MSG.DOOR_SEALED)
		return true
	end
	item:transform(A.ITEM.SEAL_OPEN)
	item:setActionId(A.AID.DOOR)
	A.dressObject(item, "Door of Phases", "the", nil)
	item:getPosition():sendSingleSoundEffect(SOUND_EFFECT_TYPE_ACTION_OPEN_DOOR)
	player:teleportTo(toPosition, true)
	local kv = A.kv(player)
	if not kv:get("door-remembered") then
		kv:set("door-remembered", true)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.DOOR_REMEMBERS)
	end
	return true
end

--- Stepping into the open Door of Phases: only those it opens for (others are pushed back, as any quest door does).
function A.onDoorStepIn(player, item, position, fromPosition)
	if A.doorAllowed(player) then
		return true
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.DOOR_SEALED)
	player:teleportTo(fromPosition, true)
	return false
end

--- Leaving the Door of Phases: it closes behind the last one (Canary's closing door: anything lying in the doorway is
--- moved aside first).
function A.onDoorStepOut(creature, item, position)
	local tile = Tile(position)
	if not tile or tile:getCreatureCount() > 0 or item:getId() ~= A.ITEM.SEAL_OPEN then
		return true
	end
	local aside = Position(position.x + 1, position.y, position.z)
	local query = Tile(aside) and Tile(aside):queryAdd(creature) or RETURNVALUE_NOTPOSSIBLE
	if query ~= RETURNVALUE_NOERROR then
		aside = Position(position.x, position.y + 1, position.z)
	end
	position:relocateTo(aside)
	item:transform(A.ITEM.SEAL_CLOSED)
	item:setActionId(A.AID.DOOR)
	A.dressObject(item, "Door of Phases", "the", nil)
	return true
end

-- ------------------------------------------------------------------------------------------------- the lectern

A.ECHO = "antirra's echo" -- the monster type of her image and her unseen voice (monster/quests/almanac/antirras_echo.lua)
A.ECHO_TIME = 5000
A.echoId = nil

--- Antirra's echo by the lectern (design 3.7): her image appears, says two lines and fades after five seconds.
function A.showEcho()
	if A.echoId and Monster(A.echoId) then
		return false
	end
	local pos
	for _, d in ipairs({ { 0, -1 }, { -1, -1 }, { 1, -1 }, { -1, 0 }, { 1, 0 }, { 0, 1 } }) do
		local p = Position(A.POS.lectern.x + d[1], A.POS.lectern.y + d[2], A.POS.lectern.z)
		local tile = Tile(p)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:getTopCreature() then
			pos = p
			break
		end
	end
	local echo = pos and Game.createMonster(A.ECHO, pos, false, true)
	if not echo then
		return false
	end
	A.echoId = echo:getId()
	pos:sendMagicEffect(CONST_ME_ICEAREA)
	echo:say(A.VOICE.echo[1], TALKTYPE_MONSTER_SAY)
	local echoId = echo:getId()
	addEvent(function()
		local e = Monster(echoId)
		if e then
			e:say(A.VOICE.echo[2], TALKTYPE_MONSTER_SAY)
		end
	end, 2000)
	addEvent(function()
		local e = Monster(echoId)
		if e then
			e:getPosition():sendMagicEffect(CONST_ME_POFF)
			e:remove()
		end
		if A.echoId == echoId then
			A.echoId = nil
		end
	end, A.ECHO_TIME)
	return true
end

--- The lectern (aid 41110): before the binding is broken the almanac is chained in moonlight (on stage 5 her echo
--- appears: stage 6); after the kill (stage 10) it gives the almanac of the Dark Orders once, and again while none is
--- held.
function A.onLectern(player, item)
	local stage = A.stage(player)
	if stage == A.STAGE.DESTROYED then
		if not A.carries(player, A.ITEMS.darkAlmanac.aid) then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.LECTERN_TAKE)
			A.giveItem(player, "darkAlmanac")
		end
		return true
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.LECTERN_FROST)
	A.POS.lectern:sendMagicEffect(CONST_ME_ICEAREA)
	if stage == A.STAGE.ROAD then
		A.showEcho()
		A.setStage(player, A.STAGE.ECHO)
	end
	return true
end

-- ------------------------------------------------------------------------------------------------- the beta (D-AL32)

-- /almanac (gamemasters): who may walk the moon's road and face Antirra while the beta runs. The catacombs stay open
-- to everyone; the Gate of Phases, the Door of Phases and the lever open for invited testers. The gate is on until the
-- launch by itself (HallOfFame.settings.launch); "gate off|on" overrides it, "gate auto" goes back to the date.
-- "moon full|normal" lets testers meet Antirra's full or normal moon on any day (A.isFullMoon: the next lever pulls
-- and the almanac of the moon's line); it ends by itself after MOON_OVERRIDE_SECONDS, "moon auto" ends it at once.
A.STAFF_HELP = "/almanac status | invite <name> | uninvite <name> | gate on|off|auto | moon full|normal|auto"
A.MOON_OVERRIDE_SECONDS = 2 * 60 * 60

function A.staffCommand(player, param)
	local words = {}
	for w in tostring(param or ""):gmatch("%S+") do
		words[#words + 1] = w
	end
	local verb = (words[1] or "status"):lower()
	local rest = table.concat(words, " ", 2)
	if verb == "status" then
		local mode = kv.scoped(A.KV_SCOPE):get("beta-gate") or "auto"
		local invited = {}
		for _, p in ipairs(Game.getPlayers()) do
			if p:getStorageValue(A.STORAGE.BetaInvite) == 1 then
				invited[#invited + 1] = p:getName()
			end
		end
		local moon, untilTime = A.moonOverride()
		local moonText = moon and string.format("%s by a gamemaster for %d more minutes", moon, math.ceil((untilTime - os.time()) / 60)) or ((A.isFullMoon() and "full" or "not full") .. " by the date")
		return true, string.format("Almanac beta gate: %s (%s). Invited and online: %s. The moon: %s.", A.betaGateActive() and "closed to the uninvited" or "open to everyone", mode, #invited > 0 and table.concat(invited, ", ") or "nobody", moonText)
	elseif verb == "invite" or verb == "uninvite" then
		local target = rest ~= "" and Player(rest) or nil
		if not target then
			return false, "No player online called " .. (rest ~= "" and rest or "that") .. ". " .. A.STAFF_HELP
		end
		if verb == "invite" then
			target:setStorageValue(A.STORAGE.BetaInvite, 1)
			target:sendTextMessage(MESSAGE_EVENT_ADVANCE, "A gamemaster invited you to the Hall of Phases' puzzle and boss for the beta.")
			return true, target:getName() .. " may now use the Gate of Phases, the Door of Phases and the lever."
		end
		target:setStorageValue(A.STORAGE.BetaInvite, -1)
		return true, target:getName() .. " is no longer invited."
	elseif verb == "gate" then
		local mode = (words[2] or ""):lower()
		if mode ~= "on" and mode ~= "off" and mode ~= "auto" then
			return false, A.STAFF_HELP
		end
		if mode == "auto" then
			kv.scoped(A.KV_SCOPE):remove("beta-gate")
		else
			kv.scoped(A.KV_SCOPE):set("beta-gate", mode)
		end
		return true, string.format("Almanac beta gate: %s (%s).", A.betaGateActive() and "closed to the uninvited" or "open to everyone", mode)
	elseif verb == "moon" then
		local mode = (words[2] or ""):lower()
		if mode ~= "full" and mode ~= "normal" and mode ~= "auto" then
			return false, A.STAFF_HELP
		end
		local store = kv.scoped(A.KV_SCOPE)
		if mode == "auto" then
			store:remove("moon")
			store:remove("moon-until")
			return true, "Antirra's moon follows the date again (" .. (A.isFullMoon() and "full" or "not full") .. " now)."
		end
		store:set("moon", mode)
		store:set("moon-until", os.time() + A.MOON_OVERRIDE_SECONDS)
		return true, string.format("Antirra's moon is %s for the next %d minutes (the next lever pulls; \"/almanac moon auto\" ends it).", mode, A.MOON_OVERRIDE_SECONDS / 60)
	end
	return false, A.STAFF_HELP
end

-- ------------------------------------------------------------------------------------------------- logins

--- A player who logs in inside a wing that no longer holds their team goes to the vestibule (design 7.5).
function A.onLoginPlace(player)
	local w = A.wingAt(player:getPosition())
	if w and not A.inWingTeam(w, player) and player:getGroup():getId() < GROUP_TYPE_GAMEMASTER then
		player:teleportTo(A.POS.vestibule)
		return true
	end
	return false
end
