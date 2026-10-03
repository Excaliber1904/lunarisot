local combat = Combat()
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_MAGIC_BLUE)
combat:setParameter(COMBAT_PARAM_AGGRESSIVE, 0)

local spell = Spell("instant")

function spell.onCastSpell(creature, var)
	local condition = Condition(CONDITION_MANASHIELD)
	condition:setParameter(CONDITION_PARAM_TICKS, 180000)
	local player = creature:getPlayer()
	local grade = player:upgradeSpellsWOD("Magic Shield")
	-- the wheel's grade I raises the formula's factors (15.11: 8.6 x level and 8 x magic level instead of 7.6 and 7; it
	-- made the whole shield x1.25, LunarisOT D3)
	local levelFactor, magicFactor = 7.6, 7
	if grade >= WHEEL_GRADE_REGULAR then
		levelFactor, magicFactor = 8.6, 8
	end
	local shield = 300 + levelFactor * player:getLevel() + magicFactor * player:getMagicLevel()
	if player then
		condition:setParameter(CONDITION_PARAM_MANASHIELD, math.min(player:getMaxMana(), shield))
	end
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
