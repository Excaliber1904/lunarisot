-- Phase 1: quality of life. autoLoot on (players opt in with !autoloot on/all/off; it uses the client's Quick Loot on
-- the corpse), autoBank off (real Tibia: loot and NPC sales stay gold, the gold pouch exists), server save 06:00
-- server time (the VPS runs on US Eastern), prey / task hunting / boosted boss as in real Tibia. Needs 1 bot.
local candidates = { "rotworm", "wolf", "rat", "cave rat", "troll", "orc", "bug", "spider", "snake" }

local function sureDrop()
	for _, name in ipairs(candidates) do
		local mType = MonsterType(name)
		if mType then
			for _, loot in ipairs(mType:getLoot()) do
				if loot.chance >= 100000 and (loot.maxCount or 1) >= 1 then
					return name, loot.itemId
				end
			end
		end
	end
end

return function(t)
	t.check(configManager.getBoolean(configKeys.AUTOLOOT), "autoLoot is on")
	t.check(not configManager.getBoolean(configKeys.AUTOBANK), "autoBank is off")
	t.check(configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME) == "06:00:00" and configManager.getBoolean(configKeys.GLOBAL_SERVER_SAVE_SHUTDOWN), "daily server save and restart at 06:00 server time")
	t.check(configManager.getBoolean(configKeys.PREY_ENABLED) and configManager.getBoolean(configKeys.TASK_HUNTING_ENABLED) and configManager.getBoolean(configKeys.BOOSTED_BOSS_SLOT), "prey, task hunting and the boosted boss are on")

	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local command = t.capture("data/scripts/talkactions/player/auto_loot.lua")[1]
	for _, case in ipairs({ { "all", 2 }, { "off", 0 }, { "on", 1 } }) do
		command.onSay(bot, "!autoloot", case[1])
		t.check(bot:getFeature(Features.AutoLoot) == case[2], "!autoloot " .. case[1] .. " -> " .. case[2])
	end

	-- a real kill: the loot goes to the bot without opening the corpse
	local name, itemId = sureDrop()
	if not t.check(name ~= nil, "found a monster with a 100% drop (" .. tostring(name) .. ", item " .. tostring(itemId) .. ")") then
		return t.done()
	end
	bot:teleportTo(Position(32312, 32122, 7))
	t.after(1600, function(t)
		local bot = Player("Bot Tester 1")
		local before = bot:getItemCount(itemId)
		local monster = Game.createMonster(name, Position(32313, 32122, 7), false, true)
		if not t.check(monster ~= nil, "created a " .. name .. " next to the bot") then
			return t.done()
		end
		doTargetCombatHealth(bot, monster, COMBAT_PHYSICALDAMAGE, -100000, -100000, CONST_ME_NONE)
		t.after(1500, function(t)
			local bot = Player("Bot Tester 1")
			local after = bot:getItemCount(itemId)
			t.check(after > before, string.format("the %s's %s went straight to the bot (%d -> %d)", name, ItemType(itemId):getName(), before, after))
			bot:removeItem(itemId, after - before)
			bot:setFeature(Features.AutoLoot, 0)
			bot:teleportTo(bot:getTown():getTemplePosition())
			t.done()
		end)
	end)
end
