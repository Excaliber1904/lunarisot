local yalahariHealth = CreatureEvent("YalahariHealth")
function yalahariHealth.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	if not creature:isMonster() then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end

	if creature:getName():lower() == "zarcorix of yalahar" then
		if primaryType == COMBAT_HEALING or secondaryType == COMBAT_HEALING then
			return primaryDamage, primaryType, secondaryDamage, secondaryType
		end
		if attacker and attacker:isPlayer() then
			-- LunarisOT: Canary hands health-change events the damage negative (TFS: positive), so "> 0" never reflected
			-- anything (lesson L32); sign-safe now (healing returned above)
			if primaryDamage ~= 0 then
				attacker:addHealth(-math.abs(primaryDamage))
			end
			if secondaryDamage ~= 0 then
				attacker:addHealth(-math.abs(secondaryDamage))
			end
		end
	end
	return primaryDamage, primaryType, secondaryDamage, secondaryType
end

yalahariHealth:register()
