-- Ragiaz revives his Death Dragons until the Bone Capsule stage (TibiaWiki). The handler tested an undefined global
-- (targetMonster), so it always returned early and nothing was revived.
local deathDragon = CreatureEvent("DeathDragon")
function deathDragon.onDeath(creature, corpse, lasthitkiller, mostdamagekiller, lasthitunjustified, mostdamageunjustified)
	if creature:getName():lower() ~= "death dragon" then
		return true
	end

	local position = creature:getPosition()
	local ragiaz, capsule
	for _, spectator in ipairs(Game.getSpectators(position, false, false, 10, 10, 10, 10)) do
		if spectator:isMonster() then
			local name = spectator:getName():lower()
			if name == "ragiaz" then
				ragiaz = spectator
			elseif name == "bone capsule" then
				capsule = true
			end
		end
	end
	if not ragiaz or capsule then
		return true
	end

	ragiaz:say("Ragiaz power revives his minion!", TALKTYPE_MONSTER_SAY)
	addEvent(function(pos)
		Game.createMonster("death dragon", pos, true, true)
	end, 1 * 1000, position)
	return true
end

deathDragon:register()