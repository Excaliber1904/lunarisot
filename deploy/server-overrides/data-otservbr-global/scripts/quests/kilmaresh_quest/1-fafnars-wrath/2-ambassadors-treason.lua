-- LunarisOT (P0-F, 2026-10-08): Fafnar's Wrath, the Ambassador's house (lib/quests/kilmaresh_fafnar.lua): the pile of
-- scrolls, the half burnt scroll and the torn paper tell their messages (TibiaWiki's) and count in any order; the roof
-- ends the search once all three were found. OTServBR's version demanded one order and called every other use "already
-- investigated".
local F = Kilmaresh.Fafnar

local clues = Action()

function clues.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return F.onClue(player, item)
end

for uniqueId in pairs(F.CLUES) do
	clues:uid(uniqueId)
end
clues:register()

local roof = MoveEvent()

function roof.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		F.onRoof(player)
	end
	return true
end

roof:type("stepin")
roof:aid(F.ROOF_AID)
roof:register()
