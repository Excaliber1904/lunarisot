-- LunarisOT (the reward wall chat, 2026-10-08; owner D98 (4); TibiaWiki "Familiars"): a familiar's clock stands while
-- its master is offline: the seconds left are kept at the logout (FamiliarTimer, data/libs/systems/familiar.lua) and the
-- login starts from them (on_login.lua); its events go with the player
local familiarOnLogout = CreatureEvent("FamiliarLogout")

function familiarOnLogout.onLogout(player)
	FamiliarTimer.pause(player)
	FamiliarTimer.stop(player:getId())
	return true
end

familiarOnLogout:register()
