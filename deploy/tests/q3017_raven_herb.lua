-- Q3-017: after picking the raven herb, the next one can be picked 30 minutes later (it was about 20.8 days).
return function(t)
	local objects = t.capture("data-otservbr-global/scripts/quests/threatened_dreams/event_raven_herb_bush.lua")
	local action
	for _, o in ipairs(objects) do
		if o.kind == "Action" then
			action = o
		end
	end
	local key = Storage.Quest.U11_40.ThreatenedDreams.Mission03.RavenHerbTimer
	local saved = t.player:getStorageValue(key)
	local herbs = t.player:getItemCount(5953)
	t.player:setStorageValue(key, -1)
	action.onUse(t.player, { itemid = 25783 }, t.player:getPosition(), nil, t.player:getPosition(), false)
	local wait = t.player:getStorageValue(key) - os.time()
	t.check(t.player:getItemCount(5953) == herbs + 1, "a raven herb picked")
	t.check(wait > 1790 and wait <= 1800, "next herb in " .. wait .. " seconds")
	t.player:removeItem(5953, t.player:getItemCount(5953) - herbs)
	t.player:setStorageValue(key, saved)
	t.done()
end
