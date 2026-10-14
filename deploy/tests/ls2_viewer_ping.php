<?php
// A livestream viewer's pings (the livestream viewer chat, 2026-10-14, engine fix f06). A viewer's client pings with 0x1D
// and answers a server's ping with 0x1E, as a player's client does (the Lunaris Client's ClientPing 0x1D and
// ClientPingBack 0x1E; Canary's player branch answers 0x1D with 0x1E and only notes 0x1E). The viewer also gets the
// streamer's own server pings (0x1D, forwarded about every 5 s), and its client answers them with 0x1E. Upstream
// Canary's viewer branch did the reverse: it dropped the viewer's 0x1D and answered every 0x1E with a 0x1E. A viewer's own
// pings went unanswered, and after each forwarded ping it answered came an answer it never asked for. When the first
// forwarded ping beat the client's own first ping, the Lunaris Client logged "Got an invalid ping from server" for the
// rest of the session (deploy\ltc\feasibility\livestream-run.ps1 failed on it about once in five runs).
//
// Logs in as a viewer of <streamer>'s stream (setup/tibia-protocol.php; TIBIAOT_BOT_OTCR=1 for a stream from the Lunaris
// Client's kind of client, TIBIAOT_LOGIN_URL for the login server). It must be the stream's only viewer: two viewers at
// once raise the streamer's livestream record, which a test can't write back (the "ping" step of
// deploy/tests/ls1_viewer_scene.lua). Then it checks two things in a row:
//   1. Three pings (0x1D), a second apart: each answered (a frame that starts with 0x1E) within 2 s. At least two of the
//      three must be answered, since in a busy moment an answer can share a frame behind another packet. The old engine
//      never answers 0x1D, so it fails this check on every run.
//   2. Three answers to a server ping (0x1E), a second apart, then 2 s of quiet: no frame that starts with 0x1E. The old
//      engine answers each one (only all three hidden behind other packets would hide that), and a forwarded 0x1E never
//      reaches a viewer since f05.
// Usage: php deploy/tests/ls2_viewer_ping.php <password> "<streamer>" [host] [port]
// Prints NOTE, PASS and FAIL lines and "DONE <n> passed, <m> failed"; exit 0 only when every check passed.

declare(strict_types=1);
require __DIR__ . '/../../setup/tibia-protocol.php';

[$script, $password, $streamer] = array_pad($argv, 3, null);
$host = $argv[3] ?? '127.0.0.1';
$port = (int)($argv[4] ?? 7172);
if ($password === null || $streamer === null) {
	fwrite(STDERR, "Usage: php {$script} <password> \"<streamer>\" [host] [port]\n");
	exit(2);
}

$passed = 0;
$failed = 0;
$check = function (bool $ok, string $what) use (&$passed, &$failed): void {
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
};
$forwardedPings = 0;
// reads frames for $seconds; returns how many start with 0x1E (an answer to a ping, at a packet's start); counts the
// forwarded server pings (frames that start with 0x1D) on the way
$answersWithin = function (TibiaGameClient $client, float $seconds, bool $stopAtFirst) use (&$forwardedPings): int {
	$answers = 0;
	$until = microtime(true) + $seconds;
	while (($left = $until - microtime(true)) > 0) {
		// (at least 50 ms a read: tibia-protocol.php's readFrame drops a frame's length when its body misses the timeout,
		// and every later frame is then read out of step; a tracker finding, 2026-10-14)
		$m = $client->readMessage(max(0.05, min($left, 0.25)));
		if ($m === null || $m === '') {
			continue;
		}
		$op = ord($m[0]);
		if ($op === 0x14) {
			$len = strlen($m) >= 3 ? unpack('v', substr($m, 1, 2))[1] : 0;
			throw new RuntimeException('disconnected by server: ' . substr($m, 3, $len));
		}
		if ($op === 0x1D) {
			$forwardedPings++;
		}
		if ($op === 0x1E) {
			$answers++;
			if ($stopAtFirst) {
				return $answers;
			}
		}
	}
	return $answers;
};

$client = new TibiaGameClient($host, $port, TibiaGameClient::keyPath(__DIR__ . '/../../server'));
try {
	if (!$client->login('@livestream', $password, $streamer)) {
		echo "FAIL the viewer was not let in: {$client->refusal}\n";
		echo "DONE 0 passed, 1 failed\n";
		exit(1);
	}
	// the join's own packets first
	$answersWithin($client, 1.5, false);

	// 1. the viewer's own pings ($client->pingBack() sends 0x1D: the names in tibia-protocol.php are Canary's)
	$answered = 0;
	for ($i = 0; $i < 3; $i++) {
		$client->pingBack();
		$sent = microtime(true);
		$answered += min(1, $answersWithin($client, 2.0, true));
		$rest = 1.0 - (microtime(true) - $sent);
		if ($rest > 0) {
			$answersWithin($client, $rest, false);
		}
	}
	$check($answered >= 2, "the viewer's own pings (0x1D) are answered: {$answered} of 3 within 2 s");

	// (late answers to those pings, if any, arrive here and count for neither check)
	$answersWithin($client, 2.0, false);

	// 2. the viewer's answers to a server ping ($client->ping() sends 0x1E)
	$unasked = 0;
	for ($i = 0; $i < 3; $i++) {
		$client->ping();
		$unasked += $answersWithin($client, 1.0, false);
	}
	$unasked += $answersWithin($client, 2.0, false);
	$check($unasked === 0, "the viewer's answers to a server ping (0x1E) get no answer: {$unasked} it never asked for in 5 s");
	echo "NOTE the streamer's own pings that reached this viewer: {$forwardedPings}\n";

	$client->logout();
	usleep(300000);
} catch (RuntimeException $e) {
	echo "FAIL the viewer's connection: {$e->getMessage()}\n";
	$failed++;
} finally {
	$client->close();
}
echo "DONE {$passed} passed, {$failed} failed\n";
exit($failed === 0 && $passed === 2 ? 0 : 1);
