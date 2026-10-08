-- An ordinary summon is gone when its master is 2 or more floors away, as in real Tibia (the reward wall chat,
-- 2026-10-08; owner D98 (4); TibiaWiki "Summoned Creature"; engine fix rw01-summon-two-floors: Canary removed it only
-- from 3 floors). Bot Tester 3 summons a rat (Game.createMonster with a master) beside it and moves away by a teleport (a
-- move: Creature::checkSummonMove): one floor away the rat stays; two floors away it is gone. The 30 squares on one floor
-- are unchanged (a summon 31 squares away is gone). Only plain squares (nothing scripted on them, no monster near). The
-- engine decides: this tests the exe server 2 runs. Bot Tester 3's place is put back and any summon left removed.
-- Server 2.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 20 sz_summon_floors
-- (a plain square: nothing scripted on it (an action or unique id, a teleport, stairs, a field, a depot, a bed, a
-- mailbox), and no monster within 4 squares)
local SPECIAL = { TILESTATE_TELEPORT, TILESTATE_FLOORCHANGE, TILESTATE_MAGICFIELD, TILESTATE_MAILBOX, TILESTATE_TRASHHOLDER, TILESTATE_BED, TILESTATE_DEPOT }
local function free(pos, p)
	local tile = Tile(pos)
	if not (tile and tile:getGround() and not tile:getHouse() and tile:getCreatureCount() == 0 and tile:queryAdd(p, FLAG_IGNOREFIELDDAMAGE) == RETURNVALUE_NOERROR) then
		return false
	end
	for _, flag in ipairs(SPECIAL) do
		if tile:hasFlag(flag) then
			return false
		end
	end
	local things = tile:getItems() or {}
	things[#things + 1] = tile:getGround()
	for _, item in ipairs(things) do
		if item:getActionId() > 0 or item:getUniqueId() > 0 and item:getUniqueId() < 65536 then
			return false
		end
	end
	for _, creature in ipairs(Game.getSpectators(pos, false, false, 4, 4, 4, 4)) do
		if creature:isMonster() and not creature:getMaster() then
			return false
		end
	end
	return true
end

-- a free square with a free one beside it on floor z near (x, y)
local function square(p, x, y, z)
	for r = 0, 25 do
		for dx = -r, r do
			for dy = -r, r do
				if math.max(math.abs(dx), math.abs(dy)) == r then
					local pos = Position(x + dx, y + dy, z)
					if free(pos, p) and free(Position(pos.x + 1, pos.y, z), p) then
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
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	local home = p:getPosition()
	local summons = {}
	local function summon(at)
		local rat = Game.createMonster("Rat", Position(at.x + 1, at.y, at.z), false, true, p)
		if rat then
			summons[#summons + 1] = rat:getId()
		end
		return rat
	end
	local function alive(id)
		local c = Creature(id)
		return c ~= nil and c:getMaster() ~= nil
	end
	local ok, err = pcall(function()
		-- three floors of one place: the bot's floor, one and two below (the first that has free squares)
		local base, one, two
		for _, z in ipairs({ home.z, home.z + 1, home.z + 2, home.z - 1, home.z - 2 }) do
			if not base then
				local s = square(p, home.x, home.y, z)
				local s1 = s and square(p, s.x, s.y, z + 1)
				local s2 = s1 and square(p, s.x, s.y, z + 2)
				if s and s1 and s2 then
					base, one, two = s, s1, s2
				end
			end
		end
		if not t.check(base ~= nil, "three floors with free squares near Bot Tester 3") then
			return
		end
		-- one floor away: it stays
		p:teleportTo(base)
		local rat = summon(base)
		if not t.check(rat ~= nil, "a rat summoned beside Bot Tester 3") then
			return
		end
		local id = rat:getId()
		p:teleportTo(one)
		t.check(alive(id), "one floor away (" .. one:toString() .. "): the summon stays")
		-- two floors away: gone
		p:teleportTo(two)
		t.check(not alive(id), "two floors away (" .. two:toString() .. "): the summon is gone (Canary kept it until three)")
	end)
	if not ok then
		t.check(false, "error: " .. tostring(err))
	end
	-- (a moment for the teleport limit, then the 30 squares, then back)
	t.after(1100, function(t)
		local p2 = Player("Bot Tester 3")
		if p2 then
			local okFar, errFar = pcall(function()
				local here = square(p2, home.x, home.y, home.z)
				-- (a free square more than 30 squares from the rat, which stands one square east of the bot: the distance itself
				-- is what is tested)
				local far
				for dx = 31, 40 do
					for _, sign in ipairs({ 1, -1 }) do
						for dy = -5, 5 do
							local pos = here and Position(here.x + 1 + sign * dx, here.y + dy, here.z)
							if not far and pos and free(pos, p2) then
								far = pos
							end
						end
					end
				end
				if t.check(here ~= nil and far ~= nil, "two squares 31 or more apart on one floor") then
					p2:teleportTo(here)
					local rat = Game.createMonster("Rat", Position(here.x + 1, here.y, here.z), false, true, p2)
					if rat then
						summons[#summons + 1] = rat:getId()
						local id = rat:getId()
						p2:teleportTo(far)
						t.check(not alive(id), "31 squares away on one floor: the summon is gone (as before)")
					end
				end
			end)
			if not okFar then
				t.check(false, "error: " .. tostring(errFar))
			end
		end
		for _, id in ipairs(summons) do
			local c = Creature(id)
			if c then
				c:remove()
			end
		end
		t.after(1100, function(t)
			local p3 = Player("Bot Tester 3")
			if p3 then
				local tile = Tile(home)
				p3:teleportTo((tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)) and home or p3:getTown():getTemplePosition())
			end
			t.check(p3 ~= nil and #p3:getSummons() == 0, "Bot Tester 3 is back, with no summon")
			t.done()
		end)
	end)
end
