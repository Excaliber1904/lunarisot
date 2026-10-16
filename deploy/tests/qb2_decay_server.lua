-- The second quality backlog chat (2026-10-15, part B; finding (108)'s rest, lesson L60): on the server, (1) the vial of
-- liquid silver (22058) and the lion's mane flower (21389) a script makes decay once item:decay() is called (their
-- items.xml entries now have a decayTo: without one Canary decays nothing, Item::canDecay), and not without it (Canary
-- starts no decay for Game.createItem); (2) the resting enchanted werewolf helmet the moonlight crystals give (22115, the axe one) has no
-- time of its own, and worn on the head it becomes its timed form (22130: items.xml's transformequipto, through the equip
-- event its "moveevent" block registers) whose hour runs. The scripts' own calls are checked offline by
-- qb2_decay_starts.php. Made on the Outlaw Camp's spot and on GOD's empty head slot, all removed again. No bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 qb2_decay_server
return function(t)
	local spot = Position(32615, 32221, 10)
	local function decaying(item)
		return item and (item:getAttribute(ITEM_ATTRIBUTE_DECAYSTATE) or 0) ~= 0
	end
	local function left(item)
		return item and item:getAttribute(ITEM_ATTRIBUTE_DURATION) or -1
	end
	local player = t.player
	local headWasEmpty = player and player:getSlotItem(CONST_SLOT_HEAD) == nil
	local MADE = { [22058] = "the vial of liquid silver", [21389] = "the lion's mane flower" }
	local first = {}
	local helmet
	local ok, err = pcall(function()
		for id, name in pairs(MADE) do
			local plain = Game.createItem(id, 1, spot)
			local started = Game.createItem(id, 1, spot)
			if started then
				started:decay()
			end
			t.check(plain ~= nil and not decaying(plain), name .. " made by a script: no decay of its own (L60)")
			t.check(started ~= nil and decaying(started) and left(started) > 0, string.format("%s after item:decay(): its decay runs (%d ms left)", name, left(started)))
			first[id] = left(started)
		end
		-- the helmet, on the head of the player running the test (only when that slot is empty: nothing of its own moved)
		t.check(headWasEmpty, "the head slot of the player running the test is empty (the helmet's check needs it)")
		if headWasEmpty then
			local resting = player:addItem(22115, 1, false, 1, CONST_SLOT_BACKPACK)
			t.check(resting ~= nil and left(resting) <= 0 and not decaying(resting), "the resting helmet 22115 in the backpack: no time running (" .. left(resting) .. ")")
			if resting then
				resting:remove()
			end
			player:addItem(22115, 1, false, 1, CONST_SLOT_HEAD)
			helmet = player:getSlotItem(CONST_SLOT_HEAD)
			t.check(helmet ~= nil and helmet:getId() == 22130 and decaying(helmet) and left(helmet) > 0, string.format("worn on the head it becomes the timed helmet 22130 and its hour runs (%s, %d ms left)", tostring(helmet and helmet:getId()), left(helmet)))
		end
	end)
	t.check(ok, "no error (" .. tostring(err) .. ")")
	local firstHelmet = left(helmet)
	-- (nothing kept across the timer: the items found again on their square, the player by its id)
	local function madeOnSpot(id)
		local found = {}
		local tile = Tile(spot)
		for _, item in ipairs(tile and tile:getItems() or {}) do
			if (id and item:getId() == id) or (not id and MADE[item:getId()]) then
				found[#found + 1] = item
			end
		end
		return found
	end
	-- a few seconds later both have less time left
	t.after(3000, function()
		local p = Player(t.playerId)
		local okLater, errLater = pcall(function()
			for id, name in pairs(MADE) do
				local running
				for _, item in ipairs(madeOnSpot(id)) do
					if decaying(item) then
						running = item
					end
				end
				t.check(running ~= nil and left(running) < (first[id] or 0), string.format("%s: its time goes down (%d -> %d ms)", name, first[id] or -1, left(running)))
			end
			if headWasEmpty then
				local worn = p and p:getSlotItem(CONST_SLOT_HEAD)
				t.check(worn ~= nil and left(worn) < firstHelmet, string.format("the worn helmet's time goes down (%d -> %d ms)", firstHelmet, left(worn)))
			end
		end)
		t.check(okLater, "no error later (" .. tostring(errLater) .. ")")
		for _, item in ipairs(madeOnSpot()) do
			item:remove()
		end
		if headWasEmpty and p then
			local worn = p:getSlotItem(CONST_SLOT_HEAD)
			if worn and (worn:getId() == 22130 or worn:getId() == 22115) then
				worn:remove()
			end
			t.check(p:getSlotItem(CONST_SLOT_HEAD) == nil, "the head slot is empty again")
		end
		t.done()
	end)
end