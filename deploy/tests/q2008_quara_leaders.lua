-- Q2-008: In Service of Yalahar, a quara leader kill advances mission 7 only for players on it (Questline 40/41);
-- others keep their progress.
local Y = Storage.Quest.U8_4.InServiceOfYalahar
local KEYS = { Y.Questline, Y.QuaraState, Y.Mission07, Y.QuaraInky }

return function(t)
	local saved = {}
	for _, key in ipairs(KEYS) do
		saved[key] = t.player:getStorageValue(key)
	end
	local event = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/quara_leader_kill.lua")[1]
	local function killInky(questline)
		t.player:setStorageValue(Y.Questline, questline)
		t.player:setStorageValue(Y.QuaraInky, -1)
		t.player:setStorageValue(Y.Mission07, -1)
		local inky = Game.createMonster("Inky", Position(33380, 31537, 11), true, true)
		doTargetCombatHealth(t.player, inky, COMBAT_PHYSICALDAMAGE, -10, -10, CONST_ME_NONE, ORIGIN_SPELL) -- a damage entry
		local ok, err = pcall(event.onDeath, inky)
		inky:remove()
		t.check(ok, "Inky's death (Questline " .. questline .. "): no Lua error " .. (ok and "" or tostring(err)))
		return t.player:getStorageValue(Y.Questline)
	end
	t.check(killInky(50) == 50, "a player past mission 7 keeps Questline 50")
	t.check(killInky(30) == 30, "a player before mission 7 keeps Questline 30")
	t.check(killInky(40) == 41 and t.player:getStorageValue(Y.Mission07) == 4 and t.player:getStorageValue(Y.QuaraInky) == 1, "a player on mission 7 advances to 41")
	for key, value in pairs(saved) do
		t.player:setStorageValue(key, value)
	end
	t.done()
end
