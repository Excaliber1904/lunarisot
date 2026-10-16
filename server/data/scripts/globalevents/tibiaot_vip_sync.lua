-- TibiaOT: VIP bought on the website reaches characters that are already online, and VIP that runs out while
-- playing is taken away (outfit, mounts, regeneration), within about two minutes: every minute, plus the VIP time
-- cache (VipPerks.cacheSeconds). Before, both only happened at the next login. data/libs/systems/vip.lua
-- The same minute gives a loyalty title reached while playing (by the account's age, VIP bought on the website, a
-- refunded Founder pack): data/libs/systems/loyalty.lua (D78).
-- LunarisOT (the quality backlog chat, 2026-10-15; the quality review's (4), lesson L14): the online accounts' rows are
-- read in one query first (VipPerks.refreshAccounts; one query per account before), an account whose row could not be
-- read yet gets no loyalty change, and one character's error no longer ends the minute's pass for everyone (each
-- distinct error logged once a start, at most 20).
local vipSync = GlobalEvent("TibiaOT VIP Sync")
local loggedErrors, loggedCount = {}, 0

function vipSync.onThink(interval)
	local vip = VipPerks and VipPerks.enabled
	local players = Game.getPlayers()
	if VipPerks and VipPerks.refreshAccounts then
		VipPerks.refreshAccounts(players)
	end
	for _, player in ipairs(players) do
		local ok, err = pcall(function()
			if vip then
				player:syncVip(false)
			end
			if Loyalty and not player:getVipAccountData().unknown then
				player:updateLoyalty()
			end
		end)
		if not ok and not loggedErrors[tostring(err)] and loggedCount < 20 then
			loggedErrors[tostring(err)] = true
			loggedCount = loggedCount + 1
			logger.error("[VipSync] {}: {} (the same error is not logged again until the next start)", player:getName(), tostring(err))
		end
	end
	return true
end

vipSync:interval(60 * 1000)
vipSync:register()
