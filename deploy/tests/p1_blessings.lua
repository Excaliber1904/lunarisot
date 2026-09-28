-- Phase 1: free blessings up to level 50 (adventurersBlessingLevel = 51). At login the engine gives the five regular
-- blessings below that level and data/libs/systems/blessing.lua all of them (its own check also let level 51 through).
-- Run with deploy\tests\p1_blessings.ps1 (Bot Tester 2/3/4 log in at level 49/50/51 without blessings).
local regular = { 2, 3, 4, 5, 6 } -- Wisdom of Solitude, Spark of the Phoenix, Fire of the Suns, Spiritual Shielding, Embrace of Tibia

local function count(player, list)
	local n = 0
	for _, id in ipairs(list) do
		if player:hasBlessing(id) then
			n = n + 1
		end
	end
	return n
end

return function(t)
	t.check(configManager.getNumber(configKeys.ADVENTURERSBLESSING_LEVEL) == 51, "adventurersBlessingLevel is 51")
	for _, case in ipairs({ { "Bot Tester 2", 49, true }, { "Bot Tester 3", 50, true }, { "Bot Tester 4", 51, false } }) do
		local p = Player(case[1])
		if t.check(p ~= nil and p:getLevel() == case[2], case[1] .. " is online at level " .. case[2]) then
			local regularCount = count(p, regular)
			local all = count(p, { 1, 2, 3, 4, 5, 6, 7, 8 })
			if case[3] then
				t.check(regularCount == 5, string.format("level %d: the five regular blessings (%d)", case[2], regularCount))
				t.check(p:hasBlessing(7) and p:hasBlessing(8), string.format("level %d: also Heart and Blood of the Mountain (%d of 8 in total)", case[2], all))
			else
				t.check(all == 0, string.format("level %d: no free blessings (%d)", case[2], all))
			end
		end
	end
	t.done()
end
