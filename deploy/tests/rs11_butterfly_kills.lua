-- The Dream Butterfly's kill tasks, A Retched Beginning and Face Your Fears (P0-G2, quest lane 1, 2026-10-08; truth sheet
-- deploy/quests/truth/roshamuul-quest.md; npc/dream_butterfly.lua, lib/quests/roshamuul_butterfly.lua,
-- scripts/quests/roshamuul_quest/creaturescripts_lower_roshamuul.lua): Bot Tester 1 on a quiet square, the Dream
-- Butterfly brought to it (qw_lib bring mode); the kills go through the death event with stand-ins whose damage maps
-- hold the bot (as mon010's).
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 150 rs11_butterfly_kills
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- A retching horror and a choking fear killed before any task count (no tracker refresh); "mission" and its "yes"
-- (ours), "help"; "horrors" takes A Retched Beginning (the Quest Log's mission shows the kill before it); a retching
-- horror killed counts (the tracker refreshed); asked again: mumbling keeps the question, "no" answers and keeps it, then
-- "yes" with too few (as recorded); no room for the essences (nothing taken); "kill" hands it in (3 essences of dread,
-- 100 kills taken, Ending the Horror, the mission completed); during the wait (ours); after it, taken again. "fears"
-- takes Face Your Fears; a choking fear counts; mumbling, too few (ours), "no" then "yes" (12 essences, 500 taken);
-- during the wait; after it, the offer again: "no" ends it; "yes" is mumbling, "again" takes it, "no" then "yes" hands
-- it in (as recorded). The death event's cost per kill, measured.
-- Puts back: every P0-G2 storage, Ending the Horror, the essences, the hooks, the Dream Butterfly's place, the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local RSU = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rsu_lib.lua")
local K = RSU.K
local DREAD = 20138
local L = RoshamuulLines and RoshamuulLines.butterfly or {}
local NPCS = { ["Dream Butterfly"] = Position(33716, 32376, 6) }
local HORRORS_REST = "You killed many a horror, many a horror. Rest now, rest, come back later, later!"
local FEARS_FEW = "Not enough, not enough! More fears to clear, my dear, my dear!"

local saved, deathEvent

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(say, expect)
	return { npc = "Dream Butterfly", say = say, expect = expect }
end

local function line(lines)
	return lines and table.concat(lines, " ") or "(no such line in RoshamuulLines.butterfly)"
end

local function is(t, bot, key, want, label)
	local got = bot:getStorageValue(key)
	t.check(got == want, string.format("%s: %s (want %s)", label, tostring(got), tostring(want)))
end

-- a kill as the death event sees it: a stand-in creature whose damage map holds the bot; returns the tracker refreshes
local function kill(bot, name)
	local botId, refreshed = bot:getId(), 0
	local rawRefresh = rawget(Player, "refreshTrackedMissions")
	local realRefresh = Player.refreshTrackedMissions
	rawset(Player, "refreshTrackedMissions", function(self, ...)
		if self:getId() == botId then
			refreshed = refreshed + 1
		end
		return realRefresh(self, ...)
	end)
	local ok, err = pcall(deathEvent.onDeath, {
		getName = function()
			return name
		end,
		getDamageMap = function()
			return { [botId] = { total = 100, ticks = 0 } }
		end,
	}, nil, bot, bot)
	rawset(Player, "refreshTrackedMissions", rawRefresh)
	if not ok then
		error(err, 0)
	end
	return refreshed
end

-- Roshamuul.room answers "no room" for the bot's essences until put back (finish puts it back too; only the bot's, so a
-- stub left by a run cut short harms no one else)
local function noRoomForEssences(bot)
	saved.room = saved.room or Roshamuul.room
	local real, botId = saved.room, bot:getId()
	Roshamuul.room = function(player, itemId, count)
		if itemId == DREAD and player:getId() == botId then
			return false, RETURNVALUE_NOTENOUGHROOM
		end
		return real(player, itemId, count)
	end
end

local function roomBack()
	if saved.room then
		Roshamuul.room = saved.room
		saved.room = nil
	end
end

local function logText(bot, mission)
	local name, text = RSU.mission(bot, "Roshamuul", mission)
	return tostring(name) .. ": " .. tostring(text)
end

return function(t)
	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, bot)
			saved = { keys = RSU.saveKeys(bot), items = RSU.saveItems(bot), horror = bot:hasAchievement("Ending the Horror") }
			t.check(RoshamuulLines ~= nil and Roshamuul.Butterfly ~= nil and Roshamuul.Butterfly.turnIn ~= nil, "the butterfly's lines and library are loaded")
			deathEvent = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/creaturescripts_lower_roshamuul.lua")[1]
			t.check(deathEvent ~= nil and deathEvent.onDeath ~= nil, "the kills' death event")
			-- the two creatures carry the death event
			for _, name in ipairs({ "Retching Horror", "Choking Fear" }) do
				local mType = MonsterType(name)
				local has = false
				for _, e in ipairs(mType and mType:getCreatureEvents() or {}) do
					has = has or e == "RoshamuulKillsDeath"
				end
				t.check(has, name .. " carries RoshamuulKillsDeath")
			end
			RSU.clearKeys(bot)
			local n = bot:getItemCount(DREAD)
			if n > 0 then
				bot:removeItem(DREAD, n)
			end
			if saved.horror then
				bot:removeAchievement("Ending the Horror")
			end
			local spot = RSU.quietSpot(Position(33194, 32853, 8))
			t.check(spot ~= nil, "a quiet square in the Ankrahmun temple area")
			if spot then
				bot:teleportTo(spot)
				saved.spot = spot
			end
		end,
		finish = function(t, bot)
			roomBack()
			RSU.restoreKeys(bot, saved.keys)
			local has = bot:hasAchievement("Ending the Horror")
			if has and not saved.horror then
				bot:removeAchievement("Ending the Horror")
			elseif saved.horror and not has then
				bot:addAchievement("Ending the Horror", false)
			end
			t.log("items put back: " .. RSU.restoreItems(bot, saved.items))
		end,
		steps = {
			act("kills before any task", function(t, bot)
				-- both wikis: the kills before the task count (no task yet: nothing to refresh)
				local refreshed = kill(bot, "Retching Horror") + kill(bot, "Choking Fear")
				is(t, bot, K.RetchingHorrorKills, 1, "a retching horror killed before the task")
				is(t, bot, K.ChokingFearKills, 1, "a choking fear killed before the task")
				t.check(refreshed == 0, "no task, no tracker refresh (" .. refreshed .. ")")
			end),
			talk("hi", line(L.greet)),
			talk("mission", line(L.mission)),
			talk("yes", line(L.help)),
			talk("help", line(L.help)),
			-- A Retched Beginning
			talk("horrors", line(L.horrorsStart)),
			act("taken", function(t, bot)
				is(t, bot, K.RetchedBeginning, 1, "A Retched Beginning")
				is(t, bot, K.Questline, 1, "the Quest Log's Roshamuul")
				local text = logText(bot, "A Retched Beginning")
				t.check(text:find("A Retched Beginning: ", 1, true) == 1 and text:find("Killed: 1/100.", 1, true) ~= nil, "the Quest Log counts the kill before the task: " .. text)
				local refreshed = kill(bot, "Retching Horror")
				is(t, bot, K.RetchingHorrorKills, 2, "a retching horror killed")
				t.check(refreshed == 1, "the tracker refreshed (" .. refreshed .. ")")
				text = logText(bot, "A Retched Beginning")
				t.check(text:find("Killed: 2/100.", 1, true) ~= nil, "the Quest Log counts it: " .. text)
				-- the death event's cost on a common creature's kill (the task taken: the tracker refreshed too)
				local start = os.clock()
				for _ = 1, 50 do
					kill(bot, "Retching Horror")
				end
				local perKill = (os.clock() - start) * 1000 / 50
				t.log(string.format("the death event: %.3f ms a kill (50 kills, the tracker refreshed each time)", perKill))
				t.check(perKill < 5, string.format("a kill costs under 5 ms (%.3f ms)", perKill))
				bot:setStorageValue(K.RetchingHorrorKills, 2)
			end),
			-- s2ward's order: the question, mumbling, "no" (the question stays), "yes" with too few
			talk("horrors", line(L.horrorsReport)),
			talk("maybe", line(L.horrorsMumble)),
			talk("no", line(L.horrorsNo)),
			talk("yes", line(L.horrorsFew)),
			act("105 horrors killed; no room for the essences", function(t, bot)
				is(t, bot, K.RetchedBeginning, 1, "still taken")
				bot:setStorageValue(K.RetchingHorrorKills, 105)
				noRoomForEssences(bot)
			end),
			talk("horrors", line(L.horrorsReport)),
			talk("kill", false),
			act("no room: nothing taken; room again", function(t, bot)
				roomBack()
				is(t, bot, K.RetchingHorrorKills, 105, "no room: the kills kept")
				is(t, bot, K.RetchedBeginning, 1, "no room: still taken")
				t.check(bot:getItemCount(DREAD) == 0 and not bot:hasAchievement("Ending the Horror"), "no room: no essence, no achievement")
			end),
			talk("horrors", line(L.horrorsReport)),
			talk("kill", line(L.horrorsDone)),
			act("handed in", function(t, bot)
				t.check(bot:getItemCount(DREAD) == 3, "3 essences of dread (" .. bot:getItemCount(DREAD) .. ")")
				is(t, bot, K.RetchingHorrorKills, 5, "100 kills taken")
				is(t, bot, K.RetchedBeginning, 2, "turned in")
				local wait = bot:getStorageValue(K.RetchedNext) - os.time()
				t.check(wait > 3 * 3600 - 60 and wait <= 3 * 3600, "again in 3 hours (" .. wait .. " s)")
				t.check(bot:hasAchievement("Ending the Horror"), "Ending the Horror")
				local text = logText(bot, "A Retched Beginning")
				t.check(text:find("A Retched Beginning (completed): ", 1, true) == 1, "the Quest Log: " .. text)
			end),
			talk("horrors", HORRORS_REST),
			act("the wait over", function(t, bot)
				bot:setStorageValue(K.RetchedNext, os.time() - 1)
			end),
			talk("horrors", line(L.horrorsStart)),
			act("taken again", function(t, bot)
				is(t, bot, K.RetchedBeginning, 1, "A Retched Beginning taken again")
				local text = logText(bot, "A Retched Beginning")
				t.check(text:find("A Retched Beginning: ", 1, true) == 1 and text:find("Killed: 5/100.", 1, true) ~= nil, "the Quest Log active again, the 5 kills left over counted: " .. text)
			end),
			-- Face Your Fears
			talk("fears", line(L.fearsStart)),
			act("taken", function(t, bot)
				is(t, bot, K.FaceYourFears, 1, "Face Your Fears")
				local text = logText(bot, "Face Your Fears")
				t.check(text:find("Face Your Fears: ", 1, true) == 1 and text:find("Killed: 1/500.", 1, true) ~= nil, "the Quest Log counts the kill before the task: " .. text)
				local refreshed = kill(bot, "Choking Fear")
				is(t, bot, K.ChokingFearKills, 2, "a choking fear killed")
				t.check(refreshed == 1, "the tracker refreshed (" .. refreshed .. ")")
				text = logText(bot, "Face Your Fears")
				t.check(text:find("Killed: 2/500.", 1, true) ~= nil, "the Quest Log counts it: " .. text)
				bot:setStorageValue(K.ChokingFearKills, 499)
			end),
			talk("fears", line(L.fearsReport)),
			talk("perhaps", line(L.fearsMumble)),
			talk("yes", FEARS_FEW),
			act("500 fears", function(t, bot)
				is(t, bot, K.FaceYourFears, 1, "too few: still taken")
				bot:setStorageValue(K.ChokingFearKills, 500)
			end),
			-- "no" answers and the question stays: the "yes" after it hands in
			talk("fears", line(L.fearsReport)),
			talk("no", line(L.fearsAgainNo)),
			talk("yes", line(L.fearsDone)),
			act("handed in", function(t, bot)
				t.check(bot:getItemCount(DREAD) == 15, "12 essences of dread more (" .. bot:getItemCount(DREAD) .. ")")
				is(t, bot, K.ChokingFearKills, 0, "500 kills taken")
				is(t, bot, K.FaceYourFears, 2, "turned in")
				local text = logText(bot, "Face Your Fears")
				t.check(text:find("Face Your Fears (completed): ", 1, true) == 1, "the Quest Log: " .. text)
			end),
			talk("fears", line(L.fearsRest)),
			act("the wait over", function(t, bot)
				bot:setStorageValue(K.FearsNext, os.time() - 1)
				bot:setStorageValue(K.ChokingFearKills, 500)
			end),
			talk("fear", line(L.fearsAgain)),
			talk("no", line(L.fearsAgainNo)),
			act("not taken", function(t, bot)
				is(t, bot, K.FaceYourFears, 2, "no: not taken again")
			end),
			talk("fear", line(L.fearsAgain)),
			talk("yes", line(L.fearsMumble)),
			talk("whatever", line(L.fearsMumble)),
			act("not taken by yes", function(t, bot)
				is(t, bot, K.FaceYourFears, 2, "yes is not the answer: not taken")
			end),
			talk("again", line(L.fearsAgainYes)),
			act("taken again", function(t, bot)
				is(t, bot, K.FaceYourFears, 1, "Face Your Fears taken again")
			end),
			-- as s2ward recorded: "again", "no" ("For shame..."), "yes" hands it in
			talk("no", line(L.fearsAgainNo)),
			talk("yes", line(L.fearsDone)),
			act("handed in at once", function(t, bot)
				t.check(bot:getItemCount(DREAD) == 27, "12 essences of dread more (" .. bot:getItemCount(DREAD) .. ")")
				is(t, bot, K.FaceYourFears, 2, "turned in again")
				is(t, bot, K.ChokingFearKills, 0, "500 kills taken")
			end),
			talk("bye", nil),
		},
	})
end
