<?php
// G1 (chat G, D113, 2026-10-16): the bots' talk recorder (setup/bot.php TIBIAOT_BOT_TALK, which pa1_talk_check and
// pa3_questlog_check read) reads every line of an NPC's answer as the server sends it now. Since D113 the first part
// comes as message mode 10 with the NPC's place and the others as CipSoft's NPC_FROM, mode 11, with no place
// (server/data/npclib/npc.lua, Npc:sayNpcFrom); the recorder skipped a place for every line and knew no mode 11, so it
// lost every part but the first. Takes the recorder's code from bot.php (or the file in G1_BOT_PHP) and feeds it the
// frames a moment's answer makes. Checks:
//   - one frame with the first part (10, a place), two further parts (11, no place) and a text message: all four, in
//     order, word for word, with their modes;
//   - a part of mode 11 alone in its frame; a player's say (1, a place) as before; a mode it does not know (12) skipped.
//   tools\php\php.exe deploy\tests\g1_bot_talk_parse.php            (in deploy/tests/tools-suite.ps1)
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) {
		$fail++;
	}
};
$botFile = getenv('G1_BOT_PHP') ?: "$R/setup/bot.php";
$source = (string)file_get_contents($botFile);
$found = preg_match('/\$talkSeen = function \(string \$m\) use \(\$talkFile, \$character\): void \{\n.*?\n\};\n/s', $source, $mm) === 1;
$check($found, 'bot.php has the talk recorder ($talkSeen, ' . basename($botFile) . ')');
if (!$found) {
	echo "g1_bot_talk_parse: FAIL ($fail)\n";
	exit(1);
}
$talkFile = tempnam(sys_get_temp_dir(), 'g1t');
$character = 'Bot Tester 1';
$talkSeen = null;
eval($mm[0]);

$str = fn(string $s): string => pack('v', strlen($s)) . $s;
$speech = fn(int $type, string $name, string $text, bool $place): string =>
	"\xAA" . pack('V', 0x40000001) . $str($name) . "\x00" . pack('v', 0) . chr($type) . ($place ? pack('vvC', 32369, 32241, 7) : '') . $str($text);
$message = fn(string $text): string => "\xB4" . chr(19) . $str($text);
$read = function () use ($talkFile): array {
	$rows = [];
	foreach (file($talkFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) ?: [] as $json) {
		$row = json_decode($json, true);
		$rows[] = ($row['kind'] ?? '?') . ':' . ($row['type'] ?? '') . ':' . ($row['name'] ?? '') . ':' . ($row['text'] ?? '');
	}
	file_put_contents($talkFile, '');
	return $rows;
};

// one moment's answer in one frame: the first part with the place, two more without, then the questlog message
$talkSeen($speech(10, 'Daniel Steelsoul', 'One {curse}. ...', true) . $speech(11, 'Daniel Steelsoul', 'Two. ...', false)
	. $speech(11, 'Daniel Steelsoul', 'Three.', false) . $message('Your questlog has been updated.'));
$rows = $read();
$want = ['speech:10:Daniel Steelsoul:One {curse}. ...', 'speech:11:Daniel Steelsoul:Two. ...', 'speech:11:Daniel Steelsoul:Three.', 'message:19::Your questlog has been updated.'];
$check($rows === $want, 'a moment\'s answer in one frame: the first part (10, a place), two further parts (11, no place) and the message, in order (' . implode(' | ', $rows) . ')');
$talkSeen($speech(11, 'Milos', 'A further part.', false));
$rows = $read();
$check($rows === ['speech:11:Milos:A further part.'], 'a part of mode 11 alone in its frame (' . implode(' | ', $rows) . ')');
$talkSeen($speech(1, 'GOD', 'hi', true) . $speech(12, 'GOD', 'to an NPC', false));
$rows = $read();
$check($rows === ['speech:1:GOD:hi'], 'a player\'s say (1, a place) as before; a mode the recorder does not take (12) skipped (' . implode(' | ', $rows) . ')');
@unlink($talkFile);
echo $fail === 0 ? "g1_bot_talk_parse: PASS\n" : "g1_bot_talk_parse: FAIL ($fail)\n";
exit($fail === 0 ? 0 : 1);
