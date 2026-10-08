<?php
// The daily boosts' rules and start-up step, outside the server (owner D97, 2026-10-07: "exclude things like horses,
// chickens, deer, things that wont attack the player from the boosted creature list"). data/libs/systems/daily_boosts.lua
// runs in LuaJIT (the Lua Canary is built with) against stand-ins for Canary (monster types, the database rows, the KV
// store, the clock): a creature that does not attack players is never a candidate, not even with experience and loot
// (not hostile, or hostile without any attack); a hostile one with attacks is. The server day turns at the save
// (06:00 + 5 minutes of warnings), month and year ends and the daylight-saving day included. The start-up step that runs
// before Canary reads the boost (data-otservbr-global/npc/tibiaot_daily_boosts_start.lua, only while the game starts):
// rows dated today are left alone; a start after midnight keeps the last save's pair (dated today, so Canary keeps it)
// while it is the server day's and still passes the rules; any other start picks a new pair by our rules, never Canary.
// The start-up record (history, boss cooldowns) counts a pair once per server day. Also: both datapack copies agree.
// No server or database needed. The full candidate list of the real creatures: p3_daily_boosts.lua (on the server).
//   tools\php\php.exe deploy\tests\p3_daily_boosts_rules.php
$root = dirname(__DIR__, 2);
$luajit = "$root/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}

$files = ['data/libs/systems/daily_boosts.lua', 'data-otservbr-global/npc/tibiaot_daily_boosts_start.lua'];
$differ = array_filter($files, static fn(string $f): bool => !is_file("$root/server/$f") || !is_file("$root/deploy/server-overrides/$f")
	|| str_replace("\r\n", "\n", (string)file_get_contents("$root/server/$f")) !== str_replace("\r\n", "\n", (string)file_get_contents("$root/deploy/server-overrides/$f")));
check(!$differ, 'server/ and deploy/server-overrides/ hold the same ' . implode(', ', array_map('basename', $files)) . ($differ ? ' (differ or missing: ' . implode(', ', $differ) . ')' : ''));

// a stand-in map: its spawn file names the creatures that spawn
$dir = sys_get_temp_dir() . '/lunaris-boosts-' . getmypid();
@mkdir("$dir/world", 0777, true);
file_put_contents("$dir/world/test-monster.xml", '<monsters><monster centerx="1" centery="1" centerz="7" radius="1"><monster name="Rat"/><monster name="Dragon"/><monster name="Horse"/>'
	. '<monster name="Gentle Stag"/><monster name="Quiet Golem"/><monster name="Cave Rat"/></monster></monsters>');
register_shutdown_function(static function () use ($dir): void {
	@unlink("$dir/world/test-monster.xml");
	@unlink("$dir/harness.lua");
	@rmdir("$dir/world");
	@rmdir($dir);
});

$harness = <<<'LUA'
local lib, start, dataDir = arg[1], arg[2], arg[3]
local function out(ok, what) print((ok and "PASS " or "FAIL ") .. what) end

-- the creatures: race, bestiary stars, experience, loot entries, hostile, attacks; bosses: rarity (1 = archfoe)
local types = {
	["Rat"] = { race = 21, stars = 1, exp = 5, loot = 2, hostile = true, attacks = 1 },
	["Cave Rat"] = { race = 56, stars = 1, exp = 10, loot = 2, hostile = true, attacks = 2 },
	["Dragon"] = { race = 34, stars = 3, exp = 700, loot = 9, hostile = true, attacks = 4 },
	["Horse"] = { race = 750, stars = 1, exp = 0, loot = 0, hostile = false, attacks = 0 },
	["Gentle Stag"] = { race = 901, stars = 1, exp = 30, loot = 2, hostile = false, attacks = 1 }, -- passive, yet experience and loot
	["Quiet Golem"] = { race = 902, stars = 2, exp = 40, loot = 1, hostile = true, attacks = 0 }, -- hostile, no attack at all
	["Demon"] = { race = 35, stars = 4, exp = 6000, loot = 20, hostile = true, attacks = 6 },
	["Old Boss"] = { race = 1001, boss = 1, exp = 1, loot = 1, hostile = true, attacks = 1 },
	["Other Boss"] = { race = 1002, boss = 1, exp = 1, loot = 1, hostile = true, attacks = 1 },
}
local looked = {}
function MonsterType(name)
	looked[#looked + 1] = name
	local d = types[name]
	if not d then
		return nil
	end
	return {
		raceId = function() return d.race end,
		BestiaryStars = function() return d.stars or 0 end,
		experience = function() return d.exp end,
		getLoot = function() local t = {} for i = 1, d.loot do t[i] = { itemId = i } end return t end,
		isHostile = function() return d.hostile end,
		getAttackList = function() local t = {} for i = 1, d.attacks do t[i] = { chance = 100 } end return t end,
		name = function() return name end,
		outfit = function() return { lookType = 10, lookHead = 1 } end,
		bossRace = function() return d.boss ~= nil end,
		bossRaceId = function() return d.boss or 0 end,
	}
end
local boostedCreature, boostedBoss = "", ""
local state = 0
GAME_STATE_STARTUP, GAME_STATE_NORMAL = 0, 2
Game = {
	getBestiaryList = function() return { "Rat", "Cave Rat", "Dragon", "Horse", "Gentle Stag", "Quiet Golem", "Demon" } end,
	getMonsterTypes = function() return { MonsterType("Old Boss"), MonsterType("Other Boss"), MonsterType("Rat") } end,
	getBoostedCreature = function() return boostedCreature end,
	getBoostedBoss = function() return boostedBoss end,
	getGameState = function() return state end,
}
function table.contains(t, v)
	for _, x in ipairs(t) do
		if x == v then
			return true
		end
	end
	return false
end
local kvData = {}
KV = { scoped = function() return { get = function(_, k) return kvData[k] end, set = function(_, k, v) kvData[k] = v return true end, remove = function(_, k) kvData[k] = nil end } end }
local rows = { boosted_creature = { date = 0, boostname = "" }, boosted_boss = { date = 0, boostname = "" } }
local queries = {}
db = {
	storeQuery = function(q) local t = q:match("FROM `([%w_]+)`") return rows[t] and t or false end,
	query = function(q)
		queries[#queries + 1] = q
		local t = q:match("^UPDATE `([%w_]+)`")
		if rows[t] then
			rows[t].date = tonumber(q:match("`date` = '(%d+)'"))
			rows[t].boostname = q:match("`boostname` = '([^']*)'")
		end
		return true
	end,
	escapeString = function(s) return "'" .. s .. "'" end,
}
Result = { getNumber = function(id, col) return rows[id][col] end, getString = function(id, col) return rows[id][col] end, free = function() end }
local errors = {}
logger = { info = function() end, warn = function() end, error = function(...) errors[#errors + 1] = table.concat({ ... }, " ") end }
configKeys = { MAP_NAME = "MAP_NAME", GLOBAL_SERVER_SAVE_TIME = "SAVE_TIME", GLOBAL_SERVER_SAVE_NOTIFY_DURATION = "SAVE_NOTIFY" }
configManager = {
	getString = function(k) return ({ MAP_NAME = "test", SAVE_TIME = "06:00:00" })[k] end,
	getNumber = function(k) return ({ SAVE_NOTIFY = 5 })[k] end,
}
DATA_DIRECTORY = dataDir
math.randomseed(20261007)
dofile(lib)

local function at(y, mo, d, h, mi, s) return os.time({ year = y, month = mo, day = d, hour = h, min = mi, sec = s or 0 }) end
local function setRows(day, creature, boss) rows.boosted_creature = { date = day, boostname = creature } rows.boosted_boss = { date = day, boostname = boss } end

-- the rule (D97)
out(DailyBoosts.isCreatureCandidate("Gentle Stag") == false, "a creature that is not hostile is never boosted, though it gives experience and loot (Gentle Stag)")
out(DailyBoosts.isCreatureCandidate("Quiet Golem") == false, "a hostile creature without any attack is never boosted (Quiet Golem)")
out(DailyBoosts.isCreatureCandidate("Horse") == false, "a horse: no experience, no loot, not hostile")
out(DailyBoosts.isCreatureCandidate("Rat") == true and DailyBoosts.isCreatureCandidate("Dragon") == true, "hostile creatures with attacks, experience and loot are (Rat, Dragon)")
out(DailyBoosts.isCreatureCandidate("Demon") == false, "a Hard creature still is not (Demon, 4 stars)")
local list = DailyBoosts.creatureCandidates()
out(table.concat(list, ",") == "Cave Rat,Dragon,Rat", "the candidates: " .. table.concat(list, ", "))
local bad = 0
for _ = 1, 300 do
	local name = DailyBoosts.pick(list, {})
	if name == "Gentle Stag" or name == "Quiet Golem" or name == "Horse" then
		bad = bad + 1
	end
end
out(bad == 0, "300 picks: never a creature that does not attack")

-- the server day (the save at 06:00 + 5 minutes of warnings)
local sd = DailyBoosts.serverDay
if not sd then
	out(false, "the server day: DailyBoosts.serverDay is missing")
else
	out(sd(at(2026, 10, 8, 6, 4, 59)) == "20261007" and sd(at(2026, 10, 8, 6, 5, 0)) == "20261008", "the server day turns at 06:05:00, the end of the save's warnings")
	out(sd(at(2026, 10, 8, 0, 24)) == "20261007" and sd(at(2026, 10, 8, 23, 59)) == "20261008", "after midnight it is still yesterday's until the save")
	out(sd(at(2026, 12, 1, 3, 0)) == "20261130" and sd(at(2027, 1, 1, 2, 0)) == "20261231" and sd(at(2027, 3, 1, 5, 0)) == "20270228", "month and year ends")
	out(sd(at(2026, 11, 1, 5, 30)) == "20261031" and sd(at(2026, 11, 1, 6, 6)) == "20261101", "the daylight-saving day (1 Nov 2026)")
end

-- the start-up step, before Canary reads the boost
if not DailyBoosts.prepareStart then
	out(false, "the start-up step: DailyBoosts.prepareStart is missing (Canary picks its own at such a start)")
else
	-- rows dated today: the save's restart; nothing is written
	setRows(8, "Rat", "Old Boss")
	queries = {}
	out(DailyBoosts.prepareStart(at(2026, 10, 8, 10, 0)) == "today" and #queries == 0, "rows dated today (the save's restart): left for Canary to keep, nothing written")
	-- ... but not a harmless creature dated today (Canary's own pick at an earlier start today, before D97)
	kvData = { planned = "20261007|Rat|Old Boss" }
	setRows(8, "Horse", "Old Boss")
	local again = DailyBoosts.prepareStart(at(2026, 10, 8, 10, 0))
	out(again == "picked" and rows.boosted_creature.boostname ~= "Horse" and rows.boosted_creature.date == 8, "a harmless creature dated today is replaced by a pick of ours (" .. tostring(again) .. ": " .. tostring(rows.boosted_creature.boostname) .. ")")
	-- after midnight, before the save: the last save's pair stays, dated today
	kvData = { planned = "20261007|Rat|Old Boss" }
	setRows(7, "Rat", "Old Boss")
	queries = {}
	local r = DailyBoosts.prepareStart(at(2026, 10, 8, 0, 24))
	out(r == "kept" and rows.boosted_creature.date == 8 and rows.boosted_boss.date == 8 and rows.boosted_creature.boostname == "Rat" and rows.boosted_boss.boostname == "Old Boss"
		and kvData.planned == "20261007|Rat|Old Boss", "a start after midnight keeps the save's pair until the save (" .. tostring(r) .. ", dated " .. tostring(rows.boosted_creature.date) .. ")")
	-- ... even when the rows hold something else (an earlier Canary pick): the save's pair is written back
	setRows(7, "Horse", "Other Boss")
	r = DailyBoosts.prepareStart(at(2026, 10, 8, 1, 0))
	out(r == "kept" and rows.boosted_creature.boostname == "Rat" and rows.boosted_boss.boostname == "Old Boss" and rows.boosted_creature.date == 8, "... and writes the save's pair back over another pick in the rows")
	-- a start that missed the save (06:31, the save of 06:05 never ran): a new pair by our rules
	kvData = { planned = "20261007|Rat|Old Boss", ["creature-history"] = "Rat|Cave Rat" }
	setRows(7, "Rat", "Old Boss")
	r = DailyBoosts.prepareStart(at(2026, 10, 8, 6, 31))
	out(r == "picked" and rows.boosted_creature.boostname == "Dragon" and rows.boosted_creature.date == 8 and rows.boosted_boss.date == 8
		and tostring(kvData.planned):match("^20261008|Dragon|") ~= nil, "a start that missed the save picks a new pair by our rules (" .. tostring(r) .. ": " .. tostring(rows.boosted_creature.boostname) .. ", planned " .. tostring(kvData.planned) .. ")")
	-- a planned pair that no longer passes the rules is not kept
	kvData = { planned = "20261007|Gentle Stag|Old Boss" }
	setRows(7, "Gentle Stag", "Old Boss")
	r = DailyBoosts.prepareStart(at(2026, 10, 8, 2, 0))
	out(r == "picked" and rows.boosted_creature.boostname ~= "Gentle Stag" and types[rows.boosted_creature.boostname].hostile, "a saved pick that no longer passes the rules is picked again (" .. tostring(rows.boosted_creature.boostname) .. ")")
	-- a pick that found nothing ("nil") is never looked up
	kvData = { planned = "20261007|nil|nil" }
	setRows(7, "", "")
	looked = {}
	r = DailyBoosts.prepareStart(at(2026, 10, 8, 2, 0))
	out(r == "picked" and not table.contains(looked, "nil"), "a saved \"nil\" pick is never looked up (MonsterType logs unknown names)")
	-- the start file runs the step only while the game starts
	local calls = 0
	local real = DailyBoosts.prepareStart
	DailyBoosts.prepareStart = function() calls = calls + 1 return "today" end
	state = GAME_STATE_NORMAL
	dofile(start)
	state = GAME_STATE_STARTUP
	dofile(start)
	DailyBoosts.prepareStart = function() error("broken") end
	errors = {}
	local ok = pcall(dofile, start)
	DailyBoosts.prepareStart = real
	out(calls == 1 and ok and #errors == 1, "the start file runs the step at start-up only (not at an NPC reload); a failing step is logged as an error and stops nothing")
end

-- the start-up record counts a pair once per server day: a restart after midnight does nothing again
kvData = { planned = "20261007|Rat|Old Boss", recorded = "20261007|Rat|Old Boss", ["boss-history"] = "Old Boss" }
boostedCreature, boostedBoss = "Rat", "Old Boss"
queries = {}
local again = DailyBoosts.onStartup(at(2026, 10, 8, 0, 24))
out(again == false and #queries == 0 and kvData["boss-history"] == "Old Boss", "a restart after midnight with the save's pair: no second history entry, no second cooldown reset")
boostedCreature = "Dragon"
kvData.planned = "20261008|Dragon|Old Boss"
out(DailyBoosts.onStartup(at(2026, 10, 8, 6, 6)) == true and kvData.recorded == "20261008|Dragon|Old Boss", "the next server day's pair is recorded once")
LUA;
file_put_contents("$dir/harness.lua", $harness);
$cmd = '"' . $luajit . '" "' . "$dir/harness.lua" . '" "' . "$root/server/data/libs/systems/daily_boosts.lua" . '" "' . "$root/server/data-otservbr-global/npc/tibiaot_daily_boosts_start.lua" . '" "' . $dir . '" 2>&1';
exec($cmd, $lines, $code);
$seen = 0;
foreach ($lines as $line) {
	if (preg_match('/^(PASS|FAIL) (.*)$/', $line, $m)) {
		$seen++;
		check($m[1] === 'PASS', $m[2]);
	} elseif (trim($line) !== '') {
		check(false, 'LuaJIT said: ' . $line);
	}
}
check($code === 0 && $seen >= 20, "the harness ran to its end ($seen checks, exit $code)");
echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
