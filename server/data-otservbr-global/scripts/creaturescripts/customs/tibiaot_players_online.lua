-- TibiaOT: keep the `players_online` table current on every login/logout, so the website's
-- "Who is online" page is live. Canary itself only rewrites the table every 10 minutes
-- (Game::updatePlayersOnline), which stays in place as a safety net for missed logouts.
-- A death also takes the character out of the game (the client gets the re-login window) without
-- running logout events, so deaths are handled too.
-- The handlers must return true, or they would block the login/logout.
--
-- LunarisOT (the quality backlog chat, 2026-10-15; the quality review's (1c), lesson L01): Canary runs async statements
-- in no order (each is a task of a thread pool), so a quick relog's DELETE could land after its INSERT and drop the
-- character from Who is Online until the 10-minute rewrite. A character's statements now go one after the other: the
-- next starts when the one before is done (db.asyncQuery's callback). The queue of a character is emptied when its
-- last statement is done.
local waiting = {} -- guid -> the statements queued behind the one in flight

local function write(guid, query)
	if waiting[guid] then
		table.insert(waiting[guid], query)
		return
	end
	waiting[guid] = {}
	local function run(statement)
		db.asyncQuery(statement, function()
			local list = waiting[guid]
			local nextStatement = list and table.remove(list, 1)
			if nextStatement then
				run(nextStatement)
			else
				waiting[guid] = nil
			end
		end)
	end
	run(query)
end

local onlineLogin = CreatureEvent("TibiaOTPlayersOnlineLogin")

function onlineLogin.onLogin(player)
	write(player:getGuid(), "INSERT IGNORE INTO `players_online` (`player_id`) VALUES (" .. player:getGuid() .. ")")
	player:registerEvent("TibiaOTPlayersOnlineDeath")
	return true
end

onlineLogin:register()

local onlineLogout = CreatureEvent("TibiaOTPlayersOnlineLogout")

function onlineLogout.onLogout(player)
	write(player:getGuid(), "DELETE FROM `players_online` WHERE `player_id` = " .. player:getGuid())
	return true
end

onlineLogout:register()

local onlineDeath = CreatureEvent("TibiaOTPlayersOnlineDeath")

function onlineDeath.onDeath(player, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	write(player:getGuid(), "DELETE FROM `players_online` WHERE `player_id` = " .. player:getGuid())
	return true
end

onlineDeath:register()
