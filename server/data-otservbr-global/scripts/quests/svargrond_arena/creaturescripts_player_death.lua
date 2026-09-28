local svargrondArenaPlayerDeath = CreatureEvent("SvargrondArenaPlayerDeath")

function svargrondArenaPlayerDeath.onDeath(player, corpse, killer, mostDamageKiller, unjustified, mostDamageUnjustified)
	-- dying in the arena ends the attempt: no free retry from the same pit, and no kick 10 minutes later from wherever
	-- the player is then (registered at login, in login_events.lua)
	if player:getStorageValue(Storage.Quest.U8_0.BarbarianArena.PitDoor) > 0 then
		player:setStorageValue(Storage.Quest.U8_0.BarbarianArena.PitDoor, 0)
	end
	SvargrondArena.cancelEvents(player:getId())
	return true
end

svargrondArenaPlayerDeath:register()
