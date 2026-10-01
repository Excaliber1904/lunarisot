-- Part 3 of the spells-by-level check (see pp2_spells_setup.lua): puts "Bot Tester 1" back (vocation, experience,
-- magic level), full health and mana. Needs 1 bot.
return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local kv = bot:kv():scoped("tibiaot-test-spells")
	local vocation, experience = kv:get("vocation"), kv:get("experience")
	if t.check(vocation ~= nil and experience ~= nil, "the saved values exist") then
		bot:setVocation(Vocation(vocation))
		local diff = experience - bot:getExperience()
		if diff > 0 then
			bot:addExperience(diff, false)
		elseif diff < 0 then
			bot:removeExperience(-diff, false)
		end
		t.check(bot:getVocation():getId() == vocation and bot:getExperience() == experience, "vocation " .. bot:getVocation():getId() .. ", experience " .. bot:getExperience())
		kv:remove("vocation")
		kv:remove("experience")
		kv:remove("magic")
	end
	bot:addHealth(bot:getMaxHealth())
	bot:addMana(bot:getMaxMana())
	bot:save()
	t.done()
end
