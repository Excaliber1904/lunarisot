-- Q2-010: The Dream Courts, The Seven Keys. A key found first counts as 1 (not 0 from -1), and the old lock opens
-- with six keys, once.
local K = Storage.Quest.U12_00.TheDreamCourts.TheSevenKeys
local DIR = "data-otservbr-global/scripts/quests/the_dream_courts_quest/"
local DOOR = Position(32091, 31970, 14)

return function(t)
	local saved = { t.player:getStorageValue(K.Count), t.player:getStorageValue(K.MushRoom), t.player:getStorageValue(K.Questline) }
	local mushroom = t.capture(DIR .. "actions_colourfulMushroom.lua")[1]
	local lock = t.capture(DIR .. "actions_oldLock.lua")[1]

	-- the colourful mushroom as the first key
	t.player:setStorageValue(K.Count, -1)
	t.player:setStorageValue(K.MushRoom, 1)
	t.player:addItem(30009, 1)
	mushroom.onUse(t.player, nil, nil, nil, nil, false)
	t.check(t.player:getStorageValue(K.Count) == 1, "first key (the mushroom) counts as 1 (" .. t.player:getStorageValue(K.Count) .. ")")

	-- the old lock
	local door = { getPosition = function()
		return DOOR
	end }
	t.player:setStorageValue(K.Questline, 1)
	t.player:setStorageValue(K.Count, 5)
	lock.onUse(t.player, nil, nil, door, DOOR, false)
	t.check(t.player:getStorageValue(K.Questline) == 1, "five keys: the old lock does not fit")
	t.player:setStorageValue(K.Count, 6)
	lock.onUse(t.player, nil, nil, door, DOOR, false)
	t.check(t.player:getStorageValue(K.Questline) == 2 and t.player:getStorageValue(K.Count) == 7, "six keys: the old lock fits (Questline 2)")

	t.player:setStorageValue(K.Count, saved[1])
	t.player:setStorageValue(K.MushRoom, saved[2])
	t.player:setStorageValue(K.Questline, saved[3])
	t.done()
end
