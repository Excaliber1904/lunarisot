-- The Phase Regalia: creatures only (deploy/quests/phase-regalia.md 4.5, 9; test pr7_pvp of 13). No perk works against
-- a player or a player's summon, and none from one: every offensive perk on a hit at a player or a summon leaves it
-- as it is and strikes nothing; every defensive perk on a player's or a summon's hit leaves it as it is and arms no
-- last stand; damage over time whose source is gone counts only outside a PvP zone; healing perks never work in a PvP
-- zone. A monster's own summon is a creature (it counts). Needs 1 bot (run.ps1 -Bots 1 -Seconds 20 pr7_pvp).
local PRT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/pr_lib.lua")
local PR = PhaseRegalia

local OFFENSIVE = { "moonfall", "risingFocus", "finalDark", "balanceOfLight", "tidalStep", "moonsRhythm", "longLight", "shadowmark", "twinMoons" }
local DEFENSIVE = { "moonward", "huntersCalm", "starlessVeil", "recedingWounds", "stillWater", "undertow", "lastLight", "lowTide" }

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local r = PRT.begin(bot)
	PR.moonOverride = false
	local strikes = PRT.recordStrikes(r)
	local god = t.player
	local target
	r.undo[#r.undo + 1] = PRT.fake(bot, "getTarget", function()
		return target
	end)
	r.undo[#r.undo + 1] = PRT.fake(bot, "getHarmony", 5)
	local realPvp = PR.inPvpZone
	local ok, err = pcall(function()
		PR.random = function()
			return 1
		end
		PRT.visit(r, bot, function(bot)
			local free = PRT.freeAround(bot:getPosition(), 4)
			local demon = PRT.monster(r, "Demon", free[1])
			local summon = PRT.monster(r, "Rat", free[2])
			summon:setMaster(bot)
			local monsterSummon = PRT.monster(r, "Rat", free[3])
			monsterSummon:setMaster(demon)
			local function everyOrigin(victim)
				local changed = 0
				for _, origin in ipairs({ ORIGIN_SPELL, ORIGIN_MELEE, ORIGIN_RANGED, ORIGIN_FIST }) do
					local st = PRT.state(bot, OFFENSIVE)
					st.tidalCharged = true
					st.marks[victim:getId()] = systemTime() + 4000
					target = victim
					for _ = 1, 5 do
						local d = PRT.damage(-1000, COMBAT_PHYSICALDAMAGE, origin)
						PR.onPlayerCombat(bot, st, victim, nil, d)
						if d.primary.value ~= -1000 then
							changed = changed + 1
						end
					end
				end
				return changed
			end
			local before = #strikes
			t.check(everyOrigin(god) == 0 and #strikes == before, "every offensive perk on a hit at a player: unchanged, no strike")
			t.check(everyOrigin(summon) == 0 and #strikes == before, "...at a player's summon: unchanged, no strike")
			t.check(everyOrigin(monsterSummon) > 0 and #strikes > before, "...at a monster's own summon: the perks work (a creature)")
			-- defensive
			local function takenFrom(attacker, origin)
				local st = PRT.state(bot, DEFENSIVE)
				st.movedAt = systemTime() - 5000
				st.lastTaken = systemTime() - 5000
				st.veilUntil = systemTime() + 4000
				if attacker then
					st.undertow[attacker:getId()] = systemTime() + 3000
				end
				PR.wearers[bot:getId()] = st
				bot:setHealth(math.floor(bot:getMaxHealth() * 0.2))
				-- a hit of 100 (one that kills arms no last stand: the wearer would be dead)
				local p = PR.onHealthChange(bot, attacker, -100, COMBAT_PHYSICALDAMAGE, 0, COMBAT_NONE, origin or ORIGIN_MELEE)
				bot:addHealth(bot:getMaxHealth())
				return math.abs(p), st.lowPending
			end
			local v, armed = takenFrom(god)
			t.check(v == 100 and not armed, "every defensive perk on a player's hit: unchanged, no last stand armed")
			v, armed = takenFrom(god, ORIGIN_CONDITION)
			t.check(v == 100 and not armed, "...a player's damage over time: unchanged")
			v, armed = takenFrom(summon)
			t.check(v == 100 and not armed, "...a player's summon's hit: unchanged")
			v, armed = takenFrom(demon)
			t.check(v < 100 and armed, "...a creature's hit: lower (" .. v .. "), a last stand armed")
			v = takenFrom(nil, ORIGIN_CONDITION)
			t.check(v < 100, "damage over time whose source is gone, outside a PvP zone: lower (" .. v .. ")")
			PR.inPvpZone = function()
				return true
			end
			v = takenFrom(nil, ORIGIN_CONDITION)
			t.check(v == 100, "...inside a PvP zone: unchanged")
			-- healing in a PvP zone
			local st = PRT.state(bot, { "ebbTide", "lowTide" })
			st.lowTideUntil = systemTime() + 4000
			bot:setHealth(math.floor(bot:getMaxHealth() * 0.3))
			local d = PRT.damage(500, COMBAT_HEALING, ORIGIN_SPELL)
			PR.onPlayerCombat(bot, st, bot, nil, d)
			t.check(d.primary.value == 500 and st.lowTideUntil > systemTime(), "healing perks in a PvP zone: unchanged (Low Tide stays armed)")
			PR.inPvpZone = realPvp
			bot:addHealth(bot:getMaxHealth())
		end)
	end)
	PR.inPvpZone = realPvp
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	end
	local fixed = PRT.finish(bot, r)
	t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
	t.done()
end
