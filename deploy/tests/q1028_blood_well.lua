-- Q1-028: the blood well sacrifice needs the well as target, and picked grave flowers grow back.
return function(t)
	local sacrifice = t.capture("data-otservbr-global/scripts/quests/ferumbras_ascension/actions_sacrifice.lua")[1]
	local bone = { itemid = 22158, remove = function() end }
	t.check(sacrifice.onUse(t.player, bone, t.player:getPosition(), { actionid = 0 }, t.player:getPosition(), false) == false, "bones on anything else: refused")
	local flower = t.capture("data-otservbr-global/scripts/quests/ferumbras_ascension/actions_grave_flower.lua")[1]
	local scheduled
	local originalAddEvent = addEvent
	addEvent = function(fn, delay, ...) scheduled = { ... } return 0 end
	local flowers = t.player:getItemCount(3661)
	flower.onUse(t.player, { transform = function() end }, t.player:getPosition(), nil, t.player:getPosition(), false)
	addEvent = originalAddEvent
	t.check(scheduled and scheduled[2] == 22874 and scheduled[3] == 22873, "the patch turns back into a flower patch (22874 -> 22873)")
	t.player:removeItem(3661, t.player:getItemCount(3661) - flowers)
	t.done()
end
