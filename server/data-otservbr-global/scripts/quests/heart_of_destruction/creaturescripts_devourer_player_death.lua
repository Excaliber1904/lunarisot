local devourerStorage = CreatureEvent("DevourerStorage")
function devourerStorage.onDeath(player)
	player:setStorageValue(14334, -1)
	player:setStorageValue(14335, -1)
	player:setStorageValue(14336, -1)
	player:unregisterEvent("DevourerStorage")
	return true
end

devourerStorage:register()

-- Logging out ends a player's part in the three-boss phase: the storages would otherwise stay after a logout or
-- restart, and the polarity shifts of a later fight (actions_final_lever.lua) would pull that player into it.
local devourerStorageLogin = CreatureEvent("DevourerStorageLogin")
function devourerStorageLogin.onLogin(player)
	if player:getStorageValue(14334) >= 1 or player:getStorageValue(14335) >= 1 or player:getStorageValue(14336) >= 1 then
		player:setStorageValue(14334, -1)
		player:setStorageValue(14335, -1)
		player:setStorageValue(14336, -1)
	end
	return true
end

devourerStorageLogin:register()
