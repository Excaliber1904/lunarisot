local forge = Action()

function forge.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	-- TibiaOT (forge chat C2): the Lunaris Client gets the exact prices first (OTClient 4.1 on Windows cuts the forge
	-- message's prices to 32 bits; data/scripts/creaturescripts/player/tibiaot_forge_prices.lua)
	if ForgePrices then
		ForgePrices.sendTo(player)
	end
	player:openForge()
	return true
end

forge:id(37122, 37128, 37129, 37131, 37132, 37133, 37153, 37157)
forge:register()
