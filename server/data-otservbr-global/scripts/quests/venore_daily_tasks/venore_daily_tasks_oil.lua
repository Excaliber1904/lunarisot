-- LunarisOT (2026-10-04): the Venore Daily Tasks' can of oil on the nine machines (VenoreDailyTasks.onOil,
-- deploy/quests/norman-the-foreman.md); false = the engine's "You cannot use this object.".
local oil = Action()

function oil.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return VenoreDailyTasks.onOil(player, target, toPosition)
end

oil:id(VenoreDailyTasks.ITEM.CAN)
oil:register()
