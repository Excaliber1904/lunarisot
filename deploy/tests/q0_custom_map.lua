-- Q0 step 6 (2026-10-05): the custom-map switch-on proof. Needs toggleMapCustom = true (deploy/config-settings.lua)
-- and the test map from deploy/tests/custom-map/make-test-map.php in world/custom, then a Canary restart. Checks that
-- the test map's tiles, monster file and NPC file loaded, that OTServBR's own custom map ('#' prefix) did not, and that
-- a player on the test map stays there through the off-map login guard (tibiaot_map_fixes.lua) and stays online.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Restart -Bots 1 -Seconds 40 q0_custom_map
return function(t)
	local X1, Y1, X2, Y2, Z = 32200, 33140, 32204, 33144, 7
	local tiles, grass, free = 0, 0, {}
	for x = X1, X2 do
		for y = Y1, Y2 do
			local tile = Tile(Position(x, y, Z))
			if tile then
				tiles = tiles + 1
				local ground = tile:getGround()
				if ground and ground:getId() == 4526 then
					grass = grass + 1
				end
				if not tile:getTopCreature() then
					free[#free + 1] = Position(x, y, Z)
				end
			end
		end
	end
	t.check(tiles == 25 and grass == 25, string.format("the test map's 25 tiles loaded with their grass (%d tiles, %d grass)", tiles, grass))

	local rabbit, trooper = false, false
	for _, creature in ipairs(Game.getSpectators(Position(32202, 33142, Z), false, false, 3, 3, 3, 3)) do
		rabbit = rabbit or (creature:isMonster() and creature:getName() == "Rabbit")
		trooper = trooper or (creature:isNpc() and creature:getName() == "Gnome Trooper")
	end
	t.check(rabbit, "its monster file spawned the Rabbit")
	t.check(trooper, "its NPC file spawned the Gnome Trooper")
	t.check(Tile(Position(1054, 1040, 7)) == nil, "OTServBR's custom map stays off ('#'): its Event Room (1054,1040,7) has no tile")

	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") or not t.check(#free >= 1, "a free tile on the test map") then
		return t.done()
	end
	local home, spot = bot:getPosition(), free[1]
	bot:teleportTo(spot)
	t.check(bot:getPosition() == spot, "Bot Tester 1 stands on the test map")
	local guard
	for _, object in ipairs(t.capture("data-otservbr-global/scripts/globalevents/tibiaot_map_fixes.lua")) do
		if object.kind == "CreatureEvent" then
			guard = object
		end
	end
	t.check(guard and guard.onLogin(bot) == true and bot:getPosition() == spot, "the off-map login guard leaves a player there alone")
	t.after(4000, function(t)
		local again = Player("Bot Tester 1")
		t.check(again ~= nil and again:getPosition() == spot, "4 s later Bot Tester 1 is still online on the test map (its client took the tiles)")
		if again then
			again:teleportTo(home)
		end
		t.done()
	end)
end
