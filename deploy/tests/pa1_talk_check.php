<?php
// A1 (playtest chat A, 2026-10-14; owner D107): what the clients got in pa1_talk.lua, from their talk files
// (setup/bot.php TIBIAOT_BOT_TALK), against what the server sent (the test's "SENT" lines in run.ps1's output):
//   - Bot Tester 1 and GOD each got Daniel Steelsoul's five parts once (an NPC's line to one player reaches only him),
//     in the server's order and word for word ({keyword} braces included);
//   - each part about 2 s after the one before as the client got it (1.6-2.4 s: the bots read their socket every 50 ms);
//   - the server sent them 2 s apart (the test's own check) and the clients got the same number it sent.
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
// what the server sent: "SENT <bot|god> <part> <ms after the line> <text>"
$sent = ['bot' => [], 'god' => []];
foreach (file($runFile, FILE_IGNORE_NEW_LINES) as $line) {
	if (preg_match('/\[test pa1_talk\] SENT (bot|god) (\d+) (-?\d+) (.*?)\s*$/', $line, $m)) {
		$sent[$m[1]][(int)$m[2]] = $m[4];
	}
}
// what each client got from Daniel Steelsoul (an NPC's line to the player: type 10)
$got = ['bot' => [], 'god' => []];
foreach (file($talkFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $json) {
	$row = json_decode($json, true);
	if (!is_array($row) || ($row['kind'] ?? '') !== 'speech' || ($row['name'] ?? '') !== 'Daniel Steelsoul' || ($row['type'] ?? 0) !== 10) {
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
	$check(count($want) === 5, "the server sent $label five parts (" . count($want) . ' SENT lines)');
	// the parts among everything Daniel said to this client (his greeting and farewell too)
	$parts = array_values(array_filter($got[$who], fn($r) => in_array($r['text'], $want, true)));
	$texts = array_map(fn($r) => $r['text'], $parts);
	$check($texts === $want, "$label's client got the five parts once each, in order, word for word (" . count($parts) . ' got)');
	$gaps = [];
	for ($i = 1; $i < count($parts); $i++) {
		$gaps[] = round($parts[$i]['time'] - $parts[$i - 1]['time'], 2);
	}
	$okGaps = count($gaps) === 4;
	foreach ($gaps as $gap) {
		$okGaps = $okGaps && $gap >= 1.6 && $gap <= 2.4;
	}
	$check($okGaps, "$label's client got each part about 2 s after the one before (gaps: " . implode(', ', $gaps) . ' s)');
}
echo $fail === 0 ? "pa1_talk_check: PASS\n" : "pa1_talk_check: FAIL ($fail)\n";
exit($fail === 0 ? 0 : 1);
