local deathListEnabled = true

-- LunarisOT (the reward wall chat, 2026-10-08; owner D98 (3)): a player's summon is still counted as its master (the
-- master's name, so frags, highscores and renames count the player), and its own name goes beside it (killed_by_summon,
-- mostdamage_by_summon) for the website's "<summon> of <Master>" (as tibia.com: "a paladin familiar of <Name>"). A staff
-- character's summon (group 4 and up, or a staff account) is a plain creature, never "of" a staff name.
local function isStaff(player)
	local group = player:getGroup()
	return (group and group:getId() >= 4) or player:getAccountType() >= ACCOUNT_TYPE_GAMEMASTER
end

local function creatureName(creature)
	return creature:isMonster() and creature:getType():getNameDescription() or creature:getName()
end

-- (the creature that did the most damage within the engine's window, by Creature::onDeath's own rule, before the engine
-- puts a summon's master in its place)
local function topDealer(player)
	local window = configManager.getNumber(configKeys.PZ_LOCKED)
	local now = systemTime()
	local best, bestTotal = nil, 0
	for id, entry in pairs(player:getDamageMap() or {}) do
		local total, ticks = entry.total or 0, entry.ticks or 0
		if id ~= 0 and total > bestTotal and ticks ~= 0 and now - ticks <= window then
			local creature = Creature(id)
			if creature then
				best, bestTotal = creature, total
			end
		end
	end
	return best
end

local function getKillerInfo(killer)
	local byPlayer = 0
	local killerName
	local summonName = ""

	if killer then
		if killer:isPlayer() then
			byPlayer = 1
		else
			local master = killer:getMaster()
			if master and master ~= killer and master:isPlayer() and not isStaff(master) then
				summonName = creatureName(killer)
				killer = master
				byPlayer = 1
			end
		end

		killerName = creatureName(killer)
	else
		killerName = "field item"
	end

	return killerName, byPlayer, summonName
end

-- (top: topDealer's creature; the engine passes a summon's master as the most damage, Creature::onDeath)
local function getMostDamageInfo(mostDamageKiller, top)
	local byPlayerMostDamage = 0
	local mostDamageKillerName
	local summonName = ""

	if mostDamageKiller then
		local topMaster = top and top:getMaster()
		if topMaster and topMaster:getId() == mostDamageKiller:getId() and top:getId() ~= mostDamageKiller:getId() then
			-- its summon did the most damage: a player's "of" its master; a staff character's or a creature's by its own
			-- name (a demon's fire elemental is "a fire elemental", not "a demon")
			if mostDamageKiller:isPlayer() and not isStaff(mostDamageKiller) then
				summonName = creatureName(top)
				byPlayerMostDamage = 1
			else
				mostDamageKiller = top
			end
		elseif mostDamageKiller:isPlayer() then
			byPlayerMostDamage = 1
		else
			local master = mostDamageKiller:getMaster()
			if master and master ~= mostDamageKiller and master:isPlayer() and not isStaff(master) then
				summonName = creatureName(mostDamageKiller)
				mostDamageKiller = master
				byPlayerMostDamage = 1
			end
		end

		mostDamageKillerName = creatureName(mostDamageKiller)
	else
		mostDamageKillerName = "field item"
	end

	return mostDamageKillerName, byPlayerMostDamage, summonName
end

-- LunarisOT (the reward wall chat, 2026-10-08; owner D98 (3); in-game captures of real Tibia, TibiaWiki "Something
-- Evil"): a player's corpse says who killed it as real Tibia does: "You recognize <Name>. <He> was killed by <the last
-- hitter>[ and <the one who did the most damage, if another>][ and others]." A creature with its article ("a hero"), a
-- player by name, a summon by its own name; with no last hitter to name, "something evil": the damage came only from
-- fields or conditions nobody is behind, or the last hitter is gone (the engine keeps a living creature's earlier hit as
-- the last hit: a hero's hit, then a field's, is "a hero"); " and others" only when more took part than the names shown
-- (not the dead player, not the named ones or their masters; "something evil" stands for a gone last hitter), within the
-- engine's own window (Creature::onDeath, the protection zone lock's time). The engine (Player::getCorpse) wrote " and
-- others" for any creature in the damage map, the killer itself included ("a hero and others" for a hero alone), named a
-- summon's master instead of the summon, and wrote the pronoun in lower case after a full stop. The subject as the
-- engine's Player::getSubjectPronoun and getSubjectVerb: the player's own pronoun, else by sex.
local function subject(player)
	local pronoun = player:getPronoun()
	if pronoun == PLAYERPRONOUN_THEY then
		return "They were"
	elseif pronoun == PLAYERPRONOUN_SHE then
		return "She was"
	elseif pronoun == PLAYERPRONOUN_HE then
		return "He was"
	elseif pronoun == PLAYERPRONOUN_ZE then
		return "Ze was"
	elseif pronoun == PLAYERPRONOUN_NAME then
		return player:getName() .. " was"
	end
	return player:getSex() == PLAYERSEX_FEMALE and "She was" or "He was"
end

local function corpseText(player, lastHit)
	local window = configManager.getNumber(configKeys.PZ_LOCKED)
	local now = systemTime()
	local selfId = player:getId()
	local dealers = {}
	-- (a last hitter that is gone: the newest damage of a creature no longer there, as Creature::addDamagePoints marks
	-- the last hit with the newest damage)
	local gone, goneTicks = nil, -1
	for id, entry in pairs(player:getDamageMap() or {}) do
		local ticks = entry.ticks or 0
		if id ~= selfId and id ~= 0 and (entry.total or 0) > 0 and now - ticks <= window then
			dealers[id] = entry.total
			if ticks > goneTicks and not Creature(id) then
				gone, goneTicks = id, ticks
			end
		end
	end
	local named = {}
	local function name(creature)
		named[creature:getId()] = true
		local master = creature:getMaster()
		if master then
			named[master:getId()] = true
		end
		return creatureName(creature)
	end
	local first = lastHit and Creature(lastHit:getId())
	if not first and gone then
		-- ("something evil" is that creature)
		named[gone] = true
	end
	local names = { first and name(first) or "something evil" }
	local most, mostTotal = nil, 0
	for id, total in pairs(dealers) do
		if total > mostTotal then
			local creature = Creature(id)
			if creature then
				most, mostTotal = creature, total
			end
		end
	end
	if most and not (first and most:getId() == first:getId()) then
		names[#names + 1] = name(most)
	end
	local others = false
	for id in pairs(dealers) do
		if not named[id] then
			others = true
			break
		end
	end
	return string.format("You recognize %s. %s killed by %s%s%s.", player:getName(), subject(player), names[1], names[2] and (" and " .. names[2]) or "", others and " and others" or "")
end

-- (for the tests: deploy/tests/kt_*.lua)
TibiaOTDeath = { corpseText = corpseText, killerInfo = getKillerInfo, mostDamageInfo = getMostDamageInfo, topDealer = topDealer }

-- LunarisOT: the summons' own names (made at the start: neither Canary's schema nor MyAAC has them). Without the columns
-- (the ALTER refused and they are not there) a death is written as before, without the summons' names: never lost.
local summonColumns = db.query("ALTER TABLE `player_deaths` ADD COLUMN IF NOT EXISTS `killed_by_summon` VARCHAR(255) NOT NULL DEFAULT '', ADD COLUMN IF NOT EXISTS `mostdamage_by_summon` VARCHAR(255) NOT NULL DEFAULT ''")
if not summonColumns then
	local resultId = db.storeQuery("SHOW COLUMNS FROM `player_deaths` LIKE 'mostdamage_by_summon'")
	if resultId then
		Result.free(resultId)
		summonColumns = true
	else
		logger.error("[PlayerDeath] player_deaths has no summon columns: deaths are written without the summons' names")
	end
end

local function serializeParticipants(participants)
	if not participants or #participants == 0 then
		return ""
	end

	local result = {}
	for _, participant in ipairs(participants) do
		local entry = string.format("Name: %s\nType: %s", participant.name, participant.type)
		result[#result + 1] = entry
	end
	return table.concat(result, "\n\n")
end

local function saveDeathRecord(playerGuid, player, killerName, byPlayer, mostDamageName, byPlayerMostDamage, unjustified, mostDamageUnjustified, participants, killerSummon, mostDamageSummon)
	local participantsString = serializeParticipants(participants)
	local query = string.format(
		"INSERT INTO `player_deaths` (`player_id`, `time`, `level`, `killed_by`, `is_player`, `mostdamage_by`, `mostdamage_is_player`, `unjustified`, `mostdamage_unjustified`, `participants`%s) " .. "VALUES (%d, %d, %d, %s, %d, %s, %d, %d, %d, %s%s)",
		summonColumns and ", `killed_by_summon`, `mostdamage_by_summon`" or "",
		playerGuid,
		os.time(),
		player:getLevel(),
		db.escapeString(killerName),
		byPlayer,
		db.escapeString(mostDamageName),
		byPlayerMostDamage,
		unjustified and 1 or 0,
		mostDamageUnjustified and 1 or 0,
		db.escapeString(participantsString),
		summonColumns and (", " .. db.escapeString(killerSummon or "") .. ", " .. db.escapeString(mostDamageSummon or "")) or ""
	)
	-- IronOT/CodeRabbit: this must stay synchronous. handleGuildWar(), called
	-- right after this in onDeath, immediately does a synchronous
	-- getDeathRecords() read against this same table -- with an async write,
	-- that read can run before the INSERT lands, so a player's first-ever
	-- death could read 0 records and skip the guild-war kill/score update.
	db.query(query)
end

local function hasDeathRecord(playerGuid)
	local resultId = db.storeQuery("SELECT 1 FROM `player_deaths` WHERE `player_id` = " .. playerGuid .. " LIMIT 1")
	if not resultId then
		return false
	end

	Result.free(resultId)
	return true
end

-- (the quality backlog chat, 2026-10-15; the quality review's (7), lessons L18 and L01) Guild war kills: the helpers
-- come before handleGuildWar, which called them while they were still nil globals (every guild war kill ended in a Lua
-- error); the score's check gets the killer and the victim it reads; a kill's row is written at once (the count right
-- after it must see it) with each name quoted once (db.escapeString adds the quotes).
local function checkForGuildWar(targetGuildId, killerGuildId)
	local resultId = db.storeQuery(string.format("SELECT `id` FROM `guild_wars` WHERE `status` = 1 AND ((`guild1` = %d AND `guild2` = %d) OR (`guild1` = %d AND `guild2` = %d))", killerGuildId, targetGuildId, targetGuildId, killerGuildId))

	local warId = false
	if resultId then
		warId = Result.getNumber(resultId, "id")
		Result.free(resultId)
	end

	return warId
end

local function recordGuildWarKill(killer, player, killerGuildId, targetGuildId, warId)
	local playerName = player:getName()
	db.query(string.format("INSERT INTO `guildwar_kills` (`killer`, `target`, `killerguild`, `targetguild`, `time`, `warid`) VALUES (%s, %s, %d, %d, %d, %d)", db.escapeString(killer:getName()), db.escapeString(playerName), killerGuildId, targetGuildId, os.time(), warId))
end

local function updateGuildWarScore(killerGuild, targetGuild, playerName, killerName, guild1Kills, guild2Kills, fragsLimit)
	local members = killerGuild:getMembersOnline()
	for _, member in ipairs(members) do
		member:sendChannelMessage(member, string.format("%s was killed by %s. The new score is: %s %d:%d %s (frags limit: %d)", playerName, killerName, targetGuild:getName(), guild1Kills, guild2Kills, killerGuild:getName(), fragsLimit), TALKTYPE_CHANNEL_R1, CHANNEL_GUILD)
	end

	local enemyMembers = targetGuild:getMembersOnline()
	for _, enemy in ipairs(enemyMembers) do
		enemy:sendChannelMessage(enemy, string.format("%s was killed by %s. The new score is: %s %d:%d %s (frags limit: %d)", playerName, killerName, targetGuild:getName(), guild1Kills, guild2Kills, killerGuild:getName(), fragsLimit), TALKTYPE_CHANNEL_R1, CHANNEL_GUILD)
	end
end

local function endGuildWarIfLimitReached(guild1Kills, guild2Kills, fragsLimit, warId, killerGuild, targetGuild)
	if guild1Kills >= fragsLimit or guild2Kills >= fragsLimit then
		db.query(string.format("UPDATE `guild_wars` SET `status` = 4, `ended` = %d WHERE `status` = 1 AND `id` = %d", os.time(), warId))
		Game.broadcastMessage(string.format("%s has just won the war against %s.", killerGuild:getName(), targetGuild:getName()))
	end
end

local function checkAndUpdateGuildWarScore(killer, player, warId, targetGuildId, killerGuildId, playerName, killerName, mostDamageName)
	local resultId = db.storeQuery(
		string.format(
			"SELECT `guild_wars`.`id`, `guild_wars`.`frags_limit`, "
				.. "(SELECT COUNT(1) FROM `guildwar_kills` WHERE `guildwar_kills`.`warid` = `guild_wars`.`id` AND `guildwar_kills`.`killerguild` = `guild_wars`.`guild1`) AS guild1_kills, "
				.. "(SELECT COUNT(1) FROM `guildwar_kills` WHERE `guildwar_kills`.`warid` = `guild_wars`.`id` AND `guildwar_kills`.`killerguild` = `guild_wars`.`guild2`) AS guild2_kills "
				.. "FROM `guild_wars` WHERE (`guild1` = %d OR `guild2` = %d) AND `status` = 1 AND `id` = %d",
			killerGuildId,
			targetGuildId,
			warId
		)
	)

	if resultId then
		local guild1Kills = Result.getNumber(resultId, "guild1_kills")
		local guild2Kills = Result.getNumber(resultId, "guild2_kills")
		local fragsLimit = Result.getNumber(resultId, "frags_limit")
		Result.free(resultId)

		local killerGuild = killer:getGuild()
		local targetGuild = player:getGuild()

		updateGuildWarScore(killerGuild, targetGuild, playerName, killerName, guild1Kills, guild2Kills, fragsLimit)
		endGuildWarIfLimitReached(guild1Kills, guild2Kills, fragsLimit, warId, killerGuild, targetGuild)
	end
end

local function handleGuildWar(player, killer, mostDamageKiller, killerName, mostDamageName)
	if not player or not killer or not killer:isPlayer() or not player:getGuild() or not killer:getGuild() then
		return
	end

	local playerGuildId = player:getGuild():getId()
	local killerGuildId = killer:getGuild():getId()

	if playerGuildId == killerGuildId then
		return
	end

	if hasDeathRecord(player:getGuid()) then
		local warId = checkForGuildWar(playerGuildId, killerGuildId)
		if warId then
			recordGuildWarKill(killer, player, killerGuildId, playerGuildId, warId)
			checkAndUpdateGuildWarScore(killer, player, warId, playerGuildId, killerGuildId, player:getName(), killerName, mostDamageName)
		end
	end
end

local playerDeath = CreatureEvent("PlayerDeath")

function playerDeath.onDeath(player, corpse, killer, mostDamageKiller, unjustified, mostDamageUnjustified)
	-- LunarisOT: the corpse's text as real Tibia (corpseText above); the engine wrote its own before this event, which
	-- stays should this fail (the death row below never depends on it)
	if corpse then
		local ok, text = pcall(corpseText, player, killer)
		if ok then
			corpse:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, text)
		else
			logger.error("[PlayerDeath] the corpse text of {} failed: {}", player:getName(), tostring(text))
		end
	end
	if not deathListEnabled then
		return
	end

	local killers = player:getKillers(false)
	local participants = {}
	for _, entry in ipairs(killers) do
		local name = entry:isMonster() and entry:getType():getNameDescription() or entry:getName()
		local type = entry:isPlayer() and "player" or "monster"
		participants[#participants + 1] = { name = name, type = type }
	end

	local killerName, byPlayer, killerSummon = getKillerInfo(killer)
	-- (LunarisOT: without the top dealer, should it fail, the most damage is named as before)
	local okTop, top = pcall(topDealer, player)
	local mostDamageName, byPlayerMostDamage, mostDamageSummon = getMostDamageInfo(mostDamageKiller, okTop and top or nil)

	player:takeScreenshot(byPlayer == 1 and SCREENSHOT_TYPE_DEATHPVP or SCREENSHOT_TYPE_DEATHPVE)

	if mostDamageKiller and mostDamageKiller:isPlayer() then
		mostDamageKiller:takeScreenshot(SCREENSHOT_TYPE_PLAYERKILL)
	end

	local playerGuid = player:getGuid()
	saveDeathRecord(playerGuid, player, killerName, byPlayer, mostDamageName, byPlayerMostDamage, unjustified, mostDamageUnjustified, participants, killerSummon, mostDamageSummon)

	Webhook.sendMessage(":skull_crossbones: " .. player:getMarkdownLink() .. " has died. Killed at level _" .. player:getLevel() .. "_ by **" .. killerName .. "**.", announcementChannels["player-kills"])
	handleGuildWar(player, killer, mostDamageKiller, killerName, mostDamageName)
end

playerDeath:register()
