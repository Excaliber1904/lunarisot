-- Tool: a rescue step run by hand (run.ps1 bots_home), not a check: no runner calls it (R1, 2026-10-16).
-- Puts every online "Bot Tester N" back in its town's temple and removes the monsters next to where it stood, so a bot
-- left outside after a test (e.g. a wolf kept Bot Tester 1 in fight after the feasibility run, 2026-10-02) can log
-- out instead of dying. Run: deploy\tests\run.ps1 bots_home
return function(t)
	local moved = 0
	for i = 1, 10 do
		local bot = Player("Bot Tester " .. i)
		if bot then
			local from = bot:getPosition()
			local removed = 0
			for _, creature in ipairs(Game.getSpectators(from, false, false, 3, 3, 3, 3)) do
				if creature:isMonster() then
					creature:remove()
					removed = removed + 1
				end
			end
			local temple = bot:getTown():getTemplePosition()
			bot:teleportTo(temple)
			bot:removeCondition(CONDITION_INFIGHT)
			-- full health and mana again (a disconnected bot stays in the game until the idle kick saves it)
			bot:addHealth(bot:getMaxHealth() - bot:getHealth())
			bot:addMana(bot:getMaxMana() - bot:getMana())
			t.log(string.format("%s: from %d,%d,%d to the temple %d,%d,%d, %d monster(s) removed, health %d/%d", bot:getName(), from.x, from.y, from.z, temple.x, temple.y, temple.z, removed, bot:getHealth(), bot:getMaxHealth()))
			moved = moved + 1
		end
	end
	t.check(true, string.format("%d bot(s) put back in a temple", moved))
	t.done()
end
