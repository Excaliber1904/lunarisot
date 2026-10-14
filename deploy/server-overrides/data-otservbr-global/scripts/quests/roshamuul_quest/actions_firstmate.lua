-- LunarisOT (P0-G2, quest lane 1, 2026-10-14): The First Mate (lib/quests/roshamuul_firstmate.lua; truth sheet
-- deploy/quests/truth/roshamuul-quest.md): Han's skeleton in the first mate's cave (unique id 41220, on the cave's map:
-- world/custom/real-roshamuul.otbm) and his two pages (action ids 41221, 41222). The bottles are fished through
-- scripts/actions/other/fishing.lua, the cave is dug open through scripts/lib/register_actions.lua (onUsePick).
local han = Action()

function han.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	Roshamuul.FirstMate.han(player, item)
	return true
end

han:uid(41220)
han:register()

local page = Action()

function page.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.FirstMate.readPage(player, item)
end

page:aid(41221, 41222)
page:register()
