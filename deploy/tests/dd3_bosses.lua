-- Dangerous Depths: the warzone bosses' rooms (P0-H1, quest lane 1, 2026-10-14; truth sheet
-- deploy/quests/truth/dangerous-depths.md; lib/quests/dangerous_depths.lua, scripts/quests/dangerous_depth/
-- movements_boss_entrance.lua, creaturescripts_bosses_mission_depths.lua, actions_using_crystals.lua).
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 40 dd3_bosses
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- Bot Tester 1 beside Gnomus (the hub), its moves recorded instead of made (it never stands in a boss room): TibiaWiki's
-- "The bosses have a 4-hour cooldown ... If the boss is defeated successfully, the cooldown starts when the boss dies.
-- If a team enters the boss room but exits without killing the boss, the cooldown starts ... If a team ... waits to get
-- kicked from the boss room due to time running out ... there is no cooldown": the three entrances (4 hours from the
-- entry, refused within them), a boss's death by each of its five names (4 hours from the death for whoever is in the
-- room, nobody else; the way out opened for 20 minutes; each form's monster carries the death event; the Duke's room
-- ends before the Count's pump room), the time-out (no cooldown while the boss lives, the death's cooldown kept after
-- it died, an open way out closed); the bosses' heavy crystal fragments (27713) count on a geode like mined ones.
-- Puts back: every Dangerous Depths storage, the bosses' cooldown rows, the geode's count (a global key), the way out the
-- test opened, the boss the test made (removed in the same step), clearForgotten, the stubs, the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local BBT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/bb_lib.lua")
local DDT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dd_lib.lua")
local DD = DangerousDepths
local DIR = "data-otservbr-global/scripts/quests/dangerous_depth/"
local GNOMUS = Position(33753, 32165, 14)
local HOURS_4 = 4 * 60 * 60
local FRAGMENT, GEODE = 27713, 27510
local GEODE_IV = Position(33459, 32267, 15)
local GEODE_KEY = Storage.Quest.U11_50.DangerousDepths.Geodes.WarzoneIV

-- the entrance (action id 57243), the boss, the boss room's first square
local ENTRANCES = {
	{ at = Position(33460, 32267, 15), boss = "The Baron from Below", to = Position(33650, 32310, 15) },
	{ at = Position(33324, 32109, 15), boss = "The Count of the Core", to = Position(33681, 32338, 15) },
	{ at = Position(33275, 32316, 15), boss = "The Duke of the Depths", to = Position(33717, 32302, 15) },
}
-- the dying creature's name, a square in its room, its way out
local DEATHS = {
	{ name = "The Baron from Below", inside = Position(33650, 32300, 15), exit = Position(33650, 32312, 15) },
	{ name = "The Hungry Baron from Below", inside = Position(33650, 32300, 15), exit = Position(33650, 32312, 15) },
	{ name = "The Count of the Core", inside = Position(33681, 32330, 15), exit = Position(33681, 32340, 15) },
	{ name = "The Duke of the Depths", inside = Position(33700, 32302, 15), exit = Position(33719, 32302, 15) },
	{ name = "The Fire Empowered Duke", inside = Position(33700, 32302, 15), exit = Position(33719, 32302, 15) },
}
local BARON_ROOM = { from = Position(33638, 32291, 15), to = Position(33675, 32313, 15) }
local BARON_EXIT = Position(33462, 32267, 15)

local saved
local opened = {} -- ways out the test opened: { pos, destination }
local made = {} -- creatures the test made
local realClear

local function act(label, fn, gap)
	return { label = label, act = fn, gap = gap }
end

local function heardSince(text)
	return BBT.heardText(text, saved.heardAt)
end

local function mark()
	saved.heardAt = #BBT.heard + 1
end

-- a line heard since the mark that holds `part`
local function heardHas(part)
	for i = saved.heardAt, #BBT.heard do
		if BBT.heard[i].text:find(part, 1, true) then
			return true
		end
	end
	return false
end

local function samePos(a, b)
	return a ~= nil and b ~= nil and a.x == b.x and a.y == b.y and a.z == b.z
end

local function where(p)
	return p and string.format("%d,%d,%d", p.x, p.y, p.z) or "nowhere"
end

local function left(bot, boss)
	local raw = DDT.cooldown(bot, boss)
	return raw and (tonumber(raw) - os.time()) or nil
end

local function fourHours(t, bot, boss, label)
	local l = left(bot, boss)
	t.check(l ~= nil and l >= HOURS_4 - 10 and l <= HOURS_4, label .. ": " .. boss .. " in 4 hours (" .. tostring(l) .. " s)")
end

local function closeWay(entry)
	local tile = Tile(entry.pos)
	local way = tile and tile:getItemById(22761)
	if way then
		way:transform(1949)
		if entry.destination then
			way:setDestination(entry.destination)
		end
	end
end

-- a free square in a room's box (for the boss the test makes)
local function freeIn(room)
	for x = room.from.x + 3, room.to.x - 3 do
		for y = room.from.y + 3, room.to.y - 3 do
			local p = Position(x, y, room.from.z)
			local tile = Tile(p)
			if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
				return p
			end
		end
	end
	return nil
end

local steps = {
	act("the boss entrances", function(t, bot)
		local entrance = t.capture(DIR .. "movements_boss_entrance.lua")[1]
		for _, e in ipairs(ENTRANCES) do
			bot:kv():remove(Player.bossCooldownScope(e.boss))
			local fake = {
				getPosition = function()
					return Position(e.at.x, e.at.y, e.at.z)
				end,
			}
			local from = Position(e.at.x, e.at.y + 1, e.at.z)
			DDT.moves = {}
			entrance.onStepIn(bot, fake, e.at, from)
			t.check(samePos(DDT.lastMove(), e.to), e.boss .. ": into the room (" .. where(DDT.lastMove()) .. ")")
			fourHours(t, bot, e.boss, "the entry")
			DDT.moves = {}
			mark()
			entrance.onStepIn(bot, fake, e.at, from)
			t.check(samePos(DDT.lastMove(), from) and heardSince("You have to wait ") and heardHas(" to face " .. e.boss .. " again!"), e.boss .. ": within the 4 hours refused, sent back (" .. where(DDT.lastMove()) .. ")")
			bot:kv():remove(Player.bossCooldownScope(e.boss))
		end
	end),

	act("a boss's death", function(t, bot)
		local death = t.capture(DIR .. "creaturescripts_bosses_mission_depths.lua")[1]
		for _, d in ipairs(DEATHS) do
			local room = DD.BOSS_ROOMS[d.name:lower()]
			if not t.check(room ~= nil, d.name .. ": a known boss room") then
				break
			end
			local tile = Tile(d.exit)
			local way = tile and tile:getItemById(1949)
			t.check(way ~= nil, d.name .. ": its closed way out at " .. where(d.exit))
			local entry = { pos = d.exit, destination = way and way:getDestination() }
			bot:kv():remove(Player.bossCooldownScope(room.name))
			-- nobody in the room: no cooldown for the bot outside
			local fake = {
				getName = function()
					return d.name
				end,
			}
			DDT.at = nil
			local timers = DDT.withTimers(function()
				death.onDeath(fake)
			end)
			t.check(DDT.cooldown(bot, room.name) == nil, d.name .. ": no cooldown for a player outside the room")
			closeWay(entry)
			-- the bot in the room
			DDT.at = d.inside
			timers = DDT.withTimers(function()
				death.onDeath(fake)
			end)
			DDT.at = nil
			fourHours(t, bot, room.name, d.name .. " dies")
			local open = Tile(d.exit) and Tile(d.exit):getItemById(22761)
			t.check(open ~= nil and #timers == 1 and timers[1].delay == 20 * 60 * 1000, d.name .. ": the way out open for 20 minutes")
			closeWay(entry)
			t.check(Tile(d.exit):getItemById(1949) ~= nil, d.name .. ": the way out closed again by the test")
			bot:kv():remove(Player.bossCooldownScope(room.name))
		end
		-- each form's monster carries the death event (Monster:setType swaps the events: a form without it opened nothing)
		for _, name in ipairs({ "The Baron from Below", "The Hungry Baron from Below", "The Count of the Core", "The Duke of the Depths", "The Fire Empowered Duke" }) do
			local has = false
			local mType = MonsterType(name)
			for _, event in ipairs(mType and mType:getCreatureEvents() or {}) do
				has = has or event == "DepthWarzoneBossDeath"
			end
			t.check(has, name .. ": the death event registered")
		end
		-- the Duke's room ends at y 32311: the Count's pump room south of it is not his (a player there got the Duke's
		-- cooldown at his death, and lost it at his time-out)
		local duke = DD.BOSS_ROOMS["the duke of the depths"]
		bot:kv():remove(Player.bossCooldownScope("The Duke of the Depths"))
		DDT.at = Position(33685, 32313, 15)
		DDT.withTimers(function()
			death.onDeath({
				getName = function()
					return "The Duke of the Depths"
				end,
			})
		end)
		DDT.at = nil
		closeWay({ pos = duke.way, destination = duke.back })
		t.check(duke.to.y == 32311 and DDT.cooldown(bot, "The Duke of the Depths") == nil, "a player in the Count's pump room (33685,32313) gets no cooldown at the Duke's death")
	end),

	act("the time-out", function(t, bot)
		if not t.check(DD.bossInRoom ~= nil and DD.timeOut ~= nil, "the time-out is the quest library's") then
			return
		end
		-- the geodes' fights end through it (30 minutes, each with its boss's name), not through clearForgotten alone
		local f = io.open(DIR .. "actions_using_crystals.lua", "rb")
		local source = f and f:read("*a") or ""
		if f then
			f:close()
		end
		local found = {}
		for line in source:gmatch("[^\n]+") do
			if line:find("addEvent(DangerousDepths.timeOut, 30 * 60 * 1000,", 1, true) then
				for _, boss in ipairs({ "The Baron from Below", "The Count of the Core", "The Duke of the Depths" }) do
					found[boss] = found[boss] or line:find('"' .. boss .. '")', 1, true) ~= nil
				end
			end
		end
		local wired = 0
		for _, yes in pairs(found) do
			wired = wired + (yes and 1 or 0)
		end
		t.check(wired == 3 and not source:find("addEvent(clearForgotten", 1, true), "the three fights end through the time-out with their boss (" .. wired .. "/3)")
		t.check(source:find("Position(33684, 32293, 15), Position(33724, 32311, 15)", 1, true) ~= nil and not source:find("Position(33724, 32314, 15)", 1, true), "the Duke's time-out box ends at y 32311 (not in the Count's pump room)")
		t.check(not DD.bossInRoom(BARON_ROOM, "The Baron from Below"), "the Baron's room is empty")
		local cleared = {}
		realClear = clearForgotten
		clearForgotten = function(from, to, exit, storage)
			cleared[#cleared + 1] = { exit = exit, storage = storage }
		end
		local ok, err = pcall(function()
			-- the boss died: the death's cooldown stays for a player still in the room (the lava pump's room is in it), and
			-- the way out the death opened is closed (a later team would reach the pump without a kill)
			local baron = DD.roomOf("The Baron from Below")
			t.check(DD.openWay(baron), "the Baron's way out opened (as at his death)")
			bot:setBossCooldown("The Baron from Below", os.time() + HOURS_4)
			DDT.at = Position(33673, 32302, 15)
			DD.timeOut(BARON_ROOM.from, BARON_ROOM.to, BARON_EXIT, GEODE_KEY, "The Baron from Below")
			DDT.at = nil
			fourHours(t, bot, "The Baron from Below", "after the boss's death the time-out keeps it")
			t.check(#cleared == 1 and samePos(cleared[1].exit, BARON_EXIT) and cleared[1].storage == GEODE_KEY, "everyone sent out (clearForgotten)")
			local way = Tile(baron.way) and Tile(baron.way):getItemById(1949)
			t.check(way ~= nil and samePos(way:getDestination(), baron.back), "the time-out closed the way out (to " .. where(way and way:getDestination()) .. ")")
			-- the boss lives: no cooldown for whoever is still in the room
			local at = freeIn(BARON_ROOM)
			local boss = at and Game.createMonster("The Hungry Baron from Below", at, false, true)
			if t.check(boss ~= nil, "a boss in the room (made by the test, removed in this step)") then
				made[#made + 1] = boss:getId()
				t.check(DD.bossInRoom(BARON_ROOM, "The Baron from Below"), "the boss is found by its changed name")
				DDT.at = Position(33650, 32300, 15)
				DD.timeOut(BARON_ROOM.from, BARON_ROOM.to, BARON_EXIT, GEODE_KEY, "The Baron from Below")
				DDT.at = nil
				boss:remove()
				t.check(DDT.cooldown(bot, "The Baron from Below") == nil, "kicked by the time-out while the boss lives: no cooldown")
			end
		end)
		DDT.at = nil
		clearForgotten, realClear = realClear, nil
		for _, id in ipairs(made) do
			local m = Monster(id)
			if m then
				m:remove()
			end
		end
		t.check(ok, "the time-out ran" .. (ok and "" or (": " .. tostring(err))))
	end),

	act("a boss's heavy crystal fragment on a geode", function(t, bot)
		local captured = t.capture(DIR .. "actions_using_crystals.lua")[1]
		local ids = {}
		for _, call in ipairs(captured.calls) do
			if call[1] == "id" then
				for i = 2, #call do
					ids[call[i]] = true
				end
			end
		end
		t.check(ids[27509] and ids[FRAGMENT], "used on the geodes: the mined fragments (27509) and the bosses' (27713)")
		local geode = Tile(GEODE_IV) and Tile(GEODE_IV):getItemById(GEODE)
		if not t.check(geode ~= nil, "Warzone IV's geode at " .. where(GEODE_IV)) then
			return
		end
		saved.geode = Game.getStorageValue(GEODE_KEY)
		Game.setStorageValue(GEODE_KEY, 5)
		local before = bot:getItemCount(FRAGMENT)
		local fragment = bot:addItem(FRAGMENT, 1)
		if t.check(fragment ~= nil, "a heavy crystal fragment (27713)") then
			captured.onUse(bot, fragment, fragment:getPosition(), geode, GEODE_IV, false)
			t.check(Game.getStorageValue(GEODE_KEY) == 6 and bot:getItemCount(FRAGMENT) == before, "it counts on the geode (6) and is used up")
		end
		Game.setStorageValue(GEODE_KEY, saved.geode)
		saved.geode = nil
	end),
}

return function(t)
	QW.run(t, {
		steps = steps,
		setup = function(t, bot)
			saved = {
				keys = DDT.saveKeys(bot),
				cooldowns = DDT.saveCooldowns(bot),
				fragments = bot:getItemCount(FRAGMENT),
				heardAt = 1,
			}
			t.check(DangerousDepths ~= nil and DangerousDepths.BOSS_ROOMS ~= nil, "the quest's library is loaded")
			local npc = QW.npcNear("Gnomus", GNOMUS)
			t.check(npc ~= nil and QW.beside(bot, npc), "the bot stands beside Gnomus")
			DDT.clearKeys(bot)
			BBT.stubTimer()
			BBT.listen(bot)
			DDT.stubMoves(bot)
		end,
		finish = function(t, bot)
			DDT.unstubMoves()
			BBT.unstubAll()
			if realClear then
				clearForgotten, realClear = realClear, nil
			end
			for _, id in ipairs(made) do
				local m = Monster(id)
				if m then
					m:remove()
				end
			end
			if saved.geode ~= nil then
				Game.setStorageValue(GEODE_KEY, saved.geode)
			end
			for _, d in ipairs(DEATHS) do
				local tile = Tile(d.exit)
				if tile and tile:getItemById(22761) then
					t.log("a way out left open at " .. where(d.exit) .. ": closed")
					closeWay({ pos = d.exit })
				end
			end
			local extra = bot:getItemCount(FRAGMENT) - saved.fragments
			if extra > 0 then
				bot:removeItem(FRAGMENT, extra)
			end
			DDT.restoreKeys(bot, saved.keys)
			DDT.restoreCooldowns(bot, saved.cooldowns)
		end,
	})
end
