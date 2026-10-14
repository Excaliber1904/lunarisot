-- The Aspiring Oracle's red gem (36706) out of two demons' loot (P0-F, quest lane 2, 2026-10-14; LAUNCH-PLAN finding
-- (116), corrected the same day). Brinebrute Inferniarch and Sineater Inferniarch dropped it beside the valuable red gem
-- (3039, at TibiaWiki's rates since the loot check of 2026-10-01, a668a601): a second "red gem" that nothing buys, and
-- one that joins the eye-shaped frame from anywhere, so a player could skip the Krailos Ruins' sarcophagus. TibiaWiki's
-- loot lists ("Brinebrute Inferniarch" rev 1198648, "Sineater Inferniarch" rev 1191686) name the one Red Gem ("Red Gem"
-- rev 1084906: item 3039, sold for 1,000 gold). Read from the monster types as the server loaded them. Needs no bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Seconds 20 km6c_demon_gems
local ORACLE_GEM, RED_GEM = 36706, 3039

return function(t)
	for _, name in ipairs({ "Brinebrute Inferniarch", "Sineater Inferniarch" }) do
		local mType = MonsterType(name)
		if t.check(mType ~= nil, name .. " is a monster type") then
			local count = {}
			for _, entry in ipairs(mType:getLoot()) do
				count[entry.itemId] = (count[entry.itemId] or 0) + 1
			end
			t.check(count[ORACLE_GEM] == nil, name .. " drops no Aspiring Oracle's red gem (36706)")
			t.check(count[RED_GEM] == 1, name .. " drops the valuable red gem (3039), once in its list")
		end
	end
	t.done()
end
