-- Goblin Merchant, the perfume gatherer (deploy/quests/goblin-merchant.md, gm3), through its captured handler: a dead
-- slug in its first 10 s gives our "not ready" line, the slimy dead slug the first part; the real black swamp gas the
-- second; a living rotworm (made next to the bot) "Darn! It didn't fart!" with the chance forced to fail and the third
-- part forced to succeed; a mouldy cheese in the backpack (used up) the final part. Wrong orders are refused. All of it
-- once without the task (it works; the state stays) and once with it (the full gatherer finishes the task). Corpses
-- and the rotworm removed, the bot put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 gm3_perfume).
local GM = GoblinMerchant
local GMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/gm_lib.lua")
local T = GM.T
local S = GM.STORAGE
local I = GM.ITEM

local GAS = Position(33092, 32061, 7)

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local rec = GMT.record(bot)
	GMT.reset(bot)
	local messages = GMT.captureMessages(bot)
	local byId = GMT.handlers(t, GMT.ITEMS_SCRIPT)
	local gatherer = byId[I.GATHERER]
	local made = {} -- the squares where corpses were made (removed at the end, whichever stage they reached)
	local SLUGS = { I.SLUG_FRESH, I.SLUG, 12534, 12535 }
	local rotworms = {} -- creature ids, removed at the end whatever happened

	local function last()
		return messages.messages[#messages.messages] or "(none)"
	end

	local function use(id, target, pos)
		local item = bot:getItemById(id, true)
		messages.clear()
		return gatherer.onUse(bot, item, bot:getPosition(), target, pos or (target and target.getPosition and target:getPosition()) or bot:getPosition(), false)
	end

	local function onFloor(id)
		local pos = GMT.freeSquare(GMT.SPOT, 3)
		local item = pos and Game.createItem(id, 1, pos)
		if item then
			made[#made + 1] = pos
		end
		return item, pos
	end

	local function pass(label)
		bot:addItem(I.GATHERER, 1)
		local gas = GMT.itemAt(GAS, I.GAS)
		t.check(gas ~= nil, label .. "the black swamp gas at " .. GAS:toString())
		t.check(use(I.GATHERER, gas, GAS) == false, label .. "the empty gatherer on the gas: refused")
		local fresh = onFloor(I.SLUG_FRESH)
		t.check(use(I.GATHERER, fresh) == true and last() == GM.OURS.slimeNotReady and bot:getItemCount(I.GATHERER) > 0, label .. "a slug dead for less than 10 s: not ready, the gatherer unchanged")
		local slug = onFloor(I.SLUG)
		t.check(use(I.GATHERER, slug) == true and last() == T["TW:perfume1"] and bot:getItemCount(I.GATHERER_1) == 1, label .. "the slimy dead slug: the first part")
		bot:addItem(I.CHEESE, 1)
		t.check(use(I.GATHERER_1, bot:getItemById(I.CHEESE, true)) == false, label .. "the cheese too early: refused")
		t.check(use(I.GATHERER_1, gas, GAS) == true and last() == T["TW:perfume2"] and bot:getItemCount(I.GATHERER_2) == 1, label .. "the gas: the second part")
		local pos = GMT.freeSquare(GMT.SPOT, 3)
		local rotworm = pos and Game.createMonster("Rotworm", pos, false, true)
		t.check(rotworm ~= nil, label .. "a rotworm next to the bot")
		if rotworm then
			rotworms[#rotworms + 1] = rotworm:getId()
			local failed = GMT.forceRandom(100, function()
				return use(I.GATHERER_2, rotworm)
			end)
			t.check(failed == true and last() == T["TW:noFart"] and bot:getItemCount(I.GATHERER_2) == 1, label .. "no luck: \"Darn! It didn't fart!\", the gatherer unchanged")
			local caught = GMT.forceRandom(1, function()
				return use(I.GATHERER_2, rotworm)
			end)
			t.check(caught == true and last() == T["TW:perfume3"] and bot:getItemCount(I.GATHERER_3) == 1 and Monster(rotworm:getId()) ~= nil, label .. "a fart: the third part (the rotworm stays)")
			rotworm:remove()
		end
		local cheese = bot:getItemCount(I.CHEESE)
		local full = bot:getItemCount(I.GATHERER_FULL)
		t.check(use(I.GATHERER_3, bot:getItemById(I.CHEESE, true)) == true and last() == GM.OURS.perfume4 and bot:getItemCount(I.GATHERER_FULL) == full + 1 and bot:getItemCount(I.CHEESE) == cheese - 1, label .. "the mouldy cheese (one used up): the gatherer is full")
	end

	local ok, err = pcall(function()
		t.check(gatherer ~= nil and byId[I.GATHERER_3] == gatherer, "one handler for the four gatherers")
		pass("without the task: ")
		t.check(bot:getStorageValue(S.Perfume) == -1, "without the task: the state stays")
		bot:setStorageValue(S.Perfume, 1)
		bot:setStorageValue(S.Questline, 1)
		pass("with the task: ")
		t.check(bot:getStorageValue(S.Perfume) == 2, "with the task: the full gatherer finishes it (state 2)")
	end)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))

	for _, id in ipairs(rotworms) do
		if Monster(id) then
			Monster(id):remove()
		end
	end
	for _, pos in ipairs(made) do
		for _, id in ipairs(SLUGS) do
			local corpse = GMT.itemAt(pos, id)
			if corpse then
				corpse:remove()
			end
		end
	end
	messages.stop()
	local fixed = GMT.restore(bot, rec)
	t.check(GMT.statsKept(bot, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
	t.done()
end
