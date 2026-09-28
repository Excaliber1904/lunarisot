-- Q3-021 (part): the Lokathmor parchment script no longer defines a global onUse.
return function(t)
	local before = rawget(_G, "onUse")
	rawset(_G, "onUse", nil)
	t.capture("data-otservbr-global/scripts/quests/the_secret_library_quest/library_area/actions_parchment.lua")
	t.check(rawget(_G, "onUse") == nil, "no global onUse after loading the script")
	rawset(_G, "onUse", before)
	t.done()
end
