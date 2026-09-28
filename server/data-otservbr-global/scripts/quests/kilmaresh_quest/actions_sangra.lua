local sangra = Action()

function sangra.onUse(player, item, frompos, item2, topos)
	if player:getStorageValue(Storage.Quest.U12_20.KilmareshQuest.Nine.Owl) == 2 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The arrow is still sticking in the tree. Fresh blood keeps trickling from the spot where the arrow hit the trunk.")
		player:setStorageValue(Storage.Quest.U12_20.KilmareshQuest.Tem.Bleeds, 1)
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Sorry")
	end
	return true
end

-- the sequoia trunk with the stuck arrow and bloodstain in the Green Belt; uid 57526 is on no map item
sangra:position(Position(33862, 31616, 7))
sangra:register()
