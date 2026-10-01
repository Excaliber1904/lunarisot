local spell = Spell("instant")

function spell.onCastSpell(creature, variant)
	return creature:conjureItem(3147, 3179, 10)
end

spell:name("Stalagmite Rune")
spell:words("adori tera")
spell:group("support")
spell:vocation("druid;true", "elder druid;true", "sorcerer;true", "master sorcerer;true")
spell:cooldown(0) -- LunarisOT: no own cooldown (this spell has no id; Canary read its cooldown as "not first on the square" and refused every spell for 2 s on Optional PvP); the group cooldown below still applies
spell:groupCooldown(2 * 1000)
spell:level(24)
spell:mana(350)
spell:soul(2)
spell:isAggressive(false)

spell:register()
