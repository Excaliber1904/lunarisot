-- MON-008: no monster attack has a positive damage value (a positive value heals the target).
return function(t)
	local names = { "Gryphon", "Oberon's Bile", "Black Vixen", "Darkfang", "Undead Elite Gladiator", "Animated Stone Rhino", "Cursed Gladiator", "Mozradek", "Falcon Paladin", "Grimeleech", "Hellflayer", "Elite Pirat", "Werebear", "Clomp", "Brother Worm", "The Pale Worm", "Fungosaurus", "Walking Pillar", "Ocyakao" }
	for _, name in ipairs(names) do
		local mType = MonsterType(name)
		t.check(mType ~= nil, name .. " exists")
	end
	local offenders = {}
	local total = 0
	for name, mType in pairs(Game.getMonsterTypes()) do
		for _, attack in ipairs(mType:getAttackList()) do
			total = total + 1
			if (attack.minCombatValue or 0) > 0 or (attack.maxCombatValue or 0) > 0 then
				offenders[#offenders + 1] = mType:getName() .. " (" .. tostring(attack.minCombatValue) .. ".." .. tostring(attack.maxCombatValue) .. ")"
			end
		end
	end
	local gryphon = MonsterType("Gryphon"):getAttackList()[1]
	t.check(gryphon and gryphon.minCombatValue == -350 and gryphon.maxCombatValue == 0, "the attack values are read (Gryphon melee " .. tostring(gryphon and gryphon.minCombatValue) .. ".." .. tostring(gryphon and gryphon.maxCombatValue) .. ")")
	t.log("checked " .. total .. " attacks")
	t.check(#offenders == 0, "no attack with a positive value: " .. table.concat(offenders, ", "))
	t.done()
end
