-- TibiaOT: Moon Hunts (data/libs/systems/moon_hunts.lua): a kill of a hunt creature counts for the players who earned
-- it. Registered at start-up on every creature of a hunt (MoonHunts.onStartup), like Killing in the Name Of.
local deathEvent = CreatureEvent("TibiaOTMoonHuntsDeath")

function deathEvent.onDeath(creature, _corpse, _lastHitKiller, _mostDamageKiller)
	local monster = creature:getMonster()
	if monster then
		MoonHunts.onKill(monster)
	end
	return true
end

deathEvent:register()
