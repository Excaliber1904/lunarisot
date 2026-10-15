-- run.ps1 -Server 2 -Seconds 15 em22_get_container (engine-suite.ps1)
-- Engine chat M, m22 (part D5: the reward wall chat's finding (10); deploy/ENGINE-NEXT-CHAT-PROMPT.md): Item:getContainer()
-- pushed the container without a metatable (item_functions.cpp luaItemGetContainer): the result had no methods (and no
-- __gc, so each call kept the container alive).
--   C1: a backpack's getContainer() answers a Container: its methods work (getSize, getCapacity, addItem);
--   C2: a plain item's getContainer() still answers false.
-- On the engine before m22 (exe 1B9230E9, 2026-10-15) C1 fails ("attempt to index local 'container' (a userdata
-- value)"); C2 passes on both.
local BACKPACK, LABEL = 2854, 3507

return function(t)
	local bag = Game.createItem(BACKPACK, 1)
	if not t.check(bag ~= nil, "a backpack made (not placed anywhere)") then
		return t.done()
	end
	local ok, result = pcall(function()
		local container = bag:getContainer()
		local before = container:getSize()
		local added = container:addItem(LABEL, 1)
		return string.format("%d items, capacity %d, then %d after addItem (%s)", before, container:getCapacity(), container:getSize(), tostring(added ~= nil))
	end)
	t.check(ok and result == "0 items, capacity 20, then 1 after addItem (true)", "C1: the backpack's getContainer() is a Container with its methods: " .. tostring(result))
	local label = Game.createItem(LABEL, 1)
	t.check(label ~= nil and label:getContainer() == false, "C2: a label's getContainer() is false")
	if label then
		label:remove()
	end
	bag:remove()
	t.done()
end
