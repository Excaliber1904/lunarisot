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
	"{$q}g/elsewhere.lua" => "local s = CreatureEvent(\"G\")\nfunction s.onLogout(player)\n\tQuestLib.onLogout(player)\n\treturn true\nend\n",
	'data/scripts/creaturescripts/player/other.lua' => "local login = CreatureEvent(\"H\")\nfunction login.onLogin(player)\n\tQuestLib.onLogin(player)\n\treturn true\nend\n",
	"{$q}i/comment.lua" => "local login = CreatureEvent(\"I\")\nfunction login.onLogin(player)\n\t-- QuestLib.onLogin(player) was here\n\treturn true\nend\n",
]);
sort($keys);
check($keys === ["{$q}a/call.lua | QuestLib.onLogin", "{$q}b/field.lua | QuestLib.TOWN", "{$q}c/method.lua | QuestLib.Part:check"],
	'found: a straight call, a field read and a method call on a library; not: under pcall after `Lib and`, Canary\'s classes, a string, a local table, another event, outside the quests, a comment (' . json_encode($keys) . ')');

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

echo $failed ? "qb_audit_login_guard: $failed failed\n" : "qb_audit_login_guard: all passed\n";
exit($failed ? 1 : 0);
