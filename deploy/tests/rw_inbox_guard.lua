-- A guard for the daily reward tests (the reward wall chat, 2026-10-08; lesson L06): Bot Tester 3 keeps one marker item
-- in its Store inbox (a rope with the custom attribute "rw-inbox-guard"), added here when it is missing. The suite's
-- snapshot of the bot then holds an item the tests never made, and a test that removes the inbox's other items (the
-- tests told their items apart by userdata, which never matches: every item looked new) fails the snapshot's compare.
-- systems-suite.ps1 runs this before its snapshot. Server 2.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 10 rw_inbox_guard
return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	local inbox = p:getStoreInbox()
	local found = 0
	for _, item in ipairs(inbox and inbox:getItems(true) or {}) do
		if item:getCustomAttribute("rw-inbox-guard") then
			found = found + 1
		end
	end
	if found == 0 and inbox then
		local rope = inbox:addItem(3003, 1, INDEX_WHEREEVER, FLAG_NOLIMIT)
		if rope then
			rope:setCustomAttribute("rw-inbox-guard", 1)
			found = 1
		end
		p:syncStoreInboxCapacity()
	end
	t.check(found == 1, "Bot Tester 3's Store inbox holds the marker (" .. found .. ")")
	t.done()
end
