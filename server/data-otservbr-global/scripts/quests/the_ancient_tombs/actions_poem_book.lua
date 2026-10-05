-- The poem "Ancient Tombs" in the Great Pyramid (TibiaOT P0-E2, 2026-10-05): reading it is one step of the Poet
-- Laureate achievement (TheAncientTombs.poetLaureate, lib/quests/the_ancient_tombs.lua). The book's action id is set at
-- startup (tibiaot_map_fixes.lua). Returning false lets the engine open the book as it always does.
local poemBook = Action()

function poemBook.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not TheAncientTombs.poemRead(player) then
		TheAncientTombs.markPoemRead(player)
	end
	return false
end

poemBook:aid(TheAncientTombs.POEM_AID)
poemBook:register()
