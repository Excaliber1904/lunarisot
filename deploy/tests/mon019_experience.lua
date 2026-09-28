-- MON-019: Issavi and Soul War hunting monsters give the experience of the 15.11 era.
return function(t)
	local expected = { ["Sphinx"] = 6980, ["Manticore"] = 4750, ["Feral Sphinx"] = 8450, ["Druid's Apparition"] = 18870, ["Knight's Apparition"] = 18870, ["Monk's Apparition"] = 18870, ["Paladin's Apparition"] = 18870, ["Sorcerer's Apparition"] = 18870 }
	for name, exp in pairs(expected) do
		local mType = MonsterType(name)
		t.check(mType and mType:experience() == exp, name .. ": " .. exp .. " experience (" .. (mType and mType:experience() or -1) .. ")")
	end
	t.done()
end
