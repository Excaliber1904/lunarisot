-- The Helmet of the Ancients used on a small ruby (TheAncientTombs.enchantHelmet, lib/quests/the_ancient_tombs.lua):
-- "When you use it on a Small Ruby, it will be enchanted" (TibiaWiki). TibiaOT P0-E2, 2026-10-05: OTServBR had no way to
-- use the helmet on a ruby (only a ruby on the helmet, scripts/actions/other/gems.lua).
local helmetEnchant = Action()

function helmetEnchant.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or target.itemid ~= 3030 then
		return false
	end
	return TheAncientTombs.enchantHelmet(player, item, target, toPosition)
end

helmetEnchant:id(3229)
helmetEnchant:register()
