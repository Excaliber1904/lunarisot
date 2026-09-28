local firewalkerBootsKill = CreatureEvent("PythiusTheRottenDeath")
function firewalkerBootsKill.onDeath(creature, _corpse, _lastHitKiller, mostDamageKiller)
	creature:say("NICE FIGHTING LITTLE WORM, YOUR VICTORY SHALL BE REWARDED!", TALKTYPE_MONSTER_SAY, false, nil, Position(32572, 31405, 15))

	-- the top damage can come from a summon (then its owner is rewarded) or from no player at all
	local player = mostDamageKiller and Player(mostDamageKiller)
	if not player and mostDamageKiller and mostDamageKiller:getMaster() then
		player = mostDamageKiller:getMaster():getPlayer()
	end
	if player then
		player:teleportTo(Position(32577, 31403, 15))
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	end
	return true
end

firewalkerBootsKill:register()
