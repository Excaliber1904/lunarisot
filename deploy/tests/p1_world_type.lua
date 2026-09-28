-- Phase 1: world 1 is Optional-PvP (worldType "no-pvp"): players cannot hurt each other outside arenas, as on
-- real Tibia's Optional PvP worlds. Bot Tester 1 hits Bot Tester 2 through the normal combat path outside a
-- protection zone; on an Open PvP world the hit lands (so this test fails there; checked 2026-09-28). Needs 2 bots with
-- secure mode off: $env:TIBIAOT_BOT_SECURE = '0'; deploy\tests\run.ps1 -Bots 2 -Seconds 35 p1_world_type
return function(t)
	local a, b = Player("Bot Tester 1"), Player("Bot Tester 2")
	if not t.check(a ~= nil and b ~= nil, "Bot Tester 1 and 2 are online") then
		return t.done()
	end
	t.check(Game.getWorldType() == WORLD_TYPE_NO_PVP, "Game.getWorldType() is WORLD_TYPE_NO_PVP (" .. tostring(Game.getWorldType()) .. ")")
	t.check(configManager.getString(configKeys.WORLD_TYPE) == "no-pvp", "config worldType is no-pvp")
	local protection = configManager.getNumber(configKeys.PROTECTION_LEVEL)
	t.check(a:getLevel() > protection and b:getLevel() > protection, "both bots are above the protection level " .. protection)

	local posA, posB = Position(32312, 32122, 7), Position(32313, 32122, 7)
	a:teleportTo(posA)
	-- wait out loginProtectionTime (10 s after the bots' login nobody can attack them)
	t.after(math.max(1600, configManager.getNumber(configKeys.LOGIN_PROTECTION_TIME) + 1000), function(t)
		local b = Player("Bot Tester 2")
		b:teleportTo(posB)
		t.after(1600, function(t)
			local a, b = Player("Bot Tester 1"), Player("Bot Tester 2")
			local outside = not Tile(a:getPosition()):hasFlag(TILESTATE_PROTECTIONZONE) and not Tile(b:getPosition()):hasFlag(TILESTATE_PROTECTIONZONE)
			t.check(outside and a:getPosition() == posA and b:getPosition() == posB, "both bots stand outside a protection zone")
			b:addHealth(b:getMaxHealth())
			t.check(not a:hasSecureMode(), "the attacking bot has secure mode off (TIBIAOT_BOT_SECURE=0)")
			local before = b:getHealth()
			doTargetCombatHealth(a, b, COMBAT_ENERGYDAMAGE, -50, -50, CONST_ME_NONE) -- energy: armor cannot absorb it
			local after = b:getHealth()
			t.check(after == before, string.format("a player hit on a player does nothing (health %d -> %d)", before, after))
			b:addHealth(b:getMaxHealth())
			a:setSkull(SKULL_NONE)
			a:teleportTo(a:getTown():getTemplePosition())
			t.after(1600, function(t)
				local b = Player("Bot Tester 2")
				if b then
					b:teleportTo(b:getTown():getTemplePosition())
				end
				t.done()
			end)
		end)
	end)
end
