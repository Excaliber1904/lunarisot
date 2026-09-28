-- Q2-029: using a soul core on the Soulpit obelisk while another team fights (active obelisk) must answer
-- "Someone is fighting in the soulpit!" instead of raising a Lua error.
return function(t)
	local action
	for _, object in ipairs(t.capture("data-otservbr-global/scripts/quests/soulpit/soulpit_fight.lua")) do
		if object.kind == "Action" and object.onUse then
			action = object
		end
	end
	local obelisk = Tile(SoulPit.obeliskPosition):getItemById(SoulPit.obeliskInactive)
	local coreType = ItemType("badger soul core")
	if not t.check(action ~= nil and obelisk ~= nil and coreType:getId() ~= 0, "found the action, the obelisk and a soul core") then
		return t.done()
	end
	local core = t.player:addItem(coreType:getId(), 1)
	obelisk:transform(SoulPit.obeliskActive)
	local ok, result = pcall(action.onUse, t.player, core, core:getPosition(), obelisk, SoulPit.obeliskPosition, false)
	t.check(ok, "soul core on the active obelisk: no Lua error " .. (ok and "" or tostring(result)))
	t.check(ok and result == false, "soul core on the active obelisk: nothing starts")
	obelisk:transform(SoulPit.obeliskInactive)
	core:remove()
	t.done()
end
