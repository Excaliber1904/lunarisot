-- NPC-021 (part): the spells made free in update 14.00 are not premium any more (NPCs already taught them to free
-- accounts, who then could not cast them).
return function(t)
	for _, words in ipairs({ "exori mort", "exori vis", "exori tera", "exori flam", "exori frigo", "exori moe ico", "exori ico", "exori con", "utani hur", "exani hur", "exani tera" }) do
		local spell = Spell(words)
		t.check(spell ~= nil and not spell:isPremium(), words .. " is free")
	end
	t.done()
end
