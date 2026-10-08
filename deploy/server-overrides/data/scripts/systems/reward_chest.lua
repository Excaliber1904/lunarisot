-- TibiaOT override of Canary's reward_chest.lua: the boosted-boss loot bonus matched the boss by name, so a boss
-- killed in another form of the same bosstiary entry (e.g. The Unarmored Voidborn when The Armored Voidborn is
-- boosted, Goshnar's Megalomania's colours, Enraged/Furious Morshabaal) missed it. It now also matches by
-- bosstiary race id, like the boosted boss's extra bosstiary kills in Canary's C++. Changes: isBoostedBoss, the
-- Hall of Fame gets the participant list (data/libs/systems/hall_of_fame.lua: the first kills of every boss), and
-- An Ancient Feud's boss items for players on that step (AncientFeud.addBossItem), The Curse Spreads' alphas
-- (CurseSpreads.onAlphaKill), Fafnar's Wrath's Ring of Secret Thoughts (Kilmaresh.addBossItem), The Almanac of the
-- Dark Orders' boss (Almanac.onBossReward) and the Phase Regalia's roll (PhaseRegalia.onBossReward, by each
-- participant's share: PhaseRegalia.shareOf, with the healing that landed); a relogged player's damage counted once
-- (with logout.lua's `damageSeen`).

local boostedBoss = { name = nil, raceId = 0 }

-- Race id of today's boosted boss (looked up again only when the boosted boss changes).
local function boostedBossRaceId()
	local name = Game.getBoostedBoss() or ""
	if name ~= boostedBoss.name then
		-- Game.getMonsterTypes() is keyed by lower-case name; MonsterType(name) would log an error for an unknown name
		local mType = name ~= "" and Game.getMonsterTypes()[name:lower()] or nil
		boostedBoss.name, boostedBoss.raceId = name, mType and mType:raceId() or 0
	end
	return boostedBoss.raceId
end

local bossDeath = CreatureEvent("BossDeath")

function bossDeath.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	-- Deny summons and players
	if not creature or creature:isPlayer() or creature:getMaster() then
		return true
	end

	-- Boss function
	local monsterType = creature:getType()
	-- Make sure it is a boss
	if monsterType and monsterType:isRewardBoss() then
		if not corpse or not corpse.isContainer or not corpse:isContainer() then
			if corpse.getId then
				logger.debug("[bossDeath.onDeath] Boss {} has a corpse (id: {}, name: {}), but it is not a container.", creature:getName(), corpse:getId(), corpse:getName())
			else
				logger.debug("[bossDeath.onDeath] Boss {} does not have a corpse or corpse not found at position {}", creature:getName(), creature:getPosition())
			end
			corpse = Game.createItem(ITEM_BAG, 1)
		end
		corpse:registerReward()
		local bossId = creature:getId()
		local rewardId = corpse:getAttribute(ITEM_ATTRIBUTE_DATE)

		ResetAndSetTargetList(creature)

		-- Avoid dividing by zero
		local totalDamageOut, totalDamageIn, totalHealing = 0.1, 0.1, 0.1

		local scores = {}
		local info = _G.GlobalBosses[bossId]
		local damageMap = creature:getDamageMap()

		for guid, stats in pairs(info) do
			local player = Player(stats.playerId)
			local part = damageMap[stats.playerId]
			-- LunarisOT: only the damage since the player's last logout (logout.lua counted the rest, and the damage map
			-- keeps the whole fight's total under the same player id, so a relog counted it twice); a total below what
			-- was seen means the map started again (the boss went idle)
			local total, seen = part and part.total or 0, stats.damageSeen or 0
			local damageOut, damageIn, healing = (stats.damageOut or 0) + (total >= seen and total - seen or total), stats.damageIn or 0, stats.healing or 0

			totalDamageOut = totalDamageOut + damageOut
			totalDamageIn = totalDamageIn + damageIn
			totalHealing = totalHealing + healing

			table.insert(scores, {
				player = player,
				guid = guid,
				damageOut = damageOut,
				damageIn = damageIn,
				healing = healing,
				healed = stats.healed or 0, -- LunarisOT: the heal that landed (the Phase Regalia's share rule)
			})
		end

		local participants = 0
		for _, con in ipairs(scores) do
			local score = (con.damageOut / totalDamageOut) + (con.damageIn / totalDamageIn) + (con.healing / totalHealing)
			-- Normalize to 0-1
			con.score = score / 3
			if score ~= 0 then
				participants = participants + 1
			end
		end
		table.sort(scores, function(a, b)
			return a.score > b.score
		end)

		local expectedScore = 1 / participants
		-- LunarisOT (2026-10-06): the unique items' roll goes to the first participant actually rewarded (it was the first
		-- in the list, who may be one that cannot be loaded)
		local topGiven = false

		for _, con in ipairs(scores) do
			-- Ignoring stamina for now because I heard you get receive rewards even when it's depleted
			if con.score ~= 0 then
				local reward, stamina, player
				if con.player then
					player = con.player
				else
					player = Game.getOfflinePlayer(con.guid)
				end
				-- LunarisOT (2026-10-06, the Astra 03 chat's scan): a participant who cannot be loaded (the character's row is
				-- gone, or its vocation or group is broken) is left out, of the loot and of the Hall of Fame (score 0); before,
				-- the error ended the loop: no loot for everyone after them, no Hall of Fame record
				if not player then
					logger.warn("[bossDeath] the participant with guid {} of {}'s fight could not be loaded: no reward for them", con.guid, creature:getName())
					con.score = 0
					goto continue
				end
				reward = player:getReward(rewardId, true)
				stamina = player:getStamina()

				local lootFactor = 1
				-- Tone down the loot a notch if there are many participants
				lootFactor = lootFactor / participants ^ (1 / 3)
				-- Increase the loot multiplicatively by how many times the player surpassed the expected score
				lootFactor = lootFactor * (1 + lootFactor) ^ (con.score / expectedScore)
				-- Bosstiary Loot Bonus
				local rolls = 1
				local isBoostedBoss = creature:getName():lower() == (Game.getBoostedBoss()):lower() or (monsterType:raceId() ~= 0 and monsterType:raceId() == boostedBossRaceId())
				local bossRaceIds = { player:getSlotBossId(1), player:getSlotBossId(2) }
				local isBoss = table.contains(bossRaceIds, monsterType:raceId()) or isBoostedBoss
				if isBoss and monsterType:raceId() ~= 0 then
					if monsterType:raceId() == player:getSlotBossId(1) then
						rolls = rolls + player:getBossBonus(1) / 100.0
					elseif monsterType:raceId() == player:getSlotBossId(2) then
						rolls = rolls + player:getBossBonus(2) / 100.0
					else
						rolls = rolls + configManager.getNumber(configKeys.BOOSTED_BOSS_LOOT_BONUS) / 100
					end
				end
				-- decide if we get an extra roll
				if math.random(0, 100) < (rolls % 1) * 100 then
					rolls = math.ceil(rolls)
				else
					rolls = math.floor(rolls)
				end

				local playerLoot = creature:generateGemAtelierLoot()
				playerLoot = monsterType:getBossReward(lootFactor, not topGiven, false, playerLoot, player)
				topGiven = true
				for _ = 2, rolls do
					playerLoot = monsterType:getBossReward(lootFactor, false, true, playerLoot, player)
				end
				-- LunarisOT: An Ancient Feud's four beasts always drop their item for a player on that step
				-- (data-otservbr-global/lib/quests/ancient_feud.lua)
				if AncientFeud then
					pcall(AncientFeud.addBossItem, monsterType, player, playerLoot)
				end
				-- LunarisOT: The Curse Spreads' five alpha leaders (data-otservbr-global/lib/quests/curse_spreads.lua)
				if CurseSpreads then
					pcall(CurseSpreads.onAlphaKill, monsterType, player)
				end
				-- LunarisOT (P0-F): Fafnar's Wrath, Urmahlullu's Ring of Secret Thoughts for every participant on that step
				-- (data-otservbr-global/lib/quests/kilmaresh_fafnar.lua)
				if Kilmaresh and Kilmaresh.addBossItem then
					local hooked, hookError = pcall(Kilmaresh.addBossItem, monsterType, player, playerLoot)
					if not hooked then
						logger.error("[bossDeath] Kilmaresh.addBossItem for {} failed: {}", player:getName(), tostring(hookError))
					end
				end
				-- LunarisOT: The Almanac of the Dark Orders' Antirra Grayhound: the full moon's extra roll of her equipment, the
				-- quest step and the achievements (data-otservbr-global/lib/quests/almanac_fight.lua)
				if Almanac and Almanac.onBossReward then
					pcall(Almanac.onBossReward, monsterType, player, playerLoot, lootFactor)
				end
				-- LunarisOT: the Phase Regalia, Antirra's rarest reward: our own roll by the player's share of the fight, straight
				-- into the reward container with its finder's line (data/libs/systems/phase_regalia.lua)
				if PhaseRegalia and PhaseRegalia.onBossReward then
					local rolled, rollError = pcall(function()
						PhaseRegalia.onBossReward(monsterType, player, reward, PhaseRegalia.shareOf(con, scores, creature:getMaxHealth()), participants)
					end)
					if not rolled then
						logger.error("[bossDeath] the Phase Regalia's roll for {} failed: {}", player:getName(), tostring(rollError))
					end
				end

				-- Add droped items to reward container
				reward:addRewardBossItems(playerLoot)

				if con.player then
					local collorMessage = player:getClient().version > 1200
					local lootMessage = ("The following items dropped by %s are available in your reward chest: %s"):format(creature:getName(), reward:getContentDescription(collorMessage))
					if rolls > 1 then
						lootMessage = lootMessage .. " (boss bonus)"
					end
					if stamina > 840 then
						reward:getContentDescription(lootMessage)
					end
					player:sendTextMessage(MESSAGE_LOOT, lootMessage)
				else
					player:save()
				end
			end
			::continue::
		end
		-- TibiaOT: the Hall of Fame's boss firsts, with the same participants that get loot
		if HallOfFame then
			HallOfFame.onBossKill(creature, scores)
		end
		_G.GlobalBosses[bossId] = nil
	end
	return true
end

bossDeath:register()

local bossParticipation = CreatureEvent("BossParticipation")

function bossParticipation.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	if not next(_G.GlobalBosses) then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end

	if not creature or not attacker then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end

	local stats = creature:inBossFight()
	if not stats then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end

	local creatureId, attackerId = creature:getId(), attacker:getId()
	-- Update player id
	stats.playerId = creatureId

	-- Account for healing of others active in the boss fight
	if primaryType == COMBAT_HEALING and attacker:isPlayer() and attackerId ~= creatureId then
		local healerStats = GetPlayerStats(stats.bossId, attacker:getGuid(), true)
		healerStats.active = true
		-- Update player id
		healerStats.playerId = attackerId
		healerStats.healing = healerStats.healing + primaryDamage
		-- LunarisOT: the heal that landed (no overhealing), for the Phase Regalia's share rule; the loot's score keeps the above
		healerStats.healed = (healerStats.healed or 0) + math.max(0, math.min(primaryDamage, creature:getMaxHealth() - creature:getHealth()))
	elseif stats.bossId == attackerId then
		-- Account for damage taken from the boss
		stats.damageIn = stats.damageIn + primaryDamage
	end
	return primaryDamage, primaryType, secondaryDamage, secondaryType
end

bossParticipation:register()

local loginBossPlayer = CreatureEvent("LoginBossPlayer")

function loginBossPlayer.onLogin(player)
	player:registerEvent("BossDeath")
	return true
end

loginBossPlayer:register()

local bossThink = CreatureEvent("BossThink")

function bossThink.onThink(creature, interval)
	if not creature then
		return true
	end

	ResetAndSetTargetList(creature)
end

bossThink:register()
