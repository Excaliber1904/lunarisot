-- Ravenous Madness, the rewards (deploy/quests/ravenous-madness.md, rm4), with our places script's handlers on the real
-- map items (the handlers do not look at where the player stands, so the bot stays home): the remains (nothing before
-- step 4; the mushroom and step 5; nothing while carrying one; another one at steps 5-6 without), the four piles of bones
-- for each vocation (the exact items: the amulet's charges, one stack of each rune, 25 + 25 arrows, the ring; once per
-- character; another vocation's pile and a second try are empty; no capacity: too heavy, nothing given), the two
-- brass-shod chests (2 health potions, empty again within 24 hours, potions again after them). Everything given is
-- taken back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 30 rm4_rewards).
local RM = RavenousMadness
local RMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rm_lib.lua")
local S = RM.STEP

local EMPTY = "The pile of bones is empty."

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local rec = RMT.record(bot)
	RMT.reset(bot, rec.tibiaTales)
	local messages = RMT.captureMessages(bot)
	local undo = {}
	local function last()
		return messages.messages[#messages.messages] or "(none)"
	end
	local function key(pos)
		return string.format("%d,%d,%d", pos.x, pos.y, pos.z)
	end
	local function itemAt(pos, itemId)
		local tile = Tile(pos)
		return tile and tile:getItemById(itemId)
	end

	local ok, err = pcall(function()
		local byId, byPos = RMT.handlers(t, "data-otservbr-global/scripts/quests/ravenous_madness/ravenous_madness_places.lua")
		local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
		t.check(backpack and backpack:getEmptySlots(true) >= 3, "the bot has three free backpack slots (the rewards' stacks)")
		-- the piles of bones by their action id (set at startup), everything else by position
		local function use(pos, itemId)
			local item = itemAt(pos, itemId)
			local handler = itemId == RM.ITEM.BONES and byId[RM.AID.BONES] or byPos[key(pos)]
			if not item or not handler then
				t.check(false, "item " .. itemId .. " and its handler at " .. pos:toString())
				return
			end
			messages.clear()
			handler.onUse(bot, item, pos, nil, pos, false)
		end

		-- the remains of Scholar Thimos
		RM.setStep(bot, S.CAUSE)
		use(RM.POS.remains, RM.ITEM.REMAINS)
		t.check(last() == RM.LINES.REMAINS_NOTHING and bot:getItemCount(RM.ITEM.MUSHROOM) == 0, "step 3, the remains: " .. last())
		RM.setStep(bot, S.TROLLWUT)
		use(RM.POS.remains, RM.ITEM.REMAINS)
		t.check(bot:getItemCount(RM.ITEM.MUSHROOM) == 1 and RM.step(bot) == S.MUSHROOM and table.contains(messages.messages, "You have found a maddening mushroom."), "step 4: the mushroom and step 5 (" .. table.concat(messages.messages, " | ") .. ")")
		use(RM.POS.remains, RM.ITEM.REMAINS)
		t.check(last() == RM.LINES.REMAINS_NOTHING and bot:getItemCount(RM.ITEM.MUSHROOM) == 1, "step 5 carrying it: nothing more")
		bot:removeItem(RM.ITEM.MUSHROOM, 1)
		use(RM.POS.remains, RM.ITEM.REMAINS)
		t.check(bot:getItemCount(RM.ITEM.MUSHROOM) == 1 and RM.step(bot) == S.MUSHROOM, "step 5 without it: another one, still step 5")
		bot:removeItem(RM.ITEM.MUSHROOM, 1)
		RM.setStep(bot, S.BENJAMIN)
		use(RM.POS.remains, RM.ITEM.REMAINS)
		t.check(bot:getItemCount(RM.ITEM.MUSHROOM) == 1 and RM.step(bot) == S.BENJAMIN, "step 6 without it: another one, still step 6")
		bot:removeItem(RM.ITEM.MUSHROOM, 1)
		RM.setStep(bot, S.DONE)
		use(RM.POS.remains, RM.ITEM.REMAINS)
		t.check(last() == RM.LINES.REMAINS_NOTHING and bot:getItemCount(RM.ITEM.MUSHROOM) == 0, "step 7: nothing")

		-- the piles of bones
		local cases = {
			{ base = 4, pile = 1, name = "knight", items = { { 3084, 1 } }, text = "You have found a protection amulet." },
			{ base = 9, pile = 1, name = "monk", items = { { 3050, 1 } }, text = "You have found a power ring." },
			{ base = 3, pile = 2, name = "paladin", items = { { 3448, 25 }, { 3449, 25 } }, text = "You have found 25 poison arrows and 25 burst arrows." },
			{ base = 1, pile = 3, name = "sorcerer", items = { { 3188, 10 }, { 3164, 10 }, { 3172, 10 } }, text = "You have found 10 fire field runes, 10 energy field runes and 10 poison field runes." },
			{ base = 2, pile = 4, name = "druid", items = { { 3152, 10 }, { 3153, 10 }, { 3148, 10 } }, text = "You have found 10 intense healing runes, 10 cure poison runes and 10 destroy field runes." },
		}
		for _, case in ipairs(cases) do
			local back = RMT.fake(bot, "getVocation", case.base)
			undo[#undo + 1] = back
			local pile = RM.BONES[case.pile]
			local had = {}
			for _, entry in ipairs(case.items) do
				had[entry[1]] = bot:getItemCount(entry[1])
			end
			local function gained(id)
				return bot:getItemCount(id) - had[id]
			end
			bot:setStorageValue(RM.STORAGE.Reward, -1)
			RM.setStep(bot, S.CAUSE)
			use(pile.pos, RM.ITEM.BONES)
			t.check(last() == EMPTY and gained(case.items[1][1]) == 0, case.name .. ", step 3: " .. last())
			-- another vocation's pile
			local other = RM.BONES[case.pile % 4 + 1]
			RM.setStep(bot, S.TROLLWUT)
			use(other.pos, RM.ITEM.BONES)
			t.check(last() == EMPTY and bot:getStorageValue(RM.STORAGE.Reward) ~= 1, case.name .. ", another vocation's pile: empty")
			-- no capacity
			local noCap = RMT.fake(bot, "getFreeCapacity", 0)
			use(pile.pos, RM.ITEM.BONES)
			noCap()
			t.check(last():find("it is too heavy for you to carry.", 1, true) ~= nil and gained(case.items[1][1]) == 0 and bot:getStorageValue(RM.STORAGE.Reward) ~= 1, case.name .. ", no capacity: " .. last())
			-- the reward
			use(pile.pos, RM.ITEM.BONES)
			local good, got = last() == case.text and bot:getStorageValue(RM.STORAGE.Reward) == 1, {}
			for _, entry in ipairs(case.items) do
				local count = gained(entry[1])
				got[#got + 1] = string.format("%dx %d", count, entry[1])
				good = good and count == entry[2]
				local item = had[entry[1]] == 0 and bot:getItemById(entry[1], true)
				if item and ItemType(entry[1]):isStackable() then
					good = good and item:getCount() == entry[2] -- one stack
					got[#got] = got[#got] .. " (one stack)"
				elseif item and ItemType(entry[1]):getCharges() > 0 then
					good = good and item:getCharges() == ItemType(entry[1]):getCharges()
					got[#got] = got[#got] .. string.format(" (%d charges)", item:getCharges())
				end
			end
			t.check(good, case.name .. ": " .. last() .. " " .. table.concat(got, ", "))
			t.check(RM.questLog(bot):find(RM.LOG.EQUIPMENT_TAKEN, 1, true) ~= nil, case.name .. ": the Quest Log says the equipment was taken")
			use(pile.pos, RM.ITEM.BONES)
			t.check(last() == EMPTY, case.name .. ", again: empty")
			for _, entry in ipairs(case.items) do
				if gained(entry[1]) > 0 then
					bot:removeItem(entry[1], gained(entry[1]))
				end
			end
			back()
			undo[#undo] = nil
		end

		-- the brass-shod chests
		for _, chest in ipairs({ { pos = RM.POS.chestUpper, id = RM.ITEM.CHEST_UPPER, key = RM.STORAGE.ChestUpper, name = "the upper chest" }, { pos = RM.POS.chestLower, id = RM.ITEM.CHEST_LOWER, key = RM.STORAGE.ChestLower, name = "the lower chest" } }) do
			local before = bot:getItemCount(RM.ITEM.HEALTH_POTION)
			use(chest.pos, chest.id)
			local stamp = bot:getStorageValue(chest.key)
			t.check(bot:getItemCount(RM.ITEM.HEALTH_POTION) == before + 2 and last() == "You have found 2 health potions." and math.abs(stamp - os.time()) <= 1, chest.name .. ": " .. last())
			use(chest.pos, chest.id)
			t.check(bot:getItemCount(RM.ITEM.HEALTH_POTION) == before + 2 and last() == RM.LINES.CHEST_EMPTY, chest.name .. ", again: " .. last())
			bot:setStorageValue(chest.key, os.time() - RM.CHEST_REST - 1)
			use(chest.pos, chest.id)
			t.check(bot:getItemCount(RM.ITEM.HEALTH_POTION) == before + 4, chest.name .. ", 24 hours later: potions again")
			bot:removeItem(RM.ITEM.HEALTH_POTION, 4)
		end
	end)
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end
	for i = #undo, 1, -1 do
		undo[i]()
	end
	messages.stop()
	local fixed = RMT.restore(bot, rec)
	t.check(RM.step(bot) == 0, "the bot is put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
	t.done()
end
