-- The Almanac of the Dark Orders tests (al*, deploy/quests/almanac-of-the-dark-orders.md section 11): shared helpers,
--   local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
-- Reuses An Ancient Feud's helpers (af_lib: one-tick visits, NPCs moved beside the bot, message capture, the tracker).
-- Bot Tester 1 never stays in a hunting area; every test records the bot's quest state first and puts it back.
local A = Almanac
local AF = AncientFeud
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local AL = { AFT = AFT }

local AS = Storage.LunarisOT.Almanac
-- the Almanac's keys and the An Ancient Feud keys a test may set (the start needs AF done)
AL.KEYS = { AS.Questline, AS.Library, AS.Hills, AS.Seal, AS.Ring, AS.BetaInvite, AF.STORAGE.Questline, AF.SHORTCUT, Storage.Quest.U10_80.GrimvaleQuest.Started }
AL.ITEM_AIDS = { 41120, 41121, 41122, 41123, 41124, 41125, 41126 }

--- The bot's quest storages now (to put back with AL.restoreKeys).
function AL.saveKeys(bot)
	local saved = {}
	for _, key in ipairs(AL.KEYS) do
		saved[key] = bot:getStorageValue(key)
	end
	return saved
end

function AL.restoreKeys(bot, saved)
	for key, value in pairs(saved) do
		if bot:getStorageValue(key) ~= value then
			bot:setStorageValue(key, value)
		end
	end
end

--- The Almanac's storages back to "never started" (An Ancient Feud's are left as they are).
function AL.resetAlmanac(bot)
	for _, key in ipairs({ AS.Questline, AS.Library, AS.Hills, AS.Seal, AS.Ring, AS.BetaInvite }) do
		bot:setStorageValue(key, -1)
	end
end

--- How many quest items (Almanac action ids) the bot carries, by action id.
function AL.questItems(bot)
	local counts = {}
	for _, aid in ipairs(AL.ITEM_AIDS) do
		counts[aid] = A.countCarried(bot, aid)
	end
	return counts
end

--- Removes every carried quest item the test gave (by action id, so the bot's own papers and books stay).
function AL.removeQuestItems(bot)
	local removed = 0
	for _, aid in ipairs(AL.ITEM_AIDS) do
		while true do
			local item = A.carried(bot, aid)
			if not item then
				break
			end
			item:remove()
			removed = removed + 1
		end
	end
	return removed
end

--- The Quest Log as the client gets it: { name, description } of every mission shown, by index.
function AL.questLog(bot)
	local questId = Game.getQuestIdByName("The Almanac of the Dark Orders")
	local out = {}
	if not questId then
		return out, nil
	end
	for index, _ in ipairs(Quests[questId].missions) do
		if bot:missionIsStarted(questId, index) then
			out[index] = { name = bot:getMissionName(questId, index), description = bot:getMissionDescription(questId, index) }
		end
	end
	return out, questId
end

--- Forgets the quest in the bot's (and GOD's) quest tracker: setting the stage auto-tracks it.
function AL.forgetTracker(player)
	return AFT.forgetTracker(player, "The Almanac of the Dark Orders")
end

--- Records the messages the server sends the bot (Player.sendTextMessage), as af_lib.
AL.captureMessages = AFT.captureMessages
AL.visit = AFT.visit
AL.handlers = AFT.handlers

return AL
