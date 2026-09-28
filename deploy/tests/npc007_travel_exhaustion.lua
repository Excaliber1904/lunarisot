-- NPC-007: booking a boat within 3 seconds of the last trip is refused before the fare is taken; afterwards it works.
local function standNextTo(t, name)
	local npc = Npc(name)
	if not npc then
		return false
	end
	local p = npc:getPosition()
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		local target = Position(p.x + d[1], p.y + d[2], p.z)
		t.player:teleportTo(target)
		if t.player:getPosition() == target then
			return true
		end
	end
end

return function(t)
	local home = t.player:getPosition()
	local bank = t.player:getBankBalance()
	t.player:setBankBalance(100000)
	if not t.check(standNextTo(t, "Captain Bluebear"), "standing next to Captain Bluebear") then
		t.player:setBankBalance(bank)
		return t.done()
	end
	local start = t.player:getPosition()
	local money = t.player:getMoney() + t.player:getBankBalance()
	t.player:kv():set("npc-exhaustion", os.time() + 60)
	t.talk({ "hi", "carlin", "yes" }, function(t)
		t.check(t.player:getMoney() + t.player:getBankBalance() == money, "exhausted: no fare taken")
		t.check(t.player:getPosition() == start, "exhausted: still on the pier")
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.player:kv():set("npc-exhaustion", 0)
		t.after(1600, function(t)
			t.talk({ "hi", "carlin", "yes" }, function(t)
				t.check(t.player:getPosition() ~= start, "not exhausted: travelled (" .. t.player:getPosition():toString() .. ")")
				t.check(IsTravelFree() or t.player:getMoney() + t.player:getBankBalance() < money, "not exhausted: fare taken (free travel: " .. tostring(IsTravelFree()) .. ")")
				t.player:kv():set("npc-exhaustion", 0)
				t.player:setBankBalance(bank)
				t.after(1600, function(t)
					t.player:teleportTo(home)
					t.done()
				end)
			end, 900)
		end)
	end, 900)
end
