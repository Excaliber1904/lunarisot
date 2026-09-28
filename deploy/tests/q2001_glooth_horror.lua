-- Q2-001: each Glooth Horror stage must split into two of the next stage when it dies (up to Empowered).
local ROOM = Position(33555, 31956, 15)
local STAGES = { "Feeble Glooth Horror", "Weakened Glooth Horror", "Glooth Horror", "Strong Glooth Horror", "Empowered Glooth Horror" }

local function roomMonsters()
	local found = {}
	for _, creature in ipairs(Game.getSpectators(ROOM, false, false, 13, 13, 13, 13)) do
		if creature:isMonster() then
			table.insert(found, creature)
		end
	end
	return found
end

local function clearRoom()
	for _, monster in ipairs(roomMonsters()) do
		monster:remove()
	end
end

return function(t)
	local event = t.capture("data-otservbr-global/scripts/quests/hero_of_rathleton/creaturescripts_glooth_horror.lua")[1]
	clearRoom()
	for i = 1, #STAGES - 1 do
		local monster = Game.createMonster(STAGES[i], ROOM, true, true)
		if t.check(monster ~= nil, "created " .. STAGES[i]) then
			local ok, err = pcall(event.onDeath, monster, nil, t.player, t.player, false, false)
			t.check(ok, STAGES[i] .. " death: no Lua error " .. (ok and "" or tostring(err)))
			monster:remove()
			local next = 0
			for _, other in ipairs(roomMonsters()) do
				if other:getName() == STAGES[i + 1] then
					next = next + 1
				end
			end
			t.check(next == 2, STAGES[i] .. " split into 2 " .. STAGES[i + 1] .. " (got " .. next .. ")")
		end
		clearRoom()
	end
	t.done()
end
