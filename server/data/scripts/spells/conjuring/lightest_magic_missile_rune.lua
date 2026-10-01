local spell = Spell("instant")

function spell.onCastSpell(creature, variant)
	return creature:conjureItem(3147, 3174, 10, CONST_ME_MAGIC_BLUE)
end

spell:name("Lightest Magic Missile")
spell:words("adori dis min vis")
spell:group("support")
spell:vocation("none")
spell:cooldown(0) -- LunarisOT: no own cooldown (this spell has no id; Canary read its cooldown as "not first on the square" and refused every spell for 2 s on Optional PvP); the group cooldown below still applies
spell:groupCooldown(2 * 1000)
spell:level(1)
spell:mana(5)
spell:soul(0)

spell:register()
