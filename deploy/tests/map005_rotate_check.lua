-- MAP-005 (check): each rotated furniture item is now its other orientation (not a store inbox, mailbox, rune, bat...).
return function(t)
	for _, e in ipairs(MAP005_ITEMS or {}) do
		local tile = Tile(e.pos)
		local now = tile and tile:getItems() and tile:getItems()[1]
		t.check(now and now:getId() == e.rotated, string.format("%d rotates to %d (got %s)", e.id, e.rotated, now and (now:getId() .. " " .. now:getName()) or "nothing"))
		if now then
			now:remove()
		end
	end
	t.check(MAP005_ITEMS ~= nil, "setup ran")
	t.done()
end
