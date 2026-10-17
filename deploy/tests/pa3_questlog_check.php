<?php
// A3 (playtest chat A, 2026-10-14): checks pa3_questlog.lua's run on both sides. The server side is the test's lines in
// run.ps1's output ("STEP <name> <ms>", "LINE <ms> <npc>: <text>", "MSG <ms> <text>", Unix ms); the client side is the
// bot's talk file (setup/bot.php TIBIAOT_BOT_TALK, Unix seconds; the same PC's clock). A client event belongs to the step
// whose window holds its arrival (a step runs until the next one starts). For each step that moves the quest
// (daniel-yes, milos-curse, daniel-reward): "Your questlog has been updated." exactly once, and after the last part of
// the NPC's answer, on the server and at the client; for the steps that change nothing (daniel-again, milos-again): no
// such message. Run by deploy/tests/npc-regression.ps1 (part pa3_questlog), or by hand:
//   tools\php\php.exe deploy\tests\pa3_questlog_check.php <talk file> <run output>
declare(strict_types=1);

const UPDATED = 'Your questlog has been updated.';
[$self, $talkFile, $runFile] = array_pad($argv, 3, '');
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) {
		$fail++;
	}
};
$check(is_file($talkFile) && is_file($runFile), 'the talk file and the run\'s output exist');
if ($fail > 0) {
	echo "pa3_questlog_check: FAIL ($fail)\n";
	exit(1);
}
$steps = []; // name => start ms
$server = []; // [ms, kind (line|msg), text]
foreach (file($runFile, FILE_IGNORE_NEW_LINES) as $l) {
	if (preg_match('/\[test pa3_questlog\] STEP (\S+) (\d+)/', $l, $m)) {
		$steps[$m[1]] = (int)$m[2];
	} elseif (preg_match('/\[test pa3_questlog\] LINE (\d+) ([^:]+): (.*?)\s*$/', $l, $m)) {
		$server[] = [(int)$m[1], 'line', $m[3], $m[2]];
	} elseif (preg_match('/\[test pa3_questlog\] MSG (\d+) (.*?)\s*$/', $l, $m)) {
		$server[] = [(int)$m[1], 'msg', $m[2], ''];
	}
}
$client = [];
foreach (file($talkFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $json) {
	$row = json_decode($json, true);
	if (!is_array($row) || ($row['character'] ?? '') !== 'Bot Tester 1') {
		continue;
	}
	$ms = (int)round(((float)$row['time']) * 1000);
	// an NPC's line to the player: mode 10, or 11 for an answer's further parts (CipSoft's NPC_FROM; chat G, D113)
	if (($row['kind'] ?? '') === 'speech' && in_array($row['type'] ?? 0, [10, 11], true) && in_array($row['name'] ?? '', ['Daniel Steelsoul', 'Milos'], true)) {
		$client[] = [$ms, 'line', $row['text'], $row['name']];
	} elseif (($row['kind'] ?? '') === 'message') {
		$client[] = [$ms, 'msg', $row['text'], ''];
	}
}
asort($steps);
$names = array_keys($steps);
$check(count($names) >= 9, 'the test logged its steps (' . implode(', ', $names) . ')');
$window = function (string $name) use ($steps, $names): array {
	$i = array_search($name, $names, true);
	$from = $steps[$name] ?? PHP_INT_MAX;
	$to = ($i !== false && isset($names[$i + 1])) ? $steps[$names[$i + 1]] : PHP_INT_MAX;
	return [$from, $to];
};
$in = fn(array $events, array $w): array => array_values(array_filter($events, fn($e) => $e[0] >= $w[0] && $e[0] < $w[1]));
foreach (['daniel-yes' => 'Daniel\'s "yes" (the start)', 'milos-curse' => 'Milos\' "curse" (a middle step)', 'daniel-reward' => 'Daniel\'s reward (the end)'] as $step => $label) {
	foreach (['server' => $server, 'client' => $client] as $side => $events) {
		$e = $in($events, $window($step));
		$lines = array_values(array_filter($e, fn($x) => $x[1] === 'line'));
		$updates = array_values(array_filter($e, fn($x) => $x[1] === 'msg' && $x[2] === UPDATED));
		$lastLine = $lines ? end($lines)[0] : null;
		$detail = sprintf('%d part(s), %d message(s)%s', count($lines), count($updates), $updates && $lastLine !== null ? sprintf(', the message %+d ms after the last part', $updates[0][0] - $lastLine) : '');
		$check(count($lines) >= 1 && count($updates) === 1 && $updates[0][0] >= $lastLine, "$label, $side side: the questlog message once, after the NPC's last part ($detail)");
	}
}
foreach (['daniel-again' => 'Daniel\'s "curse" on stage 1', 'milos-again' => 'Milos\' "curse" on stage 2'] as $step => $label) {
	foreach (['server' => $server, 'client' => $client] as $side => $events) {
		$e = $in($events, $window($step));
		$updates = array_filter($e, fn($x) => $x[1] === 'msg' && $x[2] === UPDATED);
		$check(count($updates) === 0, "$label (nothing changes), $side side: no questlog message (" . count($updates) . ')');
	}
}
echo $fail === 0 ? "pa3_questlog_check: PASS\n" : "pa3_questlog_check: FAIL ($fail)\n";
exit($fail === 0 ? 0 : 1);
