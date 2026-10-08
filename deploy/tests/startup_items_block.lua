-- The items quest scripts put on the map at startup and list in the global StartupItems (quest lane 2, P0-F, 2026-10-08;
-- lesson L63): the quest audit (tools/quest-audit, pitfall-position-action) takes their squares as blocked, so each
-- entry must be true on the running server: the item stands on its square, the square is blocked, and a normal
-- character cannot be put there (Tile:queryAdd for Bot Tester 1, which is not moved). A script that stops placing its
-- item, or a non-blocking item listed, fails here instead of hiding a real Action by square from the audit. The control:
-- a crate on a square players can stand on (Issavi's harbour house, 33895,31477,7) answers "not blocked". Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 20 startup_items_block
local function where(p)
	return p and string.format("%d,%d,%d", p.x, p.y, p.z) or "?"
end

-- the item on its square, the square blocked, and queryAdd's answer for the character
local function blocks(entry, player)
	local tile = entry.itemPos and Tile(entry.itemPos)
	local item = tile and tile:getItemById(entry.itemId)
	local blocked = tile ~= nil and tile:hasFlag(TILESTATE_BLOCKSOLID)
	local answer = tile and tile:queryAdd(player)
	return item ~= nil, blocked, answer
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online (the normal character queryAdd asks for)") then
		return t.done()
	end
	local there, blocked, answer = blocks({ itemId = 2471, itemPos = Position(33895, 31477, 7) }, bot)
	t.check(there and not blocked and answer == RETURNVALUE_NOERROR, string.format("the control, a crate on a walkable square: there %s, blocked %s, queryAdd %s", tostring(there), tostring(blocked), tostring(answer)))
	local list = rawget(_G, "StartupItems")
	if not t.check(type(list) == "table" and #list > 0, "StartupItems lists entries: " .. tostring(type(list) == "table" and #list or list)) then
		return t.done()
	end
	for _, e in ipairs(list) do
		local name = string.format("%s, %s at %s", tostring(e.by), ItemType(e.itemId):getName(), where(e.itemPos))
		there, blocked, answer = blocks(e, bot)
		t.check(there, name .. ": the item stands on its square")
		t.check(blocked, name .. ": the square is blocked")
		t.check(answer ~= nil and answer ~= RETURNVALUE_NOERROR, name .. ": a normal character cannot be put there (queryAdd " .. tostring(answer) .. ")")
	end
	t.done()
end
