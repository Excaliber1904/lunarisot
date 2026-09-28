-- Q3-002: What a Foolish Quest, mission 9: Sam hands out the contract, it can be signed with the magical inkwell, and
-- Sam takes it back signed (Contract = 1, what Bozo checks).
local W = Storage.Quest.U8_1.WhatAFoolishQuest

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
	local saved = { t.player:getStorageValue(W.Questline), t.player:getStorageValue(W.Contract) }
	local home = t.player:getPosition()
	local counts = { [127] = t.player:getItemCount(127), [128] = t.player:getItemCount(128), [129] = t.player:getItemCount(129) }
	t.player:setStorageValue(W.Questline, 29)
	t.player:setStorageValue(W.Contract, -1)
	if not t.check(standNextTo(t, "Sam"), "standing next to Sam") then
		return t.done()
	end
	t.talk({ "hi", "2000 steel shields", "yes", "yes" }, function(t)
		t.check(t.player:getItemCount(129) == counts[129] + 1 and t.player:getStorageValue(W.Contract) == 0, "Sam hands out the contract (Contract = 0)")
		local contract = t.player:getItemById(129, true)
		local inkwell = t.player:addItem(127, 1)
		local action = t.capture("data-otservbr-global/scripts/quests/what_a_foolish_quest/action_contract.lua")[1]
		local signed = contract and action.onUse(t.player, inkwell, inkwell:getPosition(), contract, contract:getPosition(), false)
		t.check(signed and t.player:getItemCount(128) == counts[128] + 1, "the magical inkwell signs the contract")
		t.talk({ "hi", "contract", "yes" }, function(t)
			t.check(t.player:getStorageValue(W.Contract) == 1 and t.player:getItemCount(128) == counts[128], "Sam takes the signed contract (Contract = 1)")
			t.player:say("bye", TALKTYPE_PRIVATE_PN)
			t.player:setStorageValue(W.Questline, saved[1])
			t.player:setStorageValue(W.Contract, saved[2])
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
