-- NPC-023: A Sleeping Dragon is spawned and invisible (no unknown object id is sent to the client).
return function(t)
	local npc = Npc("A Sleeping Dragon")
	t.check(npc ~= nil, "A Sleeping Dragon is spawned")
	if npc then
		local outfit = npc:getOutfit()
		t.check(outfit.lookType == 0 and outfit.lookTypeEx == 0, "outfit: lookType " .. outfit.lookType .. ", lookTypeEx " .. outfit.lookTypeEx)
	end
	t.done()
end
