-- The GM shortcuts in deploy/LION-SANCTUM-PLAYTEST.md (second round), part 3 of 3 (see pg2_setup).
return function(t)
	local god, bot = t.player, Player("Bot Tester 1")
	local s = PlaytestGuideTest2
	if not t.check(s ~= nil and bot ~= nil, "part 1 ran and Bot Tester 1 is online") then
		return t.done()
	end
	t.check(god:getPosition() == Position(33138, 32353, 5), "/pos 33138, 32353, 5: GOD stands on top of the Lion's Rock")
	t.check(bot:canFightBoss("Yirkas Blue Scales"), "/clearcooldown Yirkas Blue Scales, Bot Tester 1: it can fight Yirkas again")
	t.check(not bot:hasAchievement(510), "/removeachievement Bot Tester 1, 510: Drama in Darama is gone")
	god:teleportTo(s.godHome)
	if s.cooldown == nil then
		bot:kv():remove("boss.cooldown.1982")
	else
		bot:kv():set("boss.cooldown.1982", s.cooldown)
	end
	if s.achievement and not bot:hasAchievement(510) then
		bot:addAchievement(510)
	end
	t.check(god:getPosition() == s.godHome and bot:kv():get("boss.cooldown.1982") == s.cooldown and bot:hasAchievement(510) == s.achievement, "GOD home, Bot Tester 1's cooldown and achievements as before")
	PlaytestGuideTest2 = nil
	t.done()
end
