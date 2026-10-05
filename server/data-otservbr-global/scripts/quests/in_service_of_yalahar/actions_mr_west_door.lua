-- Mr. West's two doors (mission 4 on): the sewer door (uid 3081) and the front door of his tower (uid 3082). TibiaOT
-- (P0-E2, 2026-10-05): they are the ways in and decide nothing any more; OTServBR made the front door alone a "murderer"
-- (MrWestDoor 2). He greets a player as a murderer when they killed one of his men (InServiceOfYalahar.MR_WEST,
-- lib/quests/in_service_of_yalahar.lua; TibiaWiki's spoiler).
local inServiceYalaharWest = Action()
function inServiceYalaharWest.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item.uid == 3081 then
		if player:getStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.Questline) >= 24 then
			if item.itemid == 5287 then
				player:teleportTo(toPosition, true)
				item:transform(5288)
			end
		end
	elseif item.uid == 3082 then
		if player:getStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.Questline) >= 24 then
			if item.itemid == 6260 then
				player:teleportTo(toPosition, true)
				item:transform(6261)
			end
		end
	end
	return true
end

inServiceYalaharWest:uid(3081, 3082)
inServiceYalaharWest:register()
