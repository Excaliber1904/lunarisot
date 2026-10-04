-- Goblin Merchant, the sign, the trunkhammer and the rat urine on real map items (deploy/quests/goblin-merchant.md,
-- gm2), called through their captured handlers (no walking: the handlers read only the item and the target).
-- Signs: refused without the task; three real cracked stones carry a sign (decaying back), one sign used up each, the
-- count, the third finishes the task; a stone that already carries a sign and a finished task refuse. Trunkhammer: three
-- real junk trunks smashed (decaying back), the third takes the hammer and finishes the task; a smashed trunk refuses.
-- Rat urine: refused without the task and on water outside the pond; on the pond: the message, the bottle used up,
-- the task done. Every changed square turned back, the bot put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 gm2_tools).
local GM = GoblinMerchant
local GMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/gm_lib.lua")
local T = GM.T
local S = GM.STORAGE

local STONES = { Position(33055, 32091, 7), Position(33026, 32091, 7), Position(33032, 32083, 7) }
local TRUNKS = { Position(33075, 32074, 8), Position(33018, 32095, 11), Position(33020, 32076, 11) }
local POND = Position(33141, 32094, 10)
local OUTSIDE = Position(33146, 32094, 10) -- next to the pond's box: a position the bottle must refuse

local function decaying(item)
	return item ~= nil and (item:getAttribute(ITEM_ATTRIBUTE_DECAYSTATE) or 0) > 0
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local rec = GMT.record(bot)
	GMT.reset(bot)
	local messages = GMT.captureMessages(bot)
	local byId = GMT.handlers(t, GMT.ITEMS_SCRIPT)
	local sign, hammer, urine = byId[GM.ITEM.SIGN], byId[GM.ITEM.HAMMER], byId[GM.ITEM.URINE]

	local ok, err = pcall(function()
		t.check(sign and hammer and urine, "the three handlers are registered")

		-- the signs
		bot:addItem(GM.ITEM.SIGN, 3)
		local function useSign(pos)
			local stone = GMT.itemAt(pos, GM.ITEM.STONE) or GMT.itemAt(pos, GM.ITEM.SIGN_PLACED)
			return sign.onUse(bot, bot:getItemById(GM.ITEM.SIGN, true), bot:getPosition(), stone, pos, false)
		end
		for _, pos in ipairs(STONES) do
			t.check(GMT.itemAt(pos, GM.ITEM.STONE) ~= nil, "a cracked stone at " .. pos:toString())
		end
		t.check(useSign(STONES[1]) == false and GMT.itemAt(STONES[1], GM.ITEM.STONE) ~= nil, "a sign without the task: refused")
		bot:setStorageValue(S.Advertising, 1)
		bot:setStorageValue(S.AdvertisingSigns, 0)
		local signs = bot:getItemCount(GM.ITEM.SIGN)
		t.check(useSign(STONES[1]) == true, "the first sign placed")
		GMT.remember(STONES[1], GM.ITEM.SIGN_PLACED, GM.ITEM.STONE)
		local placed = GMT.itemAt(STONES[1], GM.ITEM.SIGN_PLACED)
		t.check(placed ~= nil and decaying(placed) and bot:getItemCount(GM.ITEM.SIGN) == signs - 1 and bot:getStorageValue(S.AdvertisingSigns) == 1, "the stone carries the sign (decaying back), one sign used, 1 of 3")
		t.check(useSign(STONES[1]) == false and bot:getStorageValue(S.AdvertisingSigns) == 1, "the same stone again: refused")
		t.check(useSign(STONES[2]) == true, "the second sign placed")
		GMT.remember(STONES[2], GM.ITEM.SIGN_PLACED, GM.ITEM.STONE)
		t.check(bot:getStorageValue(S.Advertising) == 1, "two of three: still running")
		t.check(useSign(STONES[3]) == true, "the third sign placed")
		GMT.remember(STONES[3], GM.ITEM.SIGN_PLACED, GM.ITEM.STONE)
		t.check(bot:getStorageValue(S.Advertising) == 2 and bot:getStorageValue(S.AdvertisingSigns) == 3 and bot:getItemCount(GM.ITEM.SIGN) == signs - 3, "the third finishes the task (state 2, 3 of 3, three signs used)")
		t.check(GMT.restoreMap() == 3, "the three stones turned back")
		bot:addItem(GM.ITEM.SIGN, 1)
		t.check(useSign(STONES[1]) == false and GMT.itemAt(STONES[1], GM.ITEM.STONE) ~= nil, "a finished task: refused on a free stone")

		-- the trunkhammer
		for _, pos in ipairs(TRUNKS) do
			t.check(GMT.itemAt(pos, GM.ITEM.TRUNK) ~= nil, "a junk trunk at " .. pos:toString())
		end
		bot:addItem(GM.ITEM.HAMMER, 1)
		local function smash(pos)
			local trunk = GMT.itemAt(pos, GM.ITEM.TRUNK) or GMT.itemAt(pos, GM.ITEM.TRUNK_SMASHED)
			return hammer.onUse(bot, bot:getItemById(GM.ITEM.HAMMER, true), bot:getPosition(), trunk, pos, false)
		end
		t.check(smash(TRUNKS[1]) == false, "the hammer without the task: refused")
		bot:setStorageValue(S.Destroy, 1)
		bot:setStorageValue(S.DestroyTrunks, 0)
		t.check(smash(TRUNKS[1]) == true, "the first trunk smashed")
		GMT.remember(TRUNKS[1], GM.ITEM.TRUNK_SMASHED, GM.ITEM.TRUNK)
		t.check(decaying(GMT.itemAt(TRUNKS[1], GM.ITEM.TRUNK_SMASHED)) and bot:getStorageValue(S.DestroyTrunks) == 1, "a smashed trunk (decaying back), 1 of 3")
		t.check(smash(TRUNKS[1]) == false, "a smashed trunk: refused")
		t.check(smash(TRUNKS[2]) == true, "the second trunk smashed")
		GMT.remember(TRUNKS[2], GM.ITEM.TRUNK_SMASHED, GM.ITEM.TRUNK)
		t.check(bot:getItemCount(GM.ITEM.HAMMER) == rec.items[GM.ITEM.HAMMER] + 1, "the hammer still there after two")
		t.check(smash(TRUNKS[3]) == true, "the third trunk smashed")
		GMT.remember(TRUNKS[3], GM.ITEM.TRUNK_SMASHED, GM.ITEM.TRUNK)
		t.check(bot:getStorageValue(S.Destroy) == 2 and bot:getItemCount(GM.ITEM.HAMMER) == rec.items[GM.ITEM.HAMMER], "the third takes the hammer and finishes the task")
		t.check(GMT.restoreMap() == 3, "the three trunks turned back")

		-- the rat urine
		local water = Tile(POND) and Tile(POND):getGround()
		t.check(water ~= nil and water:getId() == GM.ITEM.WATER, "water at the pond's centre " .. POND:toString())
		bot:addItem(GM.ITEM.URINE, 1)
		local function pour(pos)
			return urine.onUse(bot, bot:getItemById(GM.ITEM.URINE, true), bot:getPosition(), water, pos, false)
		end
		t.check(pour(POND) == false, "the bottle without the task: refused")
		bot:setStorageValue(S.Busy, 1)
		t.check(pour(OUTSIDE) == false and bot:getStorageValue(S.Busy) == 1, "water outside the pond: refused")
		messages.clear()
		t.check(pour(POND) == true, "the bottle on the pond")
		t.check(messages.messages[#messages.messages] == T["TW:pond"] and bot:getStorageValue(S.Busy) == 2 and bot:getItemCount(GM.ITEM.URINE) == rec.items[GM.ITEM.URINE], "the message, the bottle used up, the task done")
	end)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))

	messages.stop()
	GMT.restoreMap()
	local fixed = GMT.restore(bot, rec)
	t.check(GMT.statsKept(bot, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
	t.done()
end
