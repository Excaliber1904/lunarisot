-- NPC looks follow-up (2026-10-05; owner rule 2026-10-04: every look we cannot verify is researched to the most accurate
-- version; report deploy/NPC-LOOKS-AUDIT.md): map objects that are an NPC's look, set at startup by
-- scripts/globalevents/tibiaot_map_fixes.lua. An Ancient Feud's talking skull: TibiaWiki's "a Skull" is the animated
-- column 33999; the map's still twin 33998 becomes it (owner's pick 2026-10-05), the two skull NPCs stay invisible.
-- Needs no bot.
return function(t)
	local pos = Position(33164, 32493, 11)
	local tile = Tile(pos)
	t.check(tile ~= nil, "the skull column's square 33164,32493,11 exists")
	if tile then
		t.check(tile:getItemById(33999) ~= nil, "the talking skull column 33999 stands there")
		t.check(tile:getItemById(33998) == nil, "the still twin 33998 is gone")
	end
	for _, p in ipairs({ Position(33164, 32492, 11), Position(33165, 32492, 11) }) do
		local found = false
		for _, c in ipairs(Game.getSpectators(p, false, false, 1, 1, 1, 1)) do
			if c:isNpc() and c:getName() == "a Skull" then
				local o = c:getOutfit()
				found = o.lookType == 0 and o.lookTypeEx == 0
			end
		end
		t.check(found, string.format("an invisible a Skull near %d,%d,%d", p.x, p.y, p.z))
	end
	-- A Sleeping Dragon (Wrath of the Emperor, mission 9): invisible on the map's dragon (33236-33241,31221-31224,10).
	-- The client's own NPC data puts it at 33242,31213,10, which is solid rock on our map, out of reach from the hall:
	-- it stays on the dragon, where players walk north in the room and talk to it (TibiaWiki's spoiler)
	local dragon = Npc("A Sleeping Dragon")
	t.check(dragon ~= nil, "A Sleeping Dragon is spawned")
	if dragon then
		local p = dragon:getPosition()
		-- its spawn square (33239,31224) is the dragon's own object, so Canary places it on the nearest free square
		t.check(p.z == 10 and math.abs(p.x - 33239) <= 2 and math.abs(p.y - 31224) <= 2, string.format("it is at the map's dragon (%d,%d,%d)", p.x, p.y, p.z))
		t.check(dragon:isInTalkRange(Position(33238, 31225, 10)), "the hall square south of the dragon is in its talking range")
		local o = dragon:getOutfit()
		t.check(o.lookType == 0 and o.lookTypeEx == 0, "invisible (the map's dragon is its look)")
	end
	t.done()
end
