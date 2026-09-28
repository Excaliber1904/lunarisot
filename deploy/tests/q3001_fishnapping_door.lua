-- Q3-001: The Thieves Guild, mission 6: Theodore Loveless' door has aid 51394, so his key lets the player in and the
-- door lets them out with the fish.
local M6 = Storage.Quest.U8_2.TheThievesGuildQuest.Mission06
local DOOR = Position(32359, 32787, 6)
local DIR = "data-otservbr-global/scripts/quests/the_thieves_guild_quest/"

return function(t)
	local door = Tile(DOOR):getItemById(7941)
	if not t.check(door ~= nil and door:getActionId() == 51394, "door 7941 at 32359,32787,6 has aid 51394") then
		return t.done()
	end
	local key = t.capture(DIR .. "actions_fish_napping_key.lua")[1]
	local exit = t.capture(DIR .. "actions_fish_napping_door.lua")[1]
	local saved, home = t.player:getStorageValue(M6), t.player:getPosition()
	t.player:setStorageValue(M6, 2)
	local k = t.player:addItem(7934, 1)
	local ok = key.onUse(t.player, k, k:getPosition(), door, DOOR, false)
	t.check(ok and t.player:getPosition() == Position(32359, 32788, 6), "the key lets the player into the fish room")
	t.player:setStorageValue(M6, 3) -- the fish is taken
	t.after(1500, function(t)
		exit.onUse(t.player, door, DOOR, nil, DOOR, false)
		t.check(t.player:getPosition() == Position(32359, 32786, 6), "with the fish the door lets the player out")
		t.player:setStorageValue(M6, saved)
		t.after(1500, function(t)
			t.player:teleportTo(home)
			t.done()
		end)
	end)
end
