local spell = Spell("instant")

function spell.onCastSpell(creature, variant)
	return creature:conjureItem(3147, 3158, 5)
end

spell:name("Icicle Rune")
spell:words("adori frigo")
spell:group("support")
spell:vocation("druid;true", "elder druid;true")
spell:cooldown(0) -- LunarisOT: no own cooldown (this spell has no id; Canary read its cooldown as "not first on the square" and refused every spell for 2 s on Optional PvP); the group cooldown below still applies
spell:groupCooldown(2 * 1000)
spell:level(28)
spell:mana(460)
spell:soul(3)
spell:isAggressive(false)
spell:isPremium(true)

spell:register()
