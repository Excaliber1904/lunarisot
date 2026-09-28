-- Q3-006: The New Frontier, Mission 9 arena. A team that died or left no longer locks the arena until the restart,
-- the 30-minute clear releases the lock, and an old fight's clear cannot throw out a later team. Needs 1 bot.
local N = Storage.Quest.U8_54.TheNewFrontier
local LEVER_POSITIONS = { Position(33080, 31014, 2), Position(33081, 31014, 2) }
local ARENA = Position(33063, 31034, 3)
local EXIT = Position(33049, 31017, 2)

local function inArena(p)
	return p:getPosition():getDistance(ARENA) <= 10 and p:getPosition().z == 3
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local team = { t.player, bot }
	local saved = {}
	for i, p in ipairs(team) do
		saved[i] = { pos = p:getPosition(), questline = p:getStorageValue(N.Questline) }
		p:setStorageValue(N.Questline, 25)
	end
	local savedFlag = Game.getStorageValue(N.Mission09[1])
	local action = t.capture("data-otservbr-global/scripts/quests/the_new_frontier/action_arena.lua")[1]

	local scheduled, stopped = {}, {}
	local realAddEvent, realStopEvent = addEvent, stopEvent
	local function pull()
		for i, p in ipairs(team) do
			p:teleportTo(LEVER_POSITIONS[i])
		end
		scheduled = {}
		addEvent = function(fn, delay, ...)
			scheduled[#scheduled + 1] = { fn = fn, delay = delay, args = { ... } }
			return 820000 + #scheduled
		end
		stopEvent = function(id)
			stopped[#stopped + 1] = id
		end
		local ok, err = pcall(action.onUse, t.player, nil, nil, nil, nil, false)
		addEvent, stopEvent = realAddEvent, realStopEvent
		local clear
		for _, e in ipairs(scheduled) do
			if e.delay == 30 * 60 * 1000 then
				clear = e
			end
		end
		return ok, err, clear
	end

	-- an earlier team wiped: the lock is still set and a boss is left
	Game.setStorageValue(N.Mission09[1], 1)
	local leftover = Game.createMonster("Rocko", ARENA, true, true)
	local ok, err, clear1 = pull()
	t.check(ok, "lever: no Lua error " .. (ok and "" or tostring(err)))
	t.check(inArena(t.player) and inArena(bot), "a stale lock with nobody inside does not block the arena")
	t.check(leftover and leftover:isRemoved(), "the previous team's monster was removed")
	t.check(clear1 ~= nil and #scheduled == 14, "one clear and 13 boss waves scheduled (" .. #scheduled .. ")")

	-- the clear after 30 minutes: team out, lock released, the fight's waves stopped
	stopped = {}
	stopEvent = function(id)
		stopped[#stopped + 1] = id
	end
	clear1.fn(unpack(clear1.args))
	stopEvent = realStopEvent
	t.check(t.player:getPosition() == EXIT and bot:getPosition() == EXIT, "the clear sends the team out")
	t.check(Game.getStorageValue(N.Mission09[1]) == -1 and #stopped == 14, "and releases the lock and stops the fight's events (" .. #stopped .. ")")

	t.after(1500, function(t) -- the engine limits teleports in a row
		-- a new team starts; the first team's clear (if it had not been stopped) must not touch it
		local _, _, clear2 = pull()
		clear1.fn(unpack(clear1.args))
		t.check(inArena(t.player) and inArena(bot) and Game.getStorageValue(N.Mission09[1]) == 1, "an old fight's clear leaves the next team alone")
		stopEvent = function() end
		clear2.fn(unpack(clear2.args))
		stopEvent = realStopEvent
		Game.setStorageValue(N.Mission09[1], savedFlag)
		t.after(1500, function(t)
			for i, p in ipairs(team) do
				p:setStorageValue(N.Questline, saved[i].questline)
				p:teleportTo(saved[i].pos)
			end
			t.done()
		end)
	end)
end
