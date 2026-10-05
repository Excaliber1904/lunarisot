-- run.ps1 -Bots 1 -Seconds 20 p0e2_lionsrock
-- P0-E2 (2026-10-05), Part B finding (29): Lion's Rock's daily gem task (scripts/actions/other/gems.lua). Bot Tester 1,
-- with the task done for the day (Questline 11): a small ruby used on anything but a socket leaves the questline alone
-- (OTServBR put it back to 6 for any gem used anywhere); the ruby on the ruby socket starts a new round there (6, the
-- flames' counter from -1), takes the ruby, says TibiaWiki's line, and 2 s later the red flame burns (counter 0). The
-- flame is removed, the storages, the ruby and the gold coin put back.
local LR = Storage.Quest.U10_70.LionsRock
local SOCKET = { pos = Position(33069, 32298, 9), id = 21441, uid = 25006, flame = 2123 }

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local saved = { questline = bot:getStorageValue(LR.Questline), fields = bot:getStorageValue(LR.LionsRockFields), rubies = bot:getItemCount(3030) }
	local gems = t.capture("data-otservbr-global/scripts/actions/other/gems.lua")[1]
	local coin

	local function finish()
		local flame = Tile(SOCKET.pos):getItemById(SOCKET.flame)
		if flame then
			flame:remove()
		end
		if coin then
			pcall(coin.remove, coin)
		end
		bot:setStorageValue(LR.Questline, saved.questline)
		bot:setStorageValue(LR.LionsRockFields, saved.fields)
		local now = bot:getItemCount(3030)
		if now > saved.rubies then
			bot:removeItem(3030, now - saved.rubies)
		end
		t.check(bot:getItemCount(3030) == saved.rubies and bot:getStorageValue(LR.Questline) == saved.questline, "the bot is as before")
		t.done()
	end

	local ok, err = pcall(function()
		bot:setStorageValue(LR.Questline, 11)
		bot:addItem(3030, 2)
		local ruby = bot:getItemById(3030, true)
		coin = Game.createItem(3031, 1, bot:getPosition())
		gems.onUse(bot, ruby, ruby:getPosition(), coin, bot:getPosition(), false)
		coin:remove()
		coin = nil
		t.check(bot:getStorageValue(LR.Questline) == 11, "a ruby used on a gold coin: the questline stays 11 (" .. bot:getStorageValue(LR.Questline) .. ")")

		local socket = Tile(SOCKET.pos):getItemById(SOCKET.id)
		if not t.check(socket ~= nil and socket:getUniqueId() == SOCKET.uid and Tile(SOCKET.pos):getItemById(SOCKET.flame) == nil, "the ruby socket (uid 25006) without a flame") then
			return
		end
		local said = {}
		local real = rawget(Player, "sendTextMessage")
		rawset(Player, "sendTextMessage", function(self, kind, text, ...)
			if self:getId() == bot:getId() then
				said[#said + 1] = tostring(text)
			end
			return (real or Creature.sendTextMessage)(self, kind, text, ...)
		end)
		local rubies = bot:getItemCount(3030)
		local used = pcall(gems.onUse, bot, bot:getItemById(3030, true), ruby:getPosition(), socket, SOCKET.pos, false)
		rawset(Player, "sendTextMessage", real)
		t.check(used and said[1] == "You place the ruby on the small socket. A red flame begins to burn." and bot:getItemCount(3030) == rubies - 1 and bot:getStorageValue(LR.Questline) == 7 and bot:getStorageValue(LR.LionsRockFields) == -1, string.format("the ruby on its socket: a new round (Questline %d, counter %d): %s", bot:getStorageValue(LR.Questline), bot:getStorageValue(LR.LionsRockFields), tostring(said[1])))
	end)
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
		return finish()
	end
	t.after(2600, function(t)
		t.check(Tile(SOCKET.pos):getItemById(SOCKET.flame) ~= nil and bot:getStorageValue(LR.LionsRockFields) == 0, "2 s later the red flame burns (counter " .. bot:getStorageValue(LR.LionsRockFields) .. ")")
		finish()
	end)
end
