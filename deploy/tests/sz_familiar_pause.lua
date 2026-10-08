-- A familiar's clock stands while its master is in a room the familiar may not enter (the lever-boss rooms) and runs
-- again when its master is out (the reward wall chat, 2026-10-08; owner D98 (4); TibiaWiki "Familiars"; FamiliarTimer
-- in data/libs/systems/familiar.lua, the rooms' callbacks familiar/on_room.lua, Zone:blockFamiliars). Bot Tester 3 (its
-- level and premium do not matter to Player:createFamiliar) and two fixed boss rooms, both checked empty first: Lady
-- Tenebris's and Lloyd's (Forgotten Knowledge; The Time Guardian's holds four Time Keepers), each on its fight square;
-- the familiar waits by the lever. Each part is its own pcall, so a run on the code before shows each part's failure
-- (a few checks are rules the code before kept too, such as "gone on time"):
--   1. a familiar of 3 seconds outlives its end while its master is in a room (the code before removed it on time); both
--      look texts (the look and the battle list's) say the seconds kept; the familiar's lib loaded again (a reload)
--      keeps the clock and the rooms; out again, the clock runs from the seconds kept: the familiar is there a moment
--      before its new end and gone on time;
--   2. from one room straight into the other its clock keeps standing (all afterLeave callbacks run before the next
--      room's afterEnter);
--   3. a familiar made while seconds are kept (the spell) replaces them; a second familiar replaces the first;
--   4. a master who may not have a familiar (level 8) gets none back at a room's exit, and the seconds kept go; a premium
--      master of level 200 (Bot Tester 3 for one call: Player's own getLevel and isPremium stood in for, put back at
--      once) gets it back with the seconds kept;
--   5. a familiar killed while its clock stands never comes back;
--   6. the login (familiar/on_login.lua, loaded from disk) starts from the seconds kept, not the old end.
-- Bot Tester 3's place, familiar look and unlock, familiar KV keys and summons are put back. The death in a room:
-- sz_familiar_room_death; the offline pause: sz_familiar_offline_a/b. Server 2.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 40 sz_familiar_pause
local ROOMS = { "lady tenebris", "lloyd" }

return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	local pid = p:getId()
	local name = p:getFamiliarName()
	local home = p:getPosition()
	local vocation = FAMILIAR_ID[p:getVocation():getBaseId()]
	local look, had = p:getFamiliarLooktype(), vocation and p:hasFamiliar(vocation.id)
	local saved = { untilTime = p:kv():get("familiar-summon-time") or false, left = p:kv():get("familiar-time-left") or false }
	-- (and the two storages the code before kept the familiar's message events in)
	local savedStorages = {}
	for _, timer in ipairs(FAMILIAR_TIMER or {}) do
		savedStorages[timer.storage] = p:getStorageValue(timer.storage)
	end
	local function bot()
		return Player(pid)
	end
	-- (its familiar, found without FamiliarTimer: the code before has none)
	local function familiarOf(player)
		for _, summon in ipairs(player and player:getSummons() or {}) do
			if name and summon:getName():lower() == name:lower() then
				return summon
			end
		end
		return nil
	end
	local function part(what, fn)
		local ok, err = pcall(fn)
		if not ok then
			t.check(false, what .. ": error: " .. tostring(err))
		end
	end
	-- the familiar gone, its events stopped, its keys as before
	local function clean(player)
		local f = familiarOf(player)
		if f then
			f:remove()
		end
		if FamiliarTimer then
			FamiliarTimer.stop(pid)
		end
		for key, value in pairs({ ["familiar-summon-time"] = saved.untilTime, ["familiar-time-left"] = saved.left }) do
			if value == false then
				player:kv():remove(key)
			else
				player:kv():set(key, value)
			end
		end
		for storage, value in pairs(savedStorages) do
			player:setStorageValue(storage, value)
		end
	end
	-- Bot Tester 3 as a premium character of level 200 for one call (Player's own methods, put back at once)
	local function asAllowed(fn)
		local getLevel, isPremium = rawget(Player, "getLevel"), rawget(Player, "isPremium")
		assert(getLevel and isPremium, "Player.getLevel and Player.isPremium to stand in for")
		rawset(Player, "getLevel", function(self)
			return self:getId() == pid and 200 or getLevel(self)
		end)
		rawset(Player, "isPremium", function(self)
			return self:getId() == pid or isPremium(self)
		end)
		local ok, err = pcall(fn)
		rawset(Player, "getLevel", getLevel)
		rawset(Player, "isPremium", isPremium)
		assert(ok, err)
	end
	-- the look texts Bot Tester 3 is sent during fn
	local function looks(fn)
		local send = rawget(Player, "sendTextMessage")
		assert(send, "Player.sendTextMessage to stand in for")
		local got = {}
		rawset(Player, "sendTextMessage", function(self, kind, text, ...)
			if self:getId() == pid and kind == MESSAGE_LOOK then
				got[#got + 1] = text
				return true
			end
			return send(self, kind, text, ...)
		end)
		local ok, err = pcall(fn)
		rawset(Player, "sendTextMessage", send)
		assert(ok, err)
		return got
	end
	-- a script's handler loaded from disk (its CreatureEvent or EventCallback stood in for)
	local function handler(path, field)
		local captured
		local function stand()
			local event = {}
			function event.register() end
			captured = event
			return event
		end
		local env = setmetatable({ CreatureEvent = stand, EventCallback = stand }, { __index = _G })
		local chunk = assert(loadfile(path))
		setfenv(chunk, env)
		chunk()
		return captured and captured[field]
	end
	local function finish(t)
		local p2 = bot()
		if p2 then
			clean(p2)
			if vocation then
				p2:setFamiliarLooktype(look)
				if not had and p2:hasFamiliar(vocation.id) then
					p2:removeFamiliar(vocation.id)
				end
			end
			local tile = Tile(home)
			p2:teleportTo((tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)) and home or p2:getTown():getTemplePosition())
		end
		t.check(p2 ~= nil and familiarOf(p2) == nil and p2:kv():get("familiar-time-left") == (saved.left or nil) and p2:getFamiliarLooktype() == look,
			"Bot Tester 3 is back, with no familiar, its familiar look and keys as before")
		t.done()
	end

	-- the two rooms, empty, each with the square its players are teleported to and a square by its lever outside it
	-- (where the familiar waits: Canary removes a summon that moves while its master is more than 30 squares away,
	-- Creature::isLostSummon; Lady Tenebris's lever is 21 squares from her room's square)
	local rooms = {}
	for _, leverName in ipairs(ROOMS) do
		local lever = BossLever and BossLever[leverName]
		local zone = lever and lever:getZone()
		local square = lever and lever.playerPositions and lever.playerPositions[1] and lever.playerPositions[1].teleport
		local byLever = lever and lever.playerPositions and lever.playerPositions[3] and lever.playerPositions[3].pos
		if zone and square and byLever and #zone:getMonsters() == 0 and #zone:getPlayers() == 0 then
			rooms[#rooms + 1] = { zone = zone, square = square, byLever = byLever, name = leverName }
		end
	end
	if not (t.check(name ~= nil and vocation ~= nil, "Bot Tester 3's vocation has a familiar") and t.check(#rooms == 2, "the two boss rooms are there and empty")) then
		return finish(t)
	end
	-- its master into a room, the familiar to the room's lever (in one tick: before it moves)
	local function enter(player, room)
		player:teleportTo(room.square)
		local f = familiarOf(player)
		if f then
			f:teleportTo(room.byLever)
		end
	end

	-- 6: the login starts from the seconds kept
	local function step6(t)
		local p6 = bot()
		if not p6 then
			return finish(t)
		end
		part("6", function()
			local onLogin = handler("data/scripts/creaturescripts/familiar/on_login.lua", "onLogin")
			p6:kv():set("familiar-time-left", 50)
			p6:kv():set("familiar-summon-time", os.time() - 100)
			asAllowed(function()
				onLogin(p6)
			end)
			local untilTime = p6:kv():get("familiar-summon-time") or 0
			t.check(familiarOf(p6) ~= nil and math.abs(untilTime - (os.time() + 50)) <= 1 and p6:kv():get("familiar-time-left") == nil,
				"6. the login of a premium master of level 200 brings the familiar with the 50 seconds kept (" .. tostring(untilTime - os.time()) .. "), not the old end")
		end)
		t.after(1100, finish)
	end

	-- 5: killed while its clock stands
	local function step5(t)
		local p5 = bot()
		if not p5 then
			return finish(t)
		end
		local corpseId, where
		part("5", function()
			t.check(p5:createFamiliar(name, 60), "5. a familiar for a minute")
			local f = familiarOf(p5)
			enter(p5, rooms[1])
			t.check(type(p5:kv():get("familiar-time-left")) == "number", "   its master in a room: its clock stands")
			corpseId, where = f:getType():getCorpseId(), f:getPosition()
			doTargetCombatHealth(0, f, COMBAT_PHYSICALDAMAGE, -100000, -100000, CONST_ME_NONE)
		end)
		t.after(400, function(t)
			local p6 = bot()
			part("5b", function()
				t.check(p6 ~= nil and familiarOf(p6) == nil and p6:kv():get("familiar-time-left") == nil, "   killed: gone, and no seconds kept to bring it back")
				local tile = where and Tile(where)
				local corpse = tile and corpseId and corpseId > 0 and tile:getItemById(corpseId)
				if corpse then
					corpse:remove()
				end
			end)
			if not p6 then
				return finish(t)
			end
			p6:teleportTo(home)
			t.after(500, function(t)
				local p7 = bot()
				if p7 then
					clean(p7)
				end
				step6(t)
			end)
		end)
	end

	-- 3 and 4: the spell while seconds are kept; a room's exit for a master without the familiar
	local function step3(t)
		local p3 = bot()
		if not p3 then
			return finish(t)
		end
		clean(p3)
		part("3", function()
			p3:kv():set("familiar-time-left", 100)
			t.check(p3:createFamiliar(name, 30) and p3:kv():get("familiar-time-left") == nil, "3. a familiar made while 100 seconds are kept: its clock replaces them")
			-- (a second familiar: after a death and a new login without a logout the first is still on the map, Player::despawn
			-- keeps the summons; or staff's spell)
			local first = familiarOf(p3)
			local firstId = first and first:getId()
			local made = p3:createFamiliar(name, 30)
			local second
			for _, summon in ipairs(p3:getSummons()) do
				if summon:getId() ~= firstId and summon:getName():lower() == name:lower() then
					second = summon
				end
			end
			t.check(made and firstId ~= nil and Creature(firstId) == nil and second ~= nil, "   a second familiar made: the first goes at once (one familiar to a master)")
			if second then
				second:remove()
			end
		end)
		clean(p3)
		part("4", function()
			p3:kv():set("familiar-time-left", 20)
			t.check(FamiliarTimer ~= nil and not FamiliarTimer.resume(p3) and familiarOf(p3) == nil and p3:kv():get("familiar-time-left") == nil,
				"4. at a room's exit, a master of level 8 gets no familiar back, and the seconds kept go")
			p3:kv():set("familiar-time-left", 20)
			local back
			asAllowed(function()
				back = FamiliarTimer.resume(p3)
			end)
			local untilTime = p3:kv():get("familiar-summon-time") or 0
			t.check(back and familiarOf(p3) ~= nil and p3:kv():get("familiar-time-left") == nil and math.abs(untilTime - (os.time() + 20)) <= 1,
				"   a premium master of level 200 gets it back, with the 20 seconds kept")
		end)
		clean(p3)
		step5(t)
	end

	-- 2: from one room straight into the other
	local function step2(t)
		local p2 = bot()
		if not p2 then
			return finish(t)
		end
		clean(p2)
		part("2", function()
			t.check(p2:createFamiliar(name, 60), "2. a familiar for a minute")
			enter(p2, rooms[1])
		end)
		t.after(400, function(t)
			local p3 = bot()
			if not p3 then
				return finish(t)
			end
			p3:teleportTo(rooms[2].square)
			t.after(500, function(t)
				local p4 = bot()
				if not p4 then
					return finish(t)
				end
				part("2b", function()
					t.check(type(p4:kv():get("familiar-time-left")) == "number", "   straight from " .. rooms[1].name .. "'s room into " .. rooms[2].name .. "'s: its clock still stands")
				end)
				p4:teleportTo(home)
				t.after(600, step3)
			end)
		end)
	end

	-- 1: in a room, its look texts, out again
	if not t.check(p:createFamiliar(name, 3), "Bot Tester 3's familiar for 3 seconds") then
		return finish(t)
	end
	local familiarId = familiarOf(p):getId()
	enter(p, rooms[1])
	t.after(4500, function(t)
		local p2 = bot()
		if not p2 then
			return finish(t)
		end
		local kept = p2:kv():get("familiar-time-left")
		part("1", function()
			t.check(Creature(familiarId) ~= nil and type(kept) == "number" and (p2:kv():get("familiar-summon-time") or 0) < os.time(),
				"1. in " .. rooms[1].name .. "'s room, 4.5 s later: the familiar of 3 seconds, waiting by the lever, is still there, past its old end (" .. tostring(kept) .. " s kept)")
			local f = Creature(familiarId)
			local want = "It will disappear in " .. Game.getTimeInWords(type(kept) == "number" and kept or -1)
			local onLook = handler("data/scripts/eventcallbacks/player/on_look.lua", "playerOnLook")
			-- (the battle list's look is an event of data/events/scripts/player.lua: Canary takes the events' functions off
			-- the Player class when it loads them, so the file is loaded again with a Player table of its own)
			local env = setmetatable({ Player = {} }, { __index = _G })
			local chunk = assert(loadfile("data/events/scripts/player.lua"))
			setfenv(chunk, env)
			chunk()
			local texts = looks(function()
				onLook(p2, f, f:getPosition(), 1)
				env.Player.onLookInBattleList(p2, f, 1)
			end)
			t.check(texts[1] ~= nil and texts[1]:find(want, 1, true) ~= nil, "   the look says the seconds kept: \"" .. tostring(texts[1]) .. "\"")
			t.check(texts[2] ~= nil and texts[2]:find(want, 1, true) ~= nil, "   the battle list's look too: \"" .. tostring(texts[2]) .. "\"")
		end)
		-- (the libs loaded again, as a reload does: the clock and the rooms live on)
		part("1r", function()
			dofile("data/libs/systems/familiar.lua")
			t.check(FamiliarTimer ~= nil and FamiliarTimer.rooms[rooms[1].zone:getName()] ~= nil, "   the familiar's lib loaded again (a reload): the rooms are still known")
		end)
		p2:teleportTo(home)
		t.after(500, function(t)
			local p3 = bot()
			if not p3 then
				return finish(t)
			end
			local untilTime = p3:kv():get("familiar-summon-time") or 0
			part("1b", function()
				t.check(p3:kv():get("familiar-time-left") == nil and type(kept) == "number" and math.abs(untilTime - (os.time() + kept)) <= 1 and Creature(familiarId) ~= nil,
					"   out again: the clock runs from the seconds kept (" .. tostring(untilTime - os.time()) .. " s left), the familiar with its master")
			end)
			t.after(math.max(0, (type(kept) == "number" and kept or 0) - 1.2) * 1000, function(t)
				part("1c", function()
					t.check(Creature(familiarId) ~= nil, "   a moment before its new end it is still there")
				end)
				t.after(2700, function(t)
					part("1d", function()
						t.check(Creature(familiarId) == nil, "   and it is gone on time")
					end)
					step2(t)
				end)
			end)
		end)
	end)
end
