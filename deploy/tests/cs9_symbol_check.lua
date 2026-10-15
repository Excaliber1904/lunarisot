-- (cs9_symbol_setup's last step: see its header.) The symbol used by GOD's real client 2 squares from the Krailos totem:
-- TibiaWiki's line, then "Your questlog has been updated.", the totem's bit (1); the symbol kept; then the tablet: its
-- line (TibiaWiki BR's screenshot). Then GOD as before.
local G = Storage.Quest.U10_80.GrimvaleQuest
local TOTEMS_KEY = G.CurseSpreads.Totems
local SYMBOL = 27499
local CLEANSED = "You remove the curse that was put on this statue." -- (TibiaWiki's spoiler and screenshot)
local SOURCE = "This location is the source of a ley line." -- (TibiaWiki BR's screenshots)
local QUESTLOG = "Your questlog has been updated."

-- the test framework's own lines (its NOTE about the listener handed over) are no message of the game
local function gameLines(heard)
	local out = {}
	for _, h in ipairs(heard) do
		if not h:find("^%[test ") then
			out[#out + 1] = h
		end
	end
	return out
end

return function(t)
	local god = t.player
	local state = CS9
	if not t.check(state ~= nil and state.godId == god:getId(), "cs9_symbol_setup ran first") then
		return t.done()
	end
	local heard = table.concat(gameLines(state.heard), " | ")
	t.check(heard == CLEANSED .. " | " .. QUESTLOG .. " | " .. SOURCE, "beside the totem: the symbol's line, then the questlog message, then the tablet's line (heard: " .. heard .. ")")
	t.check(god:getStorageValue(TOTEMS_KEY) == 1 and god:getItemCount(SYMBOL) == state.symbols + 1, string.format("the Krailos totem counted (totems %d), the symbol kept (%s)", god:getStorageValue(TOTEMS_KEY), tostring(god:getItemCount(SYMBOL) == state.symbols + 1)))
	local back = state.putBack(state)
	CS9 = nil
	t.check(back, "GOD is as before (his place, his keys, the items)")
	t.done()
end
