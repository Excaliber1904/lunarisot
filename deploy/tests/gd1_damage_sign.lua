-- Grave Danger's damage handlers (P0-F, quest lane 2, 2026-10-14; lesson L32; tracker "Findings (onHealthChange chat)"
-- (1) and (6)): Canary hands onHealthChange the damage NEGATIVE, and five OTServBR boss handlers summed it as TFS's
-- positive damage, so their counters went down and the mechanics they start never came: Count Vlarkorth's Dark summons,
-- Earl Osam's spheres, Rewar the Bloody's Fetters, Lord Azaram's soul and splinters (his counter rose with heals instead),
-- and the Ugly Monster never came out of Gaffir or Guard Captain Quaid. Scarlett Etzel's handler called attacker:getId()
-- on a hit by nobody. Real hits from Bot Tester 1 through the engine (doTargetCombatHealth, physical), in one-tick visits
-- outside the Thais temple (every boss is made and removed in the same tick: none acts, none dies, no loot):
--   * each counter holds the damage taken after one hit below its threshold (the mechanics the thresholds start are
--     OTServBR's, not judged here);
--   * the Ugly Monster comes out of Gaffir for a hit when the dice say so (stubbed for the one hit);
--   (heals are not tried: in the old-code run of 2026-10-14 a heal from the bot moved neither Lord Azaram's count nor
--   Gaffir's dice, under the old code that counted heals too, so a heal check proves nothing either way);
--   * a real hit by nobody on Scarlett while she stands still lands, and her handler schedules nothing (the old one's
--     Lua error shows in the server log only: the runners' log check is the proof there).
-- Everything is put back: the creatures, their Lua storage, the Ugly Monster and its global, the dice, Scarlett's
-- globals, the bot's square and health. Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 25 gd1_damage_sign
local OUTSIDE = Position(32312, 32122, 7) -- just outside the Thais temple (no protection zone): one-tick visits only
local HIT = -100

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, home = bot:getId(), bot:getPosition()
	local created = {}
	local realRandom = math.random
	local saved = {
		mayDie = rawget(_G, "SCARLETT_MAY_DIE"),
		mayTransform = rawget(_G, "SCARLETT_MAY_TRANSFORM"),
		ugly = Game.getStorageValue(GlobalStorage.UglyMonster),
	}

	local function clearCreatures()
		for _, id in ipairs(created) do
			local m = Creature(id)
			if m then
				m:remove()
			end
			if monsterStorage then
				monsterStorage[id] = nil
			end
			if _G.GlobalBosses then
				_G.GlobalBosses[id] = nil -- a reward boss gets an entry when it appears
			end
		end
		created = {}
	end

	local function restore()
		math.random = realRandom
		clearCreatures()
		rawset(_G, "SCARLETT_MAY_DIE", saved.mayDie)
		rawset(_G, "SCARLETT_MAY_TRANSFORM", saved.mayTransform)
		Game.setStorageValue(GlobalStorage.UglyMonster, saved.ugly)
		local p = Player(botId)
		if p then
			if p:getPosition() ~= home then
				p:teleportTo(home)
			end
			p:addHealth(p:getMaxHealth())
		end
	end

	--- The squares beside `center` where a creature can stand, up to `n`.
	local function freeAround(center, n)
		local found = {}
		for dx = -1, 1 do
			for dy = -1, 1 do
				if dx ~= 0 or dy ~= 0 then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local tile = Tile(pos)
					if tile and tile:getGround() and not tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:hasProperty(CONST_PROP_BLOCKSOLID) and not tile:getTopCreature() then
						found[#found + 1] = pos
						if #found >= n then
							return found
						end
					end
				end
			end
		end
		return found
	end

	local function spawn(name, pos)
		local m = Game.createMonster(name, pos, false, true)
		if m then
			created[#created + 1] = m:getId()
		end
		return m
	end

	--- A real hit (amount < 0) or heal (amount > 0) by `casterId` through the engine; the health the creature lost.
	local function strike(casterId, m, combatType, amount)
		local before = m:getHealth()
		doTargetCombatHealth(casterId, m, combatType, amount, amount, CONST_ME_NONE)
		return before - m:getHealth()
	end

	-- a boss's damage counter (its Lua storage 1) after one physical hit: the damage taken, positive
	local function counter(name, sq)
		local m = spawn(name, sq)
		if not t.check(m ~= nil, name .. " placed (a one-tick visit)") then
			return nil
		end
		-- (Earl Osam's handler may make a Frozen Soul somewhere in his room at random: the dice say no for the hit)
		math.random = function(a, b)
			if a ~= nil then
				return a
			end
			return realRandom()
		end
		local lost = strike(botId, m, COMBAT_PHYSICALDAMAGE, HIT)
		math.random = realRandom
		local count = m:getStorageValue(1)
		t.check(lost > 0 and count == lost, string.format("%s: a hit of %d counts %d damage taken (was the damage's sign: negative)", name, lost, count))
		return m, lost
	end

	bot:addHealth(bot:getMaxHealth())
	bot:teleportTo(OUTSIDE)
	local tile = Tile(bot:getPosition())
	local outside = bot:getPosition() == OUTSIDE and tile and not tile:hasFlag(TILESTATE_PROTECTIONZONE)
	local ok, err = true, nil
	if t.check(outside, "the bot stands outside the temple") then
		ok, err = pcall(function()
			local sq = freeAround(bot:getPosition(), 6)
			if not t.check(#sq == 6, "six free squares beside the bot: " .. #sq) then
				return
			end
			counter("Count Vlarkorth", sq[1])
			counter("Earl Osam", sq[2])
			counter("Rewar The Bloody", sq[3])
			counter("Lord Azaram", sq[4])

			-- the Ugly Monster out of Gaffir: the dice (1 in 1,000,000 a point of damage) give 1 for this hit
			local gaffir = spawn("Gaffir", sq[5])
			if t.check(gaffir ~= nil, "Gaffir placed") then
				Game.setStorageValue(GlobalStorage.UglyMonster, 0)
				local at = gaffir:getPosition()
				math.random = function(a, b)
					if a == 1 and b == 1000000 then
						return 1
					end
					return realRandom(a, b)
				end
				strike(botId, gaffir, COMBAT_PHYSICALDAMAGE, HIT)
				math.random = realRandom
				local ugly = nil
				for _, c in ipairs(Game.getSpectators(at, false, false, 1, 1, 1, 1)) do
					if c:getName() == "Ugly Monster" then
						ugly = c
						created[#created + 1] = c:getId()
					end
				end
				t.check(ugly ~= nil and Game.getStorageValue(GlobalStorage.UglyMonster) == 1, "a hit on Gaffir with the dice at 1: the Ugly Monster comes out")
			end

			-- Scarlett Etzel, standing still (the chestplate used): a real hit by nobody (a field without an owner). On the
			-- old code the hit lands too (a handler that fails leaves the damage as it came: creatureevent.cpp
			-- executeHealthChange), but its Lua error (attacker:getId() on nil) stands in the server log, which the
			-- runners read: that is this check's proof. (Her script is not loaded again here: its createCombatArea works
			-- only while scripts load.)
			local scarlett = spawn("Scarlett Etzel", sq[6])
			if t.check(scarlett ~= nil, "Scarlett Etzel placed") then
				rawset(_G, "SCARLETT_MAY_DIE", 1)
				scarlett:setStorageValue(Storage.Quest.U12_20.GraveDanger.CobraBastion.Questline, 1)
				scarlett:setMoveLocked(true)
				local lost = strike(0, scarlett, COMBAT_PHYSICALDAMAGE, HIT)
				t.check(lost == -HIT and rawget(_G, "SCARLETT_MAY_DIE") == 1, string.format("Scarlett, a hit of %d by nobody while she stands still: it lands (%d), her handler answers it, nothing scheduled", -HIT, lost))
				scarlett:setMoveLocked(false)
			end
		end)
	end
	restore()
	t.check(ok, "no Lua error" .. (ok and "" or (" (" .. tostring(err) .. ")")))
	t.check(bot:getPosition() == home and math.random == realRandom, "the bot is home again, the dice as they were")
	t.done()
end
