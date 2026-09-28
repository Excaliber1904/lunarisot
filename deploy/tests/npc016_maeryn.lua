-- NPC-016: Maeryn stands in Grimvale.
return function(t)
	local npc = Npc("Maeryn")
	t.check(npc ~= nil, "Maeryn is spawned")
	if npc then
		t.check(npc:getPosition():getDistance(Position(33331, 31686, 7)) <= 2, "near 33331,31686,7 (" .. npc:getPosition():toString() .. ")")
	end
	t.done()
end
