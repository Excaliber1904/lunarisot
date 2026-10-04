<?php
// End-to-end game login test: logs a character into the Canary game server the way the
// 15.11 client does and confirms it entered the world, then logs out cleanly.
//
// Usage: php setup/test-game-login.php <email> <password> "<character name>" [host] [port]
// A password of "-" is read from standard input (so it never shows in a process list).
// The session comes from the login server (TIBIAOT_LOGIN_URL, default http://127.0.0.1:8088/login), as the clients do.

declare(strict_types=1);
require __DIR__ . '/tibia-protocol.php';

[$script, $email, $password, $character] = array_pad($argv, 4, null);
$host = $argv[4] ?? '127.0.0.1';
$port = (int)($argv[5] ?? 7172);
if ($email === null || $password === null || $character === null) {
	fwrite(STDERR, "Usage: php {$script} <email> <password|-> \"<character name>\" [host] [port]\n");
	exit(2);
}
if ($password === '-') {
	$password = rtrim((string)stream_get_contents(STDIN), "\r\n");
}

$client = new TibiaGameClient($host, $port, TibiaGameClient::keyPath(__DIR__ . '/../server'));
try {
	if (!$client->login($email, $password, $character)) {
		echo "REFUSED: {$client->refusal}\n";
		exit(1);
	}
	usleep(500000);
	$online = tibia_status_online($host);
	if ($online === null || $online < 1) {
		echo "FAIL: logged in, but the status port does not list anyone online (online=" . var_export($online, true) . ")\n";
		exit(1);
	}
	$client->logout();
	usleep(300000);
	echo "OK: '{$character}' entered the game world (status port reports {$online} online) and logged out.\n";
	exit(0);
} catch (RuntimeException $e) {
	echo 'FAIL: ' . $e->getMessage() . "\n";
	exit(1);
} finally {
	$client->close();
}
