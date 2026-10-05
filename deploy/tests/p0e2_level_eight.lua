-- run.ps1 -Server 2 -Bots 2 -Seconds 20 p0e2_level_eight
-- P0-E2 (2026-10-05), engine finding (10) / D4 (`i04-level-eight-gains`, owner D42 "it must not stay"): losing a level
-- takes back the gains of the level lost. Levels 2-8 are gained with the no-vocation gains (5/5/10), 9 and up with the
-- vocation's (a paladin 10/15/20). Bot Tester 2 (a level 8 paladin at the level's first point) goes 8 -> 9 -> 8 -> 7 ->
-- 8 by experience; every drop is checked in the same tick, before the Lua guard (LevelStats, which runs a tick after an
-- experience loss) could correct it, so the values are the engine's own. Before i04, 9 -> 8 left 190/100/480.
return function(t)
	local bot = Player("Bot Tester 2")
	if not t.check(bot ~= nil and bot:getLevel() == 8 and bot:getVocation():getId() == 3 and bot:getExperience() == Game.getExperienceForLevel(8), "Bot Tester 2 is online, a level 8 paladin at the level's first experience point") then
		return t.done()
	end
	local function stats(p)
		local capTotal = p:getCapacity()
		p:setCapacity(0)
		local base = capTotal - p:getCapacity()
		p:setCapacity(base)
		return string.format("%d/%d/%d", p:getBaseMaxHealth(), p:getBaseMaxMana(), base / 100)
	end
	local startExp = bot:getExperience()
	local start = stats(bot)
	t.check(start == "185/90/470", "at level 8: " .. start)

	local ok, err = pcall(function()
		bot:addExperience(Game.getExperienceForLevel(9) - bot:getExperience(), false)
		t.check(bot:getLevel() == 9 and stats(bot) == "195/105/490", "8 -> 9 adds the paladin's gains: " .. stats(bot) .. " (want 195/105/490)")
		bot:removeExperience(bot:getExperience() - startExp, false)
		t.check(bot:getLevel() == 8 and stats(bot) == "185/90/470", "9 -> 8 by an experience loss takes the paladin's gains back: " .. stats(bot) .. " (want 185/90/470; the old engine left 190/100/480)")
		bot:removeExperience(bot:getExperience() - Game.getExperienceForLevel(7), false)
		t.check(bot:getLevel() == 7 and stats(bot) == "180/85/460", "8 -> 7 takes the no-vocation gains back: " .. stats(bot) .. " (want 180/85/460)")
		bot:addExperience(startExp - bot:getExperience(), false)
		t.check(bot:getLevel() == 8 and stats(bot) == "185/90/470", "7 -> 8 adds the no-vocation gains: " .. stats(bot) .. " (want 185/90/470)")
	end)
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	end
	-- back where it started, whatever happened
	if bot:getExperience() > startExp then
		bot:removeExperience(bot:getExperience() - startExp, false)
	elseif bot:getExperience() < startExp then
		bot:addExperience(startExp - bot:getExperience(), false)
	end
	t.after(500, function(t)
		local b = Player("Bot Tester 2")
		t.check(b and b:getExperience() == startExp and b:getLevel() == 8 and stats(b) == "185/90/470", "Bot Tester 2 is back at level 8, " .. (b and stats(b) or "?") .. ", experience " .. (b and b:getExperience() or "?"))
		if b then
			b:addHealth(b:getMaxHealth())
			b:addMana(b:getMaxMana())
		end
		t.done()
	end)
end
