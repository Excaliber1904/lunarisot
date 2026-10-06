-- LunarisOT (2026-10-05): The Almanac of the Dark Orders, the binding circle (deploy/quests/almanac-of-the-dark-orders.md
-- 3.10, 8.6; lib/quests/almanac_fight.lua): the lever in the inner hall (BossLever: a team of two to five on its skull
-- slabs, everyone level 200 or higher, on stage 9 or later and invited while the beta runs; 20 hours under BossLever's
-- own cooldown, Antirra's race key; 20 minutes to win, 60 seconds to leave after the kill; the way out after a
-- timeout: the gate hall), and the creature events the monster files register.
local A = Almanac

local playerPositions = {}
for i, pos in ipairs(A.POS.leverSquares) do
	playerPositions[i] = { pos = pos, teleport = A.POS.teamSquares[i], effect = CONST_ME_TELEPORT }
end

local lever = BossLever({
	boss = {
		name = A.BOSS.name,
		position = A.POS.boss,
		-- the full moon's type when the moon is full, the mirrors, the fight (Almanac.bossStart)
		createFunction = function()
			return Almanac.bossStart()
		end,
	},
	requiredLevel = A.BOSS_LEVEL,
	timeToFightAgain = A.FIGHT.timeToFightAgain,
	minPlayers = 2,
	playerPositions = playerPositions,
	specPos = { from = A.POS.circle.from, to = A.POS.circle.to },
	exit = A.POS.gateHallBack,
	onUseExtra = function(creature, infoPositions)
		return Almanac.leverAllows(creature, infoPositions)
	end,
})
lever:aid(A.AID.LEVER)
lever:register()

local think = CreatureEvent("AlmanacAntirraThink")

function think.onThink(creature, interval)
	return Almanac.onBossThink(creature, interval)
end

think:register()

local healthChange = CreatureEvent("AlmanacAntirraHealthChange")

function healthChange.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	return Almanac.onBossHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
end

healthChange:register()

local death = CreatureEvent("AlmanacAntirraDeath")

function death.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	return Almanac.onBossDeath(creature)
end

death:register()

local boundDeath = CreatureEvent("AlmanacBoundDeath")

function boundDeath.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	return Almanac.onBoundDeath(creature)
end

boundDeath:register()
