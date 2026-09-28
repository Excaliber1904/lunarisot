-- Q2-007: Kilmaresh, Alyxo's cultist task. Kills count only while the task runs and stop at 300 (Alyxo takes exactly
-- 300); her last mission needs all three jobs delivered.
local KQ = Storage.Quest.U12_20.KilmareshQuest
local KEYS = { KQ.Twelve.Boss, KQ.Thirteen.Fafnar, KQ.Thirteen.Lyre, KQ.Thirteen.Presente, KQ.Fourteen.Remains }

local function standNextTo(t, name)
	local p = Npc(name):getPosition()
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		local target = Position(p.x + d[1], p.y + d[2], p.z)
		t.player:teleportTo(target)
		if t.player:getPosition() == target then
			return true
		end
	end
end

return function(t)
	local saved = {}
	for _, key in ipairs(KEYS) do
		saved[key] = t.player:getStorageValue(key)
	end
	local emblems = t.player:getItemCount(31574)
	local home = t.player:getPosition()
	local event = t.capture("data-otservbr-global/scripts/quests/kilmaresh_quest/creaturescripts_fafnar.lua")[1]
	local gladiator = Game.createMonster("Burning Gladiator", Position(33380, 31537, 11), true, true) -- an open cave (Feroxa's arena)
	local function kill(value)
		t.player:setStorageValue(KQ.Thirteen.Fafnar, value)
		event.onDeath(gladiator, nil, t.player, t.player)
		return t.player:getStorageValue(KQ.Thirteen.Fafnar)
	end
	t.check(kill(-1) == -1, "no task: kills are not counted")
	t.check(kill(299) == 300, "during the task: counted up to 300")
	t.check(kill(300) == 300, "done: a kill more stays at 300 (Alyxo takes exactly 300)")
	t.check(kill(301) == 301, "reported: later kills do not change it")
	gladiator:remove()

	t.player:setStorageValue(KQ.Twelve.Boss, 4)
	t.player:setStorageValue(KQ.Thirteen.Fafnar, 300)
	t.player:setStorageValue(KQ.Thirteen.Lyre, 2)
	t.player:setStorageValue(KQ.Thirteen.Presente, 1)
	if not t.check(standNextTo(t, "Alyxo"), "standing next to Alyxo") then
		return t.done()
	end
	t.talk({ "hi", "report", "yes", "mission", "yes" }, function(t)
		t.check(t.player:getStorageValue(KQ.Thirteen.Fafnar) == 301, "Alyxo takes the 300 cultists")
		t.check(t.player:getStorageValue(KQ.Fourteen.Remains) ~= 1, "last mission refused while the lyre and tortoise are missing")
		t.player:setStorageValue(KQ.Thirteen.Lyre, 4)
		t.player:setStorageValue(KQ.Thirteen.Presente, 3)
		t.talk({ "hi", "mission", "yes" }, function(t) -- "hi" is ignored while talking; the rest goes to the NPC channel
			t.check(t.player:getStorageValue(KQ.Fourteen.Remains) == 1 and t.player:getItemCount(31574) == emblems + 1, "with all three jobs: last mission done (Sunray Emblem)")
			t.player:say("bye", TALKTYPE_PRIVATE_PN)
			for key, value in pairs(saved) do
				t.player:setStorageValue(key, value)
			end
			t.player:removeItem(31574, t.player:getItemCount(31574) - emblems)
			t.after(1500, function(t)
				t.player:teleportTo(home)
				t.done()
			end)
		end, 800)
	end, 800)
end
