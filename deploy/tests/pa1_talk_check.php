<?php
// A1 (playtest chat A, 2026-10-14; owner D107), D113 (chat G, 2026-10-16): what the clients got in pa1_talk.lua, from
// their talk files (setup/bot.php TIBIAOT_BOT_TALK), against what the server sent (the test's "SENT" lines in run.ps1's
// output):
//   - Bot Tester 1 and GOD each got Daniel Steelsoul's five parts once (an NPC's line to one player reaches only him),
//     in the server's order and word for word ({keyword} braces included);
//   - the first as mode 10 (with his place), the others as CipSoft's NPC_FROM, mode 11, as the server sent them;
//   - all five in one moment as the client got them (within 0.2 s: the bots read their socket every 50 ms), where D107
//     had 2 s between them.
// Run by deploy/tests/npc-regression.ps1 (part pa1_talk), or by hand after
//   $env:TIBIAOT_BOT_TALK = '<file>'; run.ps1 -Bots 1 -Seconds 45 pa1_talk (output to <run file>); $env:TIBIAOT_BOT_TALK = $null
//   tools\php\php.exe deploy\tests\pa1_talk_check.php <talk file> <run file>
declare(strict_types=1);

[$self, $talkFile, $runFile] = array_pad($argv, 3, '');
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) {
		$fail++;
	}
};
$check(is_file($talkFile) && is_file($runFile), "the talk file and the run's output exist ($talkFile, $runFile)");
if ($fail > 0) {
	echo "pa1_talk_check: FAIL ($fail)\n";
	exit(1);
}
// what the server sent: "SENT <bot|god> <part> <ms after the line> <mode> <text>"
$sent = ['bot' => [], 'god' => []];
foreach (file($runFile, FILE_IGNORE_NEW_LINES) as $line) {
	if (preg_match('/\[test pa1_talk\] SENT (bot|god) (\d+) (-?\d+) (\d+) (.*?)\s*$/', $line, $m)) {
		$sent[$m[1]][(int)$m[2]] = ['mode' => (int)$m[4], 'text' => $m[5]];
	}
}
// what each client got from Daniel Steelsoul (an NPC's line to the player: mode 10, or 11 for an answer's further parts)
$got = ['bot' => [], 'god' => []];
foreach (file($talkFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $json) {
	$row = json_decode($json, true);
	if (!is_array($row) || ($row['kind'] ?? '') !== 'speech' || ($row['name'] ?? '') !== 'Daniel Steelsoul' || !in_array($row['type'] ?? 0, [10, 11], true)) {
		continue;
	}
	$who = $row['character'] === 'Bot Tester 1' ? 'bot' : ($row['character'] === 'GOD' ? 'god' : null);
	if ($who !== null) {
		$got[$who][] = $row;
	}
}
foreach (['bot' => 'Bot Tester 1', 'god' => 'GOD'] as $who => $label) {
	$want = $sent[$who];
	ksort($want);
	$want = array_values($want);
	$wantTexts = array_map(fn($s) => $s['text'], $want);
	$check(count($want) === 5, "the server sent $label five parts (" . count($want) . ' SENT lines)');
	// the parts among everything Daniel said to this client (his greeting and farewell too)
	$parts = array_values(array_filter($got[$who], fn($r) => in_array($r['text'], $wantTexts, true)));
	$texts = array_map(fn($r) => $r['text'], $parts);
	$check($texts === $wantTexts, "$label's client got the five parts once each, in order, word for word (" . count($parts) . ' got)');
	$modes = array_map(fn($r) => $r['type'], $parts);
	$check($modes === [10, 11, 11, 11, 11] && $modes === array_map(fn($s) => $s['mode'], $want), "$label's client got the first part as mode 10 and the others as mode 11, as sent (" . implode(',', $modes) . ')');
	$spread = $parts ? round(end($parts)['time'] - $parts[0]['time'], 2) : -1;
	$check(count($parts) === 5 && $spread >= 0 && $spread <= 0.2, "$label's client got all five in one moment (from the first to the last: $spread s)");
}
echo $fail === 0 ? "pa1_talk_check: PASS\n" : "pa1_talk_check: FAIL ($fail)\n";
exit($fail === 0 ? 0 : 1);
