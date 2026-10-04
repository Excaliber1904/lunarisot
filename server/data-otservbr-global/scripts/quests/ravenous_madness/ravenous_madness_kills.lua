-- LunarisOT (2026-10): Ravenous Madness' kills (data-otservbr-global/lib/quests/ravenous_madness.lua,
-- deploy/quests/ravenous-madness.md). The rabid wolf's and Trollwut's monster files name this event, so every spawned
-- one carries it (no startup registration).
local death = CreatureEvent("RavenousMadnessDeath")

function death.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	local monster = creature:getMonster()
	if monster then
		RavenousMadness.onDeath(monster)
	end
	return true
end

death:register()
