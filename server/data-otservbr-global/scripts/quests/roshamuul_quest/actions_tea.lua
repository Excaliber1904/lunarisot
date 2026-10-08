-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): A Cup of Tea (lib/quests/roshamuul_tea.lua; truth sheet
-- deploy/quests/truth/roshamuul-quest.md): the broken pottery that holds the quest items (all nine pieces of 20186 on our
-- map are the quest's), the brew, Morax's bed (the only 20091 on the map) and the way out of his dream.
local pottery = Action()

function pottery.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.Tea.usePottery(player, item) ~= "none"
end

pottery:id(20186)
pottery:register()

-- the leaves on the cup, the filled cup on the Dream Sand River, the spoon on the filled cup
local brew = Action()

function brew.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.Tea.brew(player, item, target, toPosition) ~= false
end

brew:id(20190, 20210, 20189)
brew:register()

local bed = Action()

function bed.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	Roshamuul.Tea.useBed(player)
	return true
end

bed:id(20091)
bed:register()

-- the strange vortex on the dream's island (world/custom/real-roshamuul.otbm, action id 41211)
local wake = MoveEvent()

function wake.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		Roshamuul.Tea.wake(player)
	end
	return true
end

wake:type("stepin")
wake:aid(41211)
wake:register()
