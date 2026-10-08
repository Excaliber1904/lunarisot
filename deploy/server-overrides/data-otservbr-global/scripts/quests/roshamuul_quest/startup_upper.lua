-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): Upper Roshamuul's objects our map lacks and the ids of the tasks' objects
-- (the list and the sources: lib/quests/roshamuul.lua, RS.UPPER_OBJECTS). The main map is never edited (D-QC3).
local upperObjects = GlobalEvent("RoshamuulUpperObjects")

function upperObjects.onStartup()
	local done, problems = Roshamuul.setupUpperObjects()
	for _, problem in ipairs(problems) do
		logger.error("[LunarisOT] Upper Roshamuul: {}", problem)
	end
	logger.info("[LunarisOT] Upper Roshamuul: {} of {} objects placed or given their ids", done, #Roshamuul.UPPER_OBJECTS)
	return true
end

upperObjects:register()
