-- Q1-018: a Death Dragon killed next to Ragiaz is revived; with a Bone Capsule present it is not.
local function countDragons(center)
	local n = 0
	for _, s in ipairs(Game.getSpectators(center, false, false, 6, 6, 6, 6)) do
		if s:isMonster() and s:getName():lower() == "death dragon" then
			n = n + 1
		end
	end
	return n
end

local function kill(t, monster)
	monster:addHealth(-(monster:getHealth() - 10))
	doTargetCombatHealth(t.player, monster, COMBAT_PHYSICALDAMAGE, -5000, -5000, CONST_ME_NONE)
end

return function(t)
	local p = t.player:getPosition()
	local center = Position(p.x + 3, p.y, p.z)
	local ragiaz = Game.createMonster("Ragiaz", Position(p.x + 4, p.y + 1, p.z), false, true)
	local dragon = Game.createMonster("Death Dragon", center, false, true)
	if not t.check(ragiaz and dragon, "Ragiaz and a Death Dragon created") then
		return t.done()
	end
	ragiaz:setMaster(nil)
	kill(t, dragon)
	t.after(1800, function(t)
		t.check(countDragons(center) == 1, "revived (" .. countDragons(center) .. " death dragon)")
		for _, s in ipairs(Game.getSpectators(center, false, false, 6, 6, 6, 6)) do
			if s:isMonster() and s:getName():lower() == "death dragon" then
				s:remove()
			end
		end
		local capsule = Game.createMonster("Bone Capsule", Position(p.x + 2, p.y + 1, p.z), false, true)
		local second = Game.createMonster("Death Dragon", center, false, true)
		kill(t, second)
		t.after(1800, function(t)
			t.check(countDragons(center) == 0, "with a Bone Capsule: not revived")
			for _, s in ipairs(Game.getSpectators(center, false, false, 6, 6, 6, 6)) do
				local n = s:isMonster() and s:getName():lower()
				if n == "death dragon" or n == "bone capsule" or n == "ragiaz" then
					s:remove()
				end
			end
			t.done()
		end)
	end)
end
