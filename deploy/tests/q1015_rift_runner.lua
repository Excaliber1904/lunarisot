-- Q1-015: the mysterious scroll drops from Ferumbras Mortal Shell and gives the Rift Runner after Ferumbras' Ascension
-- (not after Hero of Rathleton). Run with -Bots 1: the GOD has every mount.
return function(t)
	local drops = false
	for _, loot in ipairs(MonsterType("Ferumbras Mortal Shell"):getLoot()) do
		drops = drops or loot.itemId == 22865
	end
	t.check(drops, "Ferumbras Mortal Shell drops the mysterious scroll")
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local action = t.capture("data-otservbr-global/scripts/quests/ferumbras_ascension/actions_mysterious_scroll.lua")[1]
	local FA = Storage.Quest.U10_90.FerumbrasAscension
	local saved = { bot:getStorageValue(FA.Reward), bot:getStorageValue(FA.RiftRunner), bot:getStorageValue(24850) }
	local scroll = { itemid = 22865 }
	bot:setStorageValue(FA.RiftRunner, -1)
	bot:setStorageValue(FA.Reward, -1)
	bot:setStorageValue(24850, 1)
	action.onUse(bot, scroll, bot:getPosition(), nil, bot:getPosition(), false)
	t.check(not bot:hasMount(87), "Hero of Rathleton alone: no Rift Runner")
	bot:setStorageValue(FA.Reward, 1)
	action.onUse(bot, scroll, bot:getPosition(), nil, bot:getPosition(), false)
	t.check(bot:hasMount(87), "after Ferumbras' Ascension: Rift Runner")
	bot:removeMount(87)
	bot:setStorageValue(FA.Reward, saved[1])
	bot:setStorageValue(FA.RiftRunner, saved[2])
	bot:setStorageValue(24850, saved[3])
	t.done()
end
