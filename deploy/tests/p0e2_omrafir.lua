-- run.ps1 -Seconds 20 p0e2_omrafir
-- P0-E2 (2026-10-05), Part B finding (26b): Omrafir's split (scripts/creaturescripts/monster/omrafir_explode.lua,
-- TibiaWiki's rule), in his room (33581-33598, 32370-32388, 12), no bot needed:
-- 1. Omrafir carries OmrafirExplode and OmrafirFightEnd, a Flame of Omrafir OmrafirFlameDeath.
-- 2. No flame killed: at 40% he fights on. A flame of his killed: at 60% nothing, at 45% he bursts into 9 Hellfire
--    Fighters all over the room. When the last of them dies he is back in the centre, healed in full.
-- 3. Never a fourth time; his death starts the count over.
-- Deaths are handled on the server's next creature tick: the checks wait for them. Puts back: removes every creature it
-- made in the room, the fight's state.
local F = OmrafirFight
local ROOM = { from = Position(33581, 32370, 12), to = Position(33598, 32388, 12) }

local function inRoom(name)
	local found = {}
	for _, c in ipairs(Game.getSpectators(Position(33589, 32379, 12), false, false, 10, 10, 10, 10)) do
		local p = c:getPosition()
		if c:isMonster() and c:getName() == name and p.x >= ROOM.from.x and p.x <= ROOM.to.x and p.y >= ROOM.from.y and p.y <= ROOM.to.y then
			found[#found + 1] = c
		end
	end
	return found
end

local function kill(monster)
	monster:setTarget(nil)
	doTargetCombatHealth(0, monster, COMBAT_PHYSICALDAMAGE, -monster:getMaxHealth() * 3, -monster:getMaxHealth() * 3, CONST_ME_NONE)
end

local function healthTo(monster, percent)
	monster:addHealth(math.floor(monster:getMaxHealth() * percent / 100) - monster:getHealth())
end

return function(t)
	if not t.check(F ~= nil, "OmrafirFight is loaded") then
		return t.done()
	end
	if not t.check(#inRoom("Omrafir") + #inRoom("Hellfire Fighter") + #inRoom("Flame of Omrafir") == 0, "his room is empty (no raid going on)") then
		return t.done()
	end
	local omrafir, fighters
	local finished = false

	local function finish()
		if finished then
			return
		end
		finished = true
		for _, name in ipairs({ "Omrafir", "Hellfire Fighter", "Flame of Omrafir" }) do
			for _, c in ipairs(inRoom(name)) do
				c:remove()
			end
		end
		F.reset()
		F.pending = false
		t.check(#inRoom("Omrafir") + #inRoom("Hellfire Fighter") + #inRoom("Flame of Omrafir") == 0, "the room is empty again")
		t.done()
	end

	local function step(ms, fn)
		t.after(ms, function(t)
			if finished then
				return
			end
			local ok, err = pcall(fn)
			if not ok then
				t.check(false, "no Lua error: " .. tostring(err))
				finish()
			end
		end)
	end

	local ok, err = pcall(function()
		F.reset()
		omrafir = Game.createMonster("Omrafir", F.CENTER, true, true)
		if not t.check(omrafir ~= nil, "Omrafir in his room") then
			error("no Omrafir")
		end
		local think, death = omrafir:getEvents(CREATURE_EVENT_THINK), omrafir:getEvents(CREATURE_EVENT_DEATH)
		t.check(table.contains(think, "OmrafirExplode") and table.contains(death, "OmrafirFightEnd"), "Omrafir carries OmrafirExplode and OmrafirFightEnd")
		healthTo(omrafir, 40)
		t.check(not F.check(omrafir), "no flame killed: at 40% he fights on")
		local flame = Game.createMonster("Flame of Omrafir", Position(F.CENTER.x + 2, F.CENTER.y, F.CENTER.z), true, true)
		if t.check(flame ~= nil and table.contains(flame:getEvents(CREATURE_EVENT_DEATH), "OmrafirFlameDeath"), "a Flame of Omrafir carries OmrafirFlameDeath") then
			flame:setMaster(omrafir)
			kill(flame)
		end
	end)
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
		return finish()
	end
	step(1500, function()
		t.check(F.flameKilled, "one of his flames killed")
		healthTo(omrafir, 60)
		t.check(not F.check(omrafir), "at 60% nothing yet")
		healthTo(omrafir, 45)
		t.check(F.check(omrafir), "at 45%: he bursts")
	end)
	step(2200, function()
		fighters = inRoom("Hellfire Fighter")
		t.check(#inRoom("Omrafir") == 0 and #fighters == 9 and F.fighters == 9 and F.explosions == 1, string.format("Omrafir gone, %d Hellfire Fighters in the room (state %d, explosion %d)", #fighters, F.fighters, F.explosions))
		for i = 1, #fighters - 1 do
			kill(fighters[i])
		end
	end)
	step(3700, function()
		t.check(#inRoom("Omrafir") == 0 and F.fighters == 1, string.format("eight of them dead: not back yet (state %d)", F.fighters))
		if fighters and fighters[#fighters] then
			kill(fighters[#fighters])
		end
	end)
	step(5200, function()
		local back = inRoom("Omrafir")
		t.check(#back == 1 and back[1]:getHealth() == back[1]:getMaxHealth() and back[1]:getPosition():getDistance(F.CENTER) <= 1 and not F.flameKilled, "the last one dead: he is back in the centre, healed in full")
		omrafir = back[1]
		if omrafir then
			F.explosions = F.MAX_EXPLOSIONS
			F.flameKilled = true
			healthTo(omrafir, 40)
			t.check(not F.check(omrafir), "after three bursts never a fourth")
			local handlers = t.capture("data-otservbr-global/scripts/creaturescripts/monster/omrafir_explode.lua")
			handlers[2].onDeath(omrafir)
			t.check(F.explosions == 0 and not F.flameKilled and F.fighters == 0, "his death starts the count over")
		end
		finish()
	end)
end
