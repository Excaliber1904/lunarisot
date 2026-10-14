-- LunarisOT (P0-F, 2026-10-14): the Kilmaresh Quest's Nykri River shortcuts (lib/quests/kilmaresh_shortcuts.lua,
-- Kilmaresh.Shortcuts): the four small boats near Issavi, by the action id startup puts on their parts and sails (only
-- the boats answer, not anything else used on their squares), and the map at startup (the bridge south of Issavi, the
-- Salt Caves' boat and bridge, the Ruins of Nuur's boat square).
local SC = Kilmaresh.Shortcuts

local boat = Action()

function boat.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return SC.onUse(player, item)
end

boat:aid(SC.AID)
boat:register()

local startup = GlobalEvent("KilmareshShortcutsStartup")

function startup.onStartup()
	local done, problems = SC.setup()
	for _, problem in ipairs(problems) do
		logger.error("[Kilmaresh] the Nykri River shortcuts: {}", problem)
	end
	logger.info("[Kilmaresh] the Nykri River shortcuts: {} map change(s) (the bridges, the Salt Caves' boat, the boats' action id), {} problem(s)", done, #problems)
	return true
end

startup:register()
