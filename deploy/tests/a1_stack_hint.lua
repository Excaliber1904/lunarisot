-- A1 / D35 (2026-10-01): a player who is not the first creature on its square (attack spells and area runes refused by
-- the engine on Optional PvP since i08, 2026-10-05; every spell before) is told why, outside protection zones, at most
-- every 5 minutes; staff never. Bot Tester 2 stands first
-- on a square and Bot Tester 1 is put on top of it (then the god too, for the staff check). Needs 2 bots
-- (run.ps1 -Bots 2 -Seconds 40 a1_stack_hint).
local OUTSIDE = Position(32314, 32122, 7)

return function(t)
	local god, bot, anchor = t.player, Player("Bot Tester 1"), Player("Bot Tester 2")
	if not t.check(bot ~= nil and anchor ~= nil, "Bot Tester 1 and 2 are online") then
		return t.done()
	end
	t.check(TibiaOTStackHint ~= nil, "the hint is loaded (data/scripts/eventcallbacks/player/tibiaot_stack_hint.lua)")
	local captured = t.capture("data/scripts/eventcallbacks/player/tibiaot_stack_hint.lua")
	t.check(captured[1] and captured[1].playerOnThink ~= nil, "it runs on every player's think (playerOnThink)")
	local godHome, botHome, anchorHome = god:getPosition(), bot:getPosition(), anchor:getPosition()

	local said = {}
	local realText = Player.sendTextMessage
	Player.sendTextMessage = function(self, kind, text, ...)
		if text == TibiaOTStackHint.text then
			said[#said + 1] = self:getName()
		end
		return realText(self, kind, text, ...)
	end
	local function finish(t)
		Player.sendTextMessage = realText
		for _, who in ipairs({ { "Bot Tester 1", botHome }, { "Bot Tester 2", anchorHome } }) do
			local p = Player(who[1])
			if p then
				TibiaOTStackHint.last[p:getGuid()] = nil
				p:teleportTo(who[2])
			end
		end
		local g = Player(god:getId())
		if g then
			g:teleportTo(godHome)
		end
		t.done()
	end
	local function step(t, fn, nextStep)
		local ok, err = pcall(fn)
		if not ok then
			t.check(false, "Lua error: " .. tostring(err))
			return finish(t)
		end
		if nextStep then
			t.after(1600, nextStep)
		else
			finish(t)
		end
	end

	TibiaOTStackHint.last[bot:getGuid()] = nil
	step(t, function()
		bot:teleportTo(Position(OUTSIDE.x - 2, OUTSIDE.y, OUTSIDE.z))
		t.check(not TibiaOTStackHint.check(bot) and #said == 0, "alone on a square: no hint")
		anchor:teleportTo(OUTSIDE)
	end, function(t)
		step(t, function()
			local bot = Player("Bot Tester 1")
			bot:teleportTo(OUTSIDE)
			t.check(TibiaOTStackHint.isStacked(bot), "Bot Tester 1 is on Bot Tester 2's square, Bot Tester 2 first")
			t.check(TibiaOTStackHint.check(bot) and #said == 1 and said[1] == "Bot Tester 1", "outside a protection zone: the hint (" .. TibiaOTStackHint.text .. ")")
			t.check(not TibiaOTStackHint.check(bot) and #said == 1, "a second time within 5 minutes: nothing")
			t.check(not TibiaOTStackHint.check(Player("Bot Tester 2")) and #said == 1, "the first creature on the square gets nothing")
			god:teleportTo(OUTSIDE)
			t.check(not TibiaOTStackHint.check(god) and #said == 1, "staff never get it (the god on the same square)")
			TibiaOTStackHint.last[bot:getGuid()] = nil
			Player("Bot Tester 2"):teleportTo(bot:getTown():getTemplePosition())
		end, function(t)
			step(t, function()
				local bot = Player("Bot Tester 1")
				local temple = bot:getTown():getTemplePosition()
				bot:teleportTo(temple)
				t.check(Tile(temple):hasFlag(TILESTATE_PROTECTIONZONE), "the temple square is a protection zone")
				t.check(TibiaOTStackHint.isStacked(bot) and not TibiaOTStackHint.check(bot) and #said == 1, "stacked in a protection zone: no hint")
			end)
		end)
	end)
end
