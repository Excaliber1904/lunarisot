-- Phase 3 #5 (D27): Moon Hunts in the game (data/libs/systems/moon_hunts.lua). The catalog (63 hunts open, 1 closed
-- until its hunting ground can be reached - Cobra Bastion opened 2026-10-01 with the boat, the Werelions hunt's Lion
-- Sanctum 2026-10-02 with An Ancient Feud (its doors' keys checked); every creature real; the
-- website's tables), taking (level, three slots, no twice), dropping (kills kept), the kill credit with real deaths (the damage map, a summon's damage for its master,
-- a summon's own death never, a party that really shares experience), the cap, done (Quest Log storage 2), the claim (experience = a quarter of the base experience times the
-- stage, Marks double the first time, rest 20 hours, the log line), saving and loading, ranks with the look text and
-- the Hall of Fame (Moonhunter), the !hunt text, and the costs. Bot Tester 1 and 2's Moon Hunts rows are wiped at the
-- start and at the end (test characters). Needs 2 bots.
return function(t)
	local MH = MoonHunts
	local HOF = HallOfFame
	local a, b = Player("Bot Tester 1"), Player("Bot Tester 2")
	if not t.check(a ~= nil and b ~= nil, "Bot Tester 1 and 2 are online") then
		return t.done()
	end
	local aId, bId = a:getGuid(), b:getGuid()
	local homeA, homeB = a:getPosition(), b:getPosition()
	local expA, expB = a:getExperience(), b:getExperience() -- the kills and claims give real experience: taken back
	-- the claim lifts Bot Tester 2 from level 8 to 9 and removeExperience takes off less than the level-up gave (the
	-- engine's level 8/9 quirk): the base health, mana and capacity are put back as they were
	local function statSnap(p)
		return { hp = p:getBaseMaxHealth(), mana = p:getBaseMaxMana(), capTotal = p:getCapacity(), health = p:getHealth(), curMana = p:getMana() }
	end
	local statsA, statsB = statSnap(a), statSnap(b)

	local function wipe(guid)
		db.query("DELETE FROM `lunaris_hunts_progress` WHERE `player_id` = " .. guid)
		db.query("DELETE FROM `lunaris_hunts_players` WHERE `player_id` = " .. guid)
		db.query("DELETE FROM `lunaris_hunts_log` WHERE `player_id` = " .. guid)
		MH.players[guid] = nil
	end
	local function count(query)
		local resultId = db.storeQuery(query)
		local n = 0
		if resultId then
			n = Result.getNumber(resultId, "n")
			Result.free(resultId)
		end
		return n
	end
	wipe(aId)
	wipe(bId)
	MH.load(a)
	MH.load(b)
	local sa = MH.state(a)
	t.log(string.format("Bot Tester 1 level %d (stage x%s), Bot Tester 2 level %d", a:getLevel(), tostring(a:getStageRateExperience()), b:getLevel()))

	-- the catalog
	local ids, creaturesOk, lists = {}, true, {}
	for _, hunt in ipairs(MH.hunts) do
		ids[hunt.id] = (ids[hunt.id] or 0) + 1
		lists[hunt.list] = (lists[hunt.list] or 0) + 1
		for _, name in ipairs(hunt.creatures) do
			if not MonsterType(name) then
				creaturesOk = false
				t.log("missing creature " .. name .. " in " .. hunt.id)
			end
		end
	end
	local unique = true
	for _, n in pairs(ids) do
		unique = unique and n == 1
	end
	t.check(#MH.hunts == 63 and #MH.closed == 1 and unique and creaturesOk, string.format("63 hunts open (Nimmersatt's Dragons closed: no way in yet), unique ids, every creature exists (%d/%d/%d/%d/%d/%d per list)", lists[1] or 0, lists[2] or 0, lists[3] or 0, lists[4] or 0, lists[5] or 0, lists[6] or 0))
	t.check(count("SELECT COUNT(*) AS n FROM `lunaris_hunts_catalog`") == 63 and count("SELECT COUNT(*) AS n FROM `lunaris_hunts_offers`") == #MH.offers and count("SELECT COUNT(*) AS n FROM `lunaris_hunts_ranks`") == 6, "the website's tables: 63 hunts, " .. #MH.offers .. " offers, 6 ranks")
	t.check(MH.rankIndex(0) == 1 and MH.rankIndex(49) == 1 and MH.rankIndex(50) == 2 and MH.rankIndex(1999) == 5 and MH.rankIndex(2000) == 6, "ranks: 0 Wanderer, 50 Tracker ... 2,000 Lunar Legend")
	-- Werelions and Werehyaenas: the Hyaena Lairs are open; the Lion Sanctum since An Ancient Feud (2026-10-02): its door
	-- (Domizian's phrase), the boss room's and the Lairs door carry the quest's keys, and the lion column works
	local werelions = MH.byId["werelions"]
	local function doorKey(pos, id)
		local door = Tile(pos) and Tile(pos):getItemById(id)
		return door and door:getActionId() or 0
	end
	local AFQ = AncientFeud
	t.check(werelions ~= nil and not werelions.closed and AFQ ~= nil and doorKey(Position(33124, 32261, 10), 5122) == AFQ.DOOR and doorKey(Position(33123, 32230, 12), 31570) == AFQ.STORAGE.BossDoor and doorKey(Position(33159, 32322, 12), 31570) == AFQ.SHORTCUT and Tile(AFQ.POS.columnDown):getItemById(33085) ~= nil,
		"Werelions and Werehyaenas is open; the Lion Sanctum opens through An Ancient Feud (its three doors' keys, the lion column)")

	-- taking and dropping
	local ok, text = MH.take(a, "rotworms")
	t.check(ok and sa.slots[1] == "rotworms" and a:getStorageValue(MH.STORAGE_SLOTS[1]) == 1 and a:getStorageValue(MH.STORAGE_STARTED) == 1, "take Rotworms: slot 1, Quest Log slot 1 hunting: " .. text)
	ok, text = MH.take(a, "rotworms")
	t.check(not ok and text:find("already") ~= nil, "the same hunt twice: " .. text)
	if a:getLevel() < 500 then
		ok, text = MH.take(a, "secret-library")
		t.check(not ok and text:find("level 500") ~= nil, "a list above the level: " .. text)
	end
	MH.take(a, "trolls")
	MH.take(a, "orcs")
	ok, text = MH.take(a, "minotaurs")
	t.check(not ok and text:find("3 hunts") ~= nil, "a fourth hunt: " .. text)
	sa.hunts["orcs"].kills = 10
	ok, text = MH.drop(a, "orcs")
	t.check(ok and sa.slots[3] == nil and a:getStorageValue(MH.STORAGE_SLOTS[3]) == 0 and sa.hunts["orcs"].kills == 10, "drop Orcs: slot 3 free, its 10 kills kept: " .. text)
	ok, text = MH.take(a, "orcs")
	t.check(ok and sa.hunts["orcs"].kills == 10 and text:find("10 kills from before") ~= nil, "take Orcs again: " .. text)
	MH.drop(a, "orcs")
	local available, resting = MH.available(a)
	t.check(#available > 0 and available[1].list >= available[#available].list and resting == 0, string.format("%d hunts to take, highest list first, none resting", #available))

	-- kills: out of the temple (no monsters in a protection zone)
	local place = Position(32312, 32122, 7)
	a:teleportTo(place)
	b:teleportTo(Position(place.x - 1, place.y, place.z))
	MH.take(b, "rotworms")
	t.after(1200, function(t)
		local a, b = Player("Bot Tester 1"), Player("Bot Tester 2")
		local sa, sb = MH.state(a), MH.state(b)
		local spot = Position(place.x + 1, place.y, place.z)
		local function spawn(name)
			return Game.createMonster(name, spot, false, true)
		end
		local function hit(attacker, monster, amount)
			doTargetCombatHealth(attacker:getId(), monster, COMBAT_PHYSICALDAMAGE, -amount, -amount, CONST_ME_NONE)
		end
		local rotworm = MonsterType("rotworm"):experience()

		-- a death is processed a moment after the killing blow: each step checks the deaths of the step before
		local afterKills
		local m, other, summon, party, sharing, before
		local e = sa.hunts["rotworms"]
		local steps = {
			function()
				m = spawn("rotworm")
				hit(a, m, m:getMaxHealth() * 5)
			end,
			function()
				t.check(sa.hunts["rotworms"].kills == 1 and sa.hunts["rotworms"].exp == rotworm and sb.hunts["rotworms"].kills == 0, "a rotworm killed by Bot Tester 1 counts for Bot Tester 1 only (no party): " .. sa.hunts["rotworms"].kills .. "/" .. sb.hunts["rotworms"].kills)
				m = spawn("carrion worm")
				hit(a, m, math.floor(m:getMaxHealth() * 0.3))
				hit(b, m, m:getMaxHealth() * 5)
			end,
			function()
				t.check(sa.hunts["rotworms"].kills == 2 and sb.hunts["rotworms"].kills == 1, string.format("a carrion worm hit by both counts for both: %d/%d", sa.hunts["rotworms"].kills, sb.hunts["rotworms"].kills))
				summon = spawn("rotworm")
				summon:setMaster(a)
				m = spawn("rotworm")
				hit(summon, m, m:getMaxHealth() * 5)
			end,
			function()
				t.check(sa.hunts["rotworms"].kills == 3, "a summon's kill counts for its master: " .. sa.hunts["rotworms"].kills)
				hit(a, summon, summon:getMaxHealth() * 5)
			end,
			function()
				t.check(sa.hunts["rotworms"].kills == 3, "the summon's own death does not count")
				m = spawn("troll")
				hit(a, m, m:getMaxHealth() * 5)
			end,
			function()
				t.check(sa.hunts["trolls"].kills == 1 and sa.hunts["rotworms"].kills == 3, "a troll counts for Trolls only")
				-- a party: Bot Tester 2 hits a creature (active), Bot Tester 1 kills another alone
				party = Party(a)
				party:addInvite(b)
				party:addMember(b)
				party:setSharedExperience(true)
				m = spawn("rotworm")
				hit(b, m, math.floor(m:getMaxHealth() * 0.3))
				other = spawn("rotworm")
				hit(a, other, math.floor(other:getMaxHealth() * 0.3))
				sharing = party:isSharedExperienceActive() and party:isSharedExperienceEnabled()
				before = sb.hunts["rotworms"].kills
				hit(a, other, other:getMaxHealth() * 5)
			end,
			function()
				if sharing then
					t.check(sb.hunts["rotworms"].kills == before + 1, "the party shares experience: Bot Tester 1's kill counts for Bot Tester 2 too")
				else
					t.check(sb.hunts["rotworms"].kills == before, string.format("the party does not really share (levels %d/%d or inactive): no kill for Bot Tester 2", a:getLevel(), b:getLevel()))
				end
				hit(a, m, m:getMaxHealth() * 5) -- the creature Bot Tester 2 hit: counts for both anyway

				-- the rule itself with a party that shares (the bots' levels are too far apart for a real one)
				local probe = spawn("rotworm")
				hit(a, probe, math.floor(probe:getMaxHealth() * 0.3))
				local fake = { active = true, enabled = true }
				function fake.isSharedExperienceActive(self)
					return self.active
				end
				function fake.isSharedExperienceEnabled(self)
					return self.enabled
				end
				function fake.getLeader()
					return a
				end
				function fake.getMembers()
					return { b }
				end
				local realGetParty = Player.getParty
				Player.getParty = function(self)
					if self:getId() == a:getId() then
						return fake
					end
					return realGetParty(self)
				end
				local function names()
					local list = {}
					for _, p in ipairs(MH.creditedPlayers(probe)) do
						list[#list + 1] = p:getName()
					end
					table.sort(list)
					return table.concat(list, ", ")
				end
				local sharingNames = names()
				fake.enabled = false
				local switchedOnly = names()
				fake.active, fake.enabled = false, true
				local offNames = names()
				Player.getParty = realGetParty
				probe:remove()
				t.check(sharingNames == "Bot Tester 1, Bot Tester 2" and switchedOnly == "Bot Tester 1" and offNames == "Bot Tester 1", string.format("a party that shares counts for everyone (%s); switched on but not sharing (%s) or off (%s) only the hitter", sharingNames, switchedOnly, offNames))
			end,
			function()
				party:disband()
				e.kills = 249
				m = spawn("rotworm")
				hit(a, m, m:getMaxHealth() * 5)
			end,
			function()
				t.check(e.kills == 250 and a:getStorageValue(MH.STORAGE_SLOTS[1]) == 2 and MH.isComplete(MH.byId["rotworms"], e), "the 250th kill: done, Quest Log slot 1 shows it completed")
				m = spawn("rotworm")
				hit(a, m, m:getMaxHealth() * 5)
			end,
			function()
				t.check(e.kills == 250, "no kills past the hunt's number")
				t.check(MH.questDescription(a, 1):find("Done!") ~= nil and MH.questDescription(a, 2):find("Trolls") ~= nil, "Quest Log: " .. MH.questDescription(a, 1):sub(1, 80))
				afterKills()
			end,
		}
		local function run(i)
			steps[i]()
			if i < #steps then
				t.after(700, function()
					run(i + 1)
				end)
			end
		end

		afterKills = function()
			-- the claim
			e.exp = 10000
			local stage = a:getStageRateExperience()
			local expected = math.floor(10000 * MH.settings.expShare * stage)
			local expBefore = a:getExperience()
			ok, text = MH.claim(a, "rotworms")
			local gained = a:getExperience() - expBefore
			t.check(ok and gained == expected, string.format("claim: %d experience (10,000 base x 0.25 x stage %s = %d): %s", gained, tostring(stage), expected, text))
			t.check(sa.marks == 2 and sa.earned == 2 and sa.finished == 1 and sa.firsts == 1 and text:find("double") ~= nil, "the first Rotworms hunt pays 2 Moon Marks (list 1, doubled)")
			t.check(e.slot == 0 and sa.slots[1] == nil and a:getStorageValue(MH.STORAGE_SLOTS[1]) == 0 and e.done == 1 and math.abs(e.restUntil - (os.time() + MH.settings.restSeconds)) <= 2, "the slot is free, the hunt rests 20 hours")
			ok, text = MH.claim(a, "rotworms")
			t.check(not ok, "claiming twice: " .. text)
			ok, text = MH.take(a, "rotworms")
			t.check(not ok and text:find("rests") ~= nil, "taking it while it rests: " .. text)
			e.restUntil = 0
			MH.take(a, "rotworms")
			e.kills, e.exp = 250, 4000
			ok, text = MH.claim(a, "rotworms")
			t.check(ok and sa.marks == 3 and sa.finished == 2 and sa.firsts == 1 and text:find("double") == nil, "the second time: 1 Moon Mark")

			-- saving and loading
			sa.hunts["trolls"].kills = 77
			sa.dirty["trolls"] = true
			MH.flush(aId, true)
			MH.players[aId] = nil
			local loaded = MH.load(a)
			t.check(loaded.marks == 3 and loaded.earned == 3 and loaded.finished == 2 and loaded.slots[2] == "trolls" and loaded.hunts["trolls"].kills == 77 and loaded.hunts["rotworms"].done == 2 and loaded.hunts["rotworms"].restUntil > os.time(), "saved and loaded again: Marks, slots, kills, rest")
			local again = MH.load(a)
			t.check(again == loaded, "logging in again before the tick keeps the state in memory (newer than queued writes)")

			-- ranks, the look text, the Hall of Fame
			sa = MH.state(a)
			t.check(MH.lookText(a, 1) == nil, "Wanderers have no look text")
			sa.earned, sa.marks = 48, 48
			local te = sa.hunts["trolls"]
			te.kills, te.exp = 250, 5000
			local lines = {}
			local realSend = Player.sendTextMessage
			Player.sendTextMessage = function(self, kind, message, ...)
				if self:getId() == a:getId() then
					lines[#lines + 1] = message
				end
				return realSend(self, kind, message, ...)
			end
			MH.claim(a, "trolls")
			Player.sendTextMessage = realSend
			local subject = a:getSex() == PLAYERSEX_FEMALE and "She" or "He"
			t.check(sa.earned == 50 and MH.rankIndex(sa.earned) == 2 and table.concat(lines, " "):find("Tracker") ~= nil, "50 Moon Marks: rank Tracker, told: " .. (lines[#lines] or ""))
			t.check(MH.lookText(a, 1) == subject .. " is a Tracker of the Moon Hunts." and MH.lookText(a, -1) == "You are a Tracker of the Moon Hunts.", "look text: " .. tostring(MH.lookText(a, 1)))

			local hofBefore = HOF.firsts["hunt:moon-moonhunter"]
			HOF.allow[aId] = true
			sa.earned = 498
			sa.hunts["orcs"].kills, sa.hunts["orcs"].exp = 300, 0
			MH.take(a, "orcs")
			MH.claim(a, "orcs")
			t.check(MH.rankIndex(sa.earned) == 4 and (hofBefore ~= nil or HOF.firsts["hunt:moon-moonhunter"] == aId), "500 Moon Marks: Moonhunter" .. (hofBefore and " (a first existed already)" or ", the Hall of Fame's first"))
			t.check(count("SELECT COUNT(*) AS n FROM `lunaris_hof_subjects` WHERE `subject` LIKE 'hunt:moon-%'") == 3, "the Hall of Fame lists Moonhunter, Night Warden and Lunar Legend")

			-- the log adds up
			t.after(1500, function(t)
				local a = Player("Bot Tester 1")
				local sa = MH.state(a)
				t.check(count(string.format("SELECT COUNT(*) AS n FROM `lunaris_hof_marks` WHERE `subject` = 'hunt:moon-moonhunter' AND `player_id` = %d", aId)) == 1, "the Hall of Fame row for Moonhunter is saved")
				db.query(string.format("DELETE FROM `lunaris_hof_marks` WHERE `subject` LIKE 'hunt:moon-%%' AND `player_id` = %d", aId))
				HOF.allow[aId] = nil
				HOF.load()
				local logged = count(string.format("SELECT COALESCE(SUM(`marks`), 0) AS n FROM `lunaris_hunts_log` WHERE `player_id` = %d AND `kind` = 'claim'", aId))
				t.check(count(string.format("SELECT COUNT(*) AS n FROM `lunaris_hunts_log` WHERE `player_id` = %d AND `kind` = 'claim'", aId)) == 4 and logged == 2 + 1 + 2 + 2, "4 claims in the log, " .. logged .. " Moon Marks (Rotworms 2 then 1, Trolls 2, Orcs 2)")

				-- !hunt and the Quest Log
				local status = MH.statusText(a)
				local longest = 0
				for line in status:gmatch("[^\n]+") do
					longest = math.max(longest, #line)
				end
				t.check(longest <= 30 and status:find("Moonhunter") ~= nil, "!hunt: lines of at most 30 letters (" .. longest .. ")")
				t.check(MH.rankDescription(a):find("Rank: Moonhunter") ~= nil, "Quest Log rank: " .. MH.rankDescription(a))

				-- costs: the kill path for a player with a finished hunt, and building one flush for 500 players
				MH.take(a, "rotworms")
				sa.hunts["rotworms"].restUntil = 0
				MH.take(a, "rotworms")
				sa.hunts["rotworms"].kills = MH.byId["rotworms"].kills
				local m = Game.createMonster("rotworm", Position(place.x + 1, place.y, place.z), false, true)
				doTargetCombatHealth(a:getId(), m, COMBAT_PHYSICALDAMAGE, -1, -1, CONST_ME_NONE)
				local clock = os.clock()
				for _ = 1, 10000 do
					MH.onKill(m)
				end
				local perKill = (os.clock() - clock) * 1000 / 10000
				t.check(perKill < 0.05, string.format("a kill costs %.4f ms (10,000 kills: %.1f ms)", perKill, perKill * 10000))
				m:remove()
				local fake = {}
				for i = 1, 500 do
					local s = { hunts = {}, dirty = {} }
					for _, id in ipairs({ "dragons", "hydras", "demons" }) do
						s.hunts[id] = { slot = 1, kills = 100, exp = 70000, restUntil = 0, done = 0, firstAt = 0 }
						s.dirty[id] = true
					end
					fake[-i] = s
					MH.players[-i] = s
				end
				clock = os.clock()
				local rows = MH.flush()
				local flushMs = (os.clock() - clock) * 1000
				for id in pairs(fake) do
					MH.players[id] = nil
				end
				t.check(rows >= 1500 and flushMs < 50, string.format("one flush of %d rows (500 players) costs %.1f ms in the game", rows, flushMs))

				t.after(2500, function(t)
					db.query("DELETE FROM `lunaris_hunts_progress` WHERE `player_id` < 0")
					local a, b = Player("Bot Tester 1"), Player("Bot Tester 2")
					wipe(aId)
					wipe(bId)
					for _, key in ipairs({ MH.STORAGE_STARTED, MH.STORAGE_SLOTS[1], MH.STORAGE_SLOTS[2], MH.STORAGE_SLOTS[3] }) do
						a:setStorageValue(key, -1)
						b:setStorageValue(key, -1)
					end
					MH.load(a)
					MH.load(b)
					a:teleportTo(homeA)
					b:teleportTo(homeB)
					for _, pair in ipairs({ { a, expA }, { b, expB } }) do
						local extra = pair[1]:getExperience() - pair[2]
						if extra > 0 then
							pair[1]:removeExperience(extra, false)
						end
					end
					t.check(a:getExperience() == expA and b:getExperience() == expB, "both bots are back at their experience before the test")
					local statsOk = {}
					for _, pair in ipairs({ { a, statsA }, { b, statsB } }) do
						local p, snap = pair[1], pair[2]
						p:setMaxHealth(snap.hp)
						p:setMaxMana(snap.mana)
						-- setCapacity sets the base, getCapacity adds gear, conditions and the wheel: restore by the difference
						p:setCapacity(0)
						local bonus = p:getCapacity()
						p:setCapacity(snap.capTotal - bonus)
						p:addHealth(snap.health - p:getHealth())
						p:addMana(snap.curMana - p:getMana())
						local now = statSnap(p)
						statsOk[#statsOk + 1] = string.format("%s %d/%d/%d", p:getName(), now.hp, now.mana, now.capTotal / 100)
						t.check(now.hp == snap.hp and now.mana == snap.mana and now.capTotal == snap.capTotal and now.health == snap.health and now.curMana == snap.curMana, string.format("%s's health, mana and capacity are back (%d/%d/%d)", p:getName(), now.hp, now.mana, now.capTotal / 100))
					end
					t.log("health/mana/cap after the test: " .. table.concat(statsOk, ", "))
					t.check(count("SELECT COUNT(*) AS n FROM `lunaris_hunts_progress` WHERE `player_id` < 0") == 0, "the cost test's rows are gone; both bots start clean again")
					t.done()
				end)
			end)
		end
		run(1)
	end)
end
