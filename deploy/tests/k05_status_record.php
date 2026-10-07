<?php
// Engine chat K (2026-10-07): helpers of deploy/tests/k05_status_record.ps1 (server 2's database and status port).
//   tools\php\php.exe deploy\tests\k05_status_record.php get              both stored records: "players=<n> status=<n>"
//                                                                        (players_record: Canary's, every character;
//                                                                        lunaris_status_record: the status port's, k05;
//                                                                        "none" when its row does not exist yet)
//   tools\php\php.exe deploy\tests\k05_status_record.php set <p> <s|none> stores them (only with server 2 stopped:
//                                                                        Canary reads them at its start); "none"
//                                                                        deletes the status record's row
//   tools\php\php.exe deploy\tests\k05_status_record.php status           what the status port answers: online, unique,
//                                                                        max, peak
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$mode = $argv[1] ?? '';

if ($mode === 'status') {
	$s = @stream_socket_client('tcp://127.0.0.1:7271', $errno, $errstr, 3);
	if (!$s) {
		echo "status port: no answer\n";
		exit(1);
	}
	stream_set_timeout($s, 3);
	fwrite($s, "\x06\x00\xFF\xFFinfo");
	$xml = (string)stream_get_contents($s);
	fclose($s);
	if (!preg_match('/<players ([^>]*)\/?>/', $xml, $m)) {
		echo "status port: no players element\n";
		exit(1);
	}
	$attr = static fn(string $name) => preg_match('/\b' . $name . '="(\d+)"/', $m[1], $v) ? (int)$v[1] : -1;
	printf("online=%d unique=%d max=%d peak=%d\n", $attr('online'), $attr('unique'), $attr('max'), $attr('peak'));
	exit(0);
}

$config = (string)file_get_contents("$R/server2/config.lua");
$setting = fn(string $key, string $default) => preg_match('/^' . $key . '\s*=\s*"([^"]*)"/m', $config, $sv) ? $sv[1] : $default;
$pdo = new PDO('mysql:host=' . $setting('mysqlHost', '127.0.0.1') . ';dbname=' . $setting('mysqlDatabase', 'canary') . ';charset=utf8mb4', $setting('mysqlUser', 'canary'), $setting('mysqlPass', ''), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
if ($pdo->query('SELECT DATABASE()')->fetchColumn() !== 'lunaris_test2') {
	fwrite(STDERR, "not server 2's database: nothing done\n");
	exit(2);
}
$read = static function (string $key) use ($pdo): string {
	$q = $pdo->prepare('SELECT `value` FROM `server_config` WHERE `config` = ?');
	$q->execute([$key]);
	$v = $q->fetchColumn();
	return $v === false ? 'none' : (string)$v;
};
if ($mode === 'get') {
	printf("players=%s status=%s\n", $read('players_record'), $read('lunaris_status_record'));
	exit(0);
}
if ($mode === 'set' && isset($argv[2], $argv[3]) && ctype_digit($argv[2]) && (ctype_digit($argv[3]) || $argv[3] === 'none')) {
	$pdo->prepare("UPDATE `server_config` SET `value` = ? WHERE `config` = 'players_record'")->execute([$argv[2]]);
	if ($argv[3] === 'none') {
		$pdo->exec("DELETE FROM `server_config` WHERE `config` = 'lunaris_status_record'");
	} else {
		$pdo->prepare("INSERT INTO `server_config` (`config`, `value`) VALUES ('lunaris_status_record', ?) ON DUPLICATE KEY UPDATE `value` = VALUES(`value`)")->execute([$argv[3]]);
	}
	printf("stored players=%s status=%s\n", $read('players_record'), $read('lunaris_status_record'));
	exit(0);
}
fwrite(STDERR, "usage: k05_status_record.php get | set <players> <status|none> | status\n");
exit(2);
