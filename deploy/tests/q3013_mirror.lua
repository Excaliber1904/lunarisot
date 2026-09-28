-- Q3-013: a mirror (3463) used on anything but the quest's crystal ball must not raise a Lua error; the quest
-- step still works, and the crystal ball comes back for the next player.
local Q = Storage.Quest.U8_1.ToBlindTheEnemy.Questline
local BALL = Position(32592, 31645, 2)

return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/to_blind_the_enemy_quest/mirror.lua")[1]
	local saved = t.player:getStorageValue(Q)
	local mirror = t.player:addItem(3463, 1)
	local here = t.player:getPosition()

	t.player:setStorageValue(Q, -1)
	local ok, err = pcall(action.onUse, t.player, mirror, mirror:getPosition(), { itemid = 0 }, here, false)
	t.check(ok, "plain use without the quest: no Lua error " .. (ok and "" or tostring(err)))
	t.player:setStorageValue(Q, 1)
	ok, err = pcall(action.onUse, t.player, mirror, mirror:getPosition(), { itemid = 0 }, here, false)
	t.check(ok, "plain use during the quest: no Lua error " .. (ok and "" or tostring(err)))
	ok, err = pcall(action.onUse, t.player, mirror, mirror:getPosition(), t.player, here, false)
	t.check(ok, "use on a creature during the quest: no Lua error " .. (ok and "" or tostring(err)))

	local ball = Tile(BALL):getItemById(132)
	if t.check(ball ~= nil and ball:getActionId() == 4001, "crystal ball (132, aid 4001) is at 32592,31645,2") then
		local revert
		local realAddEvent = addEvent
		addEvent = function(fn, delay, ...)
			local args = { ... }
			revert = function()
				fn(unpack(args))
			end
			return 0
		end
		ok, err = pcall(action.onUse, t.player, mirror, mirror:getPosition(), ball, BALL, false)
		addEvent = realAddEvent
		t.check(ok, "mirror on the crystal ball: no Lua error " .. (ok and "" or tostring(err)))
		t.check(t.player:getStorageValue(Q) == 2 and not Tile(BALL):getItemById(132), "mirror on the crystal ball: quest step done, ball gone")
		if revert then
			revert()
		end
		local back = Tile(BALL):getItemById(132)
		t.check(back ~= nil and back:getActionId() == 4001, "a minute later the crystal ball is back (aid 4001)")
	end

	t.player:removeItem(3463, t.player:getItemCount(3463))
	t.player:setStorageValue(Q, saved)
	t.done()
end
