local bragrumol = CreatureEvent("BragrumolDeath")

-- LunarisOT (P0-F, 2026-10-08): one of Alyxo's three demons (lib/quests/kilmaresh_boards.lua): for every player who hurt
-- it and was sent for it
function bragrumol.onDeath(creature)
	onDeathForDamagingPlayers(creature, function(creature, player)
		Kilmaresh.Boards.onDemonKilled(player, "Bragrumol")
	end)
	return true
end

bragrumol:register()
