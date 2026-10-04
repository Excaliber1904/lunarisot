-- Goblin Merchant, the guardcatcher (deploy/quests/goblin-merchant.md, gm4), through its captured handler, on
-- adventurers made at the test spot (away from the bot): refused without the task; the chance forced to succeed: the
-- adventurer says "Arrrgh! Not my knee!" and is gone, one hit; forced to fail: an angry adventurer stands on its square
-- and says its line, no hit; the third hit breaks the bow (gone, the white message) and finishes the task; an angry
-- adventurer is refused. The angry adventurer's lifetime (shortened for the test) removes it. Every creature removed,
-- the bot put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 gm4_guards).
local GM = GoblinMerchant
local GMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/gm_lib.lua")
local T = GM.T
local S = GM.STORAGE
local I = GM.ITEM

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local rec = GMT.record(bot)
	GMT.reset(bot)
	local messages = GMT.captureMessages(bot)
	local catcher = GMT.handlers(t, GMT.ITEMS_SCRIPT)[I.CATCHER]
	local lifetime = GM.ANGRY_LIFETIME

	-- what creatures say (Creature.say: the adventurers' lines)
	local said = {}
	local ownSay, realSay = rawget(Creature, "say"), Creature.say
	rawset(Creature, "say", function(self, text, ...)
		said[#said + 1] = { name = self:getName(), text = tostring(text) }
		return realSay(self, text, ...)
	end)
	local function heard(name, text)
		for _, s in ipairs(said) do
			if s.name == name and s.text == text then
				return true
			end
		end
		return false
	end

	local angryIds = {}
	local function adventurer()
		local pos = GMT.freeSquare(GMT.SPOT, 3)
		local monster = pos and Game.createMonster("Adventurer", pos, false, true)
		if monster then
			angryIds[#angryIds + 1] = monster:getId() -- removed at the end if still there
		end
		return monster, pos
	end
	local function angryAt(pos)
		local tile = Tile(pos)
		local creature = tile and tile:getTopCreature()
		if creature and creature:getName() == "Angry Adventurer" then
			angryIds[#angryIds + 1] = creature:getId()
			return creature
		end
		return nil
	end
	local function shoot(target, roll)
		messages.clear()
		return GMT.forceRandom(roll, function()
			return catcher.onUse(bot, bot:getItemById(I.CATCHER, true), bot:getPosition(), target, target:getPosition(), false)
		end)
	end

	local function finish()
		rawset(Creature, "say", ownSay)
		GM.ANGRY_LIFETIME = lifetime
		for _, id in ipairs(angryIds) do
			local m = Monster(id)
			if m then
				m:remove()
			end
		end
		messages.stop()
		local b = Player("Bot Tester 1")
		if b then
			local fixed = GMT.restore(b, rec)
			t.check(GMT.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done()
	end

	local lastAngryId
	local ok, err = pcall(function()
		t.check(catcher ~= nil, "the guardcatcher's handler is registered")
		bot:addItem(I.CATCHER, 1)
		local a = adventurer()
		t.check(a ~= nil, "an adventurer at the test spot")
		t.check(shoot(a, 1) == false and Monster(a:getId()) ~= nil, "without the task: refused")
		bot:setStorageValue(S.Guards, 1)
		bot:setStorageValue(S.GuardsHit, 0)
		t.check(shoot(a, 1) == true and Monster(a:getId()) == nil and heard("Adventurer", T["TW:knee"]) and bot:getStorageValue(S.GuardsHit) == 1, "a hit: \"Not my knee!\", the adventurer gone, 1 of 3")
		local b, pos = adventurer()
		said = {}
		t.check(shoot(b, 100) == true and Monster(b:getId()) == nil, "a miss: the adventurer gone")
		local angry = angryAt(pos)
		t.check(angry ~= nil and heard("Angry Adventurer", T["TW:fiend"]) and bot:getStorageValue(S.GuardsHit) == 1, "an angry adventurer on its square says its line; still 1 of 3")
		if angry then
			t.check(shoot(angry, 1) == false, "an angry adventurer: refused")
			angry:remove()
		end
		local c = adventurer()
		t.check(shoot(c, 1) == true and bot:getStorageValue(S.GuardsHit) == 2 and bot:getItemCount(I.CATCHER) == rec.items[I.CATCHER] + 1, "the second hit: 2 of 3, the bow still there")
		local d = adventurer()
		t.check(shoot(d, 1) == true and bot:getStorageValue(S.Guards) == 2 and bot:getItemCount(I.CATCHER) == rec.items[I.CATCHER] and messages.messages[#messages.messages] == T["TW:bowBreaks"], "the third hit: the bow breaks (gone, the message), the task done")
		-- the angry adventurer's lifetime
		GM.ANGRY_LIFETIME = 500
		bot:setStorageValue(S.Guards, 1)
		bot:setStorageValue(S.GuardsHit, 0)
		bot:addItem(I.CATCHER, 1)
		local e, epos = adventurer()
		shoot(e, 100)
		local late = angryAt(epos)
		t.check(late ~= nil, "another miss: an angry adventurer")
		lastAngryId = late and late:getId()
	end)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))
	if not ok or not lastAngryId then
		return finish()
	end
	t.after(1500, function()
		t.check(Monster(lastAngryId) == nil, "the angry adventurer is gone after its lifetime")
		finish()
	end)
end
