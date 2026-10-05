-- P0-E2 (2026-10-05), `i05-depot-limits`, the client's own path, part 1 of 3:
--   run.ps1 -Server 2 -Bots 1 -Seconds 20 p0e2_depot_client_setup
--   tools\php\php.exe deploy\tests\p0e2_depot_client.php          (Bot Tester 1 logs in with a game client)
--   run.ps1 -Server 2 -Bots 1 -Seconds 20 p0e2_depot_client_check
-- Fills Bot Tester 1's (empty) boxes 15-20 to 14,999 items: boxes 16-19 3,000 each (142 full backpacks of ropes and 18
-- ropes), box 15 16 ropes, box 20 first an empty backpack and then 142 full backpacks (2,983; the client finds the
-- empty backpack in box 20's last slot); gives the bot 3 ropes and stands it before the Thais depot locker at
-- 32352,32225,7. What it changed is kept in a Lua global for part 3.
local FILLER_BP, FILLER = 2854, 3003
local LOCKER = Position(32352, 32225, 7)
local STAND = Position(32352, 32226, 7)

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local tile = Tile(LOCKER)
	local locker = tile and tile:getItemById(3499)
	local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
	if not t.check(locker ~= nil and backpack ~= nil and backpack:isContainer(), "the Thais locker is at 32352,32225,7 and the bot wears a backpack (" .. tostring(backpack and backpack:getId()) .. ")") then
		return t.done()
	end
	bot:getDepotLocker(bot:getTown():getId())
	local boxes = {}
	for i = 15, 20 do
		boxes[i] = bot:getDepotChest(i, true)
	end
	local empty = true
	for i = 15, 20 do
		empty = empty and boxes[i]:getItemHoldingCount() == 0
	end
	if not t.check(empty, "boxes 15-20 are empty") then
		return t.done()
	end
	local function fullBackpack()
		local bp = Game.createItem(FILLER_BP, 1)
		for _ = 1, 20 do
			bp:addItem(FILLER, 1)
		end
		return bp
	end
	local ok = true
	for i = 16, 19 do
		for _ = 1, 142 do
			ok = ok and boxes[i]:addItemEx(fullBackpack(), INDEX_WHEREEVER, FLAG_NOLIMIT) == RETURNVALUE_NOERROR
		end
		for _ = 1, 18 do
			ok = ok and boxes[i]:addItemEx(Game.createItem(FILLER, 1), INDEX_WHEREEVER, FLAG_NOLIMIT) == RETURNVALUE_NOERROR
		end
	end
	for _ = 1, 16 do
		ok = ok and boxes[15]:addItemEx(Game.createItem(FILLER, 1), INDEX_WHEREEVER, FLAG_NOLIMIT) == RETURNVALUE_NOERROR
	end
	ok = ok and boxes[20]:addItemEx(Game.createItem(FILLER_BP, 1), INDEX_WHEREEVER, FLAG_NOLIMIT) == RETURNVALUE_NOERROR
	for _ = 1, 142 do
		ok = ok and boxes[20]:addItemEx(fullBackpack(), INDEX_WHEREEVER, FLAG_NOLIMIT) == RETURNVALUE_NOERROR
	end
	local total = 0
	for i = 1, 20 do
		local b = bot:getDepotChest(i, false)
		total = total + (b and b:getItemHoldingCount() or 0)
	end
	t.check(ok and total == 14999 and boxes[20]:getSize() == 143, string.format("the depot holds %d items, box 20 %d in %d slots (the empty backpack last)", total, boxes[20]:getItemHoldingCount(), boxes[20]:getSize()))

	P0E2DepotClient = { home = bot:getPosition(), ropes = bot:getItemCount(FILLER), backpackId = backpack:getId(), lockerStack = tile:getThingIndex(locker) }
	-- the 3 ropes in a bag in the backpack's first slot: the client takes them from the bag's first slot every time
	local bag = Game.createItem(2853, 1)
	for _ = 1, 3 do
		bag:addItem(FILLER, 1)
	end
	t.check(backpack:addItemEx(bag, 0, FLAG_NOLIMIT) == RETURNVALUE_NOERROR, "a bag with 3 ropes in the backpack's first slot")
	bot:teleportTo(STAND)
	bot:setDirection(DIRECTION_NORTH)
	t.check(bot:getPosition() == STAND and bot:getItemCount(FILLER) == P0E2DepotClient.ropes + 3, string.format("the bot stands before the locker (stack position %d) with 3 more ropes (backpack %d)", P0E2DepotClient.lockerStack, P0E2DepotClient.backpackId))
	t.done()
end
