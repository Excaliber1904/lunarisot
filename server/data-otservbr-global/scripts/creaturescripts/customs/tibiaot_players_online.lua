-- TibiaOT: keep the `players_online` table current on every login/logout, so the website's
-- "Who is online" page is live. Canary itself only rewrites the table every 10 minutes
-- (Game::updatePlayersOnline), which stays in place as a safety net for missed logouts.
-- A death also takes the character out of the game (the client gets the re-login window) without
-- running logout events, so deaths are handled too.
-- The handlers must return true, or they would block the login/logout.

local onlineLogin = CreatureEvent("TibiaOTPlayersOnlineLogin")

function onlineLogin.onLogin(player)
	db.asyncQuery("INSERT IGNORE INTO `players_online` (`player_id`) VALUES (" .. player:getGuid() .. ")")
	player:registerEvent("TibiaOTPlayersOnlineDeath")
	return true
end

onlineLogin:register()

local onlineLogout = CreatureEvent("TibiaOTPlayersOnlineLogout")

function onlineLogout.onLogout(player)
	db.asyncQuery("DELETE FROM `players_online` WHERE `player_id` = " .. player:getGuid())
	return true
end

onlineLogout:register()

local onlineDeath = CreatureEvent("TibiaOTPlayersOnlineDeath")

function onlineDeath.onDeath(player, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	db.asyncQuery("DELETE FROM `players_online` WHERE `player_id` = " .. player:getGuid())
	return true
end

onlineDeath:register()
