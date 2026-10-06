-- The Almanac of the Dark Orders, mission 6 (design 3.9, 4.4; test al6_heliodor of section 11): Heliodor in his closed
-- room of the lower sanctum (no monsters there). Almanac stage 6: none of his Almanac words, An Ancient Feud's "curse"
-- story as before; stage 7: "curse" and "antirra" (two of his five words) give his four-part answer and stage 8; stage
-- 8: "almanac" and "words" repeat where to speak, "curse" is An Ancient Feud's story again; stages 9-10: "go and end
-- it"; 11-12: "domizian". The Quest Log of mission 6 on stage 8. (The altar itself: al6b_altar.) Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 60 al6_heliodor).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local A = Almanac
local S = A.STAGE
local L = A.LINES.heliodor
local HELIODOR = Position(33135, 32326, 12)
-- An Ancient Feud's story (heliodor.lua; TibiaWiki), the first of its two parts
local STORY = "Alas, this is a very interesting story you are telling me!"

local record

local function stage(n)
	return { act = function(t, bot)
		A.setStage(bot, n)
	end, label = "stage " .. n, gap = 200 }
end

-- the answer is `text` (a table: its first part), and the stage is `want` afterwards
local function answer(text, want)
	local first = type(text) == "table" and text[1] or text
	return function(answers, bot)
		local got = table.concat(answers, " | ")
		return #answers == 1 and answers[1]:sub(1, #first) == first and A.stage(bot) == want, string.format("stage %d: %s", A.stage(bot), got:sub(1, 110))
	end
end

return function(t)
	QW.run(t, {
		npcs = { Heliodor = HELIODOR },
		setup = function(t, bot)
			record = AL.begin(bot)
			A.setStage(bot, S.ECHO)
		end,
		finish = function(t, bot)
			local fixed = AL.finish(bot, record)
			t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
		end,
		steps = {
			{ npc = "Heliodor", say = "hi", expect = "Greetings!" },
			-- stage 6: not yet
			{ npc = "Heliodor", say = "almanac", expect = false },
			{ npc = "Heliodor", say = "curse", expect = answer(STORY, S.ECHO) },
			-- stage 7: Domizian sent the player
			stage(S.HELIODOR),
			{ npc = "Heliodor", say = "curse", expect = function(answers, bot)
				local text = answers[1] or ""
				local all = true
				for _, part in ipairs(L.almanac) do
					all = all and text:find(part, 1, true) ~= nil
				end
				return #answers == 1 and all and A.stage(bot) == S.ALTAR, string.format("\"curse\" on stage 7: his four-part answer (all four parts: %s), stage %d", tostring(all), A.stage(bot))
			end },
			stage(S.HELIODOR),
			{ npc = "Heliodor", say = "antirra", expect = answer(L.almanac, S.ALTAR) },
			-- stage 8: where to speak
			{ npc = "Heliodor", say = "almanac", expect = answer(L.altar, S.ALTAR) },
			{ npc = "Heliodor", say = "words", expect = answer(L.altar, S.ALTAR) },
			{ npc = "Heliodor", say = "curse", expect = answer(STORY, S.ALTAR) },
			{ act = function(t, bot)
				local log = AL.questLog(bot)
				local m6 = log[6]
				t.check(m6 ~= nil and m6.description:sub(1, 41) == "Heliodor lets the pride's sun answer you." and m6.description:find("'The sun guides our hearts. The moon guards our dreams.'", 1, true) ~= nil,
					"the Quest Log on stage 8: \"Heliodor lets the pride's sun answer you.\" and the words to speak")
			end, label = "the Quest Log", gap = 200 },
			-- stages 9 and 10: go
			stage(S.BINDING),
			{ npc = "Heliodor", say = "mission", expect = answer(L.go, S.BINDING) },
			{ npc = "Heliodor", say = "domizian", expect = false },
			stage(S.DESTROYED),
			{ npc = "Heliodor", say = "quest", expect = answer(L.go, S.DESTROYED) },
			-- stages 11 and 12: word sent to Domizian
			stage(S.COPY),
			{ npc = "Heliodor", say = "domizian", expect = answer(L.domizian, S.COPY) },
			{ npc = "Heliodor", say = "almanac", expect = false },
			stage(S.DONE),
			{ npc = "Heliodor", say = "domizian", expect = answer(L.domizian, S.DONE) },
			{ npc = "Heliodor", say = "bye" },
		},
	})
end
