local function sendBoostMessage(player, category, isIncreased)
	return player:sendTextMessage(MESSAGE_BOOSTED_CREATURE, string.format("Event! %s is %screased. Happy Hunting!", category, isIncreased and "in" or "de"))
end

local playerLoginGlobal = CreatureEvent("PlayerLoginGlobal")

function playerLoginGlobal.onLogin(player)
	-- Welcome
	local loginStr
	if player:getLastLoginSaved() == 0 then
		loginStr = "Please choose your outfit."
		-- TibiaOT: a player's first login opens our welcome first and Customise Character when it is closed
		-- (tibiaot_welcome.lua); a staff character, which gets no welcome, gets the outfit window here, as before (and
		-- so does everyone when the welcome's script is not loaded, or an older one is)
		if not (TibiaOTWelcome and TibiaOTWelcome.takesOutfitWindow and TibiaOTWelcome.takesOutfitWindow(player)) then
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
	local eventLines = TibiaOTEventsLoginLines and TibiaOTEventsLoginLines() or {}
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
	player:keepFreePremium()
	player:checkVipOnLogin()
	player:checkFounderOnLogin() -- TibiaOT: Founder packs bought on the website (data/libs/systems/founder.lua)
	player:syncStoreInboxCapacity() -- TibiaOT: the Store inbox weighs nothing (data/libs/functions/player.lua)

	-- Send Client Exp Display (TibiaOT: shared with the level-up update, rounded; stages may be decimals)
	local vipBonusExp = player:updateBaseXpGain()
	if vipBonusExp > 0 then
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
	if player.loadTrackedMissions then
		player:loadTrackedMissions(false)
	end

	_G.NextUseStaminaTime[playerId] = 1
	_G.NextUseXpStamina[playerId] = 1
	_G.NextUseConcoctionTime[playerId] = 1
	DailyReward.init(playerId)

	local stats = player:inBossFight()
	if stats then
		stats.playerId = player:getId()
	end

	-- Remove Boss Time
	if GetDailyRewardLastServerSave() >= player:getLastLoginSaved() then
		player:setRemoveBossTime(1)
	end

	-- Change support outfit to a normal outfit to open customize character without crashes
	local playerOutfit = player:getOutfit()
	if table.contains({ 75, 266, 302 }, playerOutfit.lookType) and not player:getGroup():getAccess() then
		playerOutfit.lookType = player:getSex() == PLAYERSEX_FEMALE and 136 or 128
		playerOutfit.lookAddons = 0
		player:setOutfit(playerOutfit)
	end

	player:initializeLoyaltySystem()
	player:registerEvent("PlayerDeath")
	player:registerEvent("DropLoot")
	player:registerEvent("BossParticipation")
	player:registerEvent("UpdatePlayerOnAdvancedLevel")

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
	end, QuestTrackerServerConfig.loginLoadDelay, playerId)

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
	end, QuestTrackerServerConfig.initialSyncWindow, playerId)

	-- LunarisOT (P0-B, 2026-10-05, D-WM1): Canary gave every monk the basic-attack bonus of ten shrines here; as in 15.11
	-- it is what the monk's Way of the Monk shrines gave (data-otservbr-global/scripts/quests/the_way_of_the_monk/login.lua)
	return true
end

playerLoginGlobal:register()
