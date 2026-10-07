-- Q3-007: Explorer Society. The finding chests and the pickaxe hand-in only act on their own step; they no longer
-- throw an advanced explorer back.
local ES = Storage.Quest.U7_6.ExplorerSociety
local KEYS = { ES.QuestLine, ES.JoiningTheExplorers, ES.TheBonelordSecret, 14029, 14030 }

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
	local counts = { [4834] = t.player:getItemCount(4834), [4846] = t.player:getItemCount(4846), [4845] = t.player:getItemCount(4845) }
	local home = t.player:getPosition()
	local chests = t.capture("data-otservbr-global/scripts/quests/the_explorer_society/actions_findings.lua")[1]

	-- an advanced explorer (who skipped Uzgod) opens the brooch chest
	t.player:setStorageValue(ES.QuestLine, 40)
	t.player:setStorageValue(ES.JoiningTheExplorers, 5)
	t.player:setStorageValue(14029, -1)
	chests.onUse(t.player, { uid = 14029 }, home, nil, home, false)
	t.check(t.player:getStorageValue(ES.QuestLine) == 40 and t.player:getStorageValue(ES.JoiningTheExplorers) == 5, "brooch chest off its step: progress kept (QuestLine 40)")

	-- the parchment chest on its step
	t.player:setStorageValue(ES.QuestLine, 30)
	t.player:setStorageValue(ES.TheBonelordSecret, 30)
	t.player:setStorageValue(14030, -1)
	chests.onUse(t.player, { uid = 14030 }, home, nil, home, false)
	-- (P0-D: the wrinkled parchment is 4846, TibiaWiki; it was 173, a plain "parchment")
	t.check(t.player:getStorageValue(ES.TheBonelordSecret) == 31 and t.player:getItemCount(4846) == counts[4846] + 1, "parchment chest on its step: the wrinkled parchment found")

	-- the pickaxe hand-in at Angus
	t.player:setStorageValue(ES.QuestLine, 40)
	t.player:setStorageValue(ES.JoiningTheExplorers, 5)
	t.player:addItem(4845, 1)
	if not t.check(standNextTo(t, "Angus"), "standing next to Angus") then
		return t.done()
	end
	t.talk({ "hi", "pickaxe", "yes" }, function(t)
		t.check(t.player:getStorageValue(ES.QuestLine) == 40 and t.player:getItemCount(4845) == counts[4845] + 1, "an advanced explorer's pickaxe does not reset the questline")
		t.player:setStorageValue(ES.QuestLine, 1)
		t.player:setStorageValue(ES.JoiningTheExplorers, 1)
		t.talk({ "hi", "pickaxe", "yes" }, function(t)
			t.check(t.player:getStorageValue(ES.JoiningTheExplorers) == 5 and t.player:getStorageValue(ES.QuestLine) == 5, "on the pickaxe mission the hand-in still works")
			t.player:say("bye", TALKTYPE_PRIVATE_PN)
			for key, value in pairs(saved) do
				t.player:setStorageValue(key, value)
			end
			for id, count in pairs(counts) do
				local extra = t.player:getItemCount(id) - count
				if extra > 0 then
					t.player:removeItem(id, extra)
				end
			end
			t.after(1500, function(t)
				t.player:teleportTo(home)
				t.done()
			end)
		end, 900)
	end, 900)
end
