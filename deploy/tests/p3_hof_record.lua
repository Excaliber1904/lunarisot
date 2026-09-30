-- Phase 3 #6: the Hall of Fame in the game (data/libs/systems/hall_of_fame.lua and its scripts). The marks (level,
-- vocation, skill), who counts (staff and test accounts never; tests allow two bots), exactly once per character,
-- the first and the first of a vocation, a GM's void (the next in line moves up; the voided one never again),
-- restart-safe loading, quest and Elite Hunter firsts through real storage updates, bosses: a reward-chest boss
-- (Grorlam) and a boss without one (Robby the Reckless) killed by Bot Tester 1's damage (the real death, loot and
-- callbacks), the kept kills per boss, the look text, the bestiary count, and the costs. Test subjects use level
-- 990000 so no real mark is touched; every row and storage it creates is removed and the firsts loaded again.
-- Needs 2 bots.
return function(t)
	local HOF = HallOfFame
	local a, b = Player("Bot Tester 1"), Player("Bot Tester 2")
	if not t.check(a ~= nil and b ~= nil, "Bot Tester 1 and 2 are online") then
		return t.done()
	end
	local aId, bId = a:getGuid(), b:getGuid()
	local started = os.time()
	local announced = {}
	local realAnnounce = HOF.announce
	HOF.announce = function(text, achievers, time)
		announced[#announced + 1] = text
		return realAnnounce(text, achievers, time)
	end
	local questStorage = HOF.quests[1].storage
	local eliteStorage = HOF.eliteHunter.storage
	local saved = { quest = { a:getStorageValue(questStorage) }, elite = { a:getStorageValue(eliteStorage) } }
	local grorlam, robby = 205, 764
	local function cleanup()
		HOF.announce = realAnnounce
		HOF.allow[aId], HOF.allow[bId] = nil, nil
		db.query(string.format("DELETE FROM `lunaris_hof_marks` WHERE `player_id` IN (%d, %d) AND `achieved_at` >= %d", aId, bId, started - 5))
		db.query(string.format("DELETE m FROM `lunaris_hof_kill_members` m JOIN `lunaris_hof_kills` k ON k.`id` = m.`kill_id` WHERE k.`killed_at` >= %d AND k.`race_id` IN (%d, %d)", started - 5, grorlam, robby))
		db.query(string.format("DELETE FROM `lunaris_hof_kills` WHERE `killed_at` >= %d AND `race_id` IN (%d, %d)", started - 5, grorlam, robby))
		local p = Player("Bot Tester 1")
		if p then
			p:setStorageValue(questStorage, saved.quest[1])
			p:setStorageValue(eliteStorage, saved.elite[1])
			for _, entry in ipairs(HOF.bestiaryRaces) do
				p:setStorageValue(HOF.BESTIARY_STORAGE + entry.race, -1)
			end
		end
		HOF.bestiaryDone[aId] = nil
		HOF.load()
	end
	-- rows this test left from an earlier failed run
	db.query(string.format("DELETE FROM `lunaris_hof_marks` WHERE `player_id` IN (%d, %d) AND `subject` LIKE '%%990000'", aId, bId))
	HOF.load()

	-- the marks
	local function marks(list)
		local out = {}
		for _, m in ipairs(list) do
			out[#out + 1] = type(m) == "table" and (m[1] .. (m[2] and "v" or "")) or tostring(m)
		end
		return table.concat(out, ",")
	end
	t.check(marks(HOF.levelMarks(99, 100)) == "100v" and marks(HOF.levelMarks(140, 210)) == "150,200v" and marks(HOF.levelMarks(490, 720)) == "500v,600v,700v" and marks(HOF.levelMarks(100, 149)) == "", "level marks: 100 (and per vocation), 150, 200, ... 500, then every 100: " .. marks(HOF.levelMarks(490, 720)))
	t.check(marks(HOF.skillMarks(SKILL_MAGLEVEL, 49, 50)) == "50" and marks(HOF.skillMarks(SKILL_MAGLEVEL, 99, 112)) == "100,110" and marks(HOF.skillMarks(SKILL_SWORD, 79, 95)) == "80,90" and marks(HOF.skillMarks(SKILL_SHIELD, 100, 109)) == "", "skill marks: magic 50/70/90/100 then every 10, fighting 80/90/100 then every 10")

	-- who counts
	t.check(HOF.excluded[aId] == true and not HOF.eligible(a) and not HOF.eligible(t.player), "a test account (e-mail @bot1) and the god never count")
	HOF.allow[aId], HOF.allow[bId] = true, true
	t.check(HOF.eligible(a) and HOF.eligible(b), "the test allows Bot Tester 1 and 2")

	-- first, first of a vocation, once per character (Bot Tester 1 is a knight, 2 a paladin)
	local subject = "level:990000"
	local r1 = HOF.reach(a, subject, "level", "reach level 990000", true)
	local r2 = HOF.reach(b, subject, "level", "reach level 990000", true)
	local r3 = HOF.reach(a, subject, "level", "reach level 990000", true)
	local r4 = HOF.reach(t.player, subject, "level", "reach level 990000", true)
	t.check(r1 == "first" and r2 == "vocation" and r3 == nil and r4 == nil, string.format("first: Bot Tester 1; Bot Tester 2 first of the paladins; again and the god: nothing (%s, %s, %s, %s)", tostring(r1), tostring(r2), tostring(r3), tostring(r4)))
	t.check(announced[1] == "Bot Tester 1 is the first to reach level 990000!" and announced[2] == "Bot Tester 2 is the first paladin to reach level 990000!" and #announced == 2, "told: " .. table.concat(announced, " / "))
	t.check(HOF.isBeta(os.time()) and HOF.isBeta(HOF.settings.launch - 1) and not HOF.isBeta(HOF.settings.launch), "before the launch it is beta (the line says so)")

	t.after(1500, function(t)
		local a, b = Player("Bot Tester 1"), Player("Bot Tester 2")
		local function rows(where)
			local list = {}
			local resultId = db.storeQuery("SELECT `id`, `subject`, `kind`, `player_id`, `name`, `level`, `vocation`, `vocation_base`, `beta`, `voided_at` FROM `lunaris_hof_marks` WHERE " .. where .. " ORDER BY `id`")
			if resultId then
				repeat
					list[#list + 1] = { id = Result.getNumber(resultId, "id"), player = Result.getNumber(resultId, "player_id"), name = Result.getString(resultId, "name"), level = Result.getNumber(resultId, "level"), vocation = Result.getNumber(resultId, "vocation"), base = Result.getNumber(resultId, "vocation_base"), beta = Result.getNumber(resultId, "beta"), kind = Result.getString(resultId, "kind") }
				until not Result.next(resultId)
				Result.free(resultId)
			end
			return list
		end
		local list = rows("`subject` = 'level:990000'")
		t.check(#list == 2 and list[1].player == aId and list[1].name == "Bot Tester 1" and list[1].level == a:getLevel() and list[1].vocation == a:getVocation():getId() and list[1].base == 4 and list[1].beta == 1 and list[2].player == bId and list[2].base == 3, "one row per character, in order, with name, level, vocation (base 4 = knight), beta")

		-- restart-safe: loading again gives the same firsts
		local before = HOF.firsts[subject], HOF.vocationFirsts[subject .. "/3"]
		HOF.load()
		t.check(HOF.firsts[subject] == aId and HOF.vocationFirsts[subject .. "/4"] == aId and HOF.vocationFirsts[subject .. "/3"] == bId and (HOF.counts[aId] or 0) >= 1 and (HOF.counts[bId] or 0) >= 1, "after loading again (a restart): the same firsts")

		-- a GM voids Bot Tester 1's record: Bot Tester 2 moves up; Bot Tester 1 reaching it again is no new first
		db.query(string.format("UPDATE `lunaris_hof_marks` SET `voided_at` = %d, `voided_by` = 1, `void_reason` = 'test' WHERE `id` = %d", os.time(), list[1].id))
		HOF.load()
		t.check(HOF.firsts[subject] == bId, "voided: the next in line (Bot Tester 2) is now the first")
		announced = {}
		t.check(HOF.reach(a, subject, "level", "reach level 990000", true) == nil and #announced == 0, "Bot Tester 1 reaching it again: no new first, not told")

		-- the look text
		local count = HOF.counts[bId] or 0
		t.check(HOF.lookText(b, 1) == (count == 1 and "He holds a Hall of Fame first." or string.format("He holds %d Hall of Fame firsts.", count)) and HOF.lookText(b, -1):sub(1, 9) == "You hold " and HOF.lookText(t.player, 1) == nil, "look text: " .. tostring(HOF.lookText(b, 1)))

		-- the version the website bumps: the game reloads within a minute
		local version = HOF.version
		db.query("UPDATE `lunaris_hof_meta` SET `version` = `version` + 1 WHERE `id` = 1")
		HOF.poll()
		t.after(1000, function(t)
			t.check(HOF.version == version + 1, "the website's change is seen (version " .. version .. " -> " .. HOF.version .. ")")
			local a = Player("Bot Tester 1")

			-- a quest's last step and the Elite Hunter rank, through real storage updates
			announced = {}
			a:setStorageValue(questStorage, 0)
			a:setStorageValue(questStorage, HOF.quests[1].value)
			a:setStorageValue(eliteStorage, 6)
			a:setStorageValue(eliteStorage, HOF.eliteHunter.value)
			local questRows = rows(string.format("`player_id` = %d AND `subject` IN ('%s', 'hunt:elite-hunter')", aId, HOF.quests[1].subject))
			t.after(500, function(t)
				questRows = rows(string.format("`player_id` = %d AND `subject` IN ('%s', 'hunt:elite-hunter')", aId, HOF.quests[1].subject))
				t.check(#questRows == 2 and questRows[1].kind == "quest" and questRows[2].kind == "hunt", "the quest's last step and the Elite Hunter rank recorded (" .. #questRows .. " rows)")
				local questFirst = HOF.firsts[HOF.quests[1].subject] == aId
				t.check(not questFirst or table.contains(announced, "Bot Tester 1 is the first to complete The Annihilator!"), "and told when it was a first")

				-- bestiary: 100 entries completed
				local a = Player("Bot Tester 1")
				local total = #HOF.bestiaryRaces
				for i = 1, math.min(100, total) do
					a:setStorageValue(HOF.BESTIARY_STORAGE + HOF.bestiaryRaces[i].race, HOF.bestiaryRaces[i].toKill)
				end
				local done = HOF.bestiaryCount(a)
				local clock = os.clock()
				for _ = 1, 200 do
					HOF.bestiaryCount(a)
				end
				local perPlayer = (os.clock() - clock) * 1000 / 200
				HOF.bestiaryDone[aId] = 99
				HOF.checkBestiary(a)
				t.check(total > 400 and done >= 100 and #rows(string.format("`player_id` = %d AND `subject` = 'bestiary:100'", aId)) == 1, string.format("bestiary: %d entries in the game; 100 completed -> recorded", total))
				t.check(perPlayer < 2, string.format("the bestiary check costs %.3f ms a player (%.1f ms for 500 players, spread over 10 minutes)", perPlayer, perPlayer * 500))

				-- the cost of the storage callback for an ordinary storage
				clock = os.clock()
				for i = 1, 100000 do
					HOF.onStorageUpdate(a, 45000 + i % 7, i, i - 1)
				end
				t.check((os.clock() - clock) * 1000 < 100, string.format("100,000 ordinary storage updates cost %.1f ms", (os.clock() - clock) * 1000))

				-- bosses killed by a bot: out of the temple (no monsters in a protection zone)
				local place = Position(32312, 32122, 7)
				a:teleportTo(place)
				t.after(1600, function(t)
					local a = Player("Bot Tester 1")
					local function kill(name)
						local monster = Game.createMonster(name, Position(place.x + 1, place.y, place.z), false, true)
						if not monster then
							return false
						end
						if monster:getType():isRewardBoss() then
							monster:setReward(true)
							-- a reward boss's participants are the players it targets (as in a real fight)
							monster:addTarget(a)
						end
						doTargetCombatHealth(a:getId(), monster, COMBAT_PHYSICALDAMAGE, -monster:getMaxHealth() * 5, -monster:getMaxHealth() * 5, CONST_ME_NONE)
						return true
					end
					announced = {}
					local hadGrorlam, hadRobby = HOF.bossKills[grorlam] or 0, HOF.bossKills[robby] or 0
					t.check(HOF.bosses[grorlam] and HOF.bosses[grorlam].reward and HOF.bosses[robby] and not HOF.bosses[robby].reward and HOF.bossByName["Robby the Reckless"] == robby, "Grorlam (a reward-chest boss) and Robby the Reckless (none) are in the boss list")
					t.check(kill("Grorlam") and kill("Robby the Reckless"), "Grorlam and Robby the Reckless spawned and killed by Bot Tester 1")
					t.after(1500, function(t)
						local function kills(race)
							local list = {}
							local resultId = db.storeQuery(string.format("SELECT k.`id`, k.`boss`, k.`class`, m.`player_id`, m.`share` FROM `lunaris_hof_kills` k JOIN `lunaris_hof_kill_members` m ON m.`kill_id` = k.`id` WHERE k.`race_id` = %d AND k.`killed_at` >= %d ORDER BY k.`id`", race, started - 5))
							if resultId then
								repeat
									list[#list + 1] = { id = Result.getNumber(resultId, "id"), boss = Result.getString(resultId, "boss"), class = Result.getString(resultId, "class"), player = Result.getNumber(resultId, "player_id"), share = Result.getNumber(resultId, "share") }
								until not Result.next(resultId)
								Result.free(resultId)
							end
							return list
						end
						local g, r = kills(grorlam), kills(robby)
						t.check(#g == 1 and g[1].boss == "Grorlam" and g[1].class == "Nemesis" and g[1].player == aId and g[1].share == 100, "Grorlam: the kill with its team from the reward chest's list (Bot Tester 1, 100%)")
						t.check(#r == 1 and r[1].boss == "Robby the Reckless" and r[1].player == aId, "Robby the Reckless: the kill with everyone who damaged it")
						t.check((hadGrorlam > 0 or table.contains(announced, "Bot Tester 1 is the first to defeat Grorlam!")) and (hadRobby > 0 or table.contains(announced, "Bot Tester 1 is the first to defeat Robby the Reckless!")), "the first kill is told: " .. table.concat(announced, " / "))

						-- a team, and the kept kills per boss
						local b = Player("Bot Tester 2")
						local before = HOF.bossKills[robby] or 0
						local results = {}
						for _ = before + 1, HOF.settings.bossPlaces + 1 do
							results[#results + 1] = HOF.bossKill(robby, { { player = a, guid = aId, score = 0.75 }, { player = b, guid = bId, score = 0.25 }, { player = t.player, guid = t.player:getGuid(), score = 0.5 } }) ~= nil
						end
						t.check(HOF.bossKills[robby] == HOF.settings.bossPlaces and results[#results] == false, "the first " .. HOF.settings.bossPlaces .. " kills of a boss are kept, no more")
						local team = kills(robby)
						local last = {}
						for _, row in ipairs(team) do
							if row.id == team[#team].id then
								last[#last + 1] = row
							end
						end
						t.check(#last == 2 and last[1].share + last[2].share == 100, "a team: the god left out, the shares add up to 100% (" .. (last[1] and last[1].share or "?") .. " + " .. (last[2] and last[2].share or "?") .. ")")
						cleanup()
						t.check(HOF.firsts[subject] == nil and (HOF.bossKills[grorlam] or 0) == hadGrorlam, "cleaned up: the test's rows are gone and the firsts loaded again")
						t.done()
					end)
				end)
			end)
		end)
	end)
end
