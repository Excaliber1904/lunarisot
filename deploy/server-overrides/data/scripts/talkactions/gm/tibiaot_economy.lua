-- TibiaOT: /economy (gamemasters) - takes today's economy snapshot again, now (data/libs/systems/economy.lua), e.g.
-- to check Admin > Economy against what is in the game. The game is saved first (like /save; the saves run in the
-- background, so the count starts 10 seconds later), so characters online count with their latest gold. It replaces
-- today's rows on the website; an alert already raised today is not raised again. At most once a minute.
local lastRun = 0

local economy = TalkAction("/economy")

function economy.onSay(player, words, param)
	logCommand(player, words, param)
	local now = os.time()
	if now - lastRun < 60 then
		player:sendTextMessage(MESSAGE_FAILURE, string.format("A snapshot was started %d seconds ago. Try again in a minute.", now - lastRun))
		return true
	end
	lastRun = now
	local gmId = player:getId()
	saveServer()
	player:sendTextMessage(MESSAGE_ADMINISTRATOR, "[Economy] The game is saved; the snapshot starts in 10 seconds and the answer comes here.")
	addEvent(function()
		local started = Economy.snapshot(AntiBot.dayOf(os.time()), { done = function(snap)
			local gm = Player(gmId)
			if gm then
				gm:sendTextMessage(MESSAGE_ADMINISTRATOR, string.format("[Economy] Snapshot of today taken: %s gold in the world (bank %s), %d of %d characters hold gold, %d new alert%s. See Admin > Economy.", Economy.gold(snap.total), Economy.gold(snap.places.bank), snap.holders or 0, snap.characters, #snap.alerts, #snap.alerts == 1 and "" or "s"))
			end
		end })
		if not started then
			local gm = Player(gmId)
			if gm then
				gm:sendTextMessage(MESSAGE_FAILURE, "[Economy] A snapshot is already running. Try again in a minute.")
			end
		end
	end, 10000)
	return true
end

economy:separator(" ")
economy:groupType("gamemaster")
economy:register()
