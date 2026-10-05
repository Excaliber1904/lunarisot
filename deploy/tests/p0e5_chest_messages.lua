-- P0-E (5), 2026-10-05: the quest chest messages in CipSoft's form (QuestChest, data/libs/functions/functions.lua): the
-- words with each item's own article, the real game's "Weighing 30999.00 oz it is too heavy." form, and two chests
-- through their own handlers on the map: Draconia's weapons bag (uid 6023, quest_reward_common.lua: "too heavy" without
-- capacity, then "You have found a bag." once for its two weapons, then "The chest is empty." even without capacity) and
-- a box of quest_system1 (aid 2000, uid 3500: its find message, then "The box is empty."). Puts the bot back: the bag
-- and the box's reward taken away, the quest's KV and storage as they were.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 40 p0e5_chest_messages
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local said = {}
	local realText, realCap = rawget(Player, "sendTextMessage"), rawget(Player, "getFreeCapacity")
	local noCapacity = false
	rawset(Player, "sendTextMessage", function(self, kind, text, ...)
		if self:getId() == botId then
			said[#said + 1] = tostring(text)
		end
		return realText(self, kind, text, ...)
	end)
	rawset(Player, "getFreeCapacity", function(self, ...)
		if noCapacity and self:getId() == botId then
			return 0
		end
		return realCap(self, ...)
	end)
	local function last()
		return said[#said] or "(nothing)"
	end
	local function restoreHooks()
		rawset(Player, "sendTextMessage", realText)
		rawset(Player, "getFreeCapacity", realCap)
	end

	local ok, err = pcall(function()
		-- the words
		t.check(QuestChest.describe(2853) == "a bag", 'a bag: "' .. QuestChest.describe(2853) .. '"')
		t.check(QuestChest.describe(3057) == "an amulet of loss", '"an" where the item says so: "' .. QuestChest.describe(3057) .. '"')
		t.check(QuestChest.describe(3579, 2) == "2 salmons", 'a count with the plural: "' .. QuestChest.describe(3579, 2) .. '"')
		QuestChest.tooHeavy(bot, "a backpack", 30999)
		t.check(last() == "You have found a backpack. Weighing 30999.00 oz it is too heavy.", "too heavy, the real game's form: " .. last())
		QuestChest.noRoom(bot, "a demon shield")
		t.check(last() == "You have found a demon shield, but you have no room to take it.", "no room: " .. last())

		-- quest_reward_common: Draconia's bag with an ice rapier and a serpent sword (useKV "draconia1")
		local chest = QW.itemByUid(Position(32803, 31582, 2), 6023)
		if t.check(chest ~= nil, "Draconia's weapons chest (uid 6023) is on the map") then
			local kv = bot:questKV("draconia1")
			local wasCompleted = kv:get("completed")
			kv:remove("completed")
			local handlers = t.capture("data-otservbr-global/scripts/actions/system/quest_reward_common.lua")
			local function use()
				said = {}
				handlers[1].onUse(bot, chest, chest:getPosition(), nil, chest:getPosition())
			end
			local bags, rapiers = bot:getItemCount(2853), bot:getItemCount(3284)
			noCapacity = true
			use()
			noCapacity = false
			t.check(#said == 1 and last() == "You have found a bag. Weighing 64.00 oz it is too heavy." and bot:getItemCount(2853) == bags and not kv:get("completed"), "without capacity: " .. table.concat(said, " | "))
			use()
			t.check(#said == 1 and last() == "You have found a bag." and bot:getItemCount(2853) == bags + 1 and bot:getItemCount(3284) == rapiers + 1 and kv:get("completed"), "the bag, said once for its two weapons: " .. table.concat(said, " | "))
			noCapacity = true
			use()
			noCapacity = false
			t.check(#said == 1 and last() == "The chest is empty.", "looted, without capacity: " .. table.concat(said, " | "))
			local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
			for _, item in ipairs(backpack and backpack:getItems(true) or {}) do
				if item:getId() == 2853 and item:getItemCountById(3284) == 1 and item:getItemCountById(3297) == 1 then
					item:remove()
					break
				end
			end
			if wasCompleted then
				kv:set("completed", wasCompleted)
			else
				kv:remove("completed")
			end
			t.check(bot:getItemCount(2853) == bags and bot:getItemCount(3284) == rapiers, "the bag taken back")
		end

		-- quest_system1: a box whose unique id is its storage (aid 2000, uid 3500)
		local box = QW.itemByUid(Position(31987, 31223, 7), 3500)
		if t.check(box ~= nil and box:getActionId() == 2000, "the quest box (aid 2000, uid 3500) is on the map") then
			local storage = bot:getStorageValue(3500)
			bot:setStorageValue(3500, -1)
			local handlers = t.capture("data-otservbr-global/scripts/actions/other/others/quest_system1.lua")
			local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
			local size = backpack and backpack:getSize() or 0
			said = {}
			handlers[1].onUse(bot, box, box:getPosition(), nil, box:getPosition(), false)
			local found = last()
			local article = found:match("^You have found (%S+) ")
			t.check(found:match("^You have found .+%.$") ~= nil and (article == "a" or article == "an" or tonumber(article) ~= nil) and bot:getStorageValue(3500) == 1, "the box: " .. found)
			said = {}
			handlers[1].onUse(bot, box, box:getPosition(), nil, box:getPosition(), false)
			t.check(last() == "The box is empty.", "then: " .. last())
			-- a container puts what it gets first
			local reward = backpack and backpack:getSize() == size + 1 and backpack:getItem(0)
			t.check(reward ~= nil, "the reward is in the backpack" .. (reward and (" (" .. reward:getName() .. ")") or ""))
			if reward then
				reward:remove()
			end
			bot:setStorageValue(3500, storage)
		end
	end)
	restoreHooks()
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))
	t.done()
end
