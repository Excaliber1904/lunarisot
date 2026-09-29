-- Phase 3 (#3 A): rerolling the prey creature list costs 150 gold per level, as in real Tibia (TibiaWiki, Prey System;
-- Canary's default was 200); the hunting-task list stays at 200 (owner decision). The price the client shows is
-- level x this value (Player::getPreyRerollPrice).
return function(t)
	local prey = configManager.getNumber(configKeys.PREY_REROLL_PRICE_LEVEL)
	local task = configManager.getNumber(configKeys.TASK_HUNTING_REROLL_PRICE_LEVEL)
	t.check(prey == 150, "prey list reroll: " .. tostring(prey) .. " gold per level (level 300: " .. tostring(prey * 300) .. " gold)")
	t.check(task == 200, "hunting-task list reroll: " .. tostring(task) .. " gold per level")
	t.check(configManager.getNumber(configKeys.PREY_BONUS_TIME) == 2 * 60 * 60 and configManager.getNumber(configKeys.PREY_FREE_REROLL_TIME) == 20 * 60 * 60, "prey bonus 2 hours, free list reroll every 20 hours (real Tibia)")
	t.done()
end
