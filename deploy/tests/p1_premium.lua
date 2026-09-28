-- Phase 1: everyone is premium (freePremium = true, owner decision D5; closes audit item NPC-021). "Web Tester" is on an
-- account with no premium time and must still count as premium (boats, carpets, spells, promotion, market, depot).
-- VIP stays a separate, paid status. Run with deploy\tests\p1_premium.ps1 (it logs Web Tester in).
return function(t)
	t.check(configManager.getBoolean(configKeys.FREE_PREMIUM), "freePremium is on")
	local p = Player("Web Tester")
	if not t.check(p ~= nil, "Web Tester (account without premium time) is online") then
		return t.done()
	end
	-- Phase 2: every account is kept at a year of premium days at login (data/libs/systems/vip.lua), because Canary
	-- tells the client "premium until now + (days + 1)": with 0 days the character list showed "1 day left".
	t.check(p:getPremiumDays() >= VipPerks.freePremiumDays - 1, "Web Tester's account was kept at a year of premium (" .. p:getPremiumDays() .. " days)")
	t.check(p:isPremium(), "Web Tester counts as premium")
	t.check(not p:isVip(), "Web Tester is not VIP (premium days are not VIP)")
	local lastSeen = p:getLastLoginSaved()
	t.log("Web Tester level " .. p:getLevel() .. ", vocation " .. p:getVocation():getName() .. ", last login " .. lastSeen)
	t.done()
end
