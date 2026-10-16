-- The quality backlog chat (2026-10-15, part A): the probe of deploy/tests/qb_rent_crash.ps1. Only ever copied into
-- that test's throwaway server folder (data/scripts), never into server/ or server2/. It reads qb_rent_phase.txt in the
-- working folder a few seconds after the start:
--   seed <p1> <h1> <h2> <p3> <h4>   the first house's rent due in the form the file before the fix kept it (the
--                         key-value store; the test makes the new table's row due in SQL), 5 crystal coins on the second
--                         house's floor, and the fourth house's state for the third character in that form (carried
--                         over by the fix: paid for 3 more days, 2 warnings)
--   kill                  at once, the first moment after the start: "[qb_rent_probe] kill now" (the test kills the
--                         process when it reads it: long before any save but the start's own)
--   check <h2>            the crystal coins on the second house's floor
local COIN = 3043

local probe = GlobalEvent("QbRentCrashProbe")

function probe.onStartup()
	local file = io.open("qb_rent_phase.txt", "r")
	local phase = file and file:read("*l") or ""
	if file then
		file:close()
	end
	if phase == "kill" then
		addEvent(function()
			logger.info("[qb_rent_probe] kill now")
		end, 0)
		return true
	end
	addEvent(function()
		local file = io.open("qb_rent_phase.txt", "r")
		if not file then
			return
		end
		local line = file:read("*l") or ""
		file:close()
		local words = {}
		for w in line:gmatch("%S+") do
			words[#words + 1] = w
		end
		if words[1] == "seed" then
			local p1, h1, h2, p3, h4 = tonumber(words[2]), tonumber(words[3]), tonumber(words[4]), tonumber(words[5]), tonumber(words[6])
			kv.scoped("tibiaot-house-rent"):set(tostring(h1), { owner = p1, paidUntil = os.time() - 1, warnings = 0 })
			kv.scoped("tibiaot-house-rent"):set(tostring(h4), { owner = p3, paidUntil = os.time() + 3 * 86400, warnings = 2 })
			local house = House(h2)
			local made, at, squares = nil, nil, 0
			-- (Canary makes a square from its map cache when it is first asked for: the house's squares near its entry are
			-- asked for here; the first floor square that takes the coins gets them, a house's squares include its walls)
			local exit = house and house:getExitPosition()
			for dx = -12, 12 do
				for dy = -12, 12 do
					local tile = exit and Tile(Position(exit.x + dx, exit.y + dy, exit.z))
					local owner = tile and tile:getHouse()
					if owner and owner:getId() == h2 then
						squares = squares + 1
						if not made then
							made = Game.createItem(COIN, 5, tile:getPosition())
							at = made and tile:getPosition() or nil
						end
					end
				end
			end
			logger.info("[qb_rent_probe] seeded: rent of house {} due, coins on house {}: {} ({} squares{}), rent {}", h1, h2, made and "yes" or "no", squares, at and string.format(", at %d %d %d", at.x, at.y, at.z) or "", House(h1) and House(h1):getRent() or -1)
		elseif words[1] == "check" then
			local house = House(tonumber(words[2]))
			local count = 0
			for _, tile in ipairs(house and house:getTiles() or {}) do
				for _, item in ipairs(tile:getItems() or {}) do
					if item:getId() == COIN then
						count = count + item:getCount()
					end
				end
			end
			logger.info("[qb_rent_probe] floor coins of house {}: {}", words[2], count)
		end
	end, 3000)
	return true
end

probe:register()
