-- NPC-022: after mission 2 of The New Frontier the Farmine steamship costs 50 gold less (Brodrosch: 160 instead of 210).
local function standNextTo(t, name)
	local npc = Npc(name)
	if not npc then
		return false
	end
	local p = npc:getPosition()
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 } }) do
		local target = Position(p.x + d[1], p.y + d[2], p.z)
		t.player:teleportTo(target)
		if t.player:getPosition() == target then
			return true
		end
	end
end

return function(t)
	local key = Storage.Quest.U8_54.TheNewFrontier.Mission02[1]
	local first = Storage.Quest.U8_54.TheNewFrontier.FarmineFirstTravel
	local saved, savedFirst = t.player:getStorageValue(key), t.player:getStorageValue(first)
	t.player:setStorageValue(first, 1) -- (the first time Brodrosch tells about Farmine instead)
	local home = t.player:getPosition()
	local bank = t.player:getBankBalance()
	t.player:setBankBalance(100000)
	t.player:setStorageValue(key, 4)
	t.player:kv():set("npc-exhaustion", 0)
	if not t.check(standNextTo(t, "Brodrosch"), "standing next to Brodrosch") then
		t.player:setStorageValue(key, saved)
		t.player:setStorageValue(first, savedFirst)
		t.player:setBankBalance(bank)
		return t.done()
	end
	local money = t.player:getMoney() + t.player:getBankBalance()
	t.talk({ "hi", "farmine", "yes" }, function(t)
		local paid = money - (t.player:getMoney() + t.player:getBankBalance())
		t.check(paid == 160, "Brodrosch -> Farmine with the discount: " .. paid .. " gold")
		t.player:setStorageValue(key, saved)
		t.player:setStorageValue(first, savedFirst)
		t.player:setBankBalance(bank)
		t.player:kv():set("npc-exhaustion", 0)
		t.after(1600, function(t)
			t.player:teleportTo(home)
			t.done()
		end)
	end, 900)
end
