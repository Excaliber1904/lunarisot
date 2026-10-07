-- The Phase Regalia: the drop (deploy/quests/phase-regalia.md 10; test pr8_drop of 13), as the reward chest calls it,
-- without a real kill (a real kill writes Hall of Fame and cooldown records; C3's al7c_reward_rule does the same).
-- Proves: the hook line in reward_chest.lua passes the player's share (PR.shareOf) and the container; the chest records
-- the healing that landed (a real heal by GOD inside a made-up fight: no overhealing); another boss rolls nothing; no
-- piece in the game: no roll; every art round off, or the client check off (the owner's R11): no roll, the counter
-- untouched; one round on: only its pieces drop; a share below half of the expected one: no roll; the share rule (a 1-point heal earns
-- nothing, a damage dealer, a tank and a healer each roll); staff: no roll; 0.2% + 0.01% after every fight without a
-- piece, at most 3%, doubled under the full moon, exactly at the threshold; a piece: into the reward container with its
-- finder's line (the Look line), numbered per piece (no. 1, no. 2), the ledger's row (team, moon, share, chance, fights,
-- beta), the counter back to 0, the announcement to the finder and to everyone else; an offline player rolls and is
-- saved as the chest saves it, and one who finds a piece gets it with its line and the counter at 0; the numbers are
-- counted apart for the beta and the launch; the ledger's row comes first (a refused row: no piece; a piece that cannot
-- be made takes its row back; the counter stays either way); a real hit's damage taken (negative, as Canary hands it
-- over) counts in the share; a fifth character that did almost nothing makes the team no bigger; the 26 pieces are
-- equally likely (260,000 picks). The real pieces (ids 64000-64025; C4 step 4) with the switches set in memory only
-- (put back at the end; the table is never written); the ledger is a copy of the table (dropped at the end); the reward
-- container is a bag outside the world. Needs 1 bot (run.ps1 -Bots 1 -Seconds 25 pr8_drop).
local PRT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/pr_lib.lua")
local PR = PhaseRegalia

local TEST_LEDGER = "lunaris_regalia_ledger_test"

-- (C4b, 2026-10-07) Canary saves an offline player's Exiva restrictions but reads them only for online players
-- (iologindata: savePlayerFirst against loadOnlyDataForOnlinePlayer), so the offline save below writes the defaults
-- over Bot Tester 2's own: its rows are kept and put back, in the table and in memory
local function exivaRows(guid)
	local rows, resultId = {}, db.storeQuery(string.format("SELECT `key_name`, HEX(`value`) AS `h` FROM `kv_store` WHERE `key_name` LIKE 'player.%d.exiva-restrictions.%%'", guid))
	if resultId then
		repeat
			rows[Result.getString(resultId, "key_name")] = Result.getString(resultId, "h")
		until not Result.next(resultId)
		Result.free(resultId)
	end
	return rows
end

local function putExivaBack(p, guid, rows)
	local prefix = string.format("player.%d.exiva-restrictions.", guid)
	local scope = p:kv():scoped("exiva-restrictions")
	for key, hex in pairs(rows) do
		db.query(string.format("UPDATE `kv_store` SET `value` = UNHEX(%s) WHERE `key_name` = %s", db.escapeString(hex), db.escapeString(key)))
		-- the flags are booleans (0x30 0x00 / 0x30 0x01): memory too, so a later save keeps them
		if hex == "3000" or hex == "3001" then
			scope:set(key:sub(#prefix + 1), hex == "3001")
		end
	end
	local now, same = exivaRows(guid), true
	for key, hex in pairs(rows) do
		same = same and now[key] == hex
	end
	return same
end
local FAKE_BOSS = 2147483000 -- a creature id no real creature has: the made-up fight of the healing check

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local r = PRT.begin(bot)
	local realIds, realLedger, realSwitches = PR.ITEM_IDS, PR.LEDGER, PR.switches
	local realFight = Almanac and Almanac.fight
	local realSend = Player.sendTextMessage
	local messages = {}
	local offline = { name = "Bot Tester 2" }
	local fakeFights = {} -- made-up fights keyed by a real creature's id (removed again on every path)
	local realError, realQuery, realCreate = logger.error, db.query, Game.createItem
	local ok, err = pcall(function()
		-- the hook line in the reward chest
		local file = io.open(CORE_DIRECTORY .. "/scripts/systems/reward_chest.lua", "r")
		local text = file and file:read("*a") or ""
		if file then
			file:close()
		end
		t.check(text:find("PhaseRegalia.onBossReward(monsterType, player, reward, PhaseRegalia.shareOf(con, scores, creature:getMaxHealth()), participants)", 1, true) ~= nil, "the reward chest calls PhaseRegalia.onBossReward with the player's share (PR.shareOf) and the container")
		t.check(text:find("healed = stats.healed or 0", 1, true) ~= nil and text:find("healerStats.healed = (healerStats.healed or 0) + math.max(0, math.min(primaryDamage, creature:getMaxHealth() - creature:getHealth()))", 1, true) ~= nil, "...and records the healing that landed (no overhealing) for it")
		local almanacAt = text:find("pcall(Almanac.onBossReward", 1, true) or math.huge
		local oursAt = text:find("PhaseRegalia.onBossReward(monsterType", 1, true) or 0
		t.check(oursAt > almanacAt, "...after the Almanac's line")

		local antirra = MonsterType("Antirra Grayhound")
		local bag = Game.createItem(2853, 1)
		t.check(antirra ~= nil and antirra:raceId() == PR.BOSS_RACE and bag ~= nil and bag:isContainer(), "Antirra's type (race 10001) and a bag outside the world as the reward container")
		local kv = bot:kv():scoped(PR.KV_SCOPE)
		kv:remove("fights")
		kv:remove("pieces")
		db.query("DROP TABLE IF EXISTS `" .. TEST_LEDGER .. "`")
		db.query("CREATE TABLE `" .. TEST_LEDGER .. "` LIKE `lunaris_regalia_ledger`")
		PR.LEDGER = TEST_LEDGER
		Almanac.fight = { full = false }
		-- the test's announcements reach only the bot and GOD (other players online never see a test's piece)
		local godId = t.player and t.player:getId() or 0
		Player.sendTextMessage = function(self, messageType, msg, ...)
			messages[#messages + 1] = { name = self:getName(), text = tostring(msg) }
			if self:getName() == "Bot Tester 1" or self:getId() == godId then
				return realSend(self, messageType, msg, ...)
			end
			return true
		end

		-- no piece in the game (no ids), every switch on: no roll
		local function on(names)
			local switches = {}
			for _, name in ipairs(names) do
				switches[name] = { on = true, at = 0, by = "pr8_drop" }
			end
			PR.switches = switches
		end
		local allOn = PR.switchNames()
		on(allOn)
		PR.ITEM_IDS = {}
		PR.buildPieces()
		t.check(PR.onBossReward(antirra, bot, bag, 1, 3) == nil and kv:get("fights") == nil, "no piece in the game: no roll, the counter untouched")

		-- the real pieces (64000-64025), and the switches of the owner's R11
		PR.ITEM_IDS = realIds
		PR.buildPieces()
		on({})
		t.check(#PR.droppable() == 0 and PR.onBossReward(antirra, bot, bag, 1, 3) == nil and kv:get("fights") == nil, "the 26 pieces exist, every switch off (as the server starts): nothing can drop, no roll, the counter untouched")
		on({ "zenith-armor", "zenith-weapons", "ascendant-armor" })
		t.check(#PR.droppable() == 0 and PR.onBossReward(antirra, bot, bag, 1, 3) == nil and kv:get("fights") == nil, "three rounds on, the client check off: still nothing, no roll")
		on({ PR.CLIENT_CHECK })
		t.check(#PR.droppable() == 0 and PR.onBossReward(antirra, bot, bag, 1, 3) == nil, "the client check on, no round: nothing")
		on({ PR.CLIENT_CHECK, "zenith-armor" })
		local names = {}
		for _, piece in ipairs(PR.droppable()) do
			names[#names + 1] = piece.name
		end
		t.check(table.concat(names, ", ") == "zenith helm, zenith plate, zenith greaves", "the client check and zenith's armor round on: only " .. table.concat(names, ", ") .. " can drop")
		local picked = {}
		local realRandom = PR.random
		for roll = 1, 3 do
			PR.random = function(n)
				return n == 10000 and 1 or roll
			end
			local got = PR.onBossReward(antirra, bot, bag, 1, 1)
			picked[#picked + 1] = got and got:getName() or "nothing"
			if got then
				got:remove()
			end
		end
		PR.random = realRandom
		t.check(table.concat(picked, ", ") == "zenith helm, zenith plate, zenith greaves", "...and a roll gives one of those three (" .. table.concat(picked, ", ") .. ")")
		-- those three pieces start over: the test's ledger, the counter, the announcements and Hall of Fame calls they made
		db.query("DELETE FROM `" .. TEST_LEDGER .. "`")
		kv:remove("fights")
		kv:remove("pieces")
		for i = #messages, 1, -1 do
			messages[i] = nil
		end
		for i = #r.reached, 1, -1 do
			r.reached[i] = nil
		end
		on(allOn)
		t.check(#PR.droppable() == 26, "every round on: the 26 pieces can drop")

		-- another boss: nothing
		t.check(PR.onBossReward(MonsterType("Grand Master Oberon"), bot, bag, 1, 3) == nil and kv:get("fights") == nil, "another boss: no roll")
		-- the share rule
		t.check(PR.onBossReward(antirra, bot, bag, 0.49, 3) == nil and kv:get("fights") == nil, "a share of 0.49 of the expected: no roll")
		local seen = {}
		PR.random = function(n)
			seen[#seen + 1] = n
			return n -- the highest number: never a piece
		end
		t.check(PR.onBossReward(antirra, bot, bag, 0.5, 3) == false and PR.fightsWithout(bot) == 1 and seen[1] == 10000, "a share of 0.5: rolls (out of 10,000), no piece, one fight counted")

		-- the share of the fight (PR.shareOf, as the chest computes it for every participant): the largest of damage dealt,
		-- damage taken and healing that landed, times the team (everyone whose largest part is 5% or more); damage taken
		-- and healing count from 5% of her health. Damage taken as the chest records it: negative (Canary hands the event
		-- the damage before it turns it positive; the real hit below proves it)
		local H = 170000
		local function c(out, inn, healed)
			return { score = 1, damageOut = out, damageIn = -inn, healed = healed }
		end
		-- a duo where the second character only healed 1 point (the exploit the review found in the chest's score)
		local main, alt = c(170000, 40000, 0), c(0, 0, 1)
		t.check(PR.shareOf(main, { main, alt }, H) == 1 and PR.shareOf(alt, { main, alt }, H) == 0, "a duo, the second character healed 1 point: the main 1.0 (the helper is no member of the team), the helper 0 (no roll)")
		-- four: three damage dealers with 12% each (and under 2% of the damage taken) and a knight with 64% who took the
		-- rest; a fifth character that took one hit and healed a friend at full health is not a member, so the 12% dealers
		-- stay below half (0.48), with or without it
		local four = { c(20400, 2000, 0), c(20400, 2000, 0), c(20400, 2000, 0), c(108800, 114000, 0) }
		local idle = c(0, 100, 0)
		local withIdle = { four[1], four[2], four[3], four[4], idle, c(0, 0, 0) }
		t.check(math.abs(PR.shareOf(four[1], four, H) - 0.48) < 1e-9 and math.abs(PR.shareOf(four[1], withIdle, H) - 0.48) < 1e-9 and PR.shareOf(idle, withIdle, H) < 0.5, "a fifth character that took one hit (and one with nothing at all) makes the team no bigger: the 12% dealers 0.48 either way, no roll")
		-- a knight and a sorcerer: the sorcerer dealt 60%, took 10% of her damage
		local knight, sorc = c(68000, 36000, 0), c(102000, 4000, 0)
		t.check(math.abs(PR.shareOf(sorc, { knight, sorc }, H) - 1.2) < 1e-9 and math.abs(PR.shareOf(knight, { knight, sorc }, H) - 1.8) < 1e-9, "knight and sorcerer: the sorcerer 1.2 (60% of the damage x 2), the knight 1.8 (90% taken x 2)")
		-- five: a tank (10% of the damage, 80% taken) and four damage dealers (22.5% each), no healing of others
		local five = { c(17000, 80000, 0), c(38250, 5000, 0), c(38250, 5000, 0), c(38250, 5000, 0), c(38250, 5000, 0) }
		t.check(math.abs(PR.shareOf(five[2], five, H) - 1.125) < 1e-9 and math.abs(PR.shareOf(five[1], five, H) - 4) < 1e-9, "five: each damage dealer 1.125 (22.5% of the damage x 5), the tank 4.0 (80% taken x 5)")
		-- a healer: healing counts once the team's healing that landed reaches 5% of her health (8,500)
		local dps, healer = c(170000, 20000, 0), c(0, 2000, 9000)
		t.check(PR.shareOf(healer, { dps, healer }, H) == 2, "a healer who landed 9,000 of healing: 2.0")
		healer = c(0, 2000, 8000)
		t.check(PR.shareOf(healer, { dps, healer }, H) < 0.5, "...8,000 (below 5% of her health): healing does not count yet")
		-- the healing that landed, through the engine's real heal and the reward chest's own event (every player carries
		-- "BossParticipation"): GOD heals the bot inside a made-up fight; the event runs before the heal lands (game.cpp,
		-- combatChangeHealth), so only the missing health counts, and a heal on a friend at full health counts nothing
		local god = t.player
		if t.check(god ~= nil and _G.GlobalBosses ~= nil, "GOD (the healer) is online") then
			_G.GlobalBosses[FAKE_BOSS] = { [bot:getGuid()] = { bossId = FAKE_BOSS, damageIn = 0, healing = 0, active = true, playerId = bot:getId() } }
			bot:addHealth(bot:getMaxHealth())
			bot:addHealth(-math.floor(bot:getMaxHealth() / 2))
			local missing = bot:getMaxHealth() - bot:getHealth()
			doTargetCombatHealth(god:getId(), bot, COMBAT_HEALING, missing + 500, missing + 500, CONST_ME_NONE)
			local hs = _G.GlobalBosses[FAKE_BOSS][god:getGuid()]
			t.check(hs ~= nil and hs.healed == missing and hs.healing >= missing + 500, string.format("a heal of %d on the bot missing %d: %s landed (the loot's own healing: %s)", missing + 500, missing, hs and tostring(hs.healed), hs and tostring(hs.healing)))
			doTargetCombatHealth(god:getId(), bot, COMBAT_HEALING, 500, 500, CONST_ME_NONE)
			t.check(hs ~= nil and hs.healed == missing, "...a second heal at full health: nothing more landed")
			_G.GlobalBosses[FAKE_BOSS] = nil
		end
		-- damage taken, through the engine's real hit and the chest's own event: a rat plays the boss and hits the bot
		-- (outside the temple, created and removed in one tick); the chest records the hit as Canary hands it over
		-- (negative), and the share counts its size
		local taken
		PRT.visit(r, bot, function(bot)
			local m = PRT.monster(r, "Rat", PRT.freeAround(bot:getPosition(), 1)[1])
			if m then
				fakeFights[#fakeFights + 1] = m:getId()
				_G.GlobalBosses[m:getId()] = { [bot:getGuid()] = { bossId = m:getId(), damageIn = 0, healing = 0, active = true, playerId = bot:getId() } }
				doTargetCombatHealth(m:getId(), bot, COMBAT_ENERGYDAMAGE, -30, -30, CONST_ME_NONE)
				taken = _G.GlobalBosses[m:getId()][bot:getGuid()].damageIn
				_G.GlobalBosses[m:getId()] = nil
			end
		end)
		t.check(taken ~= nil and taken < 0, "a real hit of 30 on the bot: the chest records " .. tostring(taken) .. " (negative, as Canary hands it over)")
		local tank, dealer = { damageOut = 0, damageIn = taken or 0, healed = 0 }, { damageOut = 1000, damageIn = 0, healed = 0 }
		t.check(PR.shareOf(tank, { tank, dealer }, 100) == 2, "...and the share counts it: the one who took all of it 2.0 (her health 100: from 5 on)")
		-- staff never roll
		local undoStaff = PRT.fake(bot, "getAccountType", ACCOUNT_TYPE_GAMEMASTER)
		r.undo[#r.undo + 1] = undoStaff -- put back by PRT.finish too, if the roll fails
		local staffRoll = PR.onBossReward(antirra, bot, bag, 2, 3)
		undoStaff()
		t.check(staffRoll == nil and PR.fightsWithout(bot) == 1, "a gamemaster's account: no roll, the counter untouched")

		-- the chance: 0.2% + 0.01% a fight, at most 3%
		t.check(PR.chanceFor(0) == 20 and PR.chanceFor(1) == 21 and PR.chanceFor(100) == 120 and PR.chanceFor(280) == 300 and PR.chanceFor(5000) == 300, "the chance: 0.2% at the first fight, 0.21% after one, 1.2% after 100, 3% from 280 on")
		t.check(PR.formatChance(20) == "0.2%" and PR.formatChance(35) == "0.35%" and PR.formatChance(300) == "3%" and PR.formatChance(600) == "6%", "in plain numbers: 0.2%, 0.35%, 3%, 6%")
		for _ = 1, 9 do
			PR.onBossReward(antirra, bot, bag, 1.4, 3)
		end
		t.check(PR.fightsWithout(bot) == 10, "ten fights without a piece: counted 10")
		-- exactly at the threshold: 30 (0.3%) after 10 fights
		local threshold = PR.chanceFor(10)
		PR.random = function(n)
			return n == 10000 and threshold + 1 or 1
		end
		t.check(PR.onBossReward(antirra, bot, bag, 1, 3) == false and PR.fightsWithout(bot) == 11, "0.30% after 10 fights: a roll of 31 out of 10,000 misses")
		-- the full moon doubles it: 31 x 2 = 62
		Almanac.fight = { full = true }
		local fullThreshold = PR.chanceFor(11) * 2
		PR.random = function(n)
			return n == 10000 and fullThreshold + 1 or 1
		end
		t.check(PR.onBossReward(antirra, bot, bag, 1, 3) == false, "under the full moon 0.62%: a roll of 63 misses")
		Almanac.fight = { full = true }
		fullThreshold = PR.chanceFor(PR.fightsWithout(bot)) * 2

		-- a piece: the roll at the threshold, the first piece chosen
		-- the test's announcement reaches only the bot and GOD (other players online never see a test's piece)
		local godId = t.player and t.player:getId() or 0
		Player.sendTextMessage = function(self, messageType, msg, ...)
			messages[#messages + 1] = { name = self:getName(), text = tostring(msg) }
			if self:getName() == "Bot Tester 1" or self:getId() == godId then
				return realSend(self, messageType, msg, ...)
			end
			return true
		end
		local fightsBefore = PR.fightsWithout(bot)
		PR.random = function(n)
			return n == 10000 and fullThreshold or 1
		end
		local item = PR.onBossReward(antirra, bot, bag, 1.25, 4)
		-- (the wrapper stays until the end: the second piece is announced too)
		local first = PR.PIECE_LIST[1]
		t.check(item ~= nil and item ~= false and item:getId() == first.id and item:getParent() and item:getParent():getId() == 2853, string.format("a roll of %d out of 10,000 under the full moon: %s in the reward container", fullThreshold, first.name))
		t.check(PR.fightsWithout(bot) == 0 and tonumber(kv:get("pieces")) == 1, "the counter back to 0, one piece found")
		local today = string.format("%d %s", tonumber(os.date("%d")), os.date("%b %Y"))
		local look = item and PR.lookText(item) or ""
		t.check(look == string.format("Found by Bot Tester 1 on %s (no. 1).", today), "its Look line: \"" .. look .. "\"")
		-- the ledger's row
		local row
		local resultId = db.storeQuery("SELECT * FROM `" .. TEST_LEDGER .. "` ORDER BY `id`")
		if resultId then
			row = {
				player = Result.getString(resultId, "player_name"),
				guid = Result.getNumber(resultId, "player_id"),
				piece = Result.getString(resultId, "piece"),
				set = Result.getString(resultId, "set_name"),
				item = Result.getNumber(resultId, "item_id"),
				number = Result.getNumber(resultId, "number"),
				team = Result.getNumber(resultId, "team_size"),
				full = Result.getNumber(resultId, "full_moon"),
				share = Result.getNumber(resultId, "share_pct"),
				chance = Result.getNumber(resultId, "chance_bp"),
				fights = Result.getNumber(resultId, "fights_before"),
				beta = Result.getNumber(resultId, "beta"),
			}
			Result.free(resultId)
		end
		t.check(row ~= nil and row.player == "Bot Tester 1" and row.guid == bot:getGuid() and row.piece == first.name and row.set == first.set and row.item == first.id and row.number == 1, "the ledger: who, which piece and its number")
		local betaNow = HallOfFame and HallOfFame.isBeta and HallOfFame.isBeta(os.time()) and 1 or 0
		t.check(row ~= nil and row.team == 4 and row.full == 1 and row.share == 125 and row.chance == fullThreshold and row.fights == fightsBefore and row.beta == betaNow, string.format("the ledger: team 4, full moon, share 125%%, chance %s, %s fights before, beta %d (now)", row and row.chance, row and row.fights, betaNow))
		-- the announcement
		local selfLine, godLine = false, false
		for _, m in ipairs(messages) do
			if m.name == "Bot Tester 1" and m.text == string.format(PR.MSG.FOUND_SELF, PR.label(first)) then
				selfLine = true
			elseif m.name ~= "Bot Tester 1" and m.text == string.format(PR.MSG.FOUND, "Bot Tester 1", PR.label(first)) then
				godLine = true
			end
		end
		t.check(selfLine and godLine, "the announcement: the finder's line and everyone else's (\"" .. string.format(PR.MSG.FOUND, "Bot Tester 1", PR.label(first)) .. "\")")
		t.check(r.reached[1] == "regalia:first-piece", "the Hall of Fame asked: regalia:first-piece")
		-- the same piece again: no. 2 (the dice at their lowest)
		PR.random = function()
			return 1
		end
		local item2 = PR.onBossReward(antirra, bot, bag, 1, 1)
		t.check(item2 and PR.lookText(item2) == string.format("Found by Bot Tester 1 on %s (no. 2).", today), "the same piece again: no. 2 (" .. (item2 and PR.lookText(item2) or "none") .. ")")
		-- the beta's numbers and the launch's are counted apart (the wipe keeps no character)
		t.check(PR.nextNumber(first.name, betaNow == 1) == 3 and PR.nextNumber(first.name, betaNow ~= 1) == 1, "the next number: 3 in this period, 1 in the other (beta and launch apart)")

		-- the failures (the ledger's row is written first, then the piece): the error each one logs is caught here, so a
		-- test run leaves no [error] line in the server's log
		local function ledgerRows()
			local n, id = 0, db.storeQuery("SELECT COUNT(*) AS `n` FROM `" .. TEST_LEDGER .. "`")
			if id then
				n = Result.getNumber(id, "n")
				Result.free(id)
			end
			return n
		end
		local errors = {}
		logger.error = function(fmt)
			errors[#errors + 1] = tostring(fmt)
		end
		local fightsNow, inBag, rowsNow = PR.fightsWithout(bot), bag:getSize(), ledgerRows()
		-- the ledger refuses the row (a database error): no piece, the counter as it was
		db.query = function(q, ...)
			if type(q) == "string" and q:find("INSERT INTO `" .. TEST_LEDGER .. "`", 1, true) then
				return false
			end
			return realQuery(q, ...)
		end
		local refused = PR.onBossReward(antirra, bot, bag, 1, 1)
		db.query = realQuery
		t.check(refused == false and bag:getSize() == inBag and ledgerRows() == rowsNow and PR.fightsWithout(bot) == fightsNow and #errors == 1 and errors[1]:find("ledger did not record", 1, true) ~= nil, "the ledger refuses the row: no piece, no row, the counter as it was, the error logged (" .. tostring(errors[1]) .. ")")
		-- the piece cannot be made: its row taken back, no piece, the counter as it was
		errors = {}
		Game.createItem = function()
			return nil
		end
		local unmade = PR.onBossReward(antirra, bot, bag, 1, 1)
		Game.createItem = realCreate
		logger.error = realError
		t.check(unmade == false and bag:getSize() == inBag and ledgerRows() == rowsNow and PR.fightsWithout(bot) == fightsNow and #errors == 1 and errors[1]:find("could not be made", 1, true) ~= nil, "the piece cannot be made: its row taken back, no piece, the counter as it was, the error logged")
		t.check(PR.nextNumber(first.name, betaNow == 1) == 3, "...and the next number is still 3")

		-- the 26 pieces equally likely
		PR.random = r.real.random
		local counts, pieces = {}, PR.droppable()
		for _ = 1, 260000 do
			local p = PR.pickPiece(pieces)
			counts[p.name] = (counts[p.name] or 0) + 1
		end
		local low, high, n = math.huge, 0, 0
		for _, c in pairs(counts) do
			n = n + 1
			low, high = math.min(low, c), math.max(high, c)
		end
		t.check(n == 26 and low >= 9500 and high <= 10500, string.format("260,000 picks: all 26 pieces, each between %d and %d times (10,000 expected)", low, high))

		-- an offline player rolls (the chest gives offline participants their share) and is saved as the chest saves him
		local resultOffline = db.storeQuery("SELECT `id` FROM `players` WHERE `name` = " .. db.escapeString(offline.name))
		if resultOffline then
			offline.guid = Result.getNumber(resultOffline, "id")
			Result.free(resultOffline)
		end
		if offline.guid and not Player(offline.name) then
			offline.exiva = exivaRows(offline.guid)
			local p = Game.getOfflinePlayer(offline.guid)
			if p then
				local okv = p:kv():scoped(PR.KV_SCOPE)
				offline.before = okv:get("fights") or false
				offline.piecesBefore = okv:get("pieces") or false
				PR.random = function(n)
					return n
				end
				local res = PR.onBossReward(antirra, p, bag, 1, 2)
				local after = tonumber(okv:get("fights")) or 0
				t.check(res == false and after == (tonumber(offline.before) or 0) + 1, "an offline participant rolls: one fight counted (" .. after .. ")")
				-- ...and finds a piece: into the container, the counter back to 0, one more piece counted (the chest then saves
				-- it with the rest of its loot); its first piece is no Hall of Fame record (held off for this bot)
				local heldReach = HallOfFame and HallOfFame.reach
				if HallOfFame then
					HallOfFame.reach = function()
						return true
					end
				end
				PR.random = function()
					return 1
				end
				local found = PR.onBossReward(antirra, p, bag, 1, 2)
				if HallOfFame then
					HallOfFame.reach = heldReach
				end
				-- (the bot's two zenith helms were no. 1 and no. 2 in the test's ledger, so this one is no. 3)
				local foundLook = found and PR.lookText(found) or "none"
				t.check(found and found:getParent() ~= nil and okv:get("fights") == 0 and tonumber(okv:get("pieces")) == (tonumber(offline.piecesBefore) or 0) + 1 and foundLook == string.format("Found by %s on %s (no. 3).", offline.name, today), "...and finds a piece: in the container with its line (\"" .. foundLook .. "\"), the counter 0, one more piece counted")
				-- put back and save, as the chest would have saved it
				for key, value in pairs({ fights = offline.before, pieces = offline.piecesBefore }) do
					if value == false then
						okv:remove(key)
					else
						okv:set(key, value)
					end
				end
				p:save()
				offline.restored = true
				t.check(putExivaBack(p, offline.guid, offline.exiva), "...and its Exiva settings as before its offline save (Canary resets them there: an engine bug, recorded)")
			else
				t.check(false, "Bot Tester 2 loads offline")
			end
		else
			t.log("Bot Tester 2 is online or missing: the offline check is skipped")
		end
		bag:remove()
	end)
	Player.sendTextMessage = realSend
	if _G.GlobalBosses then
		_G.GlobalBosses[FAKE_BOSS] = nil
		for _, id in ipairs(fakeFights) do
			_G.GlobalBosses[id] = nil
		end
	end
	logger.error, db.query, Game.createItem = realError, realQuery, realCreate
	-- Bot Tester 2's counter back on every path (an error after its roll left it raised)
	if offline.guid and offline.before ~= nil and not offline.restored and not Player(offline.name) then
		local p = Game.getOfflinePlayer(offline.guid)
		if p then
			for key, value in pairs({ fights = offline.before, pieces = offline.piecesBefore }) do
				if value == false then
					p:kv():scoped(PR.KV_SCOPE):remove(key)
				elseif value ~= nil then
					p:kv():scoped(PR.KV_SCOPE):set(key, value)
				end
			end
			p:save()
			if offline.exiva then
				putExivaBack(p, offline.guid, offline.exiva)
			end
		end
	end
	PR.ITEM_IDS = realIds
	PR.LEDGER = realLedger
	PR.switches = realSwitches
	PR.buildPieces()
	if Almanac then
		Almanac.fight = realFight
	end
	db.query("DROP TABLE IF EXISTS `" .. TEST_LEDGER .. "`")
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	end
	local fixed = PRT.finish(bot, r)
	t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
	local ids = 0
	for _, p in ipairs(PR.PIECE_LIST) do
		ids = ids + (p.id == realIds[p.name] and 1 or 0)
	end
	t.check(PR.LEDGER == "lunaris_regalia_ledger" and PR.switches == realSwitches and ids == 26, "after the test: the real ledger, the real switches (" .. #PR.droppable() .. " pieces can drop) and the real ids again")
	t.done()
end
