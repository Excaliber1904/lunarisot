<?php
// The quest audit's check pitfall-login-unguarded (the quality backlog chat, 2026-10-15, part B; finding (121), lesson
// L70), on small sources and on the two login events this chat fixed: their files before the fix (git) are found, their
// files as they are pass. The run over the whole datapack is the audit itself (tools\php\php.exe
// tools\quest-audit\quest-audit.php: "0 new problems").
//   tools\php\php.exe deploy\tests\qb_audit_login_guard.php [<the checks.php to test>]
// Run by deploy/tests/tools-suite.ps1. Exit code 1 on a failure.
declare(strict_types=1);
$root = dirname(__DIR__, 2);
$checks = $argv[1] ?? "$root/tools/quest-audit/checks.php";
function say(string $s): void { echo "$s\n"; }
require $checks;
$failed = 0;
function check(bool $ok, string $text): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
}
check(function_exists('qaCheckLoginGuard'), 'checks.php has qaCheckLoginGuard');
if ($failed) {
	echo "qb_audit_login_guard: $failed failed\n";
	exit(1);
}

$q = 'data-otservbr-global/scripts/quests/';
$found = function (array $src): array {
	$D = ['src' => array_map('qaStripLua', $src), 'folderRows' => [], 'labelRows' => []];
	$P = [];
	qaCheckLoginGuard($D, $P);
	return array_values(array_map(fn($p) => $p['key'], array_filter($P, fn($p) => $p['check'] === 'pitfall-login-unguarded')));
};

$keys = $found([
	"{$q}a/call.lua" => "local login = CreatureEvent(\"A\")\nfunction login.onLogin(player)\n\tQuestLib.onLogin(player)\n\treturn true\nend\nlogin:register()\n",
	"{$q}b/field.lua" => "local login = CreatureEvent(\"B\")\nfunction login.onLogin(player)\n\tif player:getTown():getId() == QuestLib.TOWN then\n\t\tplayer:registerEvent(\"X\")\n\tend\n\treturn true\nend\n",
	"{$q}c/method.lua" => "local login = CreatureEvent(\"C\")\nfunction login.onLogin(player)\n\tQuestLib.Part:check(player)\n\treturn true\nend\n",
	"{$q}d/guarded.lua" => "local login = CreatureEvent(\"D\")\nfunction login.onLogin(player)\n\tlocal f = QuestLib and QuestLib.onLogin\n\tif f then\n\t\tlocal ok, err = pcall(f, player)\n\tend\n\treturn true\nend\n",
	"{$q}e/engine.lua" => "local login = CreatureEvent(\"E\")\nfunction login.onLogin(player)\n\tlocal pos = Position(1, 2, 7)\n\tif Game.getStorageValue(1) == 1 and player:getStorageValue(Storage.Quest.X) > 0 then\n\t\tlogger.info(\"QuestLib.onLogin(player) in a string\")\n\tend\n\treturn true\nend\n",
	"{$q}f/local.lua" => "local Helper = {}\nfunction Helper.go(p) end\nlocal login = CreatureEvent(\"F\")\nfunction login.onLogin(player)\n\tHelper.go(player)\n\treturn true\nend\n",
	"{$q}g/elsewhere.lua" => "local s = CreatureEvent(\"G\")\nfunction s.onDeath(player)\n\tQuestLib.onDeath(player)\n\treturn true\nend\n",
	'data/scripts/creaturescripts/player/other.lua' => "local login = CreatureEvent(\"H\")\nfunction login.onLogin(player)\n\tQuestLib.onLogin(player)\n\treturn true\nend\n",
	"{$q}i/comment.lua" => "local login = CreatureEvent(\"I\")\nfunction login.onLogin(player)\n\t-- QuestLib.onLogin(player) was here\n\treturn true\nend\n",
	// (the second quality backlog chat, 2026-10-15: every script folder, the logout events, every use of a function)
	'data-otservbr-global/scripts/creaturescripts/others/towns.lua' => "local login = CreatureEvent(\"J\")\nfunction login.onLogin(player)\n\tif player:getTown():getId() == TOWNS_LIST.THAIS then\n\t\tplayer:openChannel(3)\n\tend\n\tSystemLib.onLogin(player)\n\tSystemLib.onLogin(player)\n\treturn true\nend\n",
	'data/scripts/creaturescripts/player/out.lua' => "local logout = CreatureEvent(\"K\")\nfunction logout.onLogout(player)\n\tSystemLib.unload(player)\n\treturn true\nend\n",
	'data/scripts/systems/work.lua' => "local function work(p)\n\tSystemLib.onLogin(p)\nend\nlocal login = CreatureEvent(\"L\")\nfunction login.onLogin(player)\n\tlocal ok = pcall(work, player)\n\treturn true\nend\n",
	'data/libs/systems/lib.lua' => "local login = CreatureEvent(\"M\")\nfunction login.onLogin(player)\n\tSystemLib.onLogin(player)\n\treturn true\nend\n",
	// (its adversarial review: an index, a global call, the `x.onLogin = function` form, a call right after `Lib and`; not:
	// a closure made inside the event, a lookup after a nil guard, a function's own name)
	'data/scripts/creaturescripts/player/more.lua' => "local login = CreatureEvent(\"N\")\nlogin.onLogin = function(player)\n\tlocal id = IDS[player:getId()]\n\tSystemCheck(player)\n\tlocal ok = SystemLib and SystemLib.onLogin(player)\n\taddEvent(function() LaterLib.run(player:getId()) end, 1000)\n\tif Tracked then\n\t\tTracked[player:getId()] = nil\n\tend\n\treturn true\nend\nfunction TopHelper(p)\n\treturn true\nend\n",
]);
sort($keys);
check($keys === [
	'data-otservbr-global/scripts/creaturescripts/others/towns.lua | SystemLib.onLogin',
	'data-otservbr-global/scripts/creaturescripts/others/towns.lua | TOWNS_LIST.THAIS',
	"{$q}a/call.lua | QuestLib.onLogin", "{$q}b/field.lua | QuestLib.TOWN", "{$q}c/method.lua | QuestLib.Part:check",
	'data/scripts/creaturescripts/player/more.lua | IDS[',
	'data/scripts/creaturescripts/player/more.lua | SystemCheck(',
	'data/scripts/creaturescripts/player/more.lua | SystemLib.onLogin',
	'data/scripts/creaturescripts/player/other.lua | QuestLib.onLogin',
	'data/scripts/creaturescripts/player/out.lua | SystemLib.unload (logout)',
], 'found: a straight call, a field read, an index, a global call and a method call on a library, in any script folder, each use of a function once, in a logout event too, in the `x.onLogin = function` form, a call right after `Lib and`; not: a lookup after `Lib and` or a nil guard, Canary\'s classes, a string, a local table, a local function run under pcall, a closure made inside the event, another event, outside the script folders, a comment (' . json_encode($keys) . ')');

// the two login events of finding (121) this chat fixed: before the fix found, as they are not
$git = "$root/tools/git/cmd/git.exe";
$real = [
	'data-otservbr-global/scripts/quests/almanac/almanac_places.lua' => ['04b656e8', 'Almanac.onLoginPlace'],
	'data-otservbr-global/scripts/quests/the_way_of_the_monk/login.lua' => ['e406f387', 'TheWayOfTheMonk.onLogin'],
];
foreach ($real as $f => [$commit, $use]) {
	exec('"' . $git . '" -C "' . $root . '" show ' . $commit . ':server/' . $f, $lines, $code);
	$before = $found([$f => implode("\n", $lines) . "\n"]);
	$lines = [];
	check($code === 0 && $before === ["$f | $use"], "$f before the fix ($commit): found ($use)");
	$now = $found([$f => (string)file_get_contents("$root/server/$f")]);
	check($now === [], "$f as it is: not found");
}

// the login and logout events of finding (7) the second quality backlog chat fixed (2026-10-15): before the fix found
// (each use), as they are not
$before7 = '21589f9c';
$real7 = [
	'data/scripts/creaturescripts/familiar/on_login.lua' => ['FAMILIAR_ID['],
	'data/scripts/creaturescripts/familiar/on_logout.lua' => ['FamiliarTimer.pause (logout)', 'FamiliarTimer.stop (logout)'],
	'data/scripts/creaturescripts/player/adventure_blessing.lua' => ['Blessings.doAdventurerBlessing'],
	'data/scripts/creaturescripts/player/login.lua' => ['DailyReward.init', 'GetDailyRewardLastServerSave(', 'QuestTrackerServerConfig.initialSyncWindow', 'QuestTrackerServerConfig.loginLoadDelay', 'TibiaOTEventsLoginLines(', 'TibiaOTWelcome.takesOutfitWindow'],
	'data/scripts/creaturescripts/player/lunaris_autoloot_option.lua' => ['LunarisAutoLoot.lastChange (logout)', 'LunarisAutoLoot.sendTo'],
	'data/scripts/creaturescripts/player/tibiaot_gm_digest.lua' => ['TibiaOTGmDigest('],
	'data/scripts/creaturescripts/player/tibiaot_forge_prices.lua' => ['ForgePrices.sendTo'],
	'data/scripts/creaturescripts/player/tibiaot_hall_of_fame.lua' => ['HallOfFame.onLogin', 'HallOfFame.onLogout (logout)'],
	'data/scripts/creaturescripts/player/tibiaot_level_stats.lua' => ['LevelStats.check'],
	'data/scripts/creaturescripts/player/tibiaot_moon_hunts.lua' => ['MoonHunts.load', 'MoonHunts.unload (logout)'],
	'data/scripts/creaturescripts/player/tibiaot_welcome.lua' => ['TibiaOTWelcome.KV_SCOPE', 'TibiaOTWelcome.pending', 'TibiaOTWelcome.reminder'],
	'data/scripts/systems/concoctions.lua' => ['Concoction.initAll'],
	'data/scripts/systems/phase_regalia.lua' => ['PhaseRegalia.onLogout (logout)', 'PhaseRegalia.refresh'],
	'data-otservbr-global/scripts/creaturescripts/customs/reward_exercise.lua' => ['TOWNS_LIST.AB_DENDRIEL'],
	'data-otservbr-global/scripts/creaturescripts/others/login.lua' => ['TOWNS_LIST.DAWNPORT', 'TOWNS_LIST.DAWNPORT_TUTORIAL'],
];
foreach ($real7 as $f => $uses) {
	exec('"' . $git . '" -C "' . $root . '" show ' . $before7 . ':server/' . $f, $lines, $code);
	$before = $found([$f => implode("\n", $lines) . "\n"]);
	$lines = [];
	sort($before);
	$want = array_map(fn($u) => "$f | $u", $uses);
	sort($want);
	check($code === 0 && $before === $want, "$f before the fix ($before7): found (" . implode(', ', $uses) . ')' . ($before === $want ? '' : ': ' . json_encode($before)));
	$now = $found([$f => (string)file_get_contents("$root/server/$f")]);
	check($now === [], "$f as it is: not found" . ($now === [] ? '' : ': ' . json_encode($now)));
}

echo $failed ? "qb_audit_login_guard: $failed failed\n" : "qb_audit_login_guard: all passed\n";
exit($failed ? 1 : 0);
