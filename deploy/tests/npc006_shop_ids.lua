-- NPC-006: Giri pays for giant amethysts (32622) and giant sapphires (30061) at their own prices; Siflind sells the
-- normal spellbook (3059), not Dragha's spellbook (6120, a quest item).
local function entries(t, file)
	local config = t.npcConfig("data-otservbr-global/npc/" .. file)
	return config and config.shop or {}
end

local function first(shop, clientId, field)
	for _, e in ipairs(shop) do
		if e.clientId == clientId and e[field] then
			return e[field], e.itemName
		end
	end
end

return function(t)
	local giri = entries(t, "giri.lua")
	local sapphire = first(giri, 30061, "sell")
	local amethyst = first(giri, 32622, "sell")
	t.check(sapphire == 50000, "Giri pays 50000 for a giant sapphire (" .. tostring(sapphire) .. ")")
	t.check(amethyst == 60000, "Giri pays 60000 for a giant amethyst (" .. tostring(amethyst) .. ")")
	local siflind = entries(t, "siflind.lua")
	t.check(first(siflind, 3059, "buy") == 150, "Siflind sells the spellbook (3059) for 150")
	t.check(first(siflind, 6120, "buy") == nil, "Siflind does not sell Dragha's spellbook (6120)")
	t.check(ItemType(32622):getName() == "giant amethyst" and ItemType(3059):getName() == "spellbook", "ids are the named items")
	t.done()
end
