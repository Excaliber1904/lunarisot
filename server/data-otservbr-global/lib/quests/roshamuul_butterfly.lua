-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): Upper Roshamuul, the Dream Butterfly's tasks (truth sheet
-- deploy/quests/truth/roshamuul-quest.md, "A Retched Beginning and Face Your Fears"). Its lines are
-- RoshamuulLines.butterfly (lib/quests/roshamuul_lines.lua, copied from the sources by deploy/n3/p0g2_build.php); the
-- talk is npc/dream_butterfly.lua's, the rules are here so the tests can call them. Storages:
-- Storage.Quest.U10_30.RoshamuulQuest (lib/core/storages.lua).
--
-- A Retched Beginning and Face Your Fears (TibiaWiki's spoiler, TibiaWiki BR, s2ward's transcript): "horrors" or
-- "fears" takes the task at once; 100 retching horrors for 3 essences of dread and the achievement Ending the Horror,
-- 500 choking fears for 12 essences of dread. Every kill counts, before the task too, for each player who hurt the
-- creature (creaturescripts_lower_roshamuul.lua); the hand-in takes 100 or 500 of them; the task can be taken again 3
-- hours after it.
local RS = Roshamuul
RS.Butterfly = RS.Butterfly or {}
local B = RS.Butterfly
local K = Storage.Quest.U10_30.RoshamuulQuest

B.ESSENCE_OF_DREAD = 20138
B.TAKEN, B.TURNED_IN = 1, 2 -- the tasks' states (2: turned in at least once; taken again, 1)
B.WAIT = 3 * 60 * 60

-- the two kill tasks by their word: the task's key, the kills', the wait's, the kills needed, the essences, the plural
B.KILL_TASKS = {
	horrors = { task = K.RetchedBeginning, kills = K.RetchingHorrorKills, next = K.RetchedNext, need = 100, essences = 3, achievement = "Ending the Horror", plural = "retching horrors" },
	fears = { task = K.FaceYourFears, kills = K.ChokingFearKills, next = K.FearsNext, need = 500, essences = 12, plural = "choking fears" },
}

function B.killed(player, word)
	return RS.value(player, B.KILL_TASKS[word].kills)
end

-- what the task's word is now: "offer" (never taken), "report" (taken), "rest" (turned in less than 3 hours ago),
-- "again" (turned in, the wait over)
function B.taskState(player, word)
	local t = B.KILL_TASKS[word]
	local state = player:getStorageValue(t.task)
	if state == B.TAKEN then
		return "report"
	end
	if state == B.TURNED_IN then
		return RS.value(player, t.next) > os.time() and "rest" or "again"
	end
	return "offer"
end

function B.take(player, word)
	player:setStorageValue(B.KILL_TASKS[word].task, B.TAKEN)
	RS.startUpper(player)
end

-- the hand-in: "done" (the kills taken, the essences given, the achievement the first time), "few" (too few kills),
-- "room" (no room: nothing taken), or false (the task is not taken)
function B.turnIn(player, word)
	local t = B.KILL_TASKS[word]
	if player:getStorageValue(t.task) ~= B.TAKEN then
		return false
	end
	local kills = B.killed(player, word)
	if kills < t.need then
		return "few"
	end
	if not RS.give(player, B.ESSENCE_OF_DREAD, t.essences) then
		return "room"
	end
	player:setStorageValue(t.kills, kills - t.need)
	player:setStorageValue(t.task, B.TURNED_IN)
	player:setStorageValue(t.next, os.time() + B.WAIT)
	if t.achievement and not player:hasAchievement(t.achievement) then
		player:addAchievement(t.achievement)
	end
	return "done"
end

-- The Quest Log's texts (ours: no source records them; catalog 060_roshamuul.lua)
function B.killLog(player, word)
	local t = B.KILL_TASKS[word]
	if player:getStorageValue(t.task) == B.TURNED_IN then
		return string.format("You killed %d %s for the Dream Butterfly. Ask it about the %s again three hours after.", t.need, t.plural, word)
	end
	local kills = math.min(B.killed(player, word), t.need)
	return string.format("The Dream Butterfly wants the %s gone from Upper Roshamuul. Kill %d of them and tell it about the %s. Killed: %d/%d.", t.plural, t.need, word, kills, t.need)
end
