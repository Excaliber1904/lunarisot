-- run.ps1 -Server 2 -Bots 1 -Seconds 30 j04_resting_bonuses
-- Engine chat J (2026-10-05): the daily reward streak's stamina (day 4) and soul (day 7) bonuses on a Resting Area
-- (owner D83: "Yes, as real Tibia"; data/scripts/eventcallbacks/player/tibiaot_resting_bonuses.lua). The script's tick
-- is called with chosen elapsed times, all in one Lua call (the real per-second ticks cannot slip in): stamina 1 minute
-- per 3 minutes, per 6 minutes from 39 hours, never past 42; soul at the vocation's soul gain ticks, never past its
-- maximum; nothing below day 4 / day 7 or off a resting area. Bot Tester 1 is put back (stamina, soul, streak, place).
-- A free account (only with freePremium = false and no premium days: never on our server, D5) gets neither. With the
-- server's own online refill on (config staminaPz, ours) the stamina bonus adds nothing; the test then switches that
-- check off (TibiaOTRestingBonuses.staminaPzOn) for the stamina cases and puts it back.
local function walkable(pos)
	local tile = Tile(pos)
	return tile and tile:getGround() and not tile:hasProperty(CONST_PROP_BLOCKSOLID) and not tile:getTopCreature()
end

local function near(center, r, test)
	for dy = -r, r do
		for dx = -r, r do
			local pos = Position(center.x + dx, center.y + dy, center.z)
			if walkable(pos) and test(pos) then
				return pos
			end
		end
	end
end

local function zoneHas(pos)
	for _, zone in ipairs(Zone.getByPosition(pos) or {}) do
		if zone:getName() == "resting-area" then
			return true
		end
	end
	return false
end

return function(t)
	local bot = Player("Bot Tester 1")
	local R = TibiaOTRestingBonuses
	if not t.check(bot ~= nil and R ~= nil, "Bot Tester 1 is online and the bonus script is loaded") then
		return t.done()
	end
	local kv = bot:kv():scoped("daily-reward")
	local saved = { pos = bot:getPosition(), stamina = bot:getStamina(), soul = bot:getSoul(), streak = kv:get("streak") }
	local temple = near(Position(32369, 32241, 7), 2, function(pos)
		return Tile(pos):hasFlag(TILESTATE_PROTECTIONZONE) and zoneHas(pos)
	end)
	local boat = near(Position(32310, 32209, 6), 3, function(pos)
		return Tile(pos):hasFlag(TILESTATE_PROTECTIONZONE) and not zoneHas(pos) and not Tile(pos):getHouse()
	end)
	local soulTicks = bot:getVocation():getSoulGainTicks()
	t.log(string.format("vocation %s: soul gain ticks %d, max soul %d", bot:getVocation():getName(), soulTicks, bot:getMaxSoul()))

	local premium = bot:isPremium()
	local staminaPzOn = R.staminaPzOn
	local pzOn = staminaPzOn()
	t.log(string.format("account: %s; config staminaPz: %s", premium and "premium" or "free", tostring(pzOn)))
	local ok, err = pcall(function()
		bot:teleportTo(temple)
		t.check(bot:isInRestingArea(), "the bot stands on a resting area (the Thais temple)")
		local function stamina(streak, start, ms, want, label)
			kv:set("streak", streak)
			bot:setStamina(start)
			R.stamina[bot:getId()] = nil
			for _, step in ipairs(ms) do
				R.tick(bot, step)
			end
			t.check(bot:getStamina() == want, string.format("stamina, %s: %d -> %d (expected %d)", label, start, bot:getStamina(), want))
		end
		local function soul(streak, start, ms, want, label)
			kv:set("streak", streak)
			bot:addSoul(start - bot:getSoul())
			R.soul[bot:getId()] = nil
			R.tick(bot, ms)
			t.check(bot:getSoul() == want, string.format("soul, %s: %d -> %d (expected %d)", label, start, bot:getSoul(), want))
		end
		if pzOn then
			stamina(7, 2000, { 360000 }, 2000, "day 7 with the server's own refill on (no second one)")
		end
		R.staminaPzOn = function()
			return false
		end
		if premium then
			stamina(3, 2000, { 180000 }, 2000, "day 3, 3 minutes")
			stamina(4, 2000, { 180000 }, 2001, "day 4, 3 minutes")
			stamina(4, 2000, { 90000, 90000, 90000 }, 2001, "day 4, 4.5 minutes in three steps")
			stamina(4, 2400, { 180000 }, 2400, "day 4, green hours, 3 minutes")
			stamina(4, 2400, { 180000, 180000 }, 2401, "day 4, green hours, 6 minutes")
			stamina(4, 2519, { 720000 }, 2520, "day 4, 12 minutes from one below full")
			stamina(4, 2520, { 360000 }, 2520, "day 4, full")
			soul(6, 0, soulTicks * 3, 0, "day 6")
			soul(7, 0, soulTicks * 3, 3, "day 7, three soul gain ticks")
			soul(7, bot:getMaxSoul() - 1, soulTicks * 5, bot:getMaxSoul(), "day 7, one below the maximum")
		else
			stamina(7, 2000, { 360000 }, 2000, "a free account, day 7")
			soul(7, 0, soulTicks * 3, 0, "a free account, day 7")
		end

		-- Canary's own timers for the same bonuses (Player.loadDailyRewardBonuses, at login and at a claim) gave a second
		-- soul point (and stamina on every protection-zone square): they start no more
		kv:set("streak", 7)
		local id = bot:getId()
		bot:loadDailyRewardBonuses()
		local started = DailyRewardBonus and (DailyRewardBonus.Stamina[id] or DailyRewardBonus.Soul[id])
		t.check(started == nil, "day 7: the login's Canary timers for stamina and soul start no more (" .. tostring(started) .. ")")
		for _, events in ipairs({ DailyRewardBonus.Stamina, DailyRewardBonus.Soul }) do
			if events[id] then
				stopEvent(events[id])
				events[id] = nil
			end
		end

		bot:teleportTo(boat)
		t.check(not bot:isInRestingArea(), "on a boat (a protection zone that is no resting area)")
		stamina(7, 2000, { 360000 }, 2000, "day 7 on the boat")
		soul(7, 0, soulTicks * 3, 0, "day 7 on the boat")
	end)
	t.check(ok, "no Lua error: " .. tostring(err))

	-- put back
	R.staminaPzOn = staminaPzOn
	bot:teleportTo(saved.pos)
	bot:setStamina(saved.stamina)
	bot:addSoul(saved.soul - bot:getSoul())
	if saved.streak ~= nil then
		kv:set("streak", saved.streak)
	else
		kv:remove("streak")
	end
	R.stamina[bot:getId()], R.soul[bot:getId()] = nil, nil
	t.check(bot:getStamina() == saved.stamina and bot:getSoul() == saved.soul, string.format("the bot is put back (stamina %d of %d, soul %d of %d, streak, position)", bot:getStamina(), saved.stamina, bot:getSoul(), saved.soul))
	t.check(R.staminaPzOn() == pzOn, "the script's staminaPz check is put back")
	t.done()
end
