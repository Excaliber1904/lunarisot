-- Q1-008: Forgotten Knowledge, entering the Frozen Horror room no longer counts as having killed it (HorrorKilled is the
-- kill flag for A Dragon Mother and the Last Lore Keeper).
local FK = Storage.Quest.U11_02.ForgottenKnowledge
local CENTER = Position(32269, 31091, 14)

return function(t)
	local tile = Tile(Position(32302, 31087, 14))
	local lever = tile and (tile:getItemById(8911) or tile:getItemById(8912))
	if not t.check(lever ~= nil, "Frozen Horror lever found") then
		return t.done()
	end
	if lever:getId() == 8912 then
		lever:transform(8911)
	end
	local action = t.capture("data-otservbr-global/scripts/quests/forgotten_knowledge/actions_frozen_horror.lua")[1]
	local home = t.player:getPosition()
	local saved = { mine = t.player:getStorageValue(FK.HorrorKilled), global = Game.getStorageValue(FK.HorrorKilled) }
	t.player:setStorageValue(FK.HorrorKilled, -1)
	Game.setStorageValue(FK.HorrorKilled, -1)
	t.player:teleportTo(Position(32302, 31088, 14))
	local realAddEvent = addEvent
	addEvent = function()
		return 0
	end
	local ok, err = pcall(action.onUse, t.player, lever, lever:getPosition(), nil, lever:getPosition(), false)
	addEvent = realAddEvent
	t.check(ok, "lever: no Lua error " .. (ok and "" or tostring(err)))
	t.check(t.player:getPosition() == Position(32271, 31097, 14), "the player is in the Frozen Horror room")
	t.check(t.player:getStorageValue(FK.HorrorKilled) < 1, "and does not count as having killed it")
	for _, c in ipairs(Game.getSpectators(CENTER, false, false, 20, 20, 20, 20)) do
		if c:isMonster() then
			c:remove()
		end
	end
	if lever:getId() == 8912 then
		lever:transform(8911)
	end
	t.player:setStorageValue(FK.HorrorKilled, saved.mine)
	Game.setStorageValue(FK.HorrorKilled, saved.global)
	t.after(1500, function(t)
		t.player:teleportTo(home)
		t.done()
	end)
end
