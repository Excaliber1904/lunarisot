-- Q2-014: Grave Danger, a lich-knight boss killed before the quest started still counts for its grave after the
-- quest starts (the grave counted only on the first kill ever).
local G = Storage.Quest.U12_20.GraveDanger
local KEYS = { G.Questline, G.Bosses.DukeKrule.Killed, G.Graves.Thais, G.Graves.Progress }

return function(t)
	local saved = {}
	for _, key in ipairs(KEYS) do
		saved[key] = t.player:getStorageValue(key)
	end
	local event = t.capture("data-otservbr-global/scripts/quests/grave_danger_quest/creaturescripts_boss_kill.lua")[1]
	local function killKrule()
		local krule = Game.createMonster("Duke Krule", Position(33380, 31537, 11), true, true)
		doTargetCombatHealth(t.player, krule, COMBAT_PHYSICALDAMAGE, -10, -10, CONST_ME_NONE, ORIGIN_SPELL)
		local ok, err = pcall(event.onDeath, krule, nil, t.player, t.player)
		krule:remove()
		return ok, err
	end

	-- killed before the quest
	for _, key in ipairs(KEYS) do
		t.player:setStorageValue(key, -1)
	end
	local ok, err = killKrule()
	t.check(ok, "kill before the quest: no Lua error " .. (ok and "" or tostring(err)))
	t.check(t.player:getStorageValue(G.Bosses.DukeKrule.Killed) == 1, "the kill is recorded")
	-- Jack Springer "late": quest started, graves reset
	t.player:setStorageValue(G.Questline, 1)
	t.player:setStorageValue(G.Graves.Thais, 0)
	t.player:setStorageValue(G.Graves.Progress, 0)
	killKrule()
	t.check(t.player:getStorageValue(G.Graves.Thais) == 1 and t.player:getStorageValue(G.Graves.Progress) == 1, "after the quest start the next kill counts for the Thais grave (progress 1)")
	killKrule()
	t.check(t.player:getStorageValue(G.Graves.Progress) == 1, "a further kill does not count twice")

	for key, value in pairs(saved) do
		t.player:setStorageValue(key, value)
	end
	t.done()
end
