-- NPC plan N1 (shops): opens the default trade window of every NPC that trades in CipSoft's data (n1_shop_npcs.lua,
-- from tools/npc-shops.php --npc-list) for "Bot Tester 1". Run with TIBIAOT_BOT_SHOPS=<file> so the bot writes each
-- window as the client receives it; then `php tools/npc-shops.php <repo> --received <file>` compares them with
-- CipSoft's data. NPCs not in the world and category traders without a default window are listed (the static check
-- covers their files). Needs 1 bot.
return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local names = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n1_shop_npcs.lua")
	local opened, absent, noWindow = 0, {}, {}
	local i = 0
	local function nextNpc()
		i = i + 1
		local b = Player(botId)
		if not b then
			t.check(false, "Bot Tester 1 stayed online")
			return t.done()
		end
		if i > #names then
			t.check(opened > 0, string.format("opened %d trade windows of %d NPCs", opened, #names))
			t.check(true, string.format("not in the world (%d): %s", #absent, table.concat(absent, ", ")))
			t.check(true, string.format("no default trade window (%d): %s", #noWindow, table.concat(noWindow, ", ")))
			return t.done()
		end
		local npc = Npc(names[i])
		if not npc then
			absent[#absent + 1] = names[i]
		elseif not npc:isMerchant() then
			noWindow[#noWindow + 1] = names[i]
		elseif npc:openShopWindow(b) then
			opened = opened + 1
		else
			t.check(false, "could not open the trade window of " .. names[i])
		end
		t.after(250, nextNpc)
	end
	nextNpc()
end
