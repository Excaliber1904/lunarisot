local sir_baeloc_health = CreatureEvent("sir_baeloc_health")

sir_baeloc_health:type("healthchange")

function sir_baeloc_health.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType)
	if primaryType == COMBAT_HEALING then
		return primaryDamage, primaryType, -secondaryDamage, secondaryType
	end

	local health = creature:getMaxHealth() * 0.60
	local brother_diff = (creature:getHealth() / creature:getMaxHealth()) * 100
	local brother = Creature("Sir Nictros")

	if brother then
		if brother_diff < 55 then
			local brother_percent = (brother:getHealth() / brother:getMaxHealth()) * 100
			if (brother_percent - brother_diff) > 5 then
				creature:addHealth(28000)
			end
		end
	end

	-- LunarisOT (P0-F, 2026-10-14; lesson L32): Canary hands the damage over negative (this event is registered on no
	-- monster: the brothers use actions_baeloc_nictros.lua's BossHealthCheck)
	creature:setStorageValue(1, math.max(0, creature:getStorageValue(1)) + math.abs(primaryDamage) + math.abs(secondaryDamage))

	if creature:getStorageValue(2) < 1 and creature:getStorageValue(1) >= health then
		creature:setStorageValue(2, 1)
		creature:say("Join me in battle my brother. Let's share the fun!")
		local nictros = Creature("Sir Nictros")
		if nictros then
			nictros:teleportTo(Position(33426, 31438, 13))
			nictros:setMoveLocked(false)
		end
	end

	return primaryDamage, primaryType, -secondaryDamage, secondaryType
end

sir_baeloc_health:register()
