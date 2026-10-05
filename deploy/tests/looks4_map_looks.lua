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
	t.done()
end
