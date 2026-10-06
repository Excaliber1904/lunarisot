-- The Way of the Monk's map as at 15.11 (P0-B, quest lane 2, 2026-10-05; truth sheet deploy/quests/truth/the-way-of-the-monk.md;
-- the fixes: data-otservbr-global/scripts/quests/the_way_of_the_monk/map_fixes.lua). Checks what the startup fix left on the
-- map, then walks Bot Tester 1 the last part of each repaired way as a player: every step first asks the square the
-- question a player's step asks (Tile:queryAdd with the walk's flag; Creature:move(direction) alone would pass through
-- walls, it moves with FLAG_NOLIMIT), then moves onto it, and every levitate is the spell's own code
-- (data/scripts/spells/support/levitate.lua, its onCastSpell called with "up"):
--   Respect (Tyrsung): from the snow below, three levitates up the cleared steps to the plateau beside the shrine;
--   Eternity (Kilmaresh Mountains): up the two cleared squares, then a levitate west onto the ledge below the shrine;
--   Serenity: its room's door is the Barkless quest door: sealed without the purification, open with it;
--   the Adventurers' Guild: the enchanted guarded crystal sphere takes the bot to the Blue Valley, a guarded crystal sphere
--   there brings it back.
-- Each visit happens inside one Lua call (teleport in, moves, back), so no creature gets a turn; the teleports into the
-- Blue Valley and back are recorded, not done. Puts back: the door, the bot's place, the sphere key, the purification
-- storage, the Snowbunny step counter. No real kill, no item.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 40 wotm_map (lane 2: -Server 2)
local T = TheWayOfTheMonk
local PURIFIED = Storage.Quest.U11_40.CultsOfTibia.Barkless.AccessDoor -- 45676, the Barkless doors' action id
local WALL_PIECES = {
	{ 32412, 31280, 6, 6720 }, { 32413, 31280, 6, 6723 }, { 32413, 31279, 6, 6724 },
	{ 32412, 31279, 5, 6723 }, { 32412, 31278, 5, 6724 }, { 32413, 31278, 5, 6723 }, { 32413, 31277, 5, 6724 }, { 32414, 31277, 5, 6723 },
	{ 32412, 31277, 4, 6723 }, { 32412, 31276, 4, 6724 }, { 32413, 31276, 4, 6723 },
	{ 33843, 31623, 4, 6719 }, { 33843, 31624, 4, 6723 },
}
local DAWNPORT_SHRINES = { Position(32046, 31861, 5), Position(32082, 31879, 5), Position(32048, 31888, 6), Position(32067, 31915, 6) }
local DOOR = Position(32767, 31525, 9)
local GUILD_SPHERE = Position(32203, 32303, 6)
local VALLEY_SPHERE = Position(33601, 31468, 7)

-- levitate.lua's handler, loaded without registering a spell
local function levitateHandler()
	local realSpell, captured = Spell, nil
	Spell = function()
		local object = {}
		captured = object
		return setmetatable(object, {
			__index = function()
				return function()
					return true
				end
			end,
		})
	end
	local ok, err = pcall(dofile, "data/scripts/spells/support/levitate.lua")
	Spell = realSpell
	if not ok then
		error(err, 2)
	end
	return captured and captured.onCastSpell
end

local DIR = { north = DIRECTION_NORTH, east = DIRECTION_EAST, south = DIRECTION_SOUTH, west = DIRECTION_WEST }

local function where(p)
	return string.format("%d,%d,%d", p.x, p.y, p.z)
end

-- runs a route for the bot from `start`: { "walk", dir } or { "levitate", dir, "up" }; returns the squares it stood on
-- ("x,y,z" each) and, when a step failed, what stopped it
local function walkRoute(bot, start, route, levitate)
	bot:teleportTo(start)
	if bot:getPosition() ~= start then
		return nil, "could not stand on " .. where(start)
	end
	local trail = { where(start) }
	for _, step in ipairs(route) do
		local before = bot:getPosition()
		bot:setDirection(DIR[step[2]])
		if step[1] == "walk" then
			-- a player's step (Creature::onWalk): the square must take the player with the walk's own flag
			local next = Position(before.x, before.y, before.z)
			next:getNextPosition(DIR[step[2]])
			local tile = Tile(next)
			local answer = tile and tile:queryAdd(bot, FLAG_IGNOREFIELDDAMAGE)
			if answer ~= RETURNVALUE_NOERROR then
				return trail, string.format("walk %s from %s: the square refuses a player (%s)", step[2], where(before), tostring(answer))
			end
			bot:move(tile, FLAG_IGNOREFIELDDAMAGE)
		else
			local variant = { getString = function()
				return step[3]
			end }
			levitate(bot, variant)
		end
		local now = bot:getPosition()
		trail[#trail + 1] = where(now)
		if now == before then
			return trail, string.format("%s %s from %s did not move", step[1], step[2], where(before))
		end
	end
	return trail
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local home = bot:getPosition()
	local savedPurified = bot:getStorageValue(PURIFIED)
	local savedSphereKey = bot:kv():get("blue-valley-destination")
	-- the walks step off snow, and data/scripts/movements/snow.lua counts every such step toward the secret achievement
	-- Snowbunny: its counter is put back too
	local savedSnowSteps = bot:kv():scoped("achievements"):get("Snowbunny-progress")
	local function putBack()
		bot = Player("Bot Tester 1")
		if not bot then
			return
		end
		local achievements = bot:kv():scoped("achievements")
		if savedSnowSteps == nil then
			achievements:remove("Snowbunny-progress")
		else
			achievements:set("Snowbunny-progress", savedSnowSteps)
		end
		bot:setStorageValue(PURIFIED, savedPurified)
		if savedSphereKey == nil then
			bot:kv():remove("blue-valley-destination")
		else
			bot:kv():set("blue-valley-destination", savedSphereKey)
		end
		local doorTile = Tile(DOOR)
		local open = doorTile and doorTile:getItemById(5132)
		if open then
			open:transform(5131)
		end
		if bot:getPosition() ~= home then
			bot:teleportTo(home)
		end
		bot:addHealth(bot:getMaxHealth())
	end

	local ok, err = pcall(function()
		-- 1. what the startup fix left
		local left = {}
		for _, w in ipairs(WALL_PIECES) do
			local tile = Tile(Position(w[1], w[2], w[3]))
			if not tile or tile:getItemById(w[4]) then
				left[#left + 1] = string.format("%d,%d,%d", w[1], w[2], w[3])
			end
		end
		t.check(#left == 0, "the 13 wall pieces on the ways to Respect and Eternity are gone" .. (#left > 0 and (": still " .. table.concat(left, " ")) or ""))
		local unlit, lit = 0, 0
		for _, shrine in ipairs(T.SHRINES) do
			local tile = Tile(shrine.pos)
			unlit = unlit + ((tile and tile:getItemById(T.SHRINE_UNLIT)) and 1 or 0)
			lit = lit + ((tile and tile:getItemById(T.SHRINE_LIT)) and 1 or 0)
		end
		for _, pos in ipairs(DAWNPORT_SHRINES) do
			local tile = Tile(pos)
			unlit = unlit + ((tile and tile:getItemById(T.SHRINE_UNLIT)) and 1 or 0)
			lit = lit + ((tile and tile:getItemById(T.SHRINE_LIT)) and 1 or 0)
		end
		t.check(unlit + lit == 14, string.format("the 14 ancient shrines stand where the scripts have them (%d unlit, %d lit for 30 seconds after a use)", unlit, lit))
		local door = Tile(DOOR) and Tile(DOOR):getItemById(5131)
		t.check(door ~= nil and door:getActionId() == PURIFIED and Tile(DOOR):getItemById(5124) == nil, "Serenity's door is the Barkless quest door 5131 with action id " .. PURIFIED .. (door and (" (has " .. door:getActionId() .. ")") or " (missing)"))
		local sphere = Tile(GUILD_SPHERE) and Tile(GUILD_SPHERE):getItemById(50310)
		t.check(sphere ~= nil, "the enchanted guarded crystal sphere stands in the Adventurers' Guild at 32203,32303,6")
		t.check(ItemType(50310):getName() == "enchanted guarded crystal sphere" and ItemType(49948):getName() == "guarded crystal sphere" and ItemType(50227):getName() == "guarded crystal sphere" and ItemType(50242):getName() == "ancient shrine" and ItemType(50244):getName() == "ancient shrine",
			"the spheres and shrines have their names (" .. ItemType(50310):getName() .. ", " .. ItemType(49948):getName() .. ", " .. ItemType(50242):getName() .. ")")

		-- 2. the repaired ways, walked
		local levitate = levitateHandler()
		if not t.check(type(levitate) == "function", "levitate.lua's handler is loaded") then
			return
		end
		local trail, problem = walkRoute(bot, Position(32414, 31280, 6), {
			{ "walk", "west" }, -- 32413,31280,6 (a wall piece before)
			{ "walk", "north" }, -- 32413,31279,6 (a wall piece before)
			{ "levitate", "north", "up" }, -- 32413,31278,5
			{ "walk", "north" }, -- 32413,31277,5
			{ "levitate", "north", "up" }, -- 32413,31276,4
			{ "walk", "west" }, -- 32412,31276,4
			{ "levitate", "north", "up" }, -- 32412,31275,3
			{ "walk", "north" }, -- 32412,31274,3
			{ "walk", "north" }, -- 32412,31273,3
			{ "walk", "north" }, -- 32412,31272,3
			{ "walk", "west" }, -- 32411,31272,3, beside the shrine (32410,31272,3)
		}, levitate)
		local besideRespect = trail and trail[#trail] == "32411,31272,3"
		bot:teleportTo(home)
		t.check(not problem and besideRespect, "Respect: from the snow below up the cleared steps (three levitates) to the shrine (" .. (problem or (trail and table.concat(trail, " > ")) or "?") .. ")")

		trail, problem = walkRoute(bot, Position(33843, 31625, 4), {
			{ "walk", "north" }, -- 33843,31624,4 (a wall piece before)
			{ "walk", "north" }, -- 33843,31623,4 (a wall piece before)
			{ "levitate", "west", "up" }, -- 33842,31623,3, below the shrine (33842,31622,3); 33843,31622,3 has no ground
		}, levitate)
		local besideEternity = trail and trail[#trail] == "33842,31623,3"
		bot:teleportTo(home)
		t.check(not problem and besideEternity, "Eternity: up the two cleared squares and a levitate west onto the ledge below the shrine (" .. (problem or (trail and table.concat(trail, " > ")) or "?") .. ")")

		-- 3. Serenity's door: the Barkless quest door (data/scripts/actions/doors/quest_door.lua)
		local questDoor = t.capture("data/scripts/actions/doors/quest_door.lua")[1]
		local real = rawget(Player, "teleportTo")
		local wentTo, messages = {}, {}
		local realMessage = rawget(Player, "sendTextMessage")
		rawset(Player, "teleportTo", function(self, pos, ...)
			if self:getId() == bot:getId() then
				wentTo[#wentTo + 1] = Position(pos.x, pos.y, pos.z)
				return true
			end
			return Creature.teleportTo(self, pos, ...)
		end)
		rawset(Player, "sendTextMessage", function(self, kind, text, ...)
			if self:getId() == bot:getId() then
				messages[#messages + 1] = tostring(text)
			end
			return realMessage(self, kind, text, ...)
		end)
		local okDoor, errDoor = pcall(function()
			bot:setStorageValue(PURIFIED, -1)
			local closed = Tile(DOOR):getItemById(5131)
			questDoor.onUse(bot, closed, DOOR, nil, DOOR, false)
			t.check(Tile(DOOR):getItemById(5131) ~= nil and #wentTo == 0 and (messages[#messages] or ""):find("sealed against unwanted intruders", 1, true) ~= nil,
				"Serenity's door, without the purification: sealed (" .. (messages[#messages] or "no message") .. ")")
			bot:setStorageValue(PURIFIED, 1)
			closed = Tile(DOOR):getItemById(5131)
			questDoor.onUse(bot, closed, DOOR, nil, DOOR, false)
			t.check(Tile(DOOR):getItemById(5132) ~= nil and #wentTo == 1 and wentTo[1] == DOOR, "Serenity's door, after the purification: it opens and the bot steps into the doorway")
		end)
		rawset(Player, "teleportTo", real)
		rawset(Player, "sendTextMessage", realMessage)
		t.check(okDoor, "the door checks ran" .. (okDoor and "" or (": " .. tostring(errDoor))))

		-- 4. the spheres (blue_valley_teleport.lua)
		local spheres = t.capture("data-otservbr-global/scripts/quests/the_way_of_the_monk/blue_valley_teleport.lua")[1]
		wentTo = {}
		rawset(Player, "teleportTo", function(self, pos, ...)
			if self:getId() == bot:getId() then
				wentTo[#wentTo + 1] = Position(pos.x, pos.y, pos.z)
				return true
			end
			return Creature.teleportTo(self, pos, ...)
		end)
		local okSphere, errSphere = pcall(function()
			spheres.onUse(bot, Tile(GUILD_SPHERE):getItemById(50310), GUILD_SPHERE, nil, GUILD_SPHERE, false)
			t.check(wentTo[1] == Position(33614, 31494, 7) and bot:kv():get("blue-valley-destination") == "adventurer", "the Adventurers' Guild sphere: to the Blue Valley, the way back remembered (" .. (wentTo[1] and where(wentTo[1]) or "no teleport") .. ")")
			spheres.onUse(bot, Tile(VALLEY_SPHERE):getItemById(49948), VALLEY_SPHERE, nil, VALLEY_SPHERE, false)
			t.check(wentTo[2] == Position(32203, 32304, 6), "a guarded crystal sphere in the valley: back to the Adventurers' Guild (" .. (wentTo[2] and where(wentTo[2]) or "no teleport") .. ")")
		end)
		rawset(Player, "teleportTo", real)
		t.check(okSphere, "the sphere checks ran" .. (okSphere and "" or (": " .. tostring(errSphere))))
	end)
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end
	putBack()
	bot = Player("Bot Tester 1")
	t.check(bot ~= nil and bot:getPosition() == home, "Bot Tester 1 is home again")
	t.done()
end
