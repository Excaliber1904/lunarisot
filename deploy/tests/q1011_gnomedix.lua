-- Q1-011: Bigfoot's Burden, talking near Doctor Gnomedix during Gnomerik's test (QuestLine 5) no longer passes it.
local B = Storage.Quest.U9_60.BigfootsBurden

return function(t)
	local saved, home = t.player:getStorageValue(B.QuestLine), t.player:getPosition()
	t.player:setStorageValue(B.QuestLine, 5)
	local p = Npc("Doctor Gnomedix"):getPosition()
	t.player:teleportTo(Position(p.x, p.y + 1, p.z))
	t.player:say("hello there", TALKTYPE_SAY)
	t.player:say("hi", TALKTYPE_SAY)
	t.after(1500, function(t)
		t.check(t.player:getStorageValue(B.QuestLine) == 5, "the test is still running (QuestLine 5)")
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.player:setStorageValue(B.QuestLine, saved)
		t.after(1500, function(t)
			t.player:teleportTo(home)
			t.done()
		end)
	end)
end
