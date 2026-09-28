-- Q1-002: Dark Trails boss rooms (The Ravager, Death Priest Shargon). A wiped team's leftover monsters no longer
-- block the lever, and every fight ends with a kick to the room's exit after 20 minutes. Needs 4 bots.
local DIR = "data-otservbr-global/scripts/quests/dark_trails/"
local ROOMS = {
	{ file = "actions_lever_the_ravager.lua", boss = "The Ravager", center = Position(33487, 32079, 8), exit = Position(33459, 32083, 8), players = {
		Position(33417, 32102, 10), Position(33418, 32102, 10), Position(33419, 32102, 10), Position(33420, 32102, 10) } },
	{ file = "actions_lever_death_priest_shargon.lua", boss = "Death Priest Shargon", center = Position(33487, 32111, 9), exit = Position(33489, 32088, 9), players = {
		Position(33583, 31844, 10), Position(33584, 31844, 10), Position(33585, 31844, 10), Position(33586, 31844, 10), Position(33587, 31844, 10) } },
}

local function findLever(around)
	for dx = -4, 4 do
		for dy = -4, 4 do
			local tile = Tile(Position(around.x + dx, around.y + dy, around.z))
			local lever = tile and (tile:getItemById(2772) or tile:getItemById(2773))
			if lever then
				return lever
			end
		end
	end
end

local function monstersIn(center)
	local n = 0
	for _, c in ipairs(Game.getSpectators(center, false, false, 10, 10, 10, 10)) do
		if c:isMonster() then
			n = n + 1
		end
	end
	return n
end

local function runRoom(t, room, players, finish)
	local lever = findLever(room.players[1])
	if not t.check(lever ~= nil, room.file .. ": lever found") then
		return finish(t)
	end
	lever:transform(2772)
	local action = t.capture(DIR .. room.file)[1]
	-- a wiped team left a monster behind
	Game.createMonster("Rat", room.center, true, true)
	for i, pos in ipairs(room.players) do
		players[i]:teleportTo(pos)
	end
	local scheduled, stopped = {}, {}
	local realAddEvent, realStopEvent = addEvent, stopEvent
	addEvent = function(fn, delay, ...)
		scheduled[#scheduled + 1] = { fn = fn, delay = delay, args = { ... } }
		return 800000 + #scheduled
	end
	stopEvent = function(id)
		stopped[#stopped + 1] = id
	end
	local ok, err = pcall(action.onUse, players[1], lever, lever:getPosition(), nil, lever:getPosition(), false)
	addEvent, stopEvent = realAddEvent, realStopEvent
	t.check(ok, room.file .. ": lever, no Lua error " .. (ok and "" or tostring(err)))
	local inside = 0
	for i = 1, #room.players do
		if players[i]:getPosition():getDistance(room.center) <= 10 then
			inside = inside + 1
		end
	end
	t.check(inside == #room.players, room.file .. ": the team is in the room despite the leftover monster (" .. inside .. ")")
	local kick = scheduled[1]
	t.check(kick and kick.fn == clearBossRoom and kick.delay == 20 * 60 * 1000, room.file .. ": a 20-minute kick is scheduled")
	if kick then
		kick.fn(unpack(kick.args))
		local out = 0
		for i = 1, #room.players do
			if players[i]:getPosition() == room.exit then
				out = out + 1
			end
		end
		t.check(out == #room.players and monstersIn(room.center) == 0, room.file .. ": the kick sends the team to the exit and clears the room")
	end
	-- the next team cancels the old kick
	lever:transform(2772)
	for i, pos in ipairs(room.players) do
		players[i]:teleportTo(pos)
	end
	scheduled, stopped = {}, {}
	addEvent = function(fn, delay, ...)
		scheduled[#scheduled + 1] = { fn = fn, delay = delay, args = { ... } }
		return 0
	end
	stopEvent = function(id)
		stopped[#stopped + 1] = id
	end
	pcall(action.onUse, players[1], lever, lever:getPosition(), nil, lever:getPosition(), false)
	addEvent, stopEvent = realAddEvent, realStopEvent
	t.check(stopped[1] == 800001, room.file .. ": the next team's lever cancels the previous kick")
	if scheduled[1] then
		scheduled[1].fn(unpack(scheduled[1].args))
	end
	lever:transform(2772)
	t.after(1500, finish) -- the engine limits teleports in a row
end

return function(t)
	local players, homes = { t.player }, { t.player:getPosition() }
	for i = 1, 4 do
		local bot = Player("Bot Tester " .. i)
		if not t.check(bot ~= nil, "Bot Tester " .. i .. " is online") then
			return t.done()
		end
		players[i + 1], homes[i + 1] = bot, bot:getPosition()
	end
	runRoom(t, ROOMS[1], players, function(t)
		runRoom(t, ROOMS[2], players, function(t)
			for i, p in ipairs(players) do
				p:teleportTo(homes[i])
			end
			t.done()
		end)
	end)
end
