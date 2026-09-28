-- TibiaOT: VIP bought on the website reaches characters that are already online, and VIP that runs out while
-- playing is taken away (outfit, mounts, regeneration), within about two minutes: every minute, plus the VIP time
-- cache (VipPerks.cacheSeconds). Before, both only happened at the next login. data/libs/systems/vip.lua
local vipSync = GlobalEvent("TibiaOT VIP Sync")

function vipSync.onThink(interval)
	if VipPerks and VipPerks.enabled then
		for _, player in ipairs(Game.getPlayers()) do
			player:syncVip(false)
		end
	end
	return true
end

vipSync:interval(60 * 1000)
vipSync:register()
