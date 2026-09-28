-- MAP-004: an expired horse rental is taken back even when other online players have no (or a running) rental.
-- Needs 2 bots: the god and Bot Tester 1 have no rental, Bot Tester 2's has expired. (A god has every mount.)
local TIMER = Storage.Quest.U9_1.HorseStationWorldChange.Timer

return function(t)
	local bot1, bot2 = Player("Bot Tester 1"), Player("Bot Tester 2")
	if not t.check(bot1 ~= nil and bot2 ~= nil, "Bot Testers 1 and 2 are online") then
		return t.done()
	end
	local event = t.capture("data-otservbr-global/scripts/globalevents/others/check_mount.lua")[1]
	local saved = { t.player:getStorageValue(TIMER), bot1:getStorageValue(TIMER), bot2:getStorageValue(TIMER), bot2:hasMount(22) }
	t.player:setStorageValue(TIMER, -1)
	bot1:setStorageValue(TIMER, -1)
	bot2:setStorageValue(TIMER, os.time() - 60)
	bot2:addMount(22)
	local ok, err = pcall(event.onThink, 15000)
	t.check(ok, "no Lua error " .. (ok and "" or tostring(err)))
	t.check(not bot2:hasMount(22) and bot2:getStorageValue(TIMER) == -1, "the expired rented horse is taken back although others have no rental")
	-- a running rental stays
	bot2:setStorageValue(TIMER, os.time() + 3600)
	bot2:addMount(22)
	event.onThink(15000)
	t.check(bot2:hasMount(22), "a running rental stays")
	if not saved[4] then
		bot2:removeMount(22)
	end
	t.player:setStorageValue(TIMER, saved[1])
	bot1:setStorageValue(TIMER, saved[2])
	bot2:setStorageValue(TIMER, saved[3])
	t.done()
end
