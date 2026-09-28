-- NPC-005: no NPC buys an inkwell for more than another NPC sells it (The Librarian paid 15, five NPCs sell for 10).
local function shopEntry(t, file, clientId, field)
	local config = t.npcConfig("data-otservbr-global/npc/" .. file)
	for _, e in ipairs(config and config.shop or {}) do
		if e.clientId == clientId and e[field] then
			return e[field]
		end
	end
end

return function(t)
	local librarian = shopEntry(t, "the_librarian.lua", 3509, "sell")
	t.check(librarian == 9, "The Librarian buys inkwells for 9 (TibiaWiki) (" .. tostring(librarian) .. ")")
	local cheapest
	for _, file in ipairs({ "bertha.lua", "gorn.lua", "perod.lua", "shiantis.lua", "thomas.lua" }) do
		local price = shopEntry(t, file, 3509, "buy")
		cheapest = price and math.min(cheapest or price, price) or cheapest
	end
	t.check(cheapest and librarian and librarian < cheapest, "and that is less than the cheapest NPC sells them for (" .. tostring(cheapest) .. ")")
	t.done()
end
