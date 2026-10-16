-- The quality backlog chat (2026-10-15, part D4; finding (108), lesson L60): on the server, the two field types the quest
-- scripts make (fire field 2118, poison field 105) decay once item:decay() is called, and do not without it (Canary
-- starts no decay for Game.createItem). The scripts' own calls are checked offline by qb_field_decay.php. Made on the
-- Outlaw Camp's burning spot and removed again. No bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 qb_field_decay_server
return function(t)
	local spot = Position(32615, 32221, 10)
	local made = {}
	local function decaying(item)
		return item and (item:getAttribute(ITEM_ATTRIBUTE_DECAYSTATE) or 0) ~= 0
	end
	local ok, err = pcall(function()
		for _, id in ipairs({ 2118, 105 }) do
			local plain = Game.createItem(id, 1, spot)
			made[#made + 1] = plain
			local started = Game.createItem(id, 1, spot)
			made[#made + 1] = started
			if started then
				started:decay()
			end
			t.check(plain ~= nil and not decaying(plain), string.format("field %d made by a script: no decay of its own (L60)", id))
			t.check(started ~= nil and decaying(started) and (started:getAttribute(ITEM_ATTRIBUTE_DURATION) or 0) > 0, string.format("field %d after item:decay(): its decay runs (%d ms left)", id, started and started:getAttribute(ITEM_ATTRIBUTE_DURATION) or -1))
		end
	end)
	for _, item in ipairs(made) do
		if item then
			item:remove()
		end
	end
	t.check(ok, "no error (" .. tostring(err) .. ")")
	t.done()
end
