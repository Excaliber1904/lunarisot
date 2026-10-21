-- TibiaOT: keep the `players_online` table current on every login/logout, so the website's
-- "Who is online" page is live. Canary itself only rewrites the table every 10 minutes
-- (Game::updatePlayersOnline), which stays in place as a safety net for missed logouts.
-- LunarisOT (the website stability 2 chat, 2026-10-21; the owner's choice of that day, D119): a death no longer takes
-- the character off the table. It did, because a death takes the character out of the game's list without a logout
-- event; but the character is still connected (the death window), comes back without a login event when it respawns,
-- and its guild stays in the game's memory with the bank the game saves later. The website's guild deletion reads this
-- table as "a member is online" (D119): a death let a leader delete a guild whose newer bank the game still held. The
-- row now goes at the logout, or, if the client is closed on the death window (no logout event), at Canary's 10-minute
-- rewrite.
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
	return true
end

onlineLogin:register()

local onlineLogout = CreatureEvent("TibiaOTPlayersOnlineLogout")

function onlineLogout.onLogout(player)
	write(player:getGuid(), "DELETE FROM `players_online` WHERE `player_id` = " .. player:getGuid())
	return true
end

onlineLogout:register()
