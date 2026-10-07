-- The Phase Regalia: the offensive perks (deploy/quests/phase-regalia.md 7; test pr3_perks_offense of 13): Moonfall,
-- Rising Focus, Final Dark, Balance of Light, Tidal Step, and the weapons' Moon's Rhythm, Long Light, Shadowmark,
-- Undertow (the mark; its cut is pr4's) and Twin Moons. Each with the plan's numbers on a hit of 1,000 (PhaseRegalia.
-- onPlayerCombat with a real creature, as playerOnCombat calls it), the dice made to hit or miss; its own strikes are
-- recorded, then one real strike shows they never trigger a perk (PhaseRegalia.busy); attacks only (damage over time
-- never counts); and one real hit through the engine (doTargetCombatHealth from the bot, wearing a stand-in zenith
-- helm) reaches the perk. Creatures appear only during one-tick visits outside the temple. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 25 pr3_perks_offense).
local PRT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/pr_lib.lua")
local PR = PhaseRegalia

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local r = PRT.begin(bot)
	local strikes = PRT.recordStrikes(r)
	local target -- the bot's attack target, faked
	r.undo[#r.undo + 1] = PRT.fake(bot, "getTarget", function()
		return target
	end)
	local harmony = 0
	r.undo[#r.undo + 1] = PRT.fake(bot, "getHarmony", function()
		return harmony
	end)
	local function hit(st, creature, value, origin, item)
		local d = PRT.damage(value or -1000, COMBAT_PHYSICALDAMAGE, origin or ORIGIN_SPELL)
		PR.onPlayerCombat(bot, st, creature, item, d)
		return d.primary.value
	end
	local onCombatBefore = PR.onPlayerCombat
	local ok, err = pcall(function()
		PRT.visit(r, bot, function(bot)
			local free = PRT.freeAround(bot:getPosition(), 3)
			local m1 = PRT.monster(r, "Demon", free[1])
			local m2 = PRT.monster(r, "Demon", free[2])
			t.check(m1 ~= nil and m2 ~= nil, "two demons beside the bot (one tick)")
			target = m1
			PR.moonOverride = false

			-- Moonfall: 10% for 40% of the hit again, as holy damage
			local st = PRT.state(bot, { "moonfall" })
			PR.random = function()
				return 10
			end
			local v = hit(st, m1, -1000)
			t.check(v == -1000 and #strikes == 1 and strikes[1].amount == 400 and strikes[1].type == COMBAT_HOLYDAMAGE and strikes[1].target == m1:getId() and not strikes[1].blocked, string.format("Moonfall (dice 10 of 100): the hit unchanged, a holy strike of 400 on the same creature (%s)", strikes[1] and strikes[1].amount or "none"))
			PR.random = function()
				return 11
			end
			hit(st, m1, -1000)
			t.check(#strikes == 1, "Moonfall (dice 11): no strike")
			hit(st, m1, -1000, ORIGIN_CONDITION)
			t.check(#strikes == 1, "damage over time never counts")

			-- Rising Focus: +1% a hit on the target, at most +6%
			st = PRT.state(bot, { "risingFocus" })
			local seen = {}
			for i = 1, 7 do
				seen[i] = hit(st, m1, -1000)
			end
			t.check(seen[1] == -1010 and seen[2] == -1020 and seen[6] == -1060 and seen[7] == -1060, "Rising Focus: 1,010 / 1,020 ... 1,060, then held at +6% (" .. table.concat(seen, ", ") .. ")")
			t.check(hit(st, m2, -1000) == -1000, "a hit on another creature (not the target): no bonus")
			t.check(hit(st, m1, -1000) == -1060, "...and the target's count is kept")
			target = m2
			t.check(hit(st, m2, -1000) == -1010, "a new target: from +1% again")
			st.focus.at = systemTime() - 5001
			t.check(hit(st, m2, -1000) == -1010, "5 seconds without a hit: from +1% again")
			target = m1

			-- Final Dark: attack spells +10% on a creature below 30% health
			st = PRT.state(bot, { "finalDark" })
			t.check(hit(st, m1, -1000) == -1000, "Final Dark: a creature at full health: no bonus")
			m1:setHealth(math.floor(m1:getMaxHealth() * 0.29))
			t.check(hit(st, m1, -1000) == -1100, "Final Dark: below 30% health: 1,100")
			t.check(hit(st, m1, -1000, ORIGIN_MELEE) == -1000, "Final Dark: a weapon hit: no bonus (attack spells only)")
			m1:setHealth(m1:getMaxHealth())

			-- Balance of Light: spells at full harmony +8%
			st = PRT.state(bot, { "balanceOfLight" })
			harmony = 4
			t.check(hit(st, m1, -1000) == -1000, "Balance of Light: harmony 4: no bonus")
			harmony = 5
			t.check(hit(st, m1, -1000) == -1080, "Balance of Light: harmony 5: 1,080")
			t.check(hit(st, m1, -1000, ORIGIN_FIST) == -1000, "Balance of Light: an attack (not a spell): no bonus")
			harmony = 0

			-- Tidal Step: every 3 squares really walked charge the next attack, +12% (playerOnWalk fires before the move, also
			-- for a step a wall stops: a square counts once the wearer stands somewhere new, at the next step or attack)
			st = PRT.state(bot, { "tidalStep" })
			local here = bot:getPosition()
			local elsewhere = Position(here.x + 1, here.y, here.z)
			local function walkedFrom(pos)
				st.walkPos = pos -- where the wearer stood at the step before
				PR.onWalk(bot, st)
			end
			PR.onWalk(bot, st) -- the first step: where the walk starts
			for _ = 1, 5 do
				PR.onWalk(bot, st) -- steps a wall stops: the wearer never moves
			end
			t.check(st.steps == 0 and not st.tidalCharged, "Tidal Step: six steps into a wall: no square counted")
			walkedFrom(elsewhere)
			walkedFrom(elsewhere)
			t.check(hit(st, m1, -1000, ORIGIN_FIST) == -1000, "Tidal Step: two squares: not charged")
			st.steps, st.tidalCharged = 2, false
			st.walkPos = elsewhere -- the third square: walked just before the attack
			t.check(hit(st, m1, -1000, ORIGIN_FIST) == -1120, "Tidal Step: the third square charges the next attack: 1,120")
			t.check(hit(st, m1, -1000, ORIGIN_FIST) == -1000, "Tidal Step: used up by that attack")
			for _ = 1, 9 do
				walkedFrom(elsewhere)
			end
			t.check(hit(st, m1, -1000, ORIGIN_FIST) == -1120 and hit(st, m1, -1000, ORIGIN_FIST) == -1000, "Tidal Step: nine squares still charge one attack only")

			-- Moon's Rhythm: every 5th weapon attack on the same creature +20%
			st = PRT.state(bot, { "moonsRhythm" })
			seen = {}
			for i = 1, 10 do
				seen[i] = hit(st, m1, -1000, ORIGIN_MELEE)
			end
			t.check(seen[4] == -1000 and seen[5] == -1200 and seen[9] == -1000 and seen[10] == -1200, "Moon's Rhythm: the 5th and 10th weapon attacks 1,200, the others 1,000")
			t.check(hit(st, m1, -1000, ORIGIN_SPELL) == -1000 and st.rhythm.count == 10, "Moon's Rhythm: a spell neither counts nor gets it")
			target = m2
			for _ = 1, 4 do
				hit(st, m2, -1000, ORIGIN_MELEE)
			end
			t.check(hit(st, m2, -1000, ORIGIN_MELEE) == -1200, "Moon's Rhythm: a new target counts from one")
			target = m1

			-- Long Light: shots at creatures 5 or more squares away +5%
			st = PRT.state(bot, { "longLight" })
			t.check(hit(st, m1, -1000, ORIGIN_RANGED) == -1000, "Long Light: a creature beside the bot: no bonus")
			local far = Position(bot:getPosition().x + 5, bot:getPosition().y, bot:getPosition().z)
			local m3 = PRT.monster(r, "Demon", far)
			if m3 then
				t.check(hit(st, m3, -1000, ORIGIN_RANGED) == -1050, string.format("Long Light: a creature %d squares away: 1,050", bot:getPosition():getDistance(m3:getPosition())))
				t.check(hit(st, m3, -1000, ORIGIN_SPELL) == -1000, "Long Light: a spell at that range: no bonus (shots only)")
				-- a scripted arrow (diamond, burst, poison: their hits have the spell origin) shoots through PhaseRegalia.shoot
				PR.shooting = bot:getId()
				local shot = hit(st, m3, -1000, ORIGIN_SPELL)
				PR.shooting = nil
				t.check(shot == -1050, "Long Light: a diamond arrow's hit (the spell origin, inside PhaseRegalia.shoot): 1,050")
			else
				t.check(false, "a demon 5 squares away (" .. far:toString() .. ")")
			end

			-- Shadowmark: the wand's hit marks the creature 4 s; attack spells +4% on it
			st = PRT.state(bot, { "shadowmark" })
			local wand = bot:getSlotItem(CONST_SLOT_LEFT) or bot:getSlotItem(CONST_SLOT_RIGHT)
			PR.addStandIn(wand:getId(), "moonless wand")
			t.check(hit(st, m1, -1000, ORIGIN_SPELL) == -1000, "Shadowmark: an unmarked creature: no bonus")
			t.check(hit(st, m1, -1000, ORIGIN_MELEE, wand) == -1000, "Shadowmark: the wand's own hit is not raised")
			t.check(hit(st, m1, -1000, ORIGIN_SPELL) == -1040, "Shadowmark: a spell on the marked creature: 1,040")
			t.check(hit(st, m2, -1000, ORIGIN_SPELL) == -1000, "Shadowmark: another creature: no bonus")
			st.marks[m1:getId()] = systemTime() - 1
			t.check(hit(st, m1, -1000, ORIGIN_SPELL) == -1000, "Shadowmark: after 4 seconds: no bonus")

			-- Undertow: the rod's hit marks the creature for 3 s (its cut: pr4)
			st = PRT.state(bot, { "undertow" })
			PR.addStandIn(wand:getId(), "waning rod")
			hit(st, m1, -1000, ORIGIN_MELEE, wand)
			t.check((st.undertow[m1:getId()] or 0) > systemTime() and st.undertow[m1:getId()] <= systemTime() + 3000, "Undertow: the rod's hit marks the creature for 3 seconds")
			hit(st, m2, -1000, ORIGIN_SPELL, wand)
			t.check(st.undertow[m2:getId()] == nil, "Undertow: a spell marks nothing")

			-- Twin Moons: every 5th attack on the same creature strikes twice, the second 40%
			st = PRT.state(bot, { "twinMoons" })
			local before = #strikes
			for _ = 1, 4 do
				hit(st, m1, -1000, ORIGIN_FIST)
			end
			t.check(#strikes == before, "Twin Moons: four attacks: no second strike")
			hit(st, m1, -1000, ORIGIN_FIST)
			local s = strikes[#strikes]
			t.check(#strikes == before + 1 and s.amount == 400 and s.target == m1:getId() and s.type == COMBAT_PHYSICALDAMAGE and s.blocked == true, string.format("Twin Moons: the 5th attack strikes again for 400, blocked by armor and shield as a hit (%s)", s and s.amount or "none"))

			-- never chained: the strike runs with PhaseRegalia.busy, so the bot's own perk hook does nothing for it
			PRT.realStrike(r)
			PR.removeStandIns()
			local helmet = PRT.standIn(r, bot, CONST_SLOT_HEAD, "zenith helm", 3351)
			PR.refresh(bot)
			local calls, seen = 0, 0
			local realOnCombat = PR.onPlayerCombat
			PR.onPlayerCombat = function(player, st, creature, item, damage)
				calls = calls + 1
				-- the hit as the hook gets it (the engine may have made it a critical hit already)
				seen = math.abs(damage.primary.value) + math.abs(damage.secondary.value)
				return realOnCombat(player, st, creature, item, damage)
			end
			PR.random = function()
				return 1
			end
			local hp = m1:getHealth()
			PR.strike(bot:getId(), m1:getId(), COMBAT_HOLYDAMAGE, 300, CONST_ME_HOLYDAMAGE)
			t.check(m1:getHealth() < hp and calls == 0, string.format("a real strike: the demon loses %d health, the perk hook is not called (never chained)", hp - m1:getHealth()))
			-- Twin Moons' blocked strike: physical, through the demon's armor and shield (never more than the amount)
			hp = m1:getHealth()
			local okBlocked = PR.strike(bot:getId(), m1:getId(), COMBAT_PHYSICALDAMAGE, 300, CONST_ME_HITAREA, true)
			local lost = hp - m1:getHealth()
			t.check(okBlocked and lost >= 0 and lost <= 300 and calls == 0, string.format("a real blocked strike of 300: the demon loses %d (armor and shield applied), the hook is not called", lost))
			-- a real hit through the engine (playerOnCombat) reaches Moonfall
			strikes = PRT.recordStrikes(r)
			calls = 0
			doTargetCombatHealth(bot, m1, COMBAT_PHYSICALDAMAGE, -200, -200, CONST_ME_NONE, ORIGIN_SPELL)
			t.check(calls == 1 and seen >= 200 and #strikes == 1 and strikes[1].amount == math.floor(seen * 0.4 + 0.5), string.format("a real hit of 200 through the engine: the hook is called once with %d, Moonfall strikes for 40%% of it (%d calls, %s)", seen, calls, strikes[1] and strikes[1].amount or "none"))
			PR.onPlayerCombat = realOnCombat
			t.check(helmet ~= nil, "the stand-in helmet")
		end)
	end)
	PR.onPlayerCombat = onCombatBefore
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	end
	local fixed = PRT.finish(bot, r)
	t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
	t.check(PR.strike == r.real.strike and PR.scheduleStrike == r.real.scheduleStrike and PR.random == r.real.random and PR.onPlayerCombat ~= nil and PR.moonOverride == nil, "the fakes are gone")
	t.done()
end
