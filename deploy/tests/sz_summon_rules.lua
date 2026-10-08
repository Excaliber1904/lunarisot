-- Summons and protection zones, each rule of real Tibia checked on the engine (the reward wall chat, 2026-10-08; the
-- prompt's part C and table C; owner D98 (4); TibiaWiki "Protection Zone", "Summoned Creature", "Familiars"). Bot Tester
-- 3 near its temple, a rat as its summon (Game.createMonster with the bot as master, as utevo res does:
-- data/scripts/spells/support/summon_creature.lua) and its familiar (Player:createFamiliar):
--   1. a summon may not step into a protection zone, a familiar may (Tile:queryAdd, the engine's rule);
--   2. a summon made inside a protection zone: none, deep inside or at its edge (utevo res finds no room: in effect real
--      Tibia's "no summon spell inside a protection zone");
--   3. a familiar follows its master to another floor and 20 squares away on one floor (it is teleported to its master).
-- The floors and the 30 squares: sz_summon_floors; logout and death: sz_familiar_offline_a/b, sz_familiar_room_death_a/b;
-- the familiar's clock: sz_familiar_pause. Bot Tester 3's place, summons and familiar keys are put back. Server 2.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 25 sz_summon_rules
local function plain(pos, p)
	local tile = Tile(pos)
	return tile and tile:getGround() and not tile:getHouse() and tile:getCreatureCount() == 0 and tile:queryAdd(p, FLAG_IGNOREFIELDDAMAGE) == RETURNVALUE_NOERROR
		and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_MAGICFIELD)
end

local function pz(pos)
	local tile = Tile(pos)
	return tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)
end

-- a plain square on floor z near (x, y), from radius rMin
local function square(p, x, y, z, rMin, test)
	for r = rMin or 0, 25 do
		for dx = -r, r do
			for dy = -r, r do
				if math.max(math.abs(dx), math.abs(dy)) == r then
					local pos = Position(x + dx, y + dy, z)
					if plain(pos, p) and (not test or test(pos)) then
						return pos
					end
				end
			end
		end
	end
	return nil
end

return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil and p:getFamiliarName() ~= nil, "Bot Tester 3 is online, and its vocation has a familiar") then
		return t.done()
	end
	local pid = p:getId()
	local home = p:getPosition()
	local name = p:getFamiliarName()
	local saved = { untilTime = p:kv():get("familiar-summon-time") or false, left = p:kv():get("familiar-time-left") or false }
	-- (and the two storages the code before kept the familiar's message events in)
	local savedStorages = {}
	for _, timer in ipairs(FAMILIAR_TIMER or {}) do
		savedStorages[timer.storage] = p:getStorageValue(timer.storage)
	end
	local made = {}
	local function part(what, fn)
		local ok, err = pcall(fn)
		if not ok then
			t.check(false, what .. ": error: " .. tostring(err))
		end
	end
	local function familiarOf(player)
		for _, summon in ipairs(player and player:getSummons() or {}) do
			if summon:getName():lower() == name:lower() then
				return summon
			end
		end
		return nil
	end
	local function finish(t)
		for _, id in ipairs(made) do
			local c = Creature(id)
			if c then
				c:remove()
			end
		end
		local p2 = Player(pid)
		if p2 then
			local f = familiarOf(p2)
			if f then
				f:remove()
			end
			if FamiliarTimer then
				FamiliarTimer.stop(pid)
			end
			for key, value in pairs({ ["familiar-summon-time"] = saved.untilTime, ["familiar-time-left"] = saved.left }) do
				if value == false then
					p2:kv():remove(key)
				else
					p2:kv():set(key, value)
				end
			end
			for storage, value in pairs(savedStorages) do
				p2:setStorageValue(storage, value)
			end
			local tile = Tile(home)
			p2:teleportTo((tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)) and home or p2:getTown():getTemplePosition())
		end
		t.check(p2 ~= nil and #p2:getSummons() == 0 and p2:kv():get("familiar-time-left") == (saved.left or nil), "Bot Tester 3 is back, with no summon and its familiar keys as before")
		t.done()
	end

	-- the temple's edge: a protection zone square with a plain square outside the zone beside it
	local temple = p:getTown():getTemplePosition()
	local inside, outside
	for r = 1, 14 do
		for dx = -r, r do
			for dy = -r, r do
				local pos = Position(temple.x + dx, temple.y + dy, temple.z)
				if not inside and (math.abs(dx) == r or math.abs(dy) == r) and pz(pos) and plain(pos, p) then
					for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
						local o = Position(pos.x + d[1], pos.y + d[2], pos.z)
						if not inside and not pz(o) and plain(o, p) then
							inside, outside = pos, o
						end
					end
				end
			end
		end
	end
	-- a protection zone square deep inside: every square within 2 is in the zone
	local deep = square(p, temple.x, temple.y, temple.z, 0, function(pos)
		for dx = -2, 2 do
			for dy = -2, 2 do
				local q = Position(pos.x + dx, pos.y + dy, pos.z)
				if Tile(q) and not pz(q) then
					return false
				end
			end
		end
		return pz(pos)
	end)
	if not t.check(inside ~= nil and deep ~= nil, "the temple's edge and a square deep in it") then
		return finish(t)
	end

	-- 1. a summon may not step into a protection zone, a familiar may (the edge's square kept free: Bot Tester 3 deep in
	-- the temple)
	part("1", function()
		p:teleportTo(deep)
		local rat = Game.createMonster("Rat", outside, false, true, p)
		if rat then
			made[#made + 1] = rat:getId()
		end
		t.check(rat ~= nil and Tile(inside):queryAdd(rat) ~= RETURNVALUE_NOERROR, "1. a summon may not step into the protection zone (" .. tostring(rat and Tile(inside):queryAdd(rat)) .. ")")
		t.check(p:createFamiliar(name, 120), "   Bot Tester 3's familiar")
		local f = familiarOf(p)
		t.check(f ~= nil and Tile(inside):queryAdd(f) == RETURNVALUE_NOERROR, "   a familiar may")
	end)

	-- 2. a summon made deep inside: no room; at the edge: outside the zone (part 1's rat gone first: it stood outside)
	for _, id in ipairs(made) do
		local c = Creature(id)
		if c then
			c:remove()
		end
	end
	made = {}
	part("2", function()
		local none = Game.createMonster("Rat", deep, true, false, p)
		if none then
			made[#made + 1] = none:getId()
		end
		t.check(none == nil, "2. utevo res deep inside a protection zone: no summon (no room)")
		local edge = Game.createMonster("Rat", inside, true, false, p)
		if edge then
			made[#made + 1] = edge:getId()
		end
		t.check(edge == nil, "   at its edge, a plain square outside beside it: none either" .. (edge and (" (it was placed at " .. edge:getPosition():toString() .. ")") or ""))
	end)
	for _, id in ipairs(made) do
		local c = Creature(id)
		if c then
			c:remove()
		end
	end
	made = {}

	-- 3. a familiar follows to another floor and far on one floor
	local below
	for _, dz in ipairs({ 1, -1 }) do
		below = below or square(p, temple.x, temple.y, temple.z + dz, 0)
	end
	t.after(1100, function(t)
		local p2 = Player(pid)
		if not p2 or not below then
			t.check(below ~= nil, "3. a square on the next floor")
			return finish(t)
		end
		p2:teleportTo(below)
		t.after(800, function(t)
			local p3 = Player(pid)
			local f = familiarOf(p3)
			part("3", function()
				t.check(f ~= nil and f:getPosition().z == below.z and f:getPosition():getDistance(p3:getPosition()) <= 2, "3. its master a floor away: the familiar is with it (" .. tostring(f and f:getPosition():toString()) .. ")")
			end)
			local far = p3 and square(p3, below.x, below.y, below.z, 20)
			if not (p3 and far) then
				t.check(far ~= nil, "   a square 20 squares away")
				return finish(t)
			end
			p3:teleportTo(far)
			t.after(800, function(t)
				local p4 = Player(pid)
				local f2 = familiarOf(p4)
				part("3b", function()
					t.check(f2 ~= nil and f2:getPosition():getDistance(p4:getPosition()) <= 2, "   20 squares away on one floor: the familiar is with it (" .. tostring(f2 and f2:getPosition():toString()) .. ")")
				end)
				t.after(1100, finish)
			end)
		end)
	end)
end
