-- LunarisOT (P0-G, quest lane 1, 2026-10-07): the Roshamuul Cistern's ruined stairs (MAP-003; the table and the sources:
-- lib/quests/roshamuul.lua, truth sheet deploy/quests/truth/roshamuul-quest.md). The main map is never edited (D-QC3):
-- the destinations are set on the map's items at startup, the four stairs our map lacks are placed here, and the
-- stairs that stood on no floor get the floor of a neighbour.
local cisternStairs = GlobalEvent("RoshamuulCisternStairs")

function cisternStairs.onStartup()
	local set, floors, problems = Roshamuul.setupCisternStairs()
	for _, problem in ipairs(problems) do
		logger.error("[LunarisOT] Roshamuul Cistern: {}", problem)
	end
	logger.info("[LunarisOT] Roshamuul Cistern: {} of {} ruined stairs lead on ({} given a floor), {} shut until Waters of Life (P0-G2)", set, #Roshamuul.CISTERN_STAIRS, floors, #Roshamuul.CISTERN_SHUT)
	return true
end

cisternStairs:register()
