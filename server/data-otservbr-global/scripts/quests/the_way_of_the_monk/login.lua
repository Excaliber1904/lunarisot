-- LunarisOT (P0-B, 2026-10-05): at every login a monk's basic-attack bonus is what his Way of the Monk shrines gave
-- (D-WM1, as 15.11; Canary's login gave every monk the full bonus and more), and a pilgrim who finished under the old
-- script is marked done (lib/quests/the_way_of_the_monk.lua, TheWayOfTheMonk.onLogin).
local wayOfTheMonkLogin = CreatureEvent("TheWayOfTheMonkLogin")

function wayOfTheMonkLogin.onLogin(player)
	TheWayOfTheMonk.onLogin(player)
	return true
end

wayOfTheMonkLogin:register()
