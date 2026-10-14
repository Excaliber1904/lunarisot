-- Bigfoot's Burden: the warzones 1-3 (P0-H1, quest lane 1, 2026-10-14; truth sheet deploy/quests/truth/bigfoots-burden.md;
-- npc/gnomission.lua, scripts/quests/bigfoot_burden/movements_warzone_teleport.lua, movements_warzone_boss.lua,
-- creaturescripts_parasite.lua, movements_versperoth_spawn.lua, actions_rewards.lua, creaturescripts_bosses_warzone.lua).
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 240 bb3_warzones
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- Bot Tester 1 at Gnomission with CipSoft's lines (BigfootsBurdenLines.gnomission): his greeting and warzones; "hero"
-- (not only "heroes" after "job"); a spoil refused before the permission; the permission, then "already allowed"; the
-- snippet without and with the item, then "You already have this permission."; the hat before and after the first boss;
-- the lash; Gnomish Art Of War after the third; the refusals below rank IV. The warzone teleporters (the bot's moves
-- stubbed: it never enters a warzone): rank, permission, mission crystal, warzone 2 only after the first boss, 3 after
-- the second, a war hero's free entry. A boss room's 20 hours start at the entry (a second entry refused). Warzone 2's
-- wall (the handlers called with stand-in parasites): three hits break it, a kill in the minute after counts no more (one
-- Gnomevil), the wall regrows to a damage stage. Versperoth's fight with nobody in his room ends at his first turn: the
-- mound back, no Versperoth, his reward entry gone. The reward chest: five of its nine items, at most one statue piece,
-- the 100 oz check, the boss's refusal; the golden fruits once. The third boss's kill: Dungeon Cleaner, the kills from 0.
-- Puts back: every Bigfoot's Burden storage, the items, money, achievements and their progress, the boss cooldowns,
-- Versperoth's global values, warzoneConfig's functions, the stubs, the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local BBT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/bb_lib.lua")
local K = BBT.K
local L = BigfootsBurdenLines
local DIR = "data-otservbr-global/scripts/quests/bigfoot_burden/"

local NPCS = { Gnomission = Position(33007, 31891, 9) }
local SNIPPET, HAT, LASH, MISSION_CRYSTAL, FRUITS = 16136, 16205, 16206, 16242, 3020
local CHEST1 = { 16129, 16121, 16108, 3043, 16102, 16233, 16234, 16235, 15276 }
local PIECES1 = { [16233] = true, [16234] = true, [16235] = true }
local ITEMS = { SNIPPET, HAT, LASH, MISSION_CRYSTAL, FRUITS, 16119, 16120, 16113, 16114, 16229, 16230, 16231, 16237, 16238, 16239 }
for _, id in ipairs(CHEST1) do
	ITEMS[#ITEMS + 1] = id
end
local ACHIEVEMENTS = { "Gnomish Art Of War", "Dungeon Cleaner", "Final Strike", "Death on Strike", "Gnomebane's Bane", "Fall of the Fallen", "Death from Below", "Diplomatic Immunity" }
local PROGRESS = { "Death on Strike", "Fall of the Fallen", "Diplomatic Immunity" }
local BOSSES = { "Deathstrike", "Gnomevil", "Abyssador" }
local WALL = { Position(33098, 31979, 11), Position(33098, 31978, 11), Position(33098, 31977, 11), Position(33098, 31976, 11) }
local MOUND = Position(33075, 31878, 12)
local V = Storage.Quest.U9_60.BigfootsBurden.Versperoth

local saved

local function act(label, fn, gap)
	return { label = label, act = fn, gap = gap }
end

local function talk(npc, say, expect)
	return { npc = npc, say = say, expect = expect }
end

local function first(lines)
	return lines[1]
end

local function heardSince(text)
	return BBT.heardText(text, saved.heardAt)
end

-- the bot's moves recorded instead of made, its square faked: fn runs with the stubs, which go on every path
local function withMoves(bot, at, fn)
	local botId = bot:getId()
	saved.moves = {}
	BBT.stub("teleportTo", function(real)
		return function(self, pos, ...)
			if self:getId() == botId then
				saved.moves[#saved.moves + 1] = Position(pos.x, pos.y, pos.z)
				return true
			end
			return real(self, pos, ...)
		end
	end)
	if at then
		BBT.stub("getPosition", function(real)
			return function(self, ...)
				if self:getId() == botId then
					return Position(at.x, at.y, at.z)
				end
				return real(self, ...)
			end
		end)
	end
	local ok, err = pcall(fn)
	BBT.unstub("teleportTo")
	BBT.unstub("getPosition")
	if not ok then
		error(err, 0)
	end
end

local function wallStage()
	local stage = nil
	for _, pos in ipairs(WALL) do
		local tile = Tile(pos)
		local found = 0
		for id = 16169, 16171 do
			if tile and tile:getItemById(id) then
				found = id
			end
		end
		if stage == nil then
			stage = found
		elseif stage ~= found then
			return -1
		end
	end
	return stage
end

local function versperoths()
	local list = {}
	for _, c in ipairs(Game.getSpectators(MOUND, false, false, 12, 12, 10, 10)) do
		if c:isMonster() and c:getName() == "Versperoth" then
			list[#list + 1] = c
		end
	end
	return list
end

local steps = {
	-- Gnomission
	talk("Gnomission", "hi", function(answers, bot)
		local want = first(L.gnomission.greet):gsub("|PLAYERNAME|", bot:getName())
		return answers[1] == want, tostring(answers[1])
	end),
	talk("Gnomission", "warzones", first(L.gnomission.warzones)),
	talk("Gnomission", "hero", first(L.gnomission.heroes)),
	talk("Gnomission", "snippet", "You are not even allowed to enter the warzones yet."),
	talk("Gnomission", "mission", first(L.gnomission.missionGranted)),
	act("the permission", function(t, bot)
		t.check(bot:getStorageValue(K.WarzoneStatus) == 1, "WarzoneStatus 1")
	end),
	talk("Gnomission", "mission", first(L.gnomission.missionDone)),
	talk("Gnomission", "heroes", first(L.gnomission.heroes)),
	talk("Gnomission", "snippet", "I can't let you enter the warzone teleporter one for free, unless you hand me a Deathstrike's snippet."),
	act("a snippet", function(t, bot)
		bot:addItem(SNIPPET, 1)
	end),
	talk("Gnomission", "hero", first(L.gnomission.heroes)),
	talk("Gnomission", "snippet", first(L.gnomission.heroSnippet)),
	act("warzone 1 for free", function(t, bot)
		t.check(bot:getStorageValue(K.Warzone1Access) == 1 and bot:getItemCount(SNIPPET) == saved.items[SNIPPET], "the snippet taken, the free entry given")
		bot:addItem(SNIPPET, 1)
	end),
	talk("Gnomission", "hero", first(L.gnomission.heroes)),
	talk("Gnomission", "snippet", first(L.gnomission.heroDone)),
	act("a second snippet kept", function(t, bot)
		t.check(bot:getItemCount(SNIPPET) == saved.items[SNIPPET] + 1, "a second snippet is not taken")
		bot:removeItem(SNIPPET, 1)
		bot:addItem(HAT, 1)
	end),
	talk("Gnomission", "hero", first(L.gnomission.heroes)),
	talk("Gnomission", "hat", "You need to defeat the first warzone boss to be able to get free access to the second warzone."),
	act("the first boss beaten", function(t, bot)
		t.check(bot:getItemCount(HAT) == saved.items[HAT] + 1, "the hat kept before the first boss")
		bot:setStorageValue(K.WarzoneStatus, 2)
	end),
	talk("Gnomission", "hero", first(L.gnomission.heroes)),
	talk("Gnomission", "hat", first(L.gnomission.heroHat)),
	act("warzone 2 for free", function(t, bot)
		t.check(bot:getStorageValue(K.Warzone2Access) == 1 and bot:getItemCount(HAT) == saved.items[HAT], "the hat taken")
		t.check(not bot:hasAchievement("Gnomish Art Of War") or saved.had["Gnomish Art Of War"], "no Gnomish Art Of War after two")
		bot:setStorageValue(K.WarzoneStatus, 3)
		bot:addItem(LASH, 1)
	end),
	talk("Gnomission", "hero", first(L.gnomission.heroes)),
	talk("Gnomission", "lash", first(L.gnomission.heroLash)),
	act("all three", function(t, bot)
		t.check(bot:getStorageValue(K.Warzone3Access) == 1 and bot:getItemCount(LASH) == saved.items[LASH], "the lash taken")
		t.check(bot:hasAchievement("Gnomish Art Of War"), "Gnomish Art Of War")
	end),
	talk("Gnomission", "job", "I am responsible for our war {missions}, to {trade} with seasoned soldiers and rewarding war {heroes}."),
	act("below rank IV", function(t, bot)
		bot:setStorageValue(K.Rank, 1000)
	end),
	talk("Gnomission", "mission", "Sorry, you have not yet earned enough renown"),
	talk("Gnomission", "hero", first(L.gnomission.heroes)),
	talk("Gnomission", "lash", "It seems you did not even set one big foot into the warzone, I am sorry."),

	-- the warzone teleporters
	act("the teleporters", function(t, bot)
		bot:setStorageValue(K.Rank, 1440)
		for _, key in ipairs({ K.Warzone1Access, K.Warzone2Access, K.Warzone3Access }) do
			bot:setStorageValue(key, -1)
		end
		local tp = t.capture(DIR .. "movements_warzone_teleport.lua")[1]
		local squares = { Position(33013, 31880, 9), Position(33019, 31886, 9), Position(33022, 31902, 9) }
		local from = Position(33012, 31880, 9)
		local function enter(n)
			saved.heardAt = #BBT.heard + 1
			withMoves(bot, squares[n], function()
				tp.onStepIn(bot, nil, squares[n], from)
			end)
			return saved.moves[#saved.moves]
		end
		bot:setStorageValue(K.Rank, 1439)
		local to = enter(1)
		t.check(heardSince("You are not permitted to enter.") and to == from, "rank III: not permitted, back")
		bot:setStorageValue(K.Rank, 1440)
		bot:setStorageValue(K.WarzoneStatus, -1)
		to = enter(1)
		t.check(heardSince("You finally have enough renown among the gnomes") and to == from, "no permission: ask Gnomission")
		bot:setStorageValue(K.WarzoneStatus, 1)
		to = enter(1)
		t.check(heardSince("You need a mission crystal or a job done with Gnomission to enter.") and to == from, "no mission crystal: back")
		bot:addItem(MISSION_CRYSTAL, 2)
		to = enter(1)
		t.check(to == Position(32996, 31922, 10) and bot:getItemCount(MISSION_CRYSTAL) == saved.items[MISSION_CRYSTAL] + 1, "warzone 1: a mission crystal used")
		to = enter(2)
		t.check(heardSince("You have to beat the first warzone before you can enter the second.") and to == from and bot:getItemCount(MISSION_CRYSTAL) == saved.items[MISSION_CRYSTAL] + 1, "warzone 2 before the first boss: refused, the crystal kept")
		bot:setStorageValue(K.WarzoneStatus, 2)
		to = enter(3)
		t.check(heardSince("You have to beat the second warzone before you can enter the third.") and to == from, "warzone 3 before the second boss: refused")
		to = enter(2)
		t.check(to == Position(33011, 31943, 11) and bot:getItemCount(MISSION_CRYSTAL) == saved.items[MISSION_CRYSTAL], "warzone 2 after the first boss")
		bot:setStorageValue(K.WarzoneStatus, 3)
		bot:setStorageValue(K.Warzone3Access, 1)
		to = enter(3)
		t.check(to == Position(32989, 31909, 12) and bot:getItemCount(MISSION_CRYSTAL) == saved.items[MISSION_CRYSTAL], "warzone 3 for a war hero: free")
	end),

	-- a boss room's 20 hours start at the entry
	act("the boss room", function(t, bot)
		local room = t.capture(DIR .. "movements_warzone_boss.lua")[1]
		local zone = warzoneConfig[45700]
		if not t.check(zone ~= nil and not zone.locked, "Deathstrike's room is free") then
			return
		end
		bot:setBossCooldown("Deathstrike", 0)
		local door = {
			getActionId = function()
				return 45700
			end,
		}
		local from = Position(33099, 31908, 10)
		saved.heardAt = #BBT.heard + 1
		withMoves(bot, nil, function()
			room.onStepIn(bot, door, from, from)
		end)
		local wait = bot:getBossCooldown("Deathstrike") - os.time()
		t.check(saved.moves[1] == zone.teleportTo, "into the room")
		t.check(wait >= zone.interval - 10 and wait <= zone.interval, "the entry starts the 20 hours (" .. wait .. " s)")
		withMoves(bot, nil, function()
			room.onStepIn(bot, door, from, from)
		end)
		t.check(heardSince("You have already cleared this warzone in the last 20 hours.") and saved.moves[1] == from, "a second entry is refused")
	end),

	-- warzone 2's wall
	act("the wall", function(t, bot)
		saved.wallMod = t.capture(DIR .. "creaturescripts_parasite.lua")[1]
		local gnomevil = warzoneConfig.findByName("Gnomevil")
		if not t.check(wallStage() == 16169 and gnomevil and not gnomevil.locked, "the wall whole, Gnomevil's room free") then
			saved.wallMod = nil
			return
		end
		local master = {
			isPlayer = function()
				return false
			end,
		}
		local function kill(y)
			saved.parasiteSaid = nil
			saved.wallMod.onDeath({
				getMaster = function()
					return master
				end,
				getPosition = function()
					return Position(33097, y, 11)
				end,
				say = function(self, text)
					saved.parasiteSaid = text
				end,
			})
		end
		kill(31977)
		t.check(wallStage() == 16170, "the first hit: a damage stage")
		kill(31976)
		t.check(wallStage() == 16171, "the second hit: the next stage")
		saved.spawns, saved.resets = 0, 0
		saved.realSpawn, saved.realReset = warzoneConfig.spawnBoss, warzoneConfig.resetRoom
		warzoneConfig.spawnBoss = function()
			saved.spawns = saved.spawns + 1
		end
		warzoneConfig.resetRoom = function()
			saved.resets = saved.resets + 1
		end
		local ok, err = pcall(function()
			kill(31979)
			t.check(wallStage() == 0, "the third hit: the wall is gone")
			kill(31978)
			t.check(saved.parasiteSaid == "It seems that someone has already destroyed the walls in the last 30 minutes." and wallStage() == 0, "a kill in the minute after counts no more")
		end)
		warzoneConfig.spawnBoss, warzoneConfig.resetRoom = saved.realSpawn, saved.realReset
		saved.realSpawn, saved.realReset = nil, nil
		t.check(ok, "the wall's hits" .. (ok and "" or (": " .. tostring(err))))
	end, 63000),
	act("a minute after the break", function(t, bot)
		if not saved.wallMod then
			return
		end
		t.check(saved.spawns == 1, "one Gnomevil (" .. tostring(saved.spawns) .. ")")
		t.check(wallStage() == 16171, "the wall back at a damage stage, not whole (" .. wallStage() .. ")")
	end),

	-- Versperoth with nobody in his room
	act("Versperoth", function(t, bot)
		local mound = Tile(MOUND) and Tile(MOUND):getItemById(16173)
		if not t.check(mound ~= nil and Game.getStorageValue(V.Battle) ~= 1 and #versperoths() == 0, "the mound is there, no fight") then
			return
		end
		saved.versperothMod = t.capture(DIR .. "movements_versperoth_spawn.lua")[1]
		withMoves(bot, nil, function()
			saved.versperothMod.onStepIn(bot, mound, MOUND, Position(MOUND.x, MOUND.y + 1, MOUND.z))
		end)
		local list = versperoths()
		t.check(Game.getStorageValue(V.Battle) == 1 and #list == 1 and Tile(MOUND):getItemById(16173) == nil, "the fight: Versperoth up, the mound gone")
		saved.versperothId = list[1] and list[1]:getId()
	end, 22000),
	act("his first turn, nobody there", function(t, bot)
		if not saved.versperothMod then
			return
		end
		t.check(Game.getStorageValue(V.Battle) == 0, "the fight ended (Battle " .. tostring(Game.getStorageValue(V.Battle)) .. ")")
		t.check(#versperoths() == 0 and Tile(MOUND):getItemById(16173) ~= nil, "no Versperoth, the mound back")
		t.check(saved.versperothId == nil or _G.GlobalBosses[saved.versperothId] == nil, "his reward entry gone")
	end),

	-- the reward chest
	act("Deathstrike's chest", function(t, bot)
		local chest = t.capture(DIR .. "actions_rewards.lua")[1]
		local box = { uid = 3148 }
		saved.heardAt = #BBT.heard + 1
		chest.onUse(bot, box, box, nil, box, false)
		t.check(heardSince("Deathstrike defends his belongings and will not let you open his chest."), "not opened before the kill")
		-- (a run weighs about 100 oz, the mucus plug 85 of it, and takes up to two slots of the main backpack; the chest
		-- wants five free slots and 100 oz: the runs stop when the bot has no room for another)
		local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
		local runs = 0
		for run = 1, 6 do
			if not backpack or backpack:getEmptySlots(false) < 5 or bot:getFreeCapacity() < 100 * 100 then
				break
			end
			runs = run
			bot:setStorageValue(K.Warzone1Reward, 1)
			local before = {}
			for _, id in ipairs(CHEST1) do
				before[id] = bot:getItemCount(id)
			end
			chest.onUse(bot, box, box, nil, box, false)
			local kinds, pieces = 0, 0
			for _, id in ipairs(CHEST1) do
				if bot:getItemCount(id) > before[id] then
					kinds = kinds + 1
					if PIECES1[id] then
						pieces = pieces + 1
					end
				end
			end
			t.check(kinds == 5 and pieces <= 1 and bot:getStorageValue(K.Warzone1Reward) == 0, "run " .. run .. ": five items, " .. pieces .. " statue piece(s), the chest closed")
		end
		t.check(runs >= 1, "a chest opened (" .. runs .. "; the bot's room after them: " .. (backpack and backpack:getEmptySlots(false) or 0) .. " slots, " .. math.floor(bot:getFreeCapacity() / 100) .. " oz)")
		t.check(bot:hasAchievement("Final Strike"), "Final Strike")
		bot:setStorageValue(K.Warzone1Reward, 1)
		BBT.stub("getFreeCapacity", function(real)
			return function(self, ...)
				if self:getId() == bot:getId() then
					return 9999
				end
				return real(self, ...)
			end
		end)
		saved.heardAt = #BBT.heard + 1
		local ok, err = pcall(chest.onUse, bot, box, box, nil, box, false)
		BBT.unstub("getFreeCapacity")
		t.check(ok and heardSince("Please make sure that you have at least 5 free inventory slots") and bot:getStorageValue(K.Warzone1Reward) == 1, "99.99 oz free: refused, the chest kept")
		bot:setStorageValue(K.WarzoneStatus, 4)
		local fruit = { uid = 3147 }
		chest.onUse(bot, fruit, fruit, nil, fruit, false)
		t.check(bot:getItemCount(FRUITS) == saved.items[FRUITS] + 1 and bot:getStorageValue(K.WarzoneStatus) == 5, "the golden fruits")
		saved.heardAt = #BBT.heard + 1
		chest.onUse(bot, fruit, fruit, nil, fruit, false)
		t.check(heardSince("The chest is empty.") and bot:getItemCount(FRUITS) == saved.items[FRUITS] + 1, "once")
	end),

	-- the third boss's kill
	act("Abyssador's kill", function(t, bot)
		local death = t.capture(DIR .. "creaturescripts_bosses_warzone.lua")[1]
		bot:setStorageValue(K.WarzoneStatus, 3)
		bot:setStorageValue(K.BossKills, -1)
		local botId = bot:getId()
		death.onDeath({
			getName = function()
				return "Abyssador"
			end,
			getDamageMap = function()
				return { [botId] = { total = 1, ticks = os.time() } }
			end,
		})
		t.check(bot:getStorageValue(K.WarzoneStatus) == 4 and bot:getStorageValue(K.DoorGoldenFruits) == 1 and bot:getStorageValue(K.Warzone3Reward) == 1, "all three warzones: the fruits' door, the chest")
		t.check(bot:hasAchievement("Dungeon Cleaner"), "Dungeon Cleaner")
		t.check(bot:getStorageValue(K.BossKills) == 1, "the first kill counts 1 (" .. bot:getStorageValue(K.BossKills) .. ")")
	end),
}

return function(t)
	QW.run(t, {
		npcs = NPCS,
		steps = steps,
		setup = function(t, bot)
			saved = {
				keys = BBT.saveKeys(bot),
				items = BBT.saveItems(bot, ITEMS),
				money = BBT.saveMoney(bot),
				had = {},
				progress = {},
				cooldowns = {},
				battle = Game.getStorageValue(V.Battle),
				health = Game.getStorageValue(V.Health),
				heardAt = 1,
			}
			for _, name in ipairs(ACHIEVEMENTS) do
				saved.had[name] = bot:hasAchievement(name)
			end
			for _, name in ipairs(PROGRESS) do
				saved.progress[name] = bot:kv():scoped("achievements"):get(name .. "-progress")
			end
			-- each boss's cooldown row as it is (none at all is not 0: a 0 written back would add a row)
			for _, name in ipairs(BOSSES) do
				saved.cooldowns[name] = { raw = bot:kv():get(Player.bossCooldownScope(name)) }
			end
			t.check(BigfootsBurdenLines ~= nil and BigfootsBurdenLines.gnomission ~= nil and warzoneConfig ~= nil, "the quest's lines and the warzones are loaded")
			BBT.clearKeys(bot)
			bot:setStorageValue(K.QuestLine, 30)
			bot:setStorageValue(K.QuestLineComplete, 2)
			bot:setStorageValue(K.Rank, 1440)
			BBT.stubTimer()
			BBT.listen(bot)
		end,
		finish = function(t, bot)
			BBT.unstubAll()
			if saved.realSpawn then
				warzoneConfig.spawnBoss, warzoneConfig.resetRoom = saved.realSpawn, saved.realReset
			end
			-- a fight the test started and did not see end
			if Game.getStorageValue(V.Battle) == 1 and saved.versperothMod then
				for _, m in ipairs(versperoths()) do
					_G.GlobalBosses[m:getId()] = nil
					m:remove()
				end
				if Tile(MOUND) and not Tile(MOUND):getItemById(16173) then
					Game.createItem(16173, 1, MOUND)
				end
			end
			Game.setStorageValue(V.Battle, saved.battle)
			Game.setStorageValue(V.Health, saved.health)
			BBT.restoreKeys(bot, saved.keys)
			local log = BBT.restoreItems(bot, saved.items)
			BBT.restoreMoney(bot, saved.money)
			for _, name in ipairs(ACHIEVEMENTS) do
				if not saved.had[name] and bot:hasAchievement(name) then
					bot:removeAchievement(name)
				end
			end
			for _, name in ipairs(PROGRESS) do
				local scope = bot:kv():scoped("achievements")
				if saved.progress[name] == nil then
					scope:remove(name .. "-progress")
				else
					scope:set(name .. "-progress", saved.progress[name])
				end
			end
			for name, value in pairs(saved.cooldowns) do
				if value.raw == nil then
					bot:kv():remove(Player.bossCooldownScope(name))
				else
					bot:kv():set(Player.bossCooldownScope(name), value.raw)
				end
			end
			t.log("put back: " .. (log ~= "" and log or "items as they were"))
		end,
	})
end
