-- Child of Destiny, level 10 on the Isle (deploy/quests/isle-of-destiny.md, iod8): the advance event (captured script:
-- 9 -> 10 only), the first message at once, the second and third after the delays (shortened to 0.4 s and 0.8 s) only
-- while "in a dungeon" (ChildOfDestiny.inDungeon stood in for the bot: it never stands among the dungeons' monsters),
-- the move to the Isle's temple with the third; nothing more when the bot left the dungeon in time; nothing off the Isle;
-- once per character. The bot waits on the Isle's surface (no hostile creatures) and is put back. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 30 iod8_level_ten).
local COD = ChildOfDestiny
local IODT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/iod_lib.lua")
local T = COD.T

local SURFACE = Position(32093, 32027, 7) -- beside the Isle's temple

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local rec = IODT.record(bot)
	IODT.reset(bot)
	local botId = bot:getId()
	local messages = IODT.captureMessages(bot)
	local delays, realInDungeon = COD.LEVEL_TEN_DELAYS, COD.inDungeon
	local dungeon = false
	COD.LEVEL_TEN_DELAYS = { 400, 800 }
	COD.inDungeon = function(p)
		if p:getId() == botId then
			return dungeon
		end
		return realInDungeon(p)
	end
	local function count(text)
		local n = 0
		for _, m in ipairs(messages.messages) do
			if m == text then
				n = n + 1
			end
		end
		return n
	end
	local function finish(t)
		COD.LEVEL_TEN_DELAYS, COD.inDungeon = delays, realInDungeon
		messages.stop()
		local b = Player("Bot Tester 1")
		if b then
			local fixed = IODT.restore(b, rec)
			t.check(IODT.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done()
	end

	local events = t.capture("data-otservbr-global/scripts/quests/child_of_destiny/child_of_destiny_events.lua")
	local advance
	for _, e in ipairs(events) do
		if rawget(e, "onAdvance") then
			advance = e
		end
	end

	local steps = {
		function(b)
			-- off the Isle (the bot's home, Thais): nothing
			t.check(advance ~= nil, "the advance event is in the script")
			advance.onAdvance(b, SKILL_LEVEL, 9, 10)
			t.check(count(T["TW:level10a"]) == 0 and b:getStorageValue(COD.STORAGE.LevelTen) ~= 1, "level 10 off the Isle: nothing")
			b:teleportTo(SURFACE)
			advance.onAdvance(b, SKILL_LEVEL, 8, 9)
			advance.onAdvance(b, SKILL_MAGLEVEL, 9, 10)
			t.check(count(T["TW:level10a"]) == 0, "9 and a magic level 10: nothing")
			dungeon = false
			advance.onAdvance(b, SKILL_LEVEL, 9, 10)
			t.check(count(T["TW:level10a"]) == 1 and b:getStorageValue(COD.STORAGE.LevelTen) == 1, "level 10 on the Isle: the first message at once")
		end,
		function(b)
			-- the delays passed while the bot was not in a dungeon: nothing more
			t.check(count(T["TW:level10b"]) == 0 and count(T["TW:level10c"]) == 0, "out of the dungeons in time: no second or third message")
			advance.onAdvance(b, SKILL_LEVEL, 9, 10)
			t.check(count(T["TW:level10a"]) == 1, "once per character")
			-- in a dungeon this time
			b:setStorageValue(COD.STORAGE.LevelTen, -1)
			messages.clear()
			dungeon = true
			advance.onAdvance(b, SKILL_LEVEL, 9, 10)
		end,
		function(b)
			dungeon = false
			local pos = b:getPosition()
			t.check(count(T["TW:level10a"]) == 1 and count(T["TW:level10b"]) == 1 and count(T["TW:level10c"]) == 1 and pos.x == COD.TEMPLE.x and pos.y == COD.TEMPLE.y and pos.z == COD.TEMPLE.z, "in a dungeon: the second and third messages, then the Isle's temple")
		end,
	}
	local function run(i)
		return function(t)
			local b = Player("Bot Tester 1")
			if not b then
				t.check(false, "Bot Tester 1 stayed online")
				return finish(t)
			end
			if i > #steps then
				return finish(t)
			end
			local ok, err = pcall(steps[i], b)
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
				return finish(t)
			end
			t.after(1500, run(i + 1))
		end
	end
	t.after(500, run(1))
end
