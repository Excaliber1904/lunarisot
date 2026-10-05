-- P0-E2 (2026-10-05), `i05-depot-limits`, the client's own path, part 3 of 3 (after p0e2_depot_client_setup and
-- deploy/tests/p0e2_depot_client.php, no restart in between): what the game client's moves left in Bot Tester 1's depot,
-- then everything put back. Expected after the client: rope 1 stored in box 20 (the depot at 15,000), rope 2 refused
-- there and in the empty backpack inside box 20, rope 1 moved on to box 19 (allowed at the limit), one rope taken out of
-- a backpack in box 20, rope 2 stored: the depot 15,000 again, box 19 3,001, box 20 2,983, the bot 2 ropes more than
-- before the setup.
local FILLER = 3003

return function(t)
	local bot = Player("Bot Tester 1")
	local s = P0E2DepotClient
	if not t.check(bot ~= nil and s ~= nil, "part 1 ran in this server run and Bot Tester 1 is online") then
		return t.done()
	end
	bot:getDepotLocker(bot:getTown():getId())
	local total = 0
	for i = 1, 20 do
		local b = bot:getDepotChest(i, false)
		total = total + (b and b:getItemHoldingCount() or 0)
	end
	local b19, b20 = bot:getDepotChest(19, true), bot:getDepotChest(20, true)
	t.check(total == 15000, "the depot holds " .. total .. " items (want 15000)")
	t.check(b19:getItemHoldingCount() == 3001 and b20:getItemHoldingCount() == 2983, string.format("box 19 holds %d (want 3001: rope 1 moved there at the limit), box 20 %d (want 2983)", b19:getItemHoldingCount(), b20:getItemHoldingCount()))
	t.check(bot:getItemCount(FILLER) == s.ropes + 2, string.format("the bot carries %d ropes (want %d: two stored, one taken out)", bot:getItemCount(FILLER), s.ropes + 2))

	-- everything back: boxes 15-20 emptied, the ropes, the place
	for i = 15, 20 do
		local box = bot:getDepotChest(i, false)
		if box then
			for _, it in ipairs(box:getItems(false)) do
				pcall(function()
					it:remove()
				end)
			end
		end
	end
	-- the test's bag (the backpack's first slot, ropes only) goes first, then any rope still too many
	local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
	local bag = backpack and backpack:getItem(0)
	if bag and bag:getId() == 2853 then
		local onlyRopes = true
		for _, it in ipairs(bag:getItems(false)) do
			onlyRopes = onlyRopes and it:getId() == FILLER
		end
		if onlyRopes then
			bag:remove()
		end
	end
	local extra = bot:getItemCount(FILLER) - s.ropes
	if extra > 0 then
		bot:removeItem(FILLER, extra)
	end
	bot:teleportTo(s.home)
	local left = 0
	for i = 15, 20 do
		left = left + bot:getDepotChest(i, false):getItemHoldingCount()
	end
	bot:save()
	t.check(left == 0 and bot:getItemCount(FILLER) == s.ropes and bot:getPosition() == s.home, "boxes 15-20 empty, the bot's ropes and place as before")
	P0E2DepotClient = nil
	t.done()
end
