-- Bigfoot's Burden: the recruit's tasks, ranks and Gnomally (P0-H1, quest lane 1, 2026-10-14; truth sheet
-- deploy/quests/truth/bigfoots-burden.md; lib/quests/bigfoots_burden.lua, npc/commander_stone.lua, gnomeral.lua,
-- gnomally.lua, scripts/quests/bigfoot_burden/actions_*.lua, creaturescripts_wiggler_kill.lua, lib/functions/players.lua).
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 330 bb2_tasks
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- Bot Tester 1 with CipSoft's lines (BigfootsBurdenLines): before the recruitment's end no task and no rank (a rank-up
-- overwrote the recruitment); Commander Stone at renown 0: his list, grade 0, the rank refusal, crystal keeper taken,
-- "taken", "not done", five damaged crystals repaired (a sixth refused, a wrong target told), the reward (a token, a
-- supply package, 5 renown, Crystal Keeper, the crystal taken back), taken again at once, its turn-in refused for 20 hours,
-- then paid; with full bags a task is not taken and a report moves nothing; spark hunting (an unready body told, seven
-- sparks, an eighth refused); rank I by a task's renown (Gnome Little Helper), the rank I list without Gnomeral's sentence;
-- ten wigglers (an eleventh not counted); the little pig decaying, fed three times (a fourth refused), a bought pig's
-- hour starting at its first meal, counting its own meals; Gnomally: "supply?", her words, renown for minor tokens (wrong input,
-- too many, tokens gone before the yes), rank II by her trade (Gnome Friend), a supply package without and with enough
-- tokens, a statue without and with its three pieces, her "crystal" and a multi-word offer; Gnomeral at rank II: his list,
-- the rank refusal, the matchmaker (the package's crystal, a wrong partner, the right one, the crystal kept, the Quest
-- Log), golem repair (four golems, a fifth refused); rank III (Gnomelike), spores (the right order, a wrong colour
-- ruins, a non-spore target ignored), the grindstone (the whetstone decaying, the Quest Log; a crumbled whetstone pays 5
-- renown and no package); Commander Stone's full list at rank II.
-- Puts back: every Bigfoot's Burden storage, every task item, token, package, statue and piece, the achievements, the
-- stubs (math.random for one grindstone), the items and monsters the test made, the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local BBT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/bb_lib.lua")
local K = BBT.K
local L = BigfootsBurdenLines
local BB = BigfootsBurden
local QUEST = "Bigfoot's Burden"
local DIR = "data-otservbr-global/scripts/quests/bigfoot_burden/"

local NPCS = {
	["Commander Stone"] = Position(32805, 31798, 10),
	Gnomally = Position(32795, 31746, 10),
	Gnomeral = Position(32963, 31875, 9),
}
local MINOR, MAJOR, PACKAGE = 16128, 16129, 15698
local REPAIR, EXTRACTOR, PIG, BELL, CPKG, WHETSTONE = 15703, 15696, 15828, 15832, 15802, 15826
local LONELY = { 15801, 15803, 15804, 15805, 15806, 15807, 15808 }
local PARTNER = { [15801] = 15809, [15803] = 15810, [15804] = 15811, [15805] = 15812, [15806] = 15813, [15807] = 15814, [15808] = 15815 }
local GATHERERS = { 15817, 15818, 15819, 15820, 15821 }
local PIECES, STATUE = { 16233, 16234, 16235 }, 16236
local ITEMS = { MINOR, MAJOR, PACKAGE, REPAIR, EXTRACTOR, PIG, BELL, CPKG, WHETSTONE, STATUE, 16242, 16101 }
for _, list in ipairs({ LONELY, GATHERERS, PIECES }) do
	for _, id in ipairs(list) do
		ITEMS[#ITEMS + 1] = id
	end
end
local ACHIEVEMENTS = { "Crystal Keeper", "Call Me Sparky", "One Foot Vs. Many", "The Picky Pig", "Crystals in Love", "Substitute Tinker", "Spore Hunter", "Grinding Again", "Gnome Little Helper", "Gnome Friend", "Gnomelike", "Honorary Gnome" }
local NONE = { uid = 0, itemid = 0, actionid = 0, type = 0 }

local saved
local made = {} -- items and monsters the test made (removed at the end if still there)
local realRandom = nil

local function act(label, fn, gap)
	return { label = label, act = fn, gap = gap }
end

local function talk(npc, say, expect)
	return { npc = npc, say = say, expect = expect }
end

local function first(lines)
	return lines[1]
end

local function count(bot, id)
	return bot:getItemCount(id) - (saved.items[id] or 0)
end

-- an item on the bot's square (a target to use a task item on)
local function place(bot, id)
	local item = Game.createItem(id, 1, bot:getPosition())
	if item then
		made[#made + 1] = item
	end
	return item
end

local function drop(item)
	if item and item:getPosition() and Tile(item:getPosition()) then
		pcall(function()
			item:remove()
		end)
	end
end

-- a free square beside the bot (for a monster the test makes and removes in the same step)
local function freeNear(pos)
	for _, d in ipairs({ { 2, 0 }, { -2, 0 }, { 0, 2 }, { 0, -2 }, { 1, 1 }, { -1, -1 } }) do
		local p = Position(pos.x + d[1], pos.y + d[2], pos.z)
		local tile = Tile(p)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
			return p
		end
	end
	return nil
end

local function heardSince(text)
	return BBT.heardText(text, saved.heardAt)
end

local function startsWith(prefix, without)
	return function(answers)
		local a = answers[1] or ""
		local ok = a:sub(1, #prefix) == prefix and (not without or not a:find(without, 1, true))
		return ok, a:sub(1, 160)
	end
end

local function renown(bot)
	return BB.renown(bot)
end

-- the bot's bags full (Player.addItemEx refuses for the bot only), put back with BBT.unstub("addItemEx")
local function bagsFull(bot)
	local botId = bot:getId()
	BBT.stub("addItemEx", function(real)
		return function(self, ...)
			if self:getId() == botId then
				return RETURNVALUE_NOTENOUGHROOM
			end
			return real(self, ...)
		end
	end)
end

local steps = {
	-- before the recruitment's end: no task, no rank
	act("not a recruit yet", function(t, bot)
		bot:setStorageValue(K.QuestLine, 22)
	end),
	talk("Commander Stone", "hi", first(L.stone.greet)),
	talk("Commander Stone", "mission", false),
	talk("Commander Stone", "keeper", false),
	act("no task, no rank before the recruitment's end", function(t, bot)
		t.check(bot:getStorageValue(K.MissionCrystalKeeper) == -1 and count(bot, REPAIR) == 0, "no keeper task for a player not yet a recruit")
		bot:setStorageValue(K.Rank, 40)
		bot:checkGnomeRank()
		t.check(bot:getStorageValue(K.QuestLine) == 22, "40 renown leaves the recruitment's step alone (QuestLine " .. bot:getStorageValue(K.QuestLine) .. ", it became 26 for good)")
		t.check(not bot:hasAchievement("Gnome Little Helper") or saved.had["Gnome Little Helper"], "no rank achievement before the recruitment's end")
		-- a true recruit (Gnomelvis' end), renown 0
		bot:setStorageValue(K.QuestLine, 25)
		bot:setStorageValue(K.QuestLineComplete, 2)
		bot:setStorageValue(K.Rank, 0)
	end),

	-- Commander Stone at renown 0
	talk("Commander Stone", "mission", BB.TEXT.stoneMissionsRankless),
	talk("Commander Stone", "rank", string.format(first(L.stone.rank), 0)),
	talk("Commander Stone", "extermination", BB.TEXT.rank),
	talk("Commander Stone", "keeper", first(L.stone.keeper)),
	act("the keeper task", function(t, bot)
		t.check(bot:getStorageValue(K.MissionCrystalKeeper) == 1 and bot:getStorageValue(K.RepairedCrystalCount) == 0, "taken: mission 1, count 0")
		t.check(count(bot, REPAIR) == 1, "a repair crystal")
	end),
	talk("Commander Stone", "keeper", first(L.stone.taken)),
	talk("Commander Stone", "report", BB.TEXT.stoneReportRankless),
	talk("Commander Stone", "keeper", first(L.stone.notDone)),
	act("five damaged crystals", function(t, bot)
		local use = t.capture(DIR .. "actions_crystal.lua")[1]
		local crystal = bot:getItemById(REPAIR, true)
		saved.heardAt = #BBT.heard + 1
		local wrong = place(bot, 3031)
		use.onUse(bot, crystal, crystal:getPosition(), wrong, wrong:getPosition(), false)
		drop(wrong)
		t.check(heardSince("This is no damaged crystal!") and bot:getStorageValue(K.RepairedCrystalCount) == 0, "a wrong target is told and not counted")
		for i = 1, 5 do
			local damaged = place(bot, i % 2 == 0 and 15712 or 15796)
			local at = damaged:getPosition()
			use.onUse(bot, crystal, crystal:getPosition(), damaged, at, false)
			t.check(Tile(at):getItemById(15800) ~= nil and bot:getStorageValue(K.RepairedCrystalCount) == i, "crystal " .. i .. " repaired (count " .. bot:getStorageValue(K.RepairedCrystalCount) .. ")")
			drop(Tile(at):getItemById(15800))
		end
		local sixth = place(bot, 15796)
		t.check(use.onUse(bot, crystal, crystal:getPosition(), sixth, sixth:getPosition(), false) == false and bot:getStorageValue(K.RepairedCrystalCount) == 5, "a sixth is not counted")
		drop(sixth)
		local _, text = BBT.mission(bot, QUEST, 12)
		t.check(text and text:find("5 / 5", 1, true) ~= nil, "Quest Log: " .. tostring(text))
		saved.minor, saved.packages = count(bot, MINOR), count(bot, PACKAGE)
	end),
	talk("Commander Stone", "report", BB.TEXT.stoneReportRankless),
	talk("Commander Stone", "keeper", first(L.stone.reportDone)),
	act("the keeper's reward", function(t, bot)
		t.check(count(bot, MINOR) == saved.minor + 1 and count(bot, PACKAGE) == saved.packages + 1, "a minor token and a supply package")
		t.check(renown(bot) == 5, "5 renown (" .. renown(bot) .. ")")
		t.check(bot:hasAchievement("Crystal Keeper"), "Crystal Keeper")
		t.check(count(bot, REPAIR) == 0, "the repair crystal taken back")
		t.check(bot:getStorageValue(K.MissionCrystalKeeper) == 0 and bot:getStorageValue(K.RepairedCrystalCount) == -1, "the task closed")
		local wait = bot:getStorageValue(K.CrystalKeeperTimout) - os.time()
		t.check(wait >= 20 * 3600 - 10 and wait <= 20 * 3600, "turned in again in 20 hours (" .. wait .. " s)")
	end),
	talk("Commander Stone", "keeper", first(L.stone.keeper)),
	act("taken again at once", function(t, bot)
		t.check(count(bot, REPAIR) == 1 and bot:getStorageValue(K.MissionCrystalKeeper) == 1, "a new repair crystal, the task open")
		bot:setStorageValue(K.RepairedCrystalCount, 5)
	end),
	talk("Commander Stone", "keeper", BB.TEXT.wait),
	act("the 20 hours", function(t, bot)
		t.check(renown(bot) == 5 and count(bot, MINOR) == saved.minor + 1, "nothing paid before the 20 hours")
		bot:setStorageValue(K.CrystalKeeperTimout, os.time() - 1)
	end),
	talk("Commander Stone", "keeper", first(L.stone.reportDone)),
	act("paid after the 20 hours", function(t, bot)
		t.check(renown(bot) == 10 and count(bot, MINOR) == saved.minor + 2 and count(bot, PACKAGE) == saved.packages + 2, "10 renown, two tokens, two packages")
		bagsFull(bot)
	end),
	-- a task whose item does not fit is not taken
	talk("Commander Stone", "spark", BB.TEXT.room),
	act("not taken with full bags", function(t, bot)
		BBT.unstub("addItemEx")
		t.check(bot:getStorageValue(K.MissionRaidersOfTheLostSpark) ~= 1 and count(bot, EXTRACTOR) == 0, "no task, no extractor")
	end),

	-- spark hunting
	talk("Commander Stone", "spark", first(L.stone.spark)),
	act("seven sparks", function(t, bot)
		t.check(count(bot, EXTRACTOR) == 1, "an extractor")
		local use = t.capture(DIR .. "actions_extractor.lua")[1]
		local extractor = bot:getItemById(EXTRACTOR, true)
		saved.heardAt = #BBT.heard + 1
		local unready = place(bot, 16197)
		use.onUse(bot, extractor, extractor:getPosition(), unready, unready:getPosition(), false)
		drop(unready)
		t.check(heardSince("This body is not ready yet.") and bot:getStorageValue(K.ExtractedCount) == 0, "a body not ready is told")
		for i = 1, 7 do
			local body = place(bot, 16194)
			local at = body:getPosition()
			use.onUse(bot, extractor, extractor:getPosition(), body, at, false)
			t.check(bot:getStorageValue(K.ExtractedCount) == i and Tile(at):getItemById(16195) ~= nil, "spark " .. i)
			drop(Tile(at):getItemById(16195))
		end
		local eighth = place(bot, 16194)
		t.check(use.onUse(bot, extractor, extractor:getPosition(), eighth, eighth:getPosition(), false) == false and bot:getStorageValue(K.ExtractedCount) == 7, "an eighth is not counted")
		drop(eighth)
	end),
	talk("Commander Stone", "spark", first(L.stone.reportDone)),
	act("the spark reward", function(t, bot)
		t.check(renown(bot) == 15 and count(bot, EXTRACTOR) == 0 and bot:hasAchievement("Call Me Sparky"), "15 renown, the extractor taken back, Call Me Sparky")
		-- rank I comes with the next keeper
		bot:setStorageValue(K.Rank, 25)
		bot:setStorageValue(K.CrystalKeeperTimout, os.time() - 1)
	end),
	talk("Commander Stone", "keeper", first(L.stone.keeper)),
	act("the keeper again", function(t, bot)
		bot:setStorageValue(K.RepairedCrystalCount, 5)
		saved.minor, saved.packages = count(bot, MINOR), count(bot, PACKAGE)
		bagsFull(bot)
	end),
	-- a report whose reward does not fit: nothing moves
	talk("Commander Stone", "keeper", BB.TEXT.room),
	act("nothing moved with full bags", function(t, bot)
		BBT.unstub("addItemEx")
		t.check(renown(bot) == 25 and count(bot, MINOR) == saved.minor and count(bot, PACKAGE) == saved.packages, "no renown, token or package")
		t.check(bot:getStorageValue(K.MissionCrystalKeeper) == 1 and count(bot, REPAIR) == 1 and bot:getStorageValue(K.CrystalKeeperTimout) < os.time(), "the task still open, the crystal kept, no 20 hours")
	end),
	talk("Commander Stone", "keeper", first(L.stone.reportDone)),
	act("rank I", function(t, bot)
		t.check(renown(bot) == 30, "30 renown")
		t.check(bot:getStorageValue(K.QuestLine) == 26 and bot:hasAchievement("Gnome Little Helper"), "rank I: QuestLine 26, Gnome Little Helper")
	end),
	talk("Commander Stone", "rank", string.format(first(L.stone.rank), 1)),
	talk("Commander Stone", "mission", startsWith("Four missions are available for your rank", "Gnomeral")),

	-- rank I: extermination and mushroom digging
	talk("Commander Stone", "extermination", first(L.stone.extermination)),
	act("ten wigglers", function(t, bot)
		local kill = t.capture(DIR .. "creaturescripts_wiggler_kill.lua")[1]
		for i = 1, 11 do
			kill.onDeath(nil, nil, bot, bot)
		end
		t.check(bot:getStorageValue(K.ExterminatedCount) == 10, "ten counted, an eleventh not (" .. bot:getStorageValue(K.ExterminatedCount) .. ")")
	end),
	talk("Commander Stone", "extermination", first(L.stone.reportDone)),
	act("the extermination reward", function(t, bot)
		t.check(renown(bot) == 35 and bot:hasAchievement("One Foot Vs. Many"), "35 renown, One Foot Vs. Many")
	end),
	talk("Commander Stone", "digging", first(L.stone.digging)),
	act("the little pig", function(t, bot)
		local pig = bot:getItemById(PIG, true)
		t.check(pig ~= nil and count(bot, PIG) == 1, "a little pig")
		t.check(pig and (pig:getAttribute(ITEM_ATTRIBUTE_DECAYSTATE) or 0) > 0, "its hour runs (its decay started)")
		local feed = t.capture(DIR .. "actions_pig.lua")[1]
		saved.heardAt = #BBT.heard + 1
		for i = 1, 3 do
			local truffles = place(bot, 15830)
			local at = truffles:getPosition()
			feed.onUse(bot, pig, pig:getPosition(), truffles, at, false)
			t.check((tonumber(pig:getCustomAttribute(BB.PIG_FEEDINGS)) or 0) == i and bot:getStorageValue(K.MushroomCount) == i, "meal " .. i)
			drop(Tile(at):getItemById(15701))
			drop(Tile(at):getItemById(15830))
		end
		local fourth = place(bot, 15830)
		feed.onUse(bot, pig, pig:getPosition(), fourth, fourth:getPosition(), false)
		drop(fourth)
		t.check(heardSince("The little pig happily eats the truffles.") and heardSince("The little pig is stuffed and you better return it home."), "three meals, then stuffed")
		-- a new pig starts at 0: only the fed one is handed in; a bought pig's hour starts at its first meal
		local bought = bot:addItem(PIG, 1)
		t.check(bought and (bought:getAttribute(ITEM_ATTRIBUTE_DECAYSTATE) or 0) == 0, "a bought pig: no decay yet")
		local truffles = place(bot, 15830)
		local at = truffles:getPosition()
		feed.onUse(bot, bought, bought:getPosition(), truffles, at, false)
		drop(Tile(at):getItemById(15701))
		drop(Tile(at):getItemById(15830))
		t.check((tonumber(bought:getCustomAttribute(BB.PIG_FEEDINGS)) or 0) == 1 and (bought:getAttribute(ITEM_ATTRIBUTE_DECAYSTATE) or 0) > 0, "its first meal starts its hour")
		t.check(BB.fedPig(bot) == pig, "the fed pig is the one handed in, a new one counts its own meals")
	end),
	talk("Commander Stone", "digging", first(L.stone.reportDone)),
	act("the digging reward", function(t, bot)
		t.check(renown(bot) == 40 and bot:hasAchievement("The Picky Pig"), "40 renown, The Picky Pig")
		t.check(count(bot, PIG) == 1 and BB.fedPig(bot) == nil, "the fed pig handed in, the new one kept")
		bot:removeItem(PIG, 1)
	end),

	-- Gnomally: her words, renown for tokens
	talk("Gnomally", "hi", first(L.gnomally.greet)),
	talk("Gnomally", "equipment", first(L.gnomally.equipment)),
	talk("Gnomally", "minor", first(L.gnomally.minor)),
	talk("Gnomally", "major", first(L.gnomally.major)),
	talk("Gnomally", "relations", first(L.gnomally.relations)),
	talk("Gnomally", "yes", first(L.gnomally.relationsYes)),
	talk("Gnomally", "many", first(L.gnomally.other)),
	talk("Gnomally", "relations", first(L.gnomally.relations)),
	talk("Gnomally", "yes", first(L.gnomally.relationsYes)),
	talk("Gnomally", "999", first(L.gnomally.relationsTooMany)),
	talk("Gnomally", "relations", first(L.gnomally.relations)),
	talk("Gnomally", "yes", first(L.gnomally.relationsYes)),
	talk("Gnomally", "2", string.format(first(L.gnomally.relationsCount), 2, 10)),
	act("the tokens leave before the yes", function(t, bot)
		saved.tokens = bot:getItemCount(MINOR)
		bot:removeItem(MINOR, saved.tokens - 1)
	end),
	talk("Gnomally", "yes", first(L.gnomally.relationsTooMany)),
	act("nothing paid", function(t, bot)
		t.check(renown(bot) == 40 and bot:getItemCount(MINOR) == 1, "renown and the token as they were")
		bot:addItem(MINOR, saved.tokens - 1)
	end),
	talk("Gnomally", "relations", first(L.gnomally.relations)),
	talk("Gnomally", "yes", first(L.gnomally.relationsYes)),
	talk("Gnomally", "2", string.format(first(L.gnomally.relationsCount), 2, 10)),
	talk("Gnomally", "yes", string.format(first(L.gnomally.relationsDone), 50)),
	act("renown for two tokens", function(t, bot)
		t.check(renown(bot) == 50 and bot:getItemCount(MINOR) == saved.tokens - 2, "50 renown, two tokens fewer")
		bot:setStorageValue(K.Rank, 115)
	end),
	talk("Gnomally", "relations", first(L.gnomally.relations)),
	talk("Gnomally", "yes", first(L.gnomally.relationsYes)),
	talk("Gnomally", "1", string.format(first(L.gnomally.relationsCount), 1, 5)),
	talk("Gnomally", "yes", string.format(first(L.gnomally.relationsDone), 120)),
	act("rank II by her trade", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == 27 and bot:hasAchievement("Gnome Friend"), "rank II: QuestLine 27, Gnome Friend")
		-- one token left for the refusal
		saved.tokens = bot:getItemCount(MINOR)
		if saved.tokens > 1 then
			bot:removeItem(MINOR, saved.tokens - 1)
		end
	end),
	talk("Gnomally", "supply", first(L.gnomally.offerSupply)),
	talk("Gnomally", "yes", "Sorry, you don't have enough minor tokens with you."),
	act("tokens back", function(t, bot)
		t.check(bot:getItemCount(MINOR) == math.min(1, saved.tokens), "nothing taken")
		bot:addItem(MINOR, math.max(0, saved.tokens - 1) + 2)
		saved.tokens = bot:getItemCount(MINOR)
		saved.packages = count(bot, PACKAGE)
	end),
	talk("Gnomally", "supply?", first(L.gnomally.offerSupply)),
	talk("Gnomally", "yes", first(L.gnomally.missionCrystalYes)),
	act("a supply package for two tokens", function(t, bot)
		t.check(count(bot, PACKAGE) == saved.packages + 1 and bot:getItemCount(MINOR) == saved.tokens - 2, "the package, two tokens")
	end),
	talk("Gnomally", "Mission Crystal", first(L.gnomally.missionCrystal)),
	talk("Gnomally", "no", "As you like."),
	talk("Gnomally", "statues", first(L.gnomally.statues)),
	talk("Gnomally", "deathstrike", first(L.gnomally.statueNoParts)),
	act("the three pieces", function(t, bot)
		for _, id in ipairs(PIECES) do
			bot:addItem(id, 1)
		end
	end),
	talk("Gnomally", "statues", first(L.gnomally.statues)),
	talk("Gnomally", "deathstrike", first(L.gnomally.missionCrystalYes)),
	act("the statue", function(t, bot)
		t.check(count(bot, STATUE) == 1 and count(bot, 16233) == 0 and count(bot, 16234) == 0 and count(bot, 16235) == 0, "Deathstrike's statue made, its pieces taken")
	end),
	talk("Gnomally", "statues", first(L.gnomally.statues)),
	talk("Gnomally", "nothing", first(L.gnomally.other)),
	talk("Gnomally", "items", first(L.gnomally.items)),
	talk("Gnomally", "no", first(L.gnomally.itemsNo)),
	talk("Gnomally", "crystal", first(L.gnomally.crystal)),
	talk("Gnomally", "crystal warlord outfit", first(L.gnomally.offerWarlordOutfit)),
	talk("Gnomally", "no", "As you like."),

	-- Gnomeral at rank II
	talk("Gnomeral", "hi", first(L.gnomeral.greet)),
	talk("Gnomeral", "mission", BB.TEXT.gnomeralMissionsLow),
	talk("Gnomeral", "spore", BB.TEXT.rank),
	talk("Gnomeral", "matchmaker", first(L.gnomeral.matchmaker)),
	act("the matchmaker", function(t, bot)
		local pkg = bot:getItemById(CPKG, true)
		t.check(pkg ~= nil, "a crystal package")
		t.capture(DIR .. "actions_package.lua")[1].onUse(bot, pkg, pkg:getPosition(), NONE, pkg:getPosition(), false)
		local lonely
		for _, id in ipairs(LONELY) do
			if count(bot, id) > 0 then
				lonely = bot:getItemById(id, true)
			end
		end
		if not t.check(lonely ~= nil and count(bot, CPKG) == 0, "the package holds a lonely crystal") then
			return
		end
		local id = lonely:getId()
		local match = t.capture(DIR .. "actions_matchmaker.lua")[1]
		saved.heardAt = #BBT.heard + 1
		local wrong = place(bot, PARTNER[id] == 15809 and 15810 or 15809)
		match.onUse(bot, lonely, lonely:getPosition(), wrong, wrong:getPosition(), false)
		drop(wrong)
		t.check(heardSince("This is not the crystal you're looking for!") and bot:getStorageValue(K.MatchmakerStatus) == 0, "a wrong partner is told")
		local right = place(bot, PARTNER[id])
		match.onUse(bot, lonely, lonely:getPosition(), right, right:getPosition(), false)
		drop(right)
		t.check(heardSince("Congratulations! The crystals seem to have fallen in love and your mission is done!") and bot:getStorageValue(K.MatchmakerStatus) == 1, "its partner: in love")
		t.check(bot:getItemCount(id) > 0, "the lonely crystal is kept")
		local name, text = BBT.mission(bot, QUEST, 16)
		t.check(text == "The crystals seem to have fallen in love. Report back to Gnomeral.", "Quest Log: " .. tostring(text))
		saved.tokens, saved.packages = bot:getItemCount(MINOR), count(bot, PACKAGE)
	end),
	talk("Gnomeral", "report", BB.TEXT.gnomeralReportLow),
	talk("Gnomeral", "matchmaker", first(L.gnomeral.reportMatchmaker)),
	act("the matchmaker's reward", function(t, bot)
		t.check(renown(bot) == 130 and bot:hasAchievement("Crystals in Love"), "130 renown, Crystals in Love")
		t.check(bot:getItemCount(MINOR) == saved.tokens + 2 and count(bot, PACKAGE) == saved.packages + 1, "two tokens and a package")
	end),
	talk("Gnomeral", "repair", first(L.gnomeral.repair)),
	act("four golems", function(t, bot)
		local bell = bot:getItemById(BELL, true)
		t.check(bell ~= nil, "a harmonic bell")
		local ring = t.capture(DIR .. "actions_repair.lua")[1]
		saved.heardAt = #BBT.heard + 1
		for i = 1, 5 do
			local at = freeNear(bot:getPosition())
			local golem = at and Game.createMonster("Damaged Crystal Golem", at, false, true)
			if not t.check(golem ~= nil, "a damaged crystal golem " .. i) then
				break
			end
			local id = golem:getId()
			ring.onUse(bot, bell, bell:getPosition(), golem, golem:getPosition(), false)
			local still = Monster(id)
			if i <= 4 then
				t.check(still == nil and bot:getStorageValue(K.GolemCount) == i, "golem " .. i .. " sent to the workshop")
			else
				t.check(still ~= nil and bot:getStorageValue(K.GolemCount) == 4 and heardSince("You have returned enough golems for now."), "a fifth is refused")
			end
			if still then
				still:remove()
			end
		end
	end),
	talk("Gnomeral", "repair", first(L.gnomeral.reportRepair)),
	act("the repair reward; rank III", function(t, bot)
		t.check(renown(bot) == 135 and count(bot, BELL) == 0 and bot:hasAchievement("Substitute Tinker"), "135 renown, the bell taken back, Substitute Tinker")
		bot:setStorageValue(K.Rank, 480)
		bot:checkGnomeRank()
		t.check(bot:getStorageValue(K.QuestLine) == 28 and bot:hasAchievement("Gnomelike"), "rank III: QuestLine 28, Gnomelike")
	end),
	talk("Gnomeral", "mission", first(L.gnomeral.missions)),
	talk("Gnomeral", "spore", first(L.gnomeral.spore)),
	act("the spores", function(t, bot)
		local use = t.capture(DIR .. "actions_spores.lua")[1]
		local function gatherer()
			for _, id in ipairs(GATHERERS) do
				if count(bot, id) > 0 then
					return bot:getItemById(id, true)
				end
			end
		end
		local function gather(sporeId)
			local g = gatherer()
			local spores = place(bot, sporeId)
			local result = use.onUse(bot, g, g:getPosition(), spores, spores:getPosition(), false)
			drop(spores)
			return result
		end
		t.check(count(bot, 15817) == 1, "a spore gathering kit")
		saved.heardAt = #BBT.heard + 1
		gather(15705)
		t.check(count(bot, 15818) == 1, "red first")
		gather(15707)
		t.check(count(bot, 15817) == 1 and heardSince("You have gathered the wrong spores. You ruined your collection."), "a wrong colour ruins it")
		t.check(gather(3031) == false and count(bot, 15817) == 1, "a target that is no spores is ignored")
		for _, id in ipairs({ 15705, 15706, 15707, 15708 }) do
			gather(id)
		end
		t.check(count(bot, 15821) == 1, "red, green, blue, yellow: complete")
	end),
	talk("Gnomeral", "report", first(L.gnomeral.report)),
	talk("Gnomeral", "spore", first(L.gnomeral.reportRepair)),
	act("the spore reward", function(t, bot)
		t.check(renown(bot) == 490 and count(bot, 15821) == 0 and bot:hasAchievement("Spore Hunter"), "490 renown, the spores handed in, Spore Hunter")
	end),
	talk("Gnomeral", "grindstone", first(L.gnomeral.grindstone)),
	act("a whetstone", function(t, bot)
		local use = t.capture(DIR .. "actions_stone.lua")[1]
		local stone = place(bot, 15825)
		local at = stone:getPosition()
		realRandom = math.random
		local ok, err = pcall(function()
			math.random = function(...)
				if select("#", ...) == 1 and select(1, ...) == 15 then
					return 15
				end
				return realRandom(...)
			end
			use.onUse(bot, stone, at, NONE, at, false)
		end)
		math.random, realRandom = realRandom, nil
		t.check(ok, "the stone used" .. (ok and "" or (": " .. tostring(err))))
		drop(Tile(at):getItemById(15824))
		drop(Tile(at):getItemById(15825))
		local whetstone = bot:getItemById(WHETSTONE, true)
		t.check(whetstone ~= nil and bot:getStorageValue(K.GrindstoneStatus) == 1, "a whetstone, status 1")
		t.check(whetstone and (whetstone:getAttribute(ITEM_ATTRIBUTE_DECAYSTATE) or 0) > 0, "it crumbles within the hour (its decay started)")
		local _, text = BBT.mission(bot, QUEST, 19)
		t.check(text == "You found a whetstone. Report back to Gnomeral before it crumbles within the hour.", "Quest Log: " .. tostring(text))
		saved.packages = count(bot, PACKAGE)
	end),
	talk("Gnomeral", "grindstone", first(L.gnomeral.reportRepair)),
	act("the grindstone reward", function(t, bot)
		t.check(renown(bot) == 500 and count(bot, WHETSTONE) == 0 and count(bot, PACKAGE) == saved.packages + 1 and bot:hasAchievement("Grinding Again"), "500 renown, the whetstone handed in, a package, Grinding Again")
		bot:setStorageValue(K.GrindstoneTimeout, os.time() - 1)
	end),
	talk("Gnomeral", "grindstone", first(L.gnomeral.grindstone)),
	act("the whetstone crumbled", function(t, bot)
		bot:setStorageValue(K.GrindstoneStatus, 1)
		saved.packages = count(bot, PACKAGE)
	end),
	talk("Gnomeral", "grindstone", BB.TEXT.reportLate),
	act("a late report", function(t, bot)
		t.check(renown(bot) == 505 and count(bot, PACKAGE) == saved.packages, "5 renown and no package")
	end),

	-- Commander Stone's full list from rank II
	talk("Commander Stone", "hi", first(L.stone.greet)),
	talk("Commander Stone", "mission", startsWith(first(L.stone.missions))),
	talk("Commander Stone", "rank", string.format(first(L.stone.rank), 3)),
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
				heardAt = 1,
			}
			for _, name in ipairs(ACHIEVEMENTS) do
				saved.had[name] = bot:hasAchievement(name)
			end
			t.check(BigfootsBurdenLines ~= nil and BigfootsBurden ~= nil and BigfootsBurden.taskTalk ~= nil, "the quest's lines and task library are loaded")
			BBT.clearKeys(bot)
			BBT.stubTimer()
			BBT.listen(bot)
		end,
		finish = function(t, bot)
			if realRandom then
				math.random, realRandom = realRandom, nil
			end
			BBT.unstubAll()
			for _, item in ipairs(made) do
				drop(item)
			end
			BBT.restoreKeys(bot, saved.keys)
			local log = BBT.restoreItems(bot, saved.items)
			BBT.restoreMoney(bot, saved.money)
			for _, name in ipairs(ACHIEVEMENTS) do
				if not saved.had[name] and bot:hasAchievement(name) then
					bot:removeAchievement(name)
				end
			end
			t.log("put back: " .. (log ~= "" and log or "items as they were"))
		end,
	})
end
