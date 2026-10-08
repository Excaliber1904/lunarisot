-- LunarisOT (P0-F, 2026-10-08): Fafnar's Wrath, three of the four masks: the gryphon nest, the palm on the island, the
-- sarcophagus under the sepulchre (lib/quests/kilmaresh_fafnar.lua; the ivory mask: a small emerald on the ankh mosaic,
-- data-otservbr-global/scripts/actions/other/gems.lua). A mask can be found again whenever the player carries none of
-- it; OTServBR gave each once, and only during the Empress's favour.
local F = Kilmaresh.Fafnar

local maskPlaces = Action()

function maskPlaces.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return F.onMaskPlace(player, item)
end

for uniqueId in pairs(F.MASK_PLACES) do
	maskPlaces:uid(uniqueId)
end
maskPlaces:register()
