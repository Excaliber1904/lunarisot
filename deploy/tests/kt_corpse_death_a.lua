-- A player's corpse text and death row on a real death (the reward wall chat, 2026-10-08; owner D98 (3)); part 1 of 2
-- (the stand-in cases: kt_corpse_text). Bot Tester 3 (level 8 with a vocation, so the adventurer's blessing keeps its
-- blessings, and five or more of them: nothing drops) dies to a rat alone on a square outside a protection zone near its
-- temple; the rat is a rabbit's summon (the rabbit never hits). Its corpse must say "You recognize Bot Tester 3. He was
-- killed by a rat." (the engine wrote "he was killed by a rat and others."), and its player_deaths row name the rat for
-- the last hit and the most damage, with no summon columns (a creature's summon by its own name: the engine passes the
-- rabbit, its master, as the most damage). The corpse, the rat and the rabbit are removed; what the death changes is
-- kept in a file (logs/server2/kt_corpse_death_state.lua) before it, and part 2 (kt_corpse_death_b, after the bot's new
-- login) puts everything back. A state left by a run cut short is put back first. The death script is the one server 2
-- loaded at its start: after a change to it, restart server 2 before this test. Server 2.
--   run.ps1 -Server 2 -Bots 3 -Seconds 20 kt_corpse_death_a
--   run.ps1 -Server 2 -Bots 3 -Seconds 20 kt_corpse_death_b
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/kt_death_lib.lua")

return function(t)
	local bot = Player("Bot Tester 3")
	if not t.check(bot ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	if KtDeath.read() then
		t.log("a run cut short left its state: put back first")
		KtDeath.putBack(t, bot, KtDeath.read())
	end
	local snap = KtDeath.snapshot(bot)
	if not t.check(KtDeath.write(snap), "the state to put back is in its file") then
		return t.done()
	end
	local adventurer = bot:getLevel() < configManager.getNumber(configKeys.ADVENTURERSBLESSING_LEVEL) and bot:getVocation():getId() ~= VOCATION_NONE
	if not t.check(adventurer and #bot:getBlessings() >= 5 and bot:getSkull() == SKULL_NONE, string.format("Bot Tester 3 (level %d) keeps its %d blessings by the adventurer's blessing and has no skull: nothing drops", bot:getLevel(), #bot:getBlessings())) then
		KtDeath.clear()
		return t.done()
	end
	local spot = KtDeath.openSquare(bot)
	if not t.check(spot ~= nil, "a free square outside the protection zone near Bot Tester 3's temple") then
		KtDeath.clear()
		return t.done()
	end
	local home = bot:getPosition()
	bot:teleportTo(spot)
	-- (the rabbit two squares away, the rat beside the bot)
	local ratPos = KtDeath.besides(spot)
	local rabbitPos = ratPos and KtDeath.besides(ratPos)
	local rabbit = rabbitPos and Game.createMonster("Rabbit", rabbitPos, false, true)
	local rat = rabbit and Game.createMonster("Rat", ratPos, false, true, rabbit)
	if not t.check(rat ~= nil and rat:getMaster() ~= nil, "a rat beside it, a rabbit's summon") then
		if rat then
			rat:remove()
		end
		if rabbit then
			rabbit:remove()
		end
		bot:teleportTo(home)
		KtDeath.clear()
		return t.done()
	end
	local ratId, rabbitId = rat:getId(), rabbit:getId()
	snap.died = spot
	KtDeath.write(snap)
	doTargetCombatHealth(rat, bot, COMBAT_PHYSICALDAMAGE, -5000, -5000, CONST_ME_NONE)
	t.after(1500, function(t)
		-- the corpse on the square, its text; then gone
		local text
		local tile = Tile(spot)
		for _, item in ipairs(tile and tile:getItems() or {}) do
			local look = item:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION)
			if type(look) == "string" and look:find("You recognize Bot Tester 3.", 1, true) == 1 then
				text = look
				item:remove()
			end
		end
		for _, id in ipairs({ ratId, rabbitId }) do
			local left = Creature(id)
			if left then
				left:remove()
			end
		end
		t.check(text == "You recognize Bot Tester 3. He was killed by a rat.", "the corpse: \"" .. tostring(text) .. "\"")
		local row = KtDeath.deathRow(snap)
		t.check(row == "a rat|0|a rat|0||", "the death row: killed by a rat, the most damage a rat (not its master, the rabbit), no summon columns (" .. tostring(row) .. ")")
		t.done()
	end)
end
