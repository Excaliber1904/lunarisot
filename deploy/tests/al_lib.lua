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
-- (Rhargu's demand: NPCs moved beside the bot all hear its "hi" and words, so Rhargu may start her food demand while
-- the bot talks to a Skull next to her, al3n_npcs)
AL.KEYS = { AS.Questline, AS.Library, AS.Hills, AS.Seal, AS.Ring, AS.BetaInvite, AF.STORAGE.Questline, AF.SHORTCUT, Storage.Quest.U10_80.GrimvaleQuest.Started, AF.STORAGE.RhargusDemand }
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

-- the creatures a test may kill (their Bestiary counters, 61305000 + race id, are put back)
AL.RACE_NAMES = { "werehyaena", "werehyaena shaman", "wyrm" }

--- Fakes a Player method for the bot only (getLevel, ...); returns the undo. Undo it under pcall paths too.
function AL.fake(bot, name, value)
	local botId = bot:getId()
	local own, real = rawget(Player, name), Player[name]
	rawset(Player, name, function(self, ...)
		if self:getId() == botId then
			return value
		end
		return real(self, ...)
	end)
	return function()
		rawset(Player, name, own)
	end
end

--- Everything a quest test changes on the bot: its quest keys, experience and the Bestiary counters of the creatures
--- above. Sets An Ancient Feud done and the Almanac to "never started". Returns the record for AL.finish.
function AL.begin(bot)
	local r = { keys = AL.saveKeys(bot), exp = bot:getExperience(), races = {}, items = AL.questItems(bot), undo = {} }
	local types = Game.getMonsterTypes()
	for _, name in ipairs(AL.RACE_NAMES) do
		local race = types[name] and types[name]:raceId() or 0
		if race > 0 then
			r.races[race] = bot:getStorageValue(61305000 + race)
		end
	end
	bot:setStorageValue(AF.STORAGE.Questline, AF.STAGE.DONE)
	-- (An Ancient Feud done means Rhargu got her food: she does not start her demand again)
	bot:setStorageValue(AF.STORAGE.RhargusDemand, 2)
	AL.resetAlmanac(bot)
	return r
end

--- Puts the bot back as AL.begin recorded it; returns a short list of what it fixed.
function AL.finish(bot, r)
	local fixed = {}
	for i = #r.undo, 1, -1 do
		pcall(r.undo[i])
	end
	local removed = AL.removeQuestItems(bot)
	if removed > 0 then
		fixed[#fixed + 1] = removed .. " quest items"
	end
	AL.resetAlmanac(bot)
	AL.restoreKeys(bot, r.keys)
	local gained = bot:getExperience() - r.exp
	if gained > 0 then
		bot:removeExperience(gained, false)
		fixed[#fixed + 1] = "exp -" .. gained
	end
	for race, value in pairs(r.races) do
		if bot:getStorageValue(61305000 + race) ~= value then
			bot:setStorageValue(61305000 + race, value)
			fixed[#fixed + 1] = "kills of race " .. race
		end
	end
	AL.forgetTracker(bot)
	return table.concat(fixed, ", ")
end

return AL
