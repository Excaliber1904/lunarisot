-- Killing in the Name of... (P0-C2, quest lane 2, 2026-10-07; truth sheet deploy/quests/truth/killing-in-the-name-of.md):
-- the boss rooms of scripts/quests/killing_in_the_name_of/movements_boss.lua, read from the file itself.
--   1. Each room's box (centerPosition, rangeX, rangeY: where the script looks for players and monsters) holds the whole
--      room: every square a walk from the arrival square reaches (8 directions, no wall or other solid thing in the
--      way) lies inside it. Eight boxes missed squares, so a player there was not seen (a second player could enter)
--      and was not sent out.
--   2. A real entry with the room's storage at 1: Bot Tester 1 steps onto the teleport (the real step-in), lands on the
--      arrival square inside the box, the boss stands inside the box, the storage is 2. The bot leaves in the same
--      tick, the boss and anything new in the room are removed, the storage goes back.
--   3. A visit owns its room (the Snapper's): the first visit's ten-minute timer, run after a second visit started,
--      leaves the second visit's boss alone; a second entry removes the boss the first left; the second visit's
--      timer clears the room. (OTServBR's timer cleared every monster in the room, whoever's.)
-- The ten-minute timers of the test's visits are caught (none is left running). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 150 kn_boss_rooms (lane 2: -Server 2)
local FILE = "/scripts/quests/killing_in_the_name_of/movements_boss.lua"
local TEN_MINUTES = 60 * 10 * 1000
local GAP = 1500

local function readBosses()
	local f = io.open(DATA_DIRECTORY .. FILE, "rb")
	if not f then
		return nil, "cannot open " .. DATA_DIRECTORY .. FILE
	end
	local src = f:read("*a")
	f:close()
	local block = src:match("local bosses = (%b{})")
	if not block then
		return nil, "no bosses table"
	end
	local chunk, err = loadstring("return " .. block)
	if not chunk then
		return nil, err
	end
	return chunk()
end

local function inBox(room, p)
	local c = room.centerPosition
	return p.z == c.z and math.abs(p.x - c.x) <= room.rangeX and math.abs(p.y - c.y) <= room.rangeY
end

local function label(room)
	return type(room.bossName) == "table" and "the pirates" or room.bossName
end

local function bossNames(room)
	local names = {}
	for _, n in ipairs(type(room.bossName) == "table" and room.bossName or { room.bossName }) do
		names[n:lower()] = true
	end
	return names
end

local function walkable(pos)
	local tile = Tile(pos)
	return tile ~= nil and tile:getGround() ~= nil and not tile:hasFlag(TILESTATE_BLOCKSOLID)
end

-- every square reached from the arrival square; nil when the walk leaves the area (an open room)
local function roomSquares(room)
	local start = room.playerPosition
	local seen, list, queue, head = {}, {}, { start }, 1
	seen[start.x .. "," .. start.y] = true
	while head <= #queue do
		local p = queue[head]
		head = head + 1
		list[#list + 1] = p
		if #list > 3000 or math.abs(p.x - room.centerPosition.x) > 40 or math.abs(p.y - room.centerPosition.y) > 40 then
			return nil
		end
		for dx = -1, 1 do
			for dy = -1, 1 do
				if dx ~= 0 or dy ~= 0 then
					local n = Position(p.x + dx, p.y + dy, p.z)
					local key = n.x .. "," .. n.y
					if not seen[key] and walkable(n) then
						seen[key] = true
						queue[#queue + 1] = n
					end
				end
			end
		end
	end
	return list
end

-- onto `target` by one step from a free square beside it, as a player walks onto a teleport: a teleport straight onto
-- it makes the room script's own teleport a recursive one, which the engine refuses ("Blocked recursive teleport")
local function stepOnto(bot, target)
	for _, d in ipairs({ { 0, 1, DIRECTION_NORTH }, { 0, -1, DIRECTION_SOUTH }, { 1, 0, DIRECTION_WEST }, { -1, 0, DIRECTION_EAST } }) do
		local from = Position(target.x + d[1], target.y + d[2], target.z)
		local tile = Tile(from)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() then
			bot:teleportTo(from)
			if bot:getPosition() == from then
				bot:move(d[3])
				return true
			end
		end
	end
	return false
end

local function monstersInBox(room)
	local found = {}
	for _, c in ipairs(Game.getSpectators(room.centerPosition, false, false, room.rangeX, room.rangeX, room.rangeY, room.rangeY)) do
		if c:isMonster() and inBox(room, c:getPosition()) then
			found[#found + 1] = c
		end
	end
	return found
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local bosses, err = readBosses()
	if not t.check(type(bosses) == "table" and #bosses > 0, "the rooms read from movements_boss.lua (" .. tostring(bosses and #bosses or err) .. ")") then
		return t.done()
	end
	local botId = bot:getId()
	local home = bot:getPosition()
	-- the steps onto the Svargrond rooms' teleports leave snow, which counts toward the achievement Snowbunny
	-- (data/scripts/movements/snow.lua): its counter is put back too
	local savedSnow = bot:kv():scoped("achievements"):get("Snowbunny-progress")

	-- the timers of the test's visits: caught, not scheduled (only the boss rooms' own: movements_boss.lua's, or
	-- OTServBR's clearBossRoom; every other script's ten-minute timer goes through)
	local realAddEvent = addEvent
	local timers = {}
	addEvent = function(fn, delay, ...)
		local info = type(fn) == "function" and debug.getinfo(fn, "S") or nil
		local rooms = fn == clearBossRoom or (info and info.source and info.source:find("movements_boss.lua", 1, true))
		if delay == TEN_MINUTES and rooms then
			timers[#timers + 1] = { fn = fn, args = { ... } }
			return 0
		end
		return realAddEvent(fn, delay, ...)
	end

	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		addEvent = realAddEvent
		local b = Player(botId)
		if b then
			b:teleportTo(home)
			local achievements = b:kv():scoped("achievements")
			if savedSnow == nil then
				achievements:remove("Snowbunny-progress")
			else
				achievements:set("Snowbunny-progress", savedSnow)
			end
		end
		t.done()
	end

	-- 1. the boxes against the map
	local open, outside = {}, {}
	for _, room in ipairs(bosses) do
		local squares = roomSquares(room)
		if not squares then
			open[#open + 1] = label(room)
		else
			local out = {}
			for _, p in ipairs(squares) do
				if not inBox(room, p) then
					out[#out + 1] = string.format("%d,%d", p.x, p.y)
				end
			end
			if #out > 0 then
				outside[#outside + 1] = string.format("%s: %d (%s)", label(room), #out, table.concat(out, " ", 1, math.min(#out, 4)))
			end
			if not inBox(room, room.bossPosition) then
				outside[#outside + 1] = label(room) .. ": the boss square"
			end
		end
	end
	t.check(#open == 0, "every room is closed (the walk from the arrival square stays near it)" .. (#open > 0 and (": open " .. table.concat(open, ", ")) or ""))
	t.check(#outside == 0, string.format("every room lies inside its box (%d rooms)%s", #bosses, #outside > 0 and (": outside " .. table.concat(outside, " | ")) or ""))

	-- 2. a real entry into each room, one room a step
	local steps = {}
	local function enter(b, room)
		stepOnto(b, Position(room.teleportPosition))
		return b:getPosition()
	end
	for _, room in ipairs(bosses) do
		steps[#steps + 1] = function(b)
			local key = room.storage
			local saved = b:getStorageValue(key)
			local before = {}
			for _, m in ipairs(monstersInBox(room)) do
				before[m:getId()] = true
			end
			b:setStorageValue(key, 1)
			local landed = enter(b, room)
			local names, boss = bossNames(room), nil
			for _, m in ipairs(monstersInBox(room)) do
				if not before[m:getId()] then
					if names[m:getName():lower()] then
						boss = m
					end
				end
			end
			local state = b:getStorageValue(key)
			b:teleportTo(home)
			for _, m in ipairs(monstersInBox(room)) do
				if not before[m:getId()] then
					m:remove()
				end
			end
			b:setStorageValue(key, saved)
			t.check(landed == room.playerPosition and inBox(room, landed) and boss ~= nil and state == 2, string.format("%s: entered (landed %s, the boss %s, storage %d)", label(room), landed:toString(), boss and "inside" or "missing", state))
		end
	end

	-- 3. two visits of the Snapper's room, the first visit's timer last
	steps[#steps + 1] = function(b)
		local room = bosses[1]
		local key = room.storage
		local saved = b:getStorageValue(key)
		local function bossCount()
			local n = 0
			for _, m in ipairs(monstersInBox(room)) do
				if m:getName():lower() == "the snapper" then
					n = n + 1
				end
			end
			return n
		end
		timers = {}
		b:setStorageValue(key, 1)
		enter(b, room)
		b:teleportTo(home)
		b:setStorageValue(key, 1)
		enter(b, room)
		b:teleportTo(home)
		t.check(#timers == 2 and bossCount() == 1, string.format("two visits: two timers (%d), and the second entry removed the first visit's boss (%d Snappers)", #timers, bossCount()))
		if #timers == 2 then
			timers[1].fn(unpack(timers[1].args))
			t.check(bossCount() == 1, "the first visit's timer leaves the second visit's boss alone (" .. bossCount() .. " Snapper)")
			timers[2].fn(unpack(timers[2].args))
			t.check(bossCount() == 0, "the second visit's timer clears the room (" .. bossCount() .. " Snappers)")
		end
		for _, m in ipairs(monstersInBox(room)) do
			if m:getName():lower() == "the snapper" then
				m:remove()
			end
		end
		b:setStorageValue(key, saved)
	end

	local i = 0
	local function nextStep()
		i = i + 1
		local b = Player(botId)
		if not b then
			t.check(false, "Bot Tester 1 stayed online")
			return finish()
		end
		if i > #steps then
			return finish()
		end
		local ok, e = pcall(steps[i], b)
		if not ok then
			t.check(false, "step " .. i .. ": " .. tostring(e))
			b:teleportTo(home)
		end
		t.after(GAP, nextStep)
	end
	local ok, e = pcall(nextStep)
	if not ok then
		t.check(false, "the test stopped: " .. tostring(e))
		finish()
	end
end
