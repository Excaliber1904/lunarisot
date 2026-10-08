-- LunarisOT (P0-G): the 89 silencer excretions our map holds are taken away at start-up (they never decay there and
-- each is 10 inquisition gold at a shrine: lib/quests/roshamuul.lua, RS.MAP_EXCRETIONS); silencers make new ones
local excretions = GlobalEvent("RoshamuulMapExcretions")

function excretions.onStartup()
	local taken, problems = Roshamuul.clearMapExcretions()
	for _, problem in ipairs(problems) do
		logger.warn("[LunarisOT] Roshamuul map excretions: {}", problem)
	end
	logger.info("[LunarisOT] Roshamuul map excretions: {} of {} taken away", taken, #Roshamuul.MAP_EXCRETIONS)
	return true
end

excretions:register()
