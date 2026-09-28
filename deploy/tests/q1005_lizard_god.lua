-- Q1-005: Dawnport, Sanctuary of the Lizard God. After the snake egg offering (one egg) the teleport lets the
-- player in.
local DIR = "data-otservbr-global/scripts/quests/dawnport/"

return function(t)
	local altar = t.capture(DIR .. "actions_legion_helmet.lua")[1]
	local teleport = t.capture(DIR .. "movements_legion_helmet.lua")[1]
	local kv = t.player:kv():scoped("lizard-god-teleport")
	local had = kv:get("discovered")
	kv:remove("discovered")
	local home = t.player:getPosition()
	local eggs = t.player:getItemCount(21469)
	local egg = t.player:addItem(21469, 2)

	local gate = Position(32112, 31936, 8)
	teleport.onStepIn(t.player, nil, gate, home)
	t.check(t.player:getPosition() == home, "before the offering: sent back")

	local ok, err = pcall(altar.onUse, t.player, egg, egg:getPosition(), nil, Position(32111, 31933, 8), false)
	t.check(ok, "offering: no Lua error " .. (ok and "" or tostring(err)))
	t.check(t.player:getItemCount(21469) == eggs + 1, "the offering takes one snake egg (" .. t.player:getItemCount(21469) - eggs .. " left of 2)")

	t.after(1500, function(t) -- the engine limits teleports in a row
		teleport.onStepIn(t.player, nil, gate, home)
		t.check(t.player:getPosition() == Position(32124, 31938, 8), "after the offering: into the sanctuary")
		t.player:removeItem(21469, t.player:getItemCount(21469) - eggs)
		if not had then
			kv:remove("discovered")
		end
		t.after(1500, function(t)
			t.player:teleportTo(home)
			t.done()
		end)
	end)
end
