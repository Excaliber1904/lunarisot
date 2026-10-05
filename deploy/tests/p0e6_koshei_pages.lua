-- P0-E, 2026-10-05: Koshei the Deathless Quest, the quest bookcase in Darashia's library (33219,32401,5): action id 40532
-- set at startup (no map item carried it), then the bookcase's own handler: a bag with the three wrinkled parchments
-- "Famous Inhabitants of Darashia, Page 1-3" (TibiaWiki), "You have found a bag.", once per character ("The bookcase
-- is empty."). Puts the bot back: the bag taken away, the storage as it was.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 30 p0e6_koshei_pages
local STORAGE = Storage.Quest.U8_1.KosheiTheDeathless.PagesBag
local PARCHMENT, BAG = 4846, 2853

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local pos = Position(33219, 32401, 5)
	local bookcase = Tile(pos) and Tile(pos):getItemById(2438)
	if not t.check(bookcase ~= nil and bookcase:getActionId() == 40532, "the library's quest bookcase carries action id 40532") then
		return t.done()
	end
	local botId, said = bot:getId(), {}
	local realText = rawget(Player, "sendTextMessage")
	rawset(Player, "sendTextMessage", function(self, kind, text, ...)
		if self:getId() == botId then
			said[#said + 1] = tostring(text)
		end
		return realText(self, kind, text, ...)
	end)
	local saved, parchments = bot:getStorageValue(STORAGE), bot:getItemCount(PARCHMENT)
	bot:setStorageValue(STORAGE, -1)
	local ok, err = pcall(function()
		local handlers = t.capture("data-otservbr-global/scripts/quests/koshei_the_deathless_quest/action_bag.lua")
		handlers[1].onUse(bot, bookcase, pos, nil, pos, false)
		local bag
		local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
		for _, item in ipairs(backpack and backpack:getItems(true) or {}) do
			if item:getId() == BAG and item:getItemCountById(PARCHMENT) == 3 then
				bag = item
			end
		end
		local names = {}
		for _, page in ipairs(bag and bag:getItems() or {}) do
			names[#names + 1] = page:getName() .. (page:getAttribute(ITEM_ATTRIBUTE_TEXT) ~= "" and "" or " (no text)")
		end
		t.check(bag ~= nil and said[1] == "You have found a bag." and bot:getStorageValue(STORAGE) == 1, "a bag with three parchments: " .. tostring(said[1]))
		t.check(table.concat(names, " | ") == "Famous Inhabitants of Darashia, Page 1 | Famous Inhabitants of Darashia, Page 2 | Famous Inhabitants of Darashia, Page 3", "pages 1, 2, 3 in order, each with its text: " .. table.concat(names, " | "))
		handlers[1].onUse(bot, bookcase, pos, nil, pos, false)
		t.check(said[2] == "The bookcase is empty." and bot:getItemCount(PARCHMENT) == parchments + 3, "once only: " .. tostring(said[2]))
		if bag then
			bag:remove()
		end
	end)
	rawset(Player, "sendTextMessage", realText)
	bot:setStorageValue(STORAGE, saved)
	t.check(ok and bot:getItemCount(PARCHMENT) == parchments, "the bot put back" .. (ok and "" or (": " .. tostring(err))))
	t.done()
end
