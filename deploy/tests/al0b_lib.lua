-- The Almanac of the Dark Orders, step 1 (design 10.1-10.3, 15.2): the storages, the Quest Log module 100 and every
-- mission's text at every stage, as the client gets them (name with "(completed)", description). Bot Tester 1's
-- quest state is put back at the end. Needs 1 bot (run.ps1 -Bots 1 -Seconds 40 al0b_lib).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local A = Almanac

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local saved = AL.saveKeys(bot)
	local ok, err = pcall(function()
		local AS = Storage.LunarisOT.Almanac
		t.check(A ~= nil and A.questLog ~= nil, "the lib is loaded (Almanac.questLog)")
		t.check(AS.Questline == 80000 and AS.Library == 80001 and AS.Hills == 80002 and AS.Seal == 80003 and AS.Ring == 80004 and AS.BetaInvite == 80005,
			"the storages are Storage.LunarisOT.Almanac 80000-80005")

		local questId = Game.getQuestIdByName("The Almanac of the Dark Orders")
		t.check(questId ~= nil, "the Quest Log has \"The Almanac of the Dark Orders\"")
		local quest = questId and Quests[questId]
		local names = { "Ashes and Ink", "Borrowed Eyes", "Where the Dead Keep Their Books", "Night Hunters", "The Hall of Phases", "Sun Guides, Moon Guards", "The Binding Night" }
		local good = quest ~= nil and #quest.missions == 7
		for i, name in ipairs(names) do
			local m = quest and quest.missions[i]
			good = good and m ~= nil and m.name == name and m.missionId == 63100 + i and m.storageId == AS.Questline
		end
		t.check(good, "seven missions in the design's order with ids 63101-63107 on the Questline storage")
		t.check(Game.questLogShowsCompleted(questId), "the quest is not one that Tibia never shows as completed")

		A.setSeal(bot, 0)
		bot:setStorageValue(AS.Seal, -1)
		bot:setStorageValue(AS.Library, -1)
		bot:setStorageValue(AS.Hills, -1)
		-- stage -> { mission index -> { completed?, text start } }; missions not listed must not show
		local expect = {
			[1] = { [1] = { false, "Domizian fears that the dead of Drefia" } },
			[2] = { [1] = { true, "You found a scorched page in the ashes" }, [2] = { false, "You found a scorched page in the ashes of the bone shrine.\n\nBring it to Suhayla" } },
			[3] = { [1] = { true }, [2] = { true, "Suhayla read the scorched page" }, [3] = { false, "Find Antirra Grayhound's treatise" }, [4] = { false, "Suhayla sees werehyaena shamans" } },
			[4] = { [1] = { true }, [2] = { true }, [3] = { true, "Both works were cut out" }, [4] = { true, "You took two torn pieces" }, [5] = { false, "Suhayla joined the pieces" } },
			[5] = { [1] = { true }, [2] = { true }, [3] = { true }, [4] = { true }, [5] = { false, "The seal of the inner hall is open." } },
			[6] = { [1] = { true }, [2] = { true }, [3] = { true }, [4] = { true }, [5] = { false, "Antirra Grayhound's almanac lies in the inner hall" } },
			[7] = { [1] = { true }, [2] = { true }, [3] = { true }, [4] = { true }, [5] = { true, "You saw the almanac of the Dark Orders" }, [6] = { false, "Only sunlight breaks a ward of moonlight." } },
			[8] = { [1] = { true }, [2] = { true }, [3] = { true }, [4] = { true }, [5] = { true }, [6] = { false, "Heliodor lets the pride's sun answer you." } },
			[9] = { [1] = { true }, [2] = { true }, [3] = { true }, [4] = { true }, [5] = { true }, [6] = { true, "The sun answered at the altar." }, [7] = { false, "Antirra Grayhound draws her strength" } },
			[10] = { [1] = { true }, [2] = { true }, [3] = { true }, [4] = { true }, [5] = { true }, [6] = { true }, [7] = { false, "Antirra Grayhound is destroyed, for tonight." } },
			[11] = { [1] = { true }, [2] = { true }, [3] = { true }, [4] = { true }, [5] = { true }, [6] = { true }, [7] = { false, "Suhayla burnt the binding rites" } },
			[12] = { [1] = { true }, [2] = { true }, [3] = { true }, [4] = { true }, [5] = { true }, [6] = { true }, [7] = { true, "The werehyaenas of Darama howl only at the moon again." } },
		}
		for stage = 1, 12 do
			A.setStage(bot, stage)
			local log = AL.questLog(bot)
			local fine, detail = true, {}
			for index = 1, 7 do
				local want, got = expect[stage][index], log[index]
				if not want then
					if got then
						fine = false
						detail[#detail + 1] = string.format("mission %d shown", index)
					end
				elseif not got then
					fine = false
					detail[#detail + 1] = string.format("mission %d missing", index)
				else
					local completedName = got.name == names[index] .. " (completed)"
					if completedName ~= want[1] then
						fine = false
						detail[#detail + 1] = string.format("mission %d named '%s'", index, got.name)
					end
					if want[2] and got.description:sub(1, #want[2]) ~= want[2] then
						fine = false
						detail[#detail + 1] = string.format("mission %d text '%s'", index, got.description:sub(1, 60))
					end
				end
			end
			t.check(fine, string.format("stage %d: the Quest Log shows the right missions and texts%s", stage, #detail > 0 and (" (" .. table.concat(detail, "; ") .. ")") or ""))
		end
		t.check(bot:questIsCompleted(questId), "stage 12: the quest is completed")

		-- the checklists of missions 3 and 4 (stage 3)
		A.setStage(bot, 3)
		local function m(i)
			local log = AL.questLog(bot)
			return log[i] and log[i].description or ""
		end
		t.check(m(3):find("Antaly's chart: not yet\nAntirra's treatise: not yet", 1, true) ~= nil and not m(3):find("Bring the slip", 1, true), "mission 3: nothing found yet")
		A.addBit(bot, "Library", 1)
		t.check(m(3):find("Antaly's chart: found\nAntirra's treatise: not yet", 1, true) ~= nil, "mission 3: the chart's scroll found")
		A.addBit(bot, "Library", 2)
		t.check(m(3):find("Antirra's treatise: found\n\nBring the slip to Suhayla, with what the shamans carry.", 1, true) ~= nil, "mission 3: both found, bring the slip")
		t.check(m(4):find("North hill: not yet\nSouth hill: not yet", 1, true) ~= nil, "mission 4: no piece yet")
		A.addBit(bot, "Hills", 2)
		t.check(m(4):find("North hill: not yet\nSouth hill: piece found", 1, true) ~= nil and not m(4):find("Bring both", 1, true), "mission 4: the south hill's piece")
		A.addBit(bot, "Hills", 1)
		t.check(m(4):find("South hill: piece found\n\nBring both pieces to Suhayla.", 1, true) ~= nil, "mission 4: both pieces, bring them")
		t.check(not A.addBit(bot, "Hills", 1) and A.value(bot, "Hills") == 3, "a bit already set is not added twice")

		-- mission 5 reads the place: inside the crypt (the vestibule, a protection zone) its text names Antaly's shade
		A.setStage(bot, 4)
		local inside = AL.visit(bot, A.POS.vestibule, bot:getPosition(), function(b)
			return m(5)
		end)
		t.check(inside:sub(1, 42) == "Antaly of Drefia's shade haunts the Hall o" and m(5):sub(1, 25) == "Suhayla joined the pieces", "mission 5 at stage 4: the crypt's text inside, the chart's text outside")
	end)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))
	AL.resetAlmanac(bot)
	AL.restoreKeys(bot, saved)
	AL.forgetTracker(bot)
	local god = t.player
	if god then
		AL.forgetTracker(god)
	end
	t.done()
end
