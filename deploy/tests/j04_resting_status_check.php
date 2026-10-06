<?php
// Engine chat J (2026-10-05), `j04-resting-areas`: compares the Resting Area statuses Bot Tester 1's client received
// (setup/bot.php TIBIAOT_BOT_RESTING, JSON lines) with the steps j04_resting_status.lua logged. Run by
// j04_resting_status.ps1:  php j04_resting_status_check.php <run.ps1 output> <received .jsonl>
// For every step: the status the client holds at the end of the step (the last one received before the next step
// begins) says the step's resting area, bonus and tooltip; a "quiet" step (a step that changes neither) receives none,
// a "hook" step (a teleport between two protection zones while pacified) exactly one. The status received at login says
// where the bot logged in. Exit code 0 = all passed.
declare(strict_types=1);

[, $runFile, $receivedFile] = array_pad($argv, 3, null);
if ($runFile === null || $receivedFile === null) {
	fwrite(STDERR, "Usage: php j04_resting_status_check.php <run output> <received .jsonl>\n");
	exit(2);
}
$run = is_file($runFile) ? file($runFile, FILE_IGNORE_NEW_LINES) : [];
$received = [];
foreach (is_file($receivedFile) ? file($receivedFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) : [] as $line) {
	$r = json_decode($line, true);
	if (is_array($r) && ($r['character'] ?? '') === 'Bot Tester 1') {
		$r['ms'] = (int)round($r['time'] * 1000);
		$received[] = $r;
	}
}

$start = $end = null;
$steps = [];
foreach ($run as $line) {
	if (preg_match('/J04S START t=(\d+) resting=(\d) premium=(\d)/', $line, $m)) {
		$start = ['t' => (int)$m[1], 'resting' => (int)$m[2], 'premium' => (int)$m[3]];
	} elseif (preg_match('/J04S END t=(\d+)/', $line, $m)) {
		$end = (int)$m[1];
	} elseif (preg_match('/J04S STEP (\d+) begin=(\d+) t=(\d+) resting=(\d) reset=1 name=(.*?)\s*$/', $line, $m)) {
		$steps[] = ['n' => (int)$m[1], 'begin' => (int)$m[2], 't' => (int)$m[3], 'resting' => (int)$m[4], 'reset' => true, 'name' => $m[5]];
	} elseif (preg_match('/J04S STEP (\d+) begin=(\d+) t=(\d+) resting=(\d) active=(\d) quiet=(\d) hook=(\d) text=(.*) name=(.*?)\s*$/', $line, $m)) {
		$steps[] = ['n' => (int)$m[1], 'begin' => (int)$m[2], 't' => (int)$m[3], 'resting' => (int)$m[4], 'active' => (int)$m[5],
			'quiet' => $m[6] === '1', 'hook' => $m[7] === '1', 'text' => str_replace('\\n', "\n", $m[8]), 'name' => $m[9], 'reset' => false];
	}
}

$pass = $fail = 0;
$check = function (bool $ok, string $what) use (&$pass, &$fail): void {
	$ok ? $pass++ : $fail++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
};
$show = fn(?array $r): string => $r === null ? 'none' : sprintf('resting %d, active %d, "%s"', $r['resting'], $r['active'], str_replace("\n", '\n', $r['text']));
// the last status received before $until (ms)
$lastBefore = function (int $until) use ($received): ?array {
	$last = null;
	foreach ($received as $r) {
		if ($r['ms'] < $until) {
			$last = $r;
		}
	}
	return $last;
};

$check($start !== null && $end !== null && count($steps) === 11, sprintf('the test ran: start, %d of 11 steps, end', count($steps)));
$check(count($received) > 0, sprintf('the client recorded %d statuses', count($received)));
if ($start === null || $end === null || !$steps || !$received) {
	echo "j04_resting_status: {$pass} passed, {$fail} failed\n";
	exit(1);
}
echo sprintf("account: %s\n", $start['premium'] ? 'premium' : 'free');

$login = $lastBefore($start['t']);
$check($login !== null && $login['resting'] === $start['resting'], sprintf('at login: the status says resting %d (%s)', $start['resting'], $show($login)));

foreach ($steps as $i => $step) {
	// a step lasts from its move until the next step begins (a walking step's teleport comes before its move)
	$until = $steps[$i + 1]['begin'] ?? $end;
	$inWindow = array_values(array_filter($received, fn($r) => $r['ms'] >= $step['t'] && $r['ms'] < $until));
	$holds = $lastBefore($until);
	$label = sprintf('step %d, %s', $step['n'], $step['name']);
	if ($step['reset']) {
		$check($holds !== null && $holds['resting'] === $step['resting'], sprintf('%s: the client holds resting %d (%s)', $label, $step['resting'], $show($holds)));
		continue;
	}
	if ($step['quiet']) {
		$check(count($inWindow) === 0, sprintf('%s: no status sent (%d received)', $label, count($inWindow)));
	}
	if ($step['hook']) {
		$check(count($inWindow) === 1, sprintf('%s: exactly one status sent, by j04 (%d received)', $label, count($inWindow)));
	}
	$ok = $holds !== null && $holds['resting'] === $step['resting'] && $holds['active'] === $step['active'] && $holds['text'] === $step['text'];
	$delay = $inWindow ? sprintf(', first after %d ms, %d received', $inWindow[0]['ms'] - $step['t'], count($inWindow)) : '';
	$check($ok, sprintf('%s: the client shows resting %d, active %d, "%s" (got %s%s)', $label, $step['resting'], $step['active'], str_replace("\n", '\n', $step['text']), $show($holds), $delay));
}
echo "j04_resting_status: {$pass} passed, {$fail} failed\n";
exit($fail === 0 ? 0 : 1);
