-- The GM shortcuts in deploy/LION-SANCTUM-PLAYTEST.md (second round), said by GOD's real client, part 1 of 3:
--   run.ps1 -Bots 1 -Seconds 30 pg2_setup "@say /pos 33138, 32353, 5" "@say /clearcooldown Yirkas Blue Scales, Bot Tester 1" "@say /removeachievement Bot Tester 1, 510" pg2_check
-- Bot Tester 1 gets a Yirkas cooldown and the achievement Drama in Darama (510) to be taken away by the commands.
return function(t)
	local god, bot = t.player, Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	PlaytestGuideTest2 = { godHome = god:getPosition(), cooldown = bot:kv():get("boss.cooldown.1982"), achievement = bot:hasAchievement(510) }
	bot:setBossCooldown("Yirkas Blue Scales", os.time() + 72000)
	bot:addAchievement(510)
	t.check(not bot:canFightBoss("Yirkas Blue Scales") and bot:hasAchievement(510), "Bot Tester 1 waits 20 hours for Yirkas and has Drama in Darama")
	t.done()
end
