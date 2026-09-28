local coruja = Action()

function coruja.onUse(player, item, frompos, item2, topos)
	if player:getStorageValue(Storage.Quest.U12_20.KilmareshQuest.Nine.Owl) == 1 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You discover an owl resting in a tree. Thats special, because you have never seen an owl in all of Kilmaresh.")
		player:setStorageValue(Storage.Quest.U12_20.KilmareshQuest.Nine.Owl, 2)
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Sorry")
	end
	return true
end

-- the owl in the tree at the small temple north of the Nykri Delta; uid 57525 is on no map item
coruja:position(Position(33817, 31458, 7))
coruja:register()
