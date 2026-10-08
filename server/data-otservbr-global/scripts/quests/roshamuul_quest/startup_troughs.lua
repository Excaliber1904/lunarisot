-- LunarisOT (P0-G): the two troughs for the Giant Traverse's mortar on the bridge by Mortis (our map has none; their
-- squares and why: lib/quests/roshamuul.lua, RS.TROUGHS)
local troughs = GlobalEvent("RoshamuulTroughs")

function troughs.onStartup()
	local placed, problems = Roshamuul.setupTroughs()
	for _, problem in ipairs(problems) do
		logger.error("[LunarisOT] Roshamuul troughs: {}", problem)
	end
	logger.info("[LunarisOT] Roshamuul troughs: {} of {} on the bridge", placed, #Roshamuul.TROUGHS)
	return true
end

troughs:register()
