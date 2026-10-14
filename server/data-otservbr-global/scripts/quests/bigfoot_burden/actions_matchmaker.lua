-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): Matchmaker as TibiaWiki's spoiler tells it: each lonely crystal has one
-- fixed counterpart among the seven red large crystals of the Crystal Grounds (its "technical details": 15801 floor 1
-- north-west, 15803 north-east, 15804 south-east, 15805 the ramp, 15806 floor 2 north, 15807 middle, 15808 south; on our
-- map the large crystals 15809-15815 stand there in that order), and players keep their crystals ("You can swap Lonely
-- Crystals with other players or keep them after completing the task"). OTServBR registered only 15801, drew a random
-- partner per player and task, destroyed the crystal, and its range check could never hold.
local PARTNER = { [15801] = 15809, [15803] = 15810, [15804] = 15811, [15805] = 15812, [15806] = 15813, [15807] = 15814, [15808] = 15815 }

local bigfootMatch = Action()
function bigfootMatch.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if type(target) ~= "userdata" or not target:isItem() or target.itemid < 15809 or target.itemid > 15815 then
		return false
	end

	if player:getStorageValue(Storage.Quest.U9_60.BigfootsBurden.MatchmakerStatus) == 1 or player:getStorageValue(Storage.Quest.U9_60.BigfootsBurden.MissionMatchmaker) ~= 1 then
		return false
	end

	if PARTNER[item.itemid] ~= target.itemid then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "This is not the crystal you're looking for!")
		return true
	end

	player:setStorageValue(Storage.Quest.U9_60.BigfootsBurden.MatchmakerStatus, 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Congratulations! The crystals seem to have fallen in love and your mission is done!")
	toPosition:sendMagicEffect(CONST_ME_HEARTS)
	return true
end

bigfootMatch:id(15801, 15803, 15804, 15805, 15806, 15807, 15808)
bigfootMatch:register()
