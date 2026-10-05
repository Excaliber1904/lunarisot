-- MAP-007: Captain Iglues' treasure and the second Minotaur Hell chest (Rookgaard) are quest chests again (their table
-- entries had duplicate keys and were replaced by the next entry).
local CHESTS = {
	{ name = "Captain Iglues' treasure", pos = Position(32039, 32121, 13), id = 2472, uid = 5028, quest = "captainIglues", reward = 3579, count = 2 },
	{ name = "Minotaur Hell bag chest", pos = Position(32127, 32065, 12), id = 2473, uid = 5029, quest = "minohell2", reward = 2853 },
	{ name = "Combat Knife chest (kept 6117)", pos = Position(32102, 32235, 8), id = 2473, uid = 6117 },
	{ name = "Minotaur Hell sword chest (kept 6121)", pos = Position(32124, 32064, 12), id = 2473, uid = 6121 },
}

return function(t)
	local rewards = t.capture("data-otservbr-global/scripts/actions/system/quest_reward_common.lua")[1]
	for _, c in ipairs(CHESTS) do
		local chest = Tile(c.pos) and Tile(c.pos):getItemById(c.id)
		t.check(chest ~= nil and chest:getUniqueId() == c.uid, c.name .. " has uid " .. c.uid .. " (" .. tostring(chest and chest:getUniqueId()) .. ")")
		if chest and c.quest then
			local kv = t.player:questKV(c.quest)
			local done = kv:get("completed")
			kv:remove("completed")
			local before = t.player:getItemCount(c.reward)
			rewards.onUse(t.player, chest, c.pos, nil, c.pos)
			t.check(t.player:getItemCount(c.reward) == before + (c.count or 1), c.name .. " gives its reward")
			t.player:removeItem(c.reward, t.player:getItemCount(c.reward) - before)
			if done then
				kv:set("completed", done)
			else
				kv:remove("completed")
			end
		end
	end
	t.done()
end
