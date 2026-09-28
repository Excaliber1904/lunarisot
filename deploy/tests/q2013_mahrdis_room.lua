-- Q2-013: The Ancient Tombs, Mahrdis' room can be entered again (entering set the value that locked it).
local M = Storage.Quest.U7_4.TheAncientTombs.MahrdisTreasure
local ROOM = Position(33190, 32947, 15)

return function(t)
	local teleport = t.capture("data-otservbr-global/scripts/quests/the_ancient_tombs/movements_enter_mahrdis_room.lua")[1]
	local saved, home = t.player:getStorageValue(M), t.player:getPosition()
	t.player:setStorageValue(M, -1)
	teleport.onStepIn(t.player, nil, Position(33183, 32757, 15), home)
	t.check(t.player:getPosition() == home, "without the coal basin: sent back")
	t.player:setStorageValue(M, 1)
	t.after(1500, function(t)
		teleport.onStepIn(t.player, nil, Position(33183, 32757, 15), home)
		t.check(t.player:getPosition() == ROOM, "first entry")
		t.after(1500, function(t)
			t.player:teleportTo(home)
			t.after(1500, function(t)
				teleport.onStepIn(t.player, nil, Position(33183, 32757, 15), home)
				t.check(t.player:getPosition() == ROOM, "second entry (after dying or leaving)")
				t.player:setStorageValue(M, saved)
				t.after(1500, function(t)
					t.player:teleportTo(home)
					t.done()
				end)
			end)
		end)
	end)
end
