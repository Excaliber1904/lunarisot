-- LunarisOT (owner, 2026-10-02): the stump on top of the Lion's Rock (data-otservbr-global/lib/quests/ancient_feud.lua,
-- AncientFeud.onStump; deploy/LION-SANCTUM-DESIGN.md, D-AF15). TibiaWiki EN's Grimvale spoiler: "you can get 5 lion's
-- manes from the stump on top of the Lion's Rock entrance"; no page says more and our map has dry grass there, so the
-- stump (a tree stump, 7958) is created at startup west of the arrival square, out of the way to the lion statue. A
-- map object is never added to the .otbm file.
local stump = Action()

function stump.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item.itemid ~= AncientFeud.ITEM.STUMP then
		return false
	end
	AncientFeud.onStump(player)
	return true
end

stump:position(AncientFeud.POS.stump)
stump:register()

-- LunarisOT (P0-F, 2026-10-08): the quest audit (tools/quest-audit) reads this list: the stump blocks its square once the
-- startup below places it, so the Action above may go by the square (lesson L63)
StartupItems = rawget(_G, "StartupItems") or {}
for i = #StartupItems, 1, -1 do -- (a reload of this file replaces its own entry)
	if StartupItems[i].by == "AncientFeud.POS.stump" then
		table.remove(StartupItems, i)
	end
end
StartupItems[#StartupItems + 1] = { itemId = AncientFeud.ITEM.STUMP, itemPos = AncientFeud.POS.stump, by = "AncientFeud.POS.stump" }

local startup = GlobalEvent("AncientFeudStumpStartup")

function startup.onStartup()
	local tile = Tile(AncientFeud.POS.stump)
	if not tile then
		logger.warn("[AncientFeud] no tile for the stump at 33136,32353,5")
	elseif not tile:getItemById(AncientFeud.ITEM.STUMP) then
		Game.createItem(AncientFeud.ITEM.STUMP, 1, AncientFeud.POS.stump)
	end
	return true
end

startup:register()
