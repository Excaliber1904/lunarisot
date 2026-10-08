local xogixath = CreatureEvent("XogixathDeath")

-- LunarisOT (P0-F, 2026-10-08): one of Alyxo's three demons (lib/quests/kilmaresh_boards.lua): for every player who hurt
-- it and was sent for it
function xogixath.onDeath(creature)
	onDeathForDamagingPlayers(creature, function(creature, player)
		Kilmaresh.Boards.onDemonKilled(player, "Xogixath")
	end)
	return true
end

xogixath:register()
