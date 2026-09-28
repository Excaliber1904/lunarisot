-- NPC-014: each of Gnomux's Spike tools is tied to its task storage (the keys were undefined, i.e. no restriction).
return function(t)
	local config = t.npcConfig("data-otservbr-global/npc/gnomux.lua")
	local tied = 0
	for _, item in ipairs(config.shop) do
		local key = item.storageKey or item.storagekey
		local value = item.storageValue or item.storagevalue
		if type(key) == "number" and key > 0 and value == 0 then
			tied = tied + 1
		end
	end
	t.check(#config.shop == 7 and tied == 7, tied .. " of " .. #config.shop .. " tools tied to a task storage")
	t.done()
end
