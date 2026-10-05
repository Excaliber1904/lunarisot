-- run.ps1 -Server 2 -Bots 1 -Seconds 20 p0e2_rewards
-- P0-E2 (2026-10-05), engine finding (8) / D2 (`i02-reward-removal`): Lua can take items out of a boss reward and remove
-- a reward. Bot Tester 1 gets a reward with 3 gold coins under an id the size of the engine's (milliseconds since 1970):
-- item:moveTo(bot) takes them out (before i02 the reward chest counted as removed while closed: moveTo answered nil),
-- removeReward(id) takes the reward off the list and out of the chest (before: the id was read as 32 bits, nothing
-- happened). The gold is taken back. The rewards the bot already had are listed, not touched.
return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local goldBefore = bot:getItemCount(3031)
	local id = os.time() * 1000 + 777
	local function listed(rid)
		for _, r in ipairs(bot:getRewardList()) do
			if r == rid then
				return true
			end
		end
		return false
	end

	for _, rid in ipairs(bot:getRewardList()) do
		local r = bot:getReward(rid, false)
		local items = {}
		for _, it in ipairs(r and r:getItems(true) or {}) do
			table.insert(items, it:getCount() .. "x " .. it:getName())
		end
		t.log(string.format("the bot's reward %.0f (%s): %s", rid, os.date("%Y-%m-%d %H:%M", math.floor(rid / 1000)), table.concat(items, ", ")))
	end

	local reward = bot:getReward(id, true)
	if not t.check(reward ~= nil, "getReward(id, true) makes a reward") then
		return t.done()
	end
	local ok, err = pcall(function()
		local item = reward:addItem(3031, 3)
		t.check(item ~= nil and listed(id), string.format("3 gold coins in a new reward %.0f, on the reward list", id))
		local moved = item:moveTo(bot)
		t.check(moved == true and reward:getSize() == 0 and bot:getItemCount(3031) == goldBefore + 3, string.format("item:moveTo(bot) took them out: %s, reward size %d, bot gold %d (was %d)", tostring(moved), reward:getSize(), bot:getItemCount(3031), goldBefore))
		bot:removeReward(id)
		t.check(not listed(id), "removeReward(id) took the reward off the reward list")
		t.check(not bot:getReward(id, false), "getReward(id) finds it no more (" .. tostring(bot:getReward(id, false)) .. ")")
	end)
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	end
	-- the gold back; a reward still there is emptied (an empty reward is never saved)
	if reward then
		for _, it in ipairs(reward:getItems() or {}) do
			it:remove()
		end
	end
	local extra = bot:getItemCount(3031) - goldBefore
	if extra > 0 then
		bot:removeItem(3031, extra)
	end
	t.check(bot:getItemCount(3031) == goldBefore, "the bot's gold is back to " .. goldBefore)
	t.done()
end
