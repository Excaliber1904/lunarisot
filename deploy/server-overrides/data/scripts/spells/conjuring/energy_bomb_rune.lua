local spell = Spell("instant")

function spell.onCastSpell(creature, variant)
	return creature:conjureItem(3147, 3149, 2)
end

spell:name("Energy Bomb Rune")
spell:words("adevo mas vis")
spell:group("support")
spell:vocation("sorcerer;true", "master sorcerer;true")
spell:cooldown(0) -- LunarisOT: no own cooldown (this spell has no id; Canary read its cooldown as "not first on the square" and refused every spell for 2 s on Optional PvP); the group cooldown below still applies
spell:groupCooldown(2 * 1000)
spell:level(37)
spell:mana(880)
spell:soul(5)
spell:isAggressive(false)
spell:isPremium(true)

spell:register()
