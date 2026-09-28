-- Q2-026: without all four amulet pieces the sweaty cyclops keeps his hands off the 5000 gold.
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
	local home = t.player:getPosition()
	local bank = t.player:getBankBalance()
	local kv = t.player:kv()
	local saved = { done = kv:get("koshei-amulet-done"), timer = kv:get("koshei-amulet-timer") }
	kv:remove("koshei-amulet-done")
	kv:remove("koshei-amulet-timer")
	t.player:setBankBalance(100000)
	for _, id in ipairs({ 7528, 7529, 7530, 7531 }) do
		t.player:removeItem(id, t.player:getItemCount(id))
	end
	t.player:addItem(7528, 1) -- one piece only
	local function finish(t)
		t.player:removeItem(7528, t.player:getItemCount(7528))
		t.player:setBankBalance(bank)
		if saved.done then kv:set("koshei-amulet-done", saved.done) end
		if saved.timer then kv:set("koshei-amulet-timer", saved.timer) end
		t.player:teleportTo(home)
		t.done()
	end
	if not t.check(standNextTo(t, "A Sweaty Cyclops"), "standing next to the sweaty cyclops") then
		return finish(t)
	end
	local money = t.player:getMoney() + t.player:getBankBalance()
	t.talk({ "hi", "amulet", "yes" }, function(t)
		t.check(t.player:getMoney() + t.player:getBankBalance() == money, "no gold taken without all pieces")
		t.check(t.player:getItemCount(7528) == 1, "the piece is kept")
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.after(1600, finish)
	end, 900)
end
