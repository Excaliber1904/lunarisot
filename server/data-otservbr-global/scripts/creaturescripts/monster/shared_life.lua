local sharedLife = CreatureEvent("SharedLife")
function sharedLife.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	if not creature:isMonster() then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	if not creature:inSharedLife() then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	local killer = false
	-- Monster.onReceivDamageSL(self, damage, tp)
	-- LunarisOT: Canary hands health-change events the damage negative (TFS: positive): every hit raised the shared pool
	-- and no blow counted as the killing one (lesson L32). The hit's two parts are added up first (an imbued weapon
	-- splits one hit into primary and secondary: as two updates, neither counted as the killing blow while the pool ran
	-- empty), damage as a positive amount; healing as before
	local healing, damage = 0, 0
	if primaryType == COMBAT_HEALING then
		healing = healing + primaryDamage
	else
		damage = damage + math.abs(primaryDamage)
	end
	if secondaryType == COMBAT_HEALING then
		healing = healing + secondaryDamage
	else
		damage = damage + math.abs(secondaryDamage)
	end
	if healing ~= 0 then
		creature:onReceivDamageSL(healing, "healing", killer)
	end
	if damage ~= 0 then
		if creature:getHealth() - damage <= 0 then
			killer = true
		end
		creature:onReceivDamageSL(damage, "damage", killer)
	end
	return primaryDamage, primaryType, secondaryDamage, secondaryType
end

sharedLife:register()
