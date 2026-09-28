-- Q1-013: a Nightmare Knight (rank 3) can sacrifice a small diamond at the second Nightmare lever, and it uses its own
-- storage (LeverNightmare2).
return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/dreamers_challenge_quest/actions_lever_nightmare.lua")[1]
	local S = Storage.Quest.U7_9
	local keys = { S.NightmareOutfits.Outfits, S.BrotherhoodOutfits.Outfits, S.DreamersChallenge.LeverNightmare1, S.DreamersChallenge.LeverNightmare2 }
	local saved = {}
	for _, k in ipairs(keys) do
		saved[k] = t.player:getStorageValue(k)
	end
	t.player:setStorageValue(S.NightmareOutfits.Outfits, 3)
	t.player:setStorageValue(S.BrotherhoodOutfits.Outfits, -1)
	t.player:setStorageValue(S.DreamersChallenge.LeverNightmare1, 1) -- lever 1 already used: lever 2 must not care
	t.player:setStorageValue(S.DreamersChallenge.LeverNightmare2, -1)
	local altar = Position(32837, 32229, 14)
	Game.createItem(3028, 1, altar)
	local lever = { itemid = 2772, uid = 3042, transform = function() end }
	action.onUse(t.player, lever, altar, nil, altar, false)
	t.check(t.player:getStorageValue(S.DreamersChallenge.LeverNightmare2) == 1, "lever 2 used (LeverNightmare2 = 1)")
	local tile = Tile(altar)
	local reward = tile and tile:getItemById(7846)
	t.check(reward ~= nil and not tile:getItemById(3028), "the diamond became the reward item")
	if reward then
		reward:remove()
	end
	for k, v in pairs(saved) do
		t.player:setStorageValue(k, v)
	end
	t.done()
end
