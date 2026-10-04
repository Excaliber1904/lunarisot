-- Child of Destiny, the Oracle (deploy/quests/isle-of-destiny.md, iod1): level 7 and 10 refused (level faked for the
-- greeting only), a vocation refused, "no" to either question ends the talk, "yes" twice: the Isle's temple, town 4,
-- Questline 1, the Quest Log's first mission; the player keeps everything. The bot is then put back (vocation, town,
-- place, storages). Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 iod1_oracle).
local COD = ChildOfDestiny
local IODT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/iod_lib.lua")
local T = COD.T

local rec, undoLevel, undoVocation

local function named(text, bot)
	return (text:gsub("|PLAYERNAME|", bot:getName()))
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "The Oracle", lines = {
		-- level 7
		{ "hi", function(answers, bot)
			local ok = #answers == 1 and answers[1] == T["Oracle:2"]
			undoLevel()
			undoLevel = IODT.fake(bot, "getLevel", 10)
			return ok, table.concat(answers, " | ") .. " (level 7; now level 10)"
		end },
		{ "yes", function(answers, bot)
			return #answers == 0, "the talk ended: no answer (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "hi", function(answers, bot)
			local ok = #answers == 1 and answers[1] == named(T["Oracle:4"], bot)
			undoLevel()
			undoLevel = IODT.fake(bot, "getLevel", 8)
			undoVocation()
			undoVocation = nil
			return ok, table.concat(answers, " | ") .. " (level 10; now level 8 with the knight vocation)"
		end, channel = "say" },
		{ "hi", function(answers, bot)
			local ok = #answers == 1 and answers[1] == "YOU ALREADY HAVE A VOCATION!"
			undoVocation = IODT.noVocation(bot)
			return ok, table.concat(answers, " | ") .. " (a vocation; now none)"
		end, channel = "say" },
		{ "hi", function(answers, bot)
			return #answers == 1 and answers[1] == named(T["Oracle:6"], bot), table.concat(answers, " | ")
		end, channel = "say" },
		{ "no", function(answers, bot)
			return #answers == 1 and answers[1] == T["Oracle:10"], table.concat(answers, " | ") .. " (the talk ends)"
		end },
		{ "yes", function(answers, bot)
			return #answers == 0, "no answer after the talk ended (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "hi", function(answers, bot)
			return #answers == 1 and answers[1] == named(T["Oracle:6"], bot), table.concat(answers, " | ")
		end, channel = "say" },
		{ "yes", T["Oracle:8"] },
		{ "maybe", function(answers, bot)
			return #answers == 1 and answers[1] == T["Oracle:10"] and COD.step(bot) == 0, table.concat(answers, " | ") .. " (any other word to the second question ends the talk; no step)"
		end },
		{ "hi", function(answers, bot)
			return #answers == 1, table.concat(answers, " | ")
		end, channel = "say" },
		{ "yes", T["Oracle:8"] },
		{ "yes", function(answers, bot)
			-- undo the level fake now: COD.toIsle ran inside this answer at level 8 (nothing in it reads the level)
			undoLevel()
			undoLevel = nil
			local pos = bot:getPosition()
			local ok = #answers == 1 and answers[1] == T["Oracle:12"] and pos.x == COD.TEMPLE.x and pos.y == COD.TEMPLE.y and pos.z == COD.TEMPLE.z
				and bot:getTown():getId() == COD.TOWN and COD.step(bot) == COD.STEP.ISLE and COD.festivalLog(bot):find("Neill", 1, true) ~= nil
				and IODT.statsKept(bot, rec)
			return ok, table.concat(answers, " | ") .. " (the Isle's temple, town 4, step 1, the Quest Log names Neill, stats and items kept)"
		end },
		{ "bye", function(answers, bot)
			-- the bot is on the Isle now, out of the Oracle's range: no farewell; put everything back
			if undoVocation then
				undoVocation()
				undoVocation = nil
			end
			local fixed = IODT.restore(bot, rec)
			return bot:getVocation():getId() == rec.vocation and bot:getTown():getId() == rec.town, "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")"
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	rec = IODT.record(bot)
	IODT.reset(bot)
	undoLevel = IODT.fake(bot, "getLevel", 7)
	undoVocation = function() end -- the bot keeps its knight vocation until the vocation check
	return dialogue(t)
end
