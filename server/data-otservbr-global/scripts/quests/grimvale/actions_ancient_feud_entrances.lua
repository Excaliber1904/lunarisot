-- LunarisOT (2026-10-02): the Lion Sanctum's ways in and out (An Ancient Feud, data-otservbr-global/lib/quests/
-- ancient_feud.lua). The lion column in the south-west of the sanctum's upper floor (Domizian: "in the centre";
-- TibiaWiki: "on the south-west corner"; the floor's two other lion columns, 33120 and 33122,32306, lead nowhere)
-- takes a player down who wears the Lion Ring from Domizian (during the quest) or has finished the quest (then without
-- the ring, TibiaWiki BR, D-AF13); the lion statue on top of the Lion's Rock leads to the sanctum's ante-room only
-- after the quest (a shortcut, TibiaWiki).
-- The way back up and the ante-room's statue back to the top always work. (Before: every way, back ones too, needed the
-- shortcut storage nobody could get, and a refusal "teleported" the player to the used item.)
local AF = AncientFeud

local function finished(player)
	return player:getStorageValue(AF.SHORTCUT) >= 1
end

local function wearsRing(player)
	local ring = player:getSlotItem(CONST_SLOT_RING)
	return ring ~= nil and ring:getId() == AF.ITEM.RING
end

local ways = {
	{
		from = AF.POS.columnDown,
		to = AF.POS.lowerSanctum,
		allowed = function(player)
			return finished(player) or (AF.stage(player) >= AF.STAGE.RING and wearsRing(player))
		end,
	},
	{ from = AF.POS.columnUp, to = AF.POS.upperSanctum },
	{ from = AF.POS.topStatue, to = AF.POS.anteRoom, allowed = finished },
	{ from = AF.POS.anteRoomStatue, to = AF.POS.lionsRockTop },
}

local entrances = Action()

function entrances.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local here = item:getPosition()
	for _, way in ipairs(ways) do
		if way.from == here then
			if way.allowed and not way.allowed(player) then
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.NOT_WORTHY)
				here:sendMagicEffect(CONST_ME_POFF)
				return true
			end
			player:teleportTo(way.to)
			way.to:sendMagicEffect(CONST_ME_TELEPORT)
			return true
		end
	end
	return false
end

for _, way in ipairs(ways) do
	entrances:position(way.from)
end
entrances:register()
