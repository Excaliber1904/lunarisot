-- (cs9_symbol_setup's second step: see its header.) The symbol used by GOD's real client 3 squares from the Krailos
-- totem: nothing heard, nothing counted, the symbol kept. Then GOD 2 squares from it for the next "@use".
local G = Storage.Quest.U10_80.GrimvaleQuest
local TOTEMS_KEY = G.CurseSpreads.Totems
local SYMBOL = 27499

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
	local heard = gameLines(state.heard)
	t.check(#heard == 0 and god:getStorageValue(TOTEMS_KEY) == 0 and god:getItemCount(SYMBOL) == state.symbols + 1, string.format("3 squares from the totem the client's use counts nothing (heard: %s; totems %d; the symbol kept: %s)", table.concat(heard, " | "), god:getStorageValue(TOTEMS_KEY), tostring(god:getItemCount(SYMBOL) == state.symbols + 1)))
	local near = state.squareAt(state.krailos, 2)
	t.check(near ~= nil, "a free square 2 squares from the Krailos totem")
	if near then
		god:teleportTo(near)
		t.check(god:getPosition() == near, "GOD 2 squares from the Krailos totem (" .. near:toString() .. ")")
	end
	t.done()
end
