local function sendBoostMessage(player, category, isIncreased)
	return player:sendTextMessage(MESSAGE_BOOSTED_CREATURE, string.format("Event! %s is %screased. Happy Hunting!", category, isIncreased and "in" or "de"))
end

local playerLoginGlobal = CreatureEvent("PlayerLoginGlobal")

-- LunarisOT (the second quality backlog chat, 2026-10-15; finding (7), lesson L70): a Lua error in any login event
-- refuses the login (CreatureEvents::playerLogin), so the parts below that call our systems (the welcome, the events
-- calendar, free premium, VIP, Founder packs, the Store inbox, the experience display, the daily reward, loyalty) look
-- them up when the login runs and call them under pcall; each distinct failure is logged once a start or reload (at
-- most 20, then one line that more are not logged), with what was left undone. Canary's own helpers of
-- data/libs/functions (loaded before any script) are called as before.
local loggedErrors, loggedCount = {}, 0

local function logLoginError(player, undone, err)
	local text = undone .. ": " .. tostring(err)
	if loggedErrors[text] or loggedCount > 20 then
		return
	end
	loggedErrors[text] = true
	loggedCount = loggedCount + 1
	if loggedCount > 20 then
		logger.error("[PlayerLoginGlobal] more errors of this login event are not logged until the next start or reload")
	else
		logger.error("[PlayerLoginGlobal] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(err))
	end
end

-- calls fn(...) under pcall; a missing fn (its library not loaded) fails too. Returns ok and fn's first result
local function guardedCall(player, undone, fn, ...)
	local ok, result = false, "its library is not loaded"
	if type(fn) == "function" then
		ok, result = pcall(fn, ...)
	end
	if not ok then
		logLoginError(player, undone, result)
	end
	return ok, result
end

function playerLoginGlobal.onLogin(player)
	-- Welcome
	local loginStr
	if player:getLastLoginSaved() == 0 then
		loginStr = "Please choose your outfit."
		-- TibiaOT: a player's first login opens our welcome first and Customise Character when it is closed
		-- (tibiaot_welcome.lua); a staff character, which gets no welcome, gets the outfit window here, as before (and
		-- so does everyone when the welcome's script is not loaded, or an older one is, or its question fails)
		local takesOutfitWindow = TibiaOTWelcome and TibiaOTWelcome.takesOutfitWindow
		local asked, welcomeTakesIt = false, false
		if type(takesOutfitWindow) == "function" then
			asked, welcomeTakesIt = guardedCall(player, "the welcome's outfit question failed (the outfit window opens at once)", takesOutfitWindow, player)
		end
		if not (asked and welcomeTakesIt) then
			player:sendOutfitWindow()
		end
		local startStreakLevel = configManager.getNumber(configKeys.START_STREAK_LEVEL)
		if startStreakLevel > 0 then
			player:setStreakLevel(startStreakLevel)
		end

		db.query("UPDATE `players` SET `istutorial` = 0 WHERE `id` = " .. player:getGuid())
	else
		loginStr = string.format("Your last visit in %s: %s.", SERVER_NAME, os.date("%d %b %Y %X", player:getLastLoginSaved()))
	end
	player:sendTextMessage(MESSAGE_LOGIN, loginStr)

	-- Promotion
	local vocation = player:getVocation()
	local promotion = vocation:getPromotion()
	if player:isPremium() then
		local hasPromotion = player:kv():get("promoted")
		if not player:isPromoted() and hasPromotion then
			player:setVocation(promotion)
		end
	elseif player:isPromoted() then
		player:setVocation(vocation:getDemotion())
	end

	-- Boosted
	player:sendTextMessage(MESSAGE_BOOSTED_CREATURE, string.format("Today's boosted creature: %s.", Game.getBoostedCreature()))
	player:sendTextMessage(MESSAGE_BOOSTED_CREATURE, string.format("Today's boosted boss: %s.", Game.getBoostedBoss()))

	-- Rewards
	local rewards = #player:getRewardList()
	if rewards > 0 then
		player:sendTextMessage(MESSAGE_LOGIN, string.format("You have %d reward%s in your reward chest.", rewards, rewards > 1 and "s" or ""))
	end

	-- TibiaOT: one line per event on now, from the calendar (name, what it does, until when; talkactions/player/events.lua).
	-- Canary's generic "Event! Exp Rate is increased" lines stay only as a fallback when the calendar cannot be read.
	local eventLinesRead, eventLines = guardedCall(player, "the events calendar's lines were not sent (Canary's own lines instead)", TibiaOTEventsLoginLines)
	if not eventLinesRead or type(eventLines) ~= "table" then
		eventLines = {}
	end
	for _, line in ipairs(eventLines) do
		player:sendTextMessage(MESSAGE_BOOSTED_CREATURE, line)
	end

	if #eventLines == 0 then
		if SCHEDULE_EXP_RATE ~= 100 then
			sendBoostMessage(player, "Exp Rate", SCHEDULE_EXP_RATE > 100)
		end
		if SCHEDULE_SPAWN_RATE ~= 100 then
			sendBoostMessage(player, "Spawn Rate", SCHEDULE_SPAWN_RATE > 100)
		end
		if SCHEDULE_LOOT_RATE ~= 100 then
			sendBoostMessage(player, "Loot Rate", SCHEDULE_LOOT_RATE > 100)
		end
		if SCHEDULE_BOSS_LOOT_RATE ~= 100 then
			sendBoostMessage(player, "Boss Loot Rate", SCHEDULE_BOSS_LOOT_RATE > 100)
		end
		if SCHEDULE_SKILL_RATE ~= 100 then
			sendBoostMessage(player, "Skill Rate", SCHEDULE_SKILL_RATE > 100)
		end
	end

	-- Send Recruiter Outfit
	-- (the quality backlog chat, 2026-10-15; the quality review's (6): the account by the player's own id, not by a name
	-- lookup, and the result freed: every login leaked one)
	local resultId = db.storeQuery("SELECT `recruiter` FROM `accounts` WHERE `id` = " .. player:getAccountId())
	if resultId then
		local recruiterStatus = Result.getNumber(resultId, "recruiter")
		Result.free(resultId)
		local sex = player:getSex()
		local outfitId = (sex == 1) and 746 or 745
		for outfitAddOn = 0, 2 do
			if recruiterStatus >= outfitAddOn * 3 + 1 then
				if not player:hasOutfit(outfitId, outfitAddOn) then
					if outfitAddOn == 0 then
						player:addOutfit(outfitId)
					else
						player:addOutfitAddon(outfitId, outfitAddOn)
					end
				end
			end
		end
	end

	-- TibiaOT: a year of free premium on the account (so the client shows it) and LunarisOT VIP, which is kept apart
	-- from premium (data/libs/systems/vip.lua). Before the exp display, which includes the VIP bonus.
	guardedCall(player, "the free premium was not topped up", player.keepFreePremium, player)
	guardedCall(player, "the VIP status was not checked (the minute's VIP sync does it)", player.checkVipOnLogin, player)
	-- TibiaOT: Founder packs bought on the website (data/libs/systems/founder.lua)
	guardedCall(player, "the Founder packs were not checked (what was not delivered comes at the next login)", player.checkFounderOnLogin, player)
	-- TibiaOT: the Store inbox weighs nothing (data/libs/functions/player.lua)
	guardedCall(player, "the Store inbox's capacity was not set", player.syncStoreInboxCapacity, player)

	-- Send Client Exp Display (TibiaOT: shared with the level-up update, rounded; stages may be decimals)
	local xpShown, vipBonusExp = guardedCall(player, "the experience rate was not sent to the client", player.updateBaseXpGain, player)
	if xpShown and (tonumber(vipBonusExp) or 0) > 0 then
		player:sendTextMessage(MESSAGE_BOOSTED_CREATURE, string.format("Your base experience rate includes the VIP bonus of %d%%.", vipBonusExp))
	end

	player:setStaminaXpBoost(player:getFinalBonusStamina() * 100)
	player:getFinalLowLevelBonus()

	-- Set Ghost Mode
	if player:getGroup():getId() >= GROUP_TYPE_GAMEMASTER then
		player:setGhostMode(true)
	end

	-- Resets
	if _G.OnExerciseTraining[player:getId()] then
		stopEvent(_G.OnExerciseTraining[player:getId()].event)
		_G.OnExerciseTraining[player:getId()] = nil
		player:setTraining(false)
	end

	local playerId = player:getId()
	if player.beginQuestTrackerInitialSync then
		player:beginQuestTrackerInitialSync()
	end
	-- LunarisOT (cloud T2-08): under pcall as the calls above: the tracked missions' texts come from our Quest Log
	-- catalog (its description functions, Moon Hunts' among them), and an error there refused every login of a
	-- character tracking that mission (the tracker is kept in its keys). The delayed load below tries again.
	if player.loadTrackedMissions then
		guardedCall(player, "the tracked quest missions were not loaded (the load half a second later tries again)", player.loadTrackedMissions, player, false)
	end

	_G.NextUseStaminaTime[playerId] = 1
	_G.NextUseXpStamina[playerId] = 1
	_G.NextUseConcoctionTime[playerId] = 1
	-- (LunarisOT: the daily reward's jokers and expiries are ours, D98; under pcall, see above)
	guardedCall(player, "the daily reward was not set up (its jokers, icon and bonuses)", DailyReward and DailyReward.init, playerId)
	-- LunarisOT (cloud T2-01): a character that never claimed a daily reward has no streak key, and Canary keeps no
	-- "missing" in memory: the engine's food regeneration (ConditionRegeneration::executeCondition, every second) and the
	-- Resting Area bonuses read it, each read a query on the game thread. Every reader takes a missing streak as 0.
	local dailyRewardKV = player:kv():scoped("daily-reward")
	if dailyRewardKV:get("streak") == nil then
		dailyRewardKV:set("streak", 0)
	end

	local stats = player:inBossFight()
	if stats then
		stats.playerId = player:getId()
	end

	-- Remove Boss Time
	local lastSaveRead, lastSave = guardedCall(player, "the boss cooldowns' reset was not checked", GetDailyRewardLastServerSave)
	if lastSaveRead and (tonumber(lastSave) or 0) >= player:getLastLoginSaved() then
		player:setRemoveBossTime(1)
	end

	-- Change support outfit to a normal outfit to open customize character without crashes
	local playerOutfit = player:getOutfit()
	if table.contains({ 75, 266, 302 }, playerOutfit.lookType) and not player:getGroup():getAccess() then
		playerOutfit.lookType = player:getSex() == PLAYERSEX_FEMALE and 136 or 128
		playerOutfit.lookAddons = 0
		player:setOutfit(playerOutfit)
	end

	guardedCall(player, "the loyalty title and bonus were not set", player.initializeLoyaltySystem, player)
	player:registerEvent("PlayerDeath")
	player:registerEvent("DropLoot")
	player:registerEvent("BossParticipation")
	player:registerEvent("UpdatePlayerOnAdvancedLevel")

	-- (LunarisOT: the tracker's delays as data/libs/functions/quests.lua sets them, or its defaults when it did not load)
	local trackerConfig = QuestTrackerServerConfig or {}

	-- Load the server-side quest tracker after the client has finished entering the game.
	-- The tracker is persisted in player KV and no longer depends only on client cache.
	addEvent(function(playerId)
		local loginPlayer = Player(playerId)
		if not loginPlayer then
			return
		end

		if loginPlayer.loadTrackedMissions then
			loginPlayer:loadTrackedMissions()
		end

		if loginPlayer.updateQuestTrackerKnownQuests then
			loginPlayer:updateQuestTrackerKnownQuests(false)
		end
	end, trackerConfig.loginLoadDelay or 500, playerId)

	-- Safety fallback: keep a short window where empty client cache packets
	-- cannot wipe the server-side tracker loaded from KV.
	addEvent(function(playerId)
		local loginPlayer = Player(playerId)
		if not loginPlayer then
			return
		end
		if loginPlayer.finishQuestTrackerInitialSync then
			loginPlayer:finishQuestTrackerInitialSync()
		end
	end, trackerConfig.initialSyncWindow or 3000, playerId)

	-- LunarisOT (P0-B, 2026-10-05, D-WM1): Canary gave every monk the basic-attack bonus of ten shrines here; as in 15.11
	-- it is what the monk's Way of the Monk shrines gave (data-otservbr-global/scripts/quests/the_way_of_the_monk/login.lua)
	return true
end

playerLoginGlobal:register()
