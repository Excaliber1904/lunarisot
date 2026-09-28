-- Q2-004: Heart of Destruction, World Devourer lever. A stale fight storage (after a logout or restart) no longer
-- blocks the lever for everyone, the 30-minute timeout resets the team's storages and stops the polarity shifts
-- (which kept pulling them back in), and logging in clears a stale storage. Needs 3 bots.
local DIR = "data-otservbr-global/scripts/quests/heart_of_destruction/"
local PUSH = Position(32272, 31374, 14) -- the destruction column's first square: the lever user stands here
local COLUMNS = { Position(32271, 31374, 14), PUSH, Position(32273, 31374, 14) }
local OUTSIDE = Position(32208, 31372, 14)
local KEYS = { 14334, 14335, 14336 }

local function fightStorage(p)
	return p:getStorageValue(14334) >= 1 or p:getStorageValue(14335) >= 1 or p:getStorageValue(14336) >= 1
end

local function findLever()
	for dx = -3, 3 do
		for dy = -3, 3 do
			local tile = Tile(Position(PUSH.x + dx, PUSH.y + dy, PUSH.z))
			for _, item in ipairs(tile and tile:getItems() or {}) do
				if item:getActionId() == 14332 then
					return item
				end
			end
		end
	end
end

return function(t)
	local lever = findLever()
	local bots = {}
	for i = 1, 3 do
		bots[i] = Player("Bot Tester " .. i)
	end
	if not t.check(lever ~= nil and bots[1] and bots[2] and bots[3], "lever (aid 14332) found and 3 bots online") then
		return t.done()
	end
	local team = { bots[1], t.player, bots[2] } -- hunger, destruction (lever user), rage
	local bystander = bots[3]
	local homes = {}
	for i, p in ipairs({ t.player, bots[1], bots[2], bots[3] }) do
		homes[i] = { player = p, pos = p:getPosition(), cooldown = p:getBossCooldown("World Devourer") }
	end
	local action = t.capture(DIR .. "actions_final_lever.lua")[1]
	local handlers = t.capture(DIR .. "creaturescripts_devourer_player_death.lua")

	-- a player who logged out during an earlier fight still has a storage
	bystander:setStorageValue(14334, 1)

	local scheduled, stopped = {}, {}
	local realAddEvent, realStopEvent = addEvent, stopEvent
	local function record()
		addEvent = function(fn, delay, ...)
			scheduled[#scheduled + 1] = { fn = fn, delay = delay }
			return 810000 + #scheduled
		end
		stopEvent = function(id)
			stopped[#stopped + 1] = id
		end
	end
	local function restore()
		addEvent, stopEvent = realAddEvent, realStopEvent
	end

	for i, p in ipairs(team) do
		p:teleportTo(COLUMNS[i])
	end
	if lever:getId() ~= 8911 then
		lever:transform(8911)
	end
	record()
	local ok, err = pcall(action.onUse, t.player, lever, lever:getPosition(), nil, lever:getPosition())
	restore()
	t.check(ok, "lever: no Lua error " .. (ok and "" or tostring(err)))
	local inFight = 0
	for _, p in ipairs(team) do
		if fightStorage(p) then
			inFight = inFight + 1
		end
	end
	t.check(inFight == 3, "a bystander's stale storage does not block the lever: the team is in (" .. inFight .. "/3)")

	-- the 30-minute timeouts
	local timeouts, shifts = {}, nil
	for _, e in ipairs(scheduled) do
		if e.delay == 30 * 60000 then
			timeouts[#timeouts + 1] = e.fn
		elseif e.delay == 30000 then
			shifts = e
		end
	end
	t.check(#timeouts == 3 and shifts ~= nil, "3 room timeouts and the polarity shifts scheduled")
	scheduled, stopped = {}, {}
	record()
	ok, err = pcall(function()
		for _, fn in ipairs(timeouts) do
			fn()
		end
	end)
	restore()
	t.check(ok, "timeouts: no Lua error " .. (ok and "" or tostring(err)))
	local cleared = 0
	for _, p in ipairs(team) do
		if not fightStorage(p) and p:getPosition() == OUTSIDE then
			cleared = cleared + 1
		end
	end
	t.check(cleared == 3, "timeout: the team is outside and its storages are reset (" .. cleared .. "/3)")
	-- the lever scheduled the three timeouts (ids 810001-810003) and then the polarity shifts (810004)
	local shiftsStopped = false
	for _, id in ipairs(stopped) do
		if id == 810004 then
			shiftsStopped = true
		end
	end
	t.check(shiftsStopped, "timeout stops the polarity shifts")

	-- logging in clears a stale storage
	for _, h in ipairs(handlers) do
		if h.onLogin then
			h.onLogin(bystander)
		end
	end
	t.check(not fightStorage(bystander), "login clears a stale fight storage")

	-- clean up
	for _, h in ipairs(homes) do
		for _, key in ipairs(KEYS) do
			h.player:setStorageValue(key, -1)
		end
		h.player:setBossCooldown("World Devourer", h.cooldown)
	end
	if lever:getId() ~= 8911 then
		lever:transform(8911)
	end
	t.after(1500, function(t)
		for _, h in ipairs(homes) do
			h.player:teleportTo(h.pos)
		end
		t.done()
	end)
end
