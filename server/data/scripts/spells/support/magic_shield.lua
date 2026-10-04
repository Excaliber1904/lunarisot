local combat = Combat()
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_MAGIC_BLUE)
combat:setParameter(COMBAT_PARAM_AGGRESSIVE, 0)

local spell = Spell("instant")

function spell.onCastSpell(creature, var)
	local player = creature:getPlayer()
	if not player then
		return false
	end
	local condition = Condition(CONDITION_MANASHIELD)
	condition:setParameter(CONDITION_PARAM_TICKS, 180000)
	-- the wheel's grade I raises the formula's factors (15.11: 8.6 x level and 8 x magic level instead of 7.6 and 7; it
	-- made the whole shield x1.25, LunarisOT D3)
	local levelFactor, magicFactor = 7.6, 7
	if player:upgradeSpellsWOD("Magic Shield") >= WHEEL_GRADE_REGULAR then
		levelFactor, magicFactor = 8.6, 8
	end
	-- real Tibia's formula (TibiaWiki): the larger of 300 and 0.4 x level, then the equipment's magic shield capacity
	-- (+N, then +N%), rounded up; Canary's had a fixed 300 and no equipment (the potion in actions/items/potions.lua
	-- works the same way)
	local level = player:getLevel()
	local shield = levelFactor * level + magicFactor * player:getMagicLevel() + math.max(300, 0.4 * level)
	shield = math.ceil((shield + player:getMagicShieldCapacityFlat()) * (1 + player:getMagicShieldCapacityPercent() / 100))
	condition:setParameter(CONDITION_PARAM_MANASHIELD, math.min(player:getMaxMana(), shield))
	creature:addCondition(condition)
	return combat:execute(creature, var)
end

spell:name("Magic Shield")
spell:words("utamo vita")
spell:group("support")
spell:vocation("druid;true", "elder druid;true", "sorcerer;true", "master sorcerer;true")
spell:castSound(SOUND_EFFECT_TYPE_SPELL_MAGIC_SHIELD)
spell:id(44)
spell:cooldown(14 * 1000)
spell:groupCooldown(2 * 1000)
spell:level(14)
spell:mana(50)
spell:isSelfTarget(true)
spell:isAggressive(false)

spell:register()
