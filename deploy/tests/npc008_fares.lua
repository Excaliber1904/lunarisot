-- NPC-008: boat and carpet fares as in Tibia (a trip is booked and the money taken is compared).
local function standNextTo(t, name)
	local npc = Npc(name)
	if not npc then
		return false
	end
	local p = npc:getPosition()
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 } }) do
		local target = Position(p.x + d[1], p.y + d[2], p.z)
		t.player:teleportTo(target)
		if t.player:getPosition() == target then
			return true
		end
	end
end

local trips = {
	{ npc = "Petros", to = "venore", fare = 60 },
	{ npc = "Petros", to = "port hope", fare = 180 },
	{ npc = "Captain Breezelda", to = "carlin", fare = 110 },
	{ npc = "Captain Gulliver", to = "krailos", fare = 60 },
	{ npc = "Chemar", to = "edron", fare = 40 },
}

return function(t)
	local home = t.player:getPosition()
	local bank = t.player:getBankBalance()
	t.player:setBankBalance(100000)
	local i = 0
	local function nextTrip(t)
		i = i + 1
		local trip = trips[i]
		if not trip then
			t.player:setBankBalance(bank)
			t.player:teleportTo(home)
			return t.done()
		end
		t.player:kv():set("npc-exhaustion", 0)
		if not t.check(standNextTo(t, trip.npc), "standing next to " .. trip.npc) then
			return nextTrip(t)
		end
		local start = t.player:getPosition()
		local money = t.player:getMoney() + t.player:getBankBalance()
		t.talk({ "hi", trip.to, "yes" }, function(t)
			local paid = money - (t.player:getMoney() + t.player:getBankBalance())
			t.check(t.player:getPosition() ~= start and paid == trip.fare, trip.npc .. " -> " .. trip.to .. ": " .. paid .. " gold (expected " .. trip.fare .. ")")
			t.after(1600, nextTrip)
		end, 900)
	end
	nextTrip(t)
end
