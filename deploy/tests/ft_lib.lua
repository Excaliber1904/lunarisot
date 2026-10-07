-- Shared helpers of the Friends and Traders tests (P0-C1, quest lane 1, 2026-10-07; truth sheets
-- deploy/quests/truth/the-sweaty-cyclops.md, the-mermaid-marina.md, the-blessed-stake.md). The general helpers (a quiet
-- square, the Quest Log, answer checks) are dj_lib's.
local DJ = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dj_lib.lua")
local F = Storage.Quest.U7_8.FriendsAndTraders
local FT = { DJ = DJ, Q = "Friends and Traders" }

FT.KEYS = { F.DefaultStart, F.TheSweatyCyclops, F.TheMermaidMarina, F.TheBlessedStake, F.TheBlessedStakeWaitTime }
-- bast skirt, dragon shield, piece of draconian steel, crown armor, piece of royal steel, soul orb, infernal bolt,
-- honeycomb, spider silk, spool of yarn, wooden stake, blessed wooden stake
FT.ITEMS = { 3560, 3416, 5889, 3381, 5887, 5944, 6528, 5902, 5879, 5886, 5941, 5942 }

function FT.save(bot)
	local saved = { keys = {}, items = {}, money = bot:getMoney(), bank = bot:getBankBalance(), blessed = bot:hasAchievement("Blessed!") }
	for _, key in ipairs(FT.KEYS) do
		saved.keys[key] = bot:getStorageValue(key)
	end
	for _, id in ipairs(FT.ITEMS) do
		saved.items[id] = bot:getItemCount(id)
	end
	return saved
end

function FT.reset(bot)
	for _, key in ipairs(FT.KEYS) do
		bot:setStorageValue(key, -1)
	end
end

function FT.restore(bot, saved, forgetTracker)
	local fixed = {}
	for key, value in pairs(saved.keys) do
		bot:setStorageValue(key, value)
	end
	for id, before in pairs(saved.items) do
		local now = bot:getItemCount(id)
		if now > before then
			bot:removeItem(id, now - before)
			fixed[#fixed + 1] = string.format("-%d x %d", now - before, id)
		elseif now < before then
			bot:addItem(id, before - now)
			fixed[#fixed + 1] = string.format("+%d x %d", before - now, id)
		end
	end
	local money = bot:getMoney()
	if money > saved.money then
		bot:removeMoney(money - saved.money)
		fixed[#fixed + 1] = string.format("-%d gold", money - saved.money)
	elseif money < saved.money then
		bot:addMoney(saved.money - money)
		fixed[#fixed + 1] = string.format("+%d gold", saved.money - money)
	end
	-- the bank too: a payment the inventory cannot cover takes the rest from it (Player.removeMoneyBank)
	if bot:getBankBalance() ~= saved.bank then
		fixed[#fixed + 1] = string.format("bank %+d", saved.bank - bot:getBankBalance())
		bot:setBankBalance(saved.bank)
	end
	if not saved.blessed and bot:hasAchievement("Blessed!") then
		bot:removeAchievement("Blessed!")
		fixed[#fixed + 1] = "achievement Blessed!"
	end
	if forgetTracker then
		forgetTracker(bot, FT.Q)
	end
	return table.concat(fixed, ", ")
end

function FT.logIs(t, bot, index, wantText, label)
	local name, text = DJ.mission(bot, FT.Q, index)
	t.check(text == wantText, string.format("Quest Log %s #%d %s: %s", FT.Q, index, label, tostring(name) .. ": " .. tostring(text)))
end

return FT
