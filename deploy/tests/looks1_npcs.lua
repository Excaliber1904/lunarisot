-- NPC looks matched pixel by pixel to TibiaWiki's sprites (game content chat, 2026-10-04; owner rule: every look
-- researched to the most accurate version; method tools/npc-audit/look-match.js). Checks the live outfit of each NPC
-- against the matched look, and the three that were already right. Needs no bot.
return function(t)
	local looks = {
		{ "Salbra", 148, 95, 104, 9, 112, 0 },
		{ "Willow", 144, 115, 98, 99, 39, 0 },
		{ "Paladin Narai", 137, 114, 101, 0, 93, 3 },
		{ "Weaponmaster", 131, 78, 3, 1, 21, 0 },
		{ "Inigo", 472, 59, 114, 19, 113, 1 },
		{ "Norman the Foreman", 128, 116, 98, 115, 114, 0 },
		{ "Scott the Scout", 128, 0, 81, 112, 0, 3 },
		{ "Frank the Plank", 128, 0, 87, 108, 0, 1 },
		{ "Captain Kurt", 96, 0, 0, 0, 0, 0 },
	}
	for _, l in ipairs(looks) do
		local npc = Npc(l[1])
		if not npc then
			t.check(false, l[1] .. ": not found in the world")
		else
			local o = npc:getOutfit()
			local got = string.format("%d %d/%d/%d/%d addons %d", o.lookType, o.lookHead, o.lookBody, o.lookLegs, o.lookFeet, o.lookAddons)
			local want = string.format("%d %d/%d/%d/%d addons %d", l[2], l[3], l[4], l[5], l[6], l[7])
			t.check(got == want, string.format("%s: %s%s", l[1], want, got == want and "" or (" (is " .. got .. ")")))
		end
	end
	local oracle = Npc("The Oracle")
	t.check(oracle and oracle:getOutfit().lookTypeEx == 2031, "The Oracle: item look 2031 (angel statue)")
	local seer = Npc("The Destiny Seer")
	t.check(seer and seer:getOutfit().lookTypeEx == 19131, "The Destiny Seer: item look 19131 (dark mage statue)")
	t.done()
end
