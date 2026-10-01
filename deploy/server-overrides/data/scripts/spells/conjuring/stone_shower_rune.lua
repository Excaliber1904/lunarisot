local spell = Spell("instant")

function spell.onCastSpell(creature, variant)
	return creature:conjureItem(3147, 3175, 4)
end

spell:name("Stone Shower Rune")
spell:words("adori mas tera")
spell:group("support")
spell:vocation("druid;true", "elder druid;true")
spell:cooldown(0) -- LunarisOT: no own cooldown (this spell has no id; Canary read its cooldown as "not first on the square" and refused every spell for 2 s on Optional PvP); the group cooldown below still applies
spell:groupCooldown(2 * 1000)
spell:level(28)
spell:mana(430)
spell:soul(3)
spell:isAggressive(false)
spell:isPremium(true)

spell:register()
