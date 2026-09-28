-- NPC-012: shop entries sell or buy the item their name says (the clientIds were other items).
local expected = {
	{ "dorbin", "globe kit", 2979 },
	{ "eddy", "globe kit", 2979 },
	{ "feizuhl", "globe kit", 2979 },
	{ "gamon", "globe kit", 2979 },
	{ "haani", "globe kit", 2979 },
	{ "hofech", "globe kit", 2979 },
	{ "iwar", "globe kit", 2979 },
	{ "janz", "globe kit", 2979 },
	{ "nicholas", "globe kit", 2979 },
	{ "nydala", "globe kit", 2979 },
	{ "peggy", "globe kit", 2979 },
	{ "ukea", "globe kit", 2979 },
	{ "vera", "globe kit", 2979 },
	{ "yoem", "globe kit", 2979 },
	{ "florentine", "indoor plant kit", 2982 },
	{ "inkaef", "green cushioned chair", 2378 },
	{ "elvith", "drum", 2952 },
	{ "fayla", "drum", 2952 },
	{ "julian", "drum", 2952 },
	{ "quero", "drum", 2952 },
	{ "baxter", "dead rat", 3994 },
	{ "lily", "cookie", 3598 },
	{ "h.l.", "dragon lance", 3302 },
	{ "khanna", "bashmu feather", 36823 },
	{ "khanna", "bashmu tongue", 36821 },
	{ "yasir", "little bowl of myrrh", 25702 },
	{ "yasir", "shimmering beetles", 25693 },
	{ "yasir", "single human eye", 25701 },
	{ "gladys", "werebear skull", 22056 },
	{ "grizzly_adams", "quara eye", 11488 },
	{ "angus", "giant smithhammer", 3208 },
	{ "mortimer", "giant smithhammer", 3208 },
}

return function(t)
	for _, e in ipairs(expected) do
		local config = t.npcConfig("data-otservbr-global/npc/" .. e[1] .. ".lua")
		local ids = {}
		for _, item in ipairs(config.shop or {}) do
			if (item.itemName or item.itemname) == e[2] then
				ids[#ids + 1] = item.clientId or item.clientid
			end
		end
		local ok = #ids > 0
		for _, id in ipairs(ids) do
			ok = ok and id == e[3]
		end
		local name = ItemType(e[3]):getName()
		t.check(ok, e[1] .. ": " .. e[2] .. " -> " .. table.concat(ids, ",") .. " (" .. name .. ")")
	end
	t.done()
end
