-- NPC-010: the banker's coin-change questions name the right amounts; the one-line guild deposit accepts a player
-- who has the money (checked when the tester is in a guild).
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
	local said = {}
	local originalSay = NpcHandler.say
	NpcHandler.say = function(self, message, ...)
		said[#said + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		return originalSay(self, message, ...)
	end
	local function heard(pattern)
		for _, line in ipairs(said) do
			if line:find(pattern, 1, true) then
				return true
			end
		end
		return false
	end
	local home = t.player:getPosition()
	local bank = t.player:getBankBalance()
	t.player:setBankBalance(100000)
	if not t.check(standNextTo(t, "Naji"), "standing next to Naji") then
		NpcHandler.say = originalSay
		t.player:setBankBalance(bank)
		return t.done()
	end
	local lines = { "hi", "change platinum", "gold", "3", "no", "change crystal", "2", "no" }
	local guild = t.player:getGuild()
	if guild then
		for _, l in ipairs({ "guild deposit 100", "no", "guild withdraw 100", "no" }) do
			lines[#lines + 1] = l
		end
	end
	t.talk(lines, function(t)
		t.check(heard("change 3 of your platinum coins into 300 gold coins"), "platinum -> gold question: 3 into 300")
		t.check(heard("change 2 of your crystal coins into 200 platinum coins"), "crystal -> platinum question: 2 into 200")
		if guild then
			t.check(heard("deposit 100 gold to your {guild account}"), "one-line guild deposit is accepted")
			t.check(not heard("withdraw %d gold"), "guild withdraw names the amount")
		else
			t.log("not in a guild: guild deposit/withdraw not tested")
		end
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		NpcHandler.say = originalSay
		t.player:setBankBalance(bank)
		t.after(1600, function(t)
			t.player:teleportTo(home)
			t.done()
		end)
	end, 900)
end
