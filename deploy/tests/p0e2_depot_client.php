<?php
// P0-E2 (2026-10-05), `i05-depot-limits`, the client's own path, part 2 of 3 (after p0e2_depot_client_setup; then
// p0e2_depot_client_check): Bot Tester 1 logs in on server 2 with a game client, opens its backpack and the test's bag,
// opens the Thais depot (the locker, the depot chest) and moves ropes with the client's own packets (0x82 use, 0x78
// move), exactly as a player drags them:
//   1. rope 1 onto box 20 (the depot at 14,999): stored -> 15,000
//   2. rope 2 onto box 20: refused, "You cannot put more items in this depot."
//   3. rope 2 into the empty backpack inside box 20: refused the same (a container in the depot counts too)
//   4. rope 1 from box 20 onto box 19: allowed (it is in the depot already)
//   5. one rope out of a backpack in box 20 into the bag: allowed (taking out always is)
//   6. rope 2 onto box 20: stored -> 15,000 again
// Wanted: exactly two "You cannot put more items in this depot." messages (steps 2 and 3) and every container opened.
//   tools\php\php.exe deploy\tests\p0e2_depot_client.php     (server 2, run.ps1 not running there, Bot Tester 1 offline)
declare(strict_types=1);
require dirname(__DIR__, 2) . '/setup/tibia-protocol.php';

$R = dirname(__DIR__, 2);
const FULL = 'You cannot put more items in this depot.';
$LOCKER = [32352, 32225, 7, 3499];
$pass = 0;
$fail = 0;
function check(bool $ok, string $text): void
{
	global $pass, $fail;
	$ok ? $pass++ : $fail++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
}
function tilePos(int $x, int $y, int $z): string
{
	return pack('v', $x) . pack('v', $y) . chr($z);
}
function winSlot(int $cid, int $index): string
{
	return tilePos(0xFFFF, 0x40 | $cid, $index);
}

$cfg = file_get_contents("$R/server2/config.lua");
$get = fn($k) => preg_match('/^' . $k . '\s*=\s*"?([^"\r\n]*)"?/m', $cfg, $m) ? trim($m[1]) : '';
$pdo = new PDO('mysql:host=' . $get('mysqlHost') . ';port=' . ($get('mysqlPort') ?: 3306) . ';dbname=' . $get('mysqlDatabase'), $get('mysqlUser'), $get('mysqlPass'));
$bot = $pdo->query("SELECT p.id, (SELECT COUNT(*) FROM players_online o WHERE o.player_id = p.id) AS online, (SELECT itemtype FROM player_items i WHERE i.player_id = p.id AND i.pid = 3 LIMIT 1) AS backpack FROM players p WHERE p.name = 'Bot Tester 1'")->fetch(PDO::FETCH_ASSOC);
if (!$bot || $bot['online'] != 0 || !$bot['backpack']) {
	echo "FAIL setup: Bot Tester 1 must be offline and wear a backpack (" . json_encode($bot) . ")\n";
	exit(1);
}
$backpackId = (int)$bot['backpack'];

$botPassword = preg_match('/password: (\S+)/', file_get_contents("$R/setup/bot-accounts.local.sql"), $m) ? $m[1] : '';
$client = new TibiaGameClient('127.0.0.1', 7272, TibiaGameClient::keyPath("$R/server"), 'http://127.0.0.1:8188/login');
$listen = function (float $seconds) use ($client): string {
	$all = '';
	$until = microtime(true) + $seconds;
	while (microtime(true) < $until) {
		$msg = $client->readMessage(0.3);
		if ($msg !== null) {
			$all .= $msg;
		}
	}
	return $all;
};
$fullMessages = fn(string $buf): int => substr_count($buf, pack('v', strlen(FULL)) . FULL);
$opened = fn(string $buf, int $cid, int $itemId): bool => str_contains($buf, "\x6E" . chr($cid) . pack('v', $itemId));
$use = function (string $from, int $itemId, int $stack, int $intoCid) use ($client): void {
	$client->send("\x82" . $from . pack('v', $itemId) . chr($stack) . chr($intoCid));
};
$move = function (string $from, int $itemId, int $stack, string $to) use ($client): void {
	$client->send("\x78" . $from . pack('v', $itemId) . chr($stack) . $to . chr(1));
};

$refusals = [];
try {
	check($client->login('@bot1', $botPassword, 'Bot Tester 1'), 'Bot Tester 1 logged in on server 2');
	// (R1, 2026-10-16: Canary reopens at login a container saved as open, and a use closes an open one: the backpack and
	// the bag are used only when the login did not open them already, which also leaves their saved state as it was;
	// lesson L06, C4b's case. A backpack saved open made every move below go nowhere)
	$atLogin = $listen(3.0);
	$open = $opened($atLogin, 0, $backpackId);
	if (!$open && preg_match('/\x6E[\s\S]' . preg_quote(pack('v', $backpackId), '/') . '/', $atLogin)) {
		check(false, 'the login opened the backpack in a window other than 0: this test expects window 0');
	} elseif (!$open) {
		$use(tilePos(0xFFFF, 3, 0), $backpackId, 0, 0);
		$open = $opened($listen(1.5), 0, $backpackId);
	}
	check($open, "the backpack ($backpackId) opened as window 0");
	$open = $opened($atLogin, 5, 2853);
	if (!$open) {
		$use(winSlot(0, 0), 2853, 0, 5);
		$open = $opened($listen(1.5), 5, 2853);
	}
	check($open, 'the test bag (the backpack\'s first slot) opened as window 5');
	$lockerOpen = false;
	for ($stack = 1; $stack <= 3 && !$lockerOpen; $stack++) {
		$use(tilePos($LOCKER[0], $LOCKER[1], $LOCKER[2]), $LOCKER[3], $stack, 1);
		$lockerOpen = $opened($listen(1.5), 1, 3497);
	}
	check($lockerOpen, 'the Thais depot locker opened as window 1');
	$use(winSlot(1, 0), 3502, 0, 2);
	check($opened($listen(1.5), 2, 3502), 'the depot chest (the locker\'s first slot) opened as window 2, boxes I-XX');

	$move(winSlot(5, 0), 3003, 0, winSlot(2, 19));
	$refusals[1] = $fullMessages($listen(1.2));
	$move(winSlot(5, 0), 3003, 0, winSlot(2, 19));
	$refusals[2] = $fullMessages($listen(1.2));
	$use(winSlot(2, 19), 39724, 19, 3);
	check($opened($listen(1.5), 3, 39724), 'box XX opened as window 3');
	$move(winSlot(5, 0), 3003, 0, winSlot(3, 143));
	$refusals[3] = $fullMessages($listen(1.2));
	$move(winSlot(3, 0), 3003, 0, winSlot(2, 18));
	$refusals[4] = $fullMessages($listen(1.2));
	$use(winSlot(3, 0), 2854, 0, 4);
	check($opened($listen(1.5), 4, 2854), 'a full backpack in box XX opened as window 4');
	$move(winSlot(4, 0), 3003, 0, winSlot(5, 0));
	$refusals[5] = $fullMessages($listen(1.2));
	$move(winSlot(5, 0), 3003, 0, winSlot(2, 19));
	$refusals[6] = $fullMessages($listen(1.2));
	$client->logout();
	sleep(2);
} finally {
	$client->close();
}
echo 'refusals per step: ' . json_encode($refusals) . "\n";
check(($refusals[1] ?? -1) === 0, 'step 1: rope 1 stored in box XX (14,999 -> 15,000), no refusal');
check(($refusals[2] ?? -1) === 1, 'step 2: rope 2 onto box XX refused: "' . FULL . '"');
check(($refusals[3] ?? -1) === 1, 'step 3: rope 2 into the empty backpack inside box XX refused the same');
check(($refusals[4] ?? -1) === 0, 'step 4: rope 1 moved from box XX to box XIX at the limit, no refusal');
check(($refusals[5] ?? -1) === 0, 'step 5: a rope taken out of a backpack in box XX, no refusal');
check(($refusals[6] ?? -1) === 0, 'step 6: rope 2 stored in box XX (15,000 again), no refusal');
echo "DONE $pass passed, $fail failed\n";
exit($fail === 0 ? 0 : 1);
