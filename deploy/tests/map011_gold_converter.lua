-- MAP-011: an active magic gold converter changes 100 gold coins in the backpack into a platinum coin.
return function(t)
	local converter = t.player:addItem(28525, 1)
	converter:setAttribute(ITEM_ATTRIBUTE_CHARGES, 500)
	local gold, platinum = t.player:getItemCount(3031), t.player:getItemCount(3035)
	t.player:addItem(3031, 100)
	local action = t.capture("data/scripts/actions/items/magic_gold_converter.lua")[1]
	action.onUse(t.player, converter, converter:getPosition(), nil, converter:getPosition(), false) -- switch it on
	t.after(1500, function(t)
		t.check(t.player:getItemCount(3035) == platinum + 1 and t.player:getItemCount(3031) == gold, "100 gold coins in the backpack became a platinum coin")
		local active = t.player:getItemById(28526, true)
		t.check(active and active:getAttribute(ITEM_ATTRIBUTE_CHARGES) == 499, "one charge used")
		if active then
			active:remove()
		end
		t.player:removeItem(3035, t.player:getItemCount(3035) - platinum)
		t.player:removeItem(3031, math.max(0, t.player:getItemCount(3031) - gold))
		t.done()
	end)
end
