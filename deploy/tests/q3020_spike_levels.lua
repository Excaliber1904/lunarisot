-- Q3-020: the Spike division teleports only let in their level range (Upper 25-49, Middle 50-79, Lower 80+).
return function(t)
	local event = t.capture("data-otservbr-global/scripts/quests/the_spike_tasks/movements_spike_teleport.lua")[1]
	local function tryEnter(level, aid)
		local went
		local fake = {
			getPlayer = function(self) return self end,
			getLevel = function() return level end,
			isPremium = function() return true end,
			sendTextMessage = function() end,
			teleportTo = function(_, pos) went = pos end,
		}
		local from = Position(32230, 32600, 8)
		event.onStepIn(fake, { actionid = aid }, from, from)
		return went and went ~= from
	end
	t.check(tryEnter(30, 4228) and not tryEnter(20, 4228) and not tryEnter(60, 4228), "floor 8 (Upper): 30 yes, 20 and 60 no")
	t.check(tryEnter(60, 4234) and not tryEnter(40, 4234) and not tryEnter(90, 4234), "floor 11 (Middle): 60 yes, 40 and 90 no")
	t.check(tryEnter(90, 4242) and not tryEnter(70, 4242), "floor 15 (Lower): 90 yes, 70 no")
	t.check(tryEnter(10, 4229), "the way back out is not restricted")
	t.done()
end
