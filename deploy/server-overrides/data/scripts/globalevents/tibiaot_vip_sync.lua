-- TibiaOT: VIP bought on the website reaches characters that are already online, and VIP that runs out while
-- playing is taken away (outfit, mounts, regeneration), within about two minutes: every minute, plus the VIP time
-- cache (VipPerks.cacheSeconds). Before, both only happened at the next login. data/libs/systems/vip.lua
-- The same minute gives a loyalty title reached while playing (by the account's age, VIP bought on the website, a
-- refunded Founder pack): data/libs/systems/loyalty.lua (D78).
local vipSync = GlobalEvent("TibiaOT VIP Sync")

function vipSync.onThink(interval)
	local vip = VipPerks and VipPerks.enabled
	for _, player in ipairs(Game.getPlayers()) do
		if vip then
			player:syncVip(false)
		end
		if Loyalty then
			player:updateLoyalty()
		end
	end
	return true
end

vipSync:interval(60 * 1000)
vipSync:register()
