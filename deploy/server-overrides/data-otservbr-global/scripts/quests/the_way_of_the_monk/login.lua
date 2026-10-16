-- LunarisOT (P0-B, 2026-10-05): at every login a monk's basic-attack bonus is what his Way of the Monk shrines gave
-- (D-WM1, as 15.11; Canary's login gave every monk the full bonus and more), and a pilgrim who finished under the old
-- script is marked done (lib/quests/the_way_of_the_monk.lua, TheWayOfTheMonk.onLogin).
-- (the quality backlog chat, 2026-10-15; finding (121), lesson L70: a Lua error in any login event refuses the login,
-- so the library is looked up when the event runs and called under pcall, and its first error is logged)
local wayOfTheMonkLogin = CreatureEvent("TheWayOfTheMonkLogin")
local loginErrorLogged = false

function wayOfTheMonkLogin.onLogin(player)
	local onLogin = TheWayOfTheMonk and TheWayOfTheMonk.onLogin
	if onLogin then
		local ok, err = pcall(onLogin, player)
		if not ok and not loginErrorLogged then
			loginErrorLogged = true
			logger.error("[TheWayOfTheMonk] the login of {}: {} (later errors of this login event are not logged until the next start)", player:getName(), tostring(err))
		end
	end
	return true
end

wayOfTheMonkLogin:register()
