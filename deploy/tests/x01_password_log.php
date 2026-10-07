<?php
// Engine chat K (2026-10-07): the test of Astra 04's X-01. With authType "password", a refused game login must not write
// the account's stored password hash to the log. Stock Canary v3.6.1 did ("Password '<hash>' doesn't match any account",
// src/account/account.cpp:311); Canary #4143, our deploy/canary/fixes/00-upstream-4143.diff, logs the account id instead.
// A throwaway account with a random password (its hash protects nothing) and one throwaway character is made in server
// 2's database (Canary loads no account without a character: "Failed to load account[N] players!", and the password is
// then never checked), a login with a wrong password is tried on server 2's game port, and Canary's log from the attempt
// is read: the stored hash must not be in it, and the line naming the account id must be (it proves the password check
// ran). deploy\tests\x01_password_log.ps1 switches server 2 to password mode around it and puts everything back.
//   tools\php\php.exe deploy\tests\x01_password_log.php prepare | attempt | check <log file> <first line> | cleanup
declare(strict_types=1);

$R = dirname(__DIR__, 2);
require_once "$R/setup/tibia-protocol.php";

const X01_NAME = 'lunarisx01test';
const X01_EMAIL = 'x01-test@lunarisot.invalid';
const X01_CHARACTER = 'Lunaris Xzo Probe';

$config = (string)file_get_contents("$R/server2/config.lua");
$setting = fn(string $key, string $default) => preg_match('/^' . $key . '\s*=\s*"([^"]*)"/m', $config, $sv) ? $sv[1] : $default;
$pdo = new PDO('mysql:host=' . $setting('mysqlHost', '127.0.0.1') . ';dbname=' . $setting('mysqlDatabase', 'canary') . ';charset=utf8mb4', $setting('mysqlUser', 'canary'), $setting('mysqlPass', ''), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);

function account(PDO $pdo): ?array
{
	$q = $pdo->prepare('SELECT `id`, `password` FROM `accounts` WHERE `name` = ? AND `email` = ?');
	$q->execute([X01_NAME, X01_EMAIL]);
	$row = $q->fetch(PDO::FETCH_ASSOC);
	return $row ?: null;
}

function remove(PDO $pdo): void
{
	$account = account($pdo);
	if ($account) {
		$pdo->prepare('DELETE FROM `players` WHERE `name` = ? AND `account_id` = ?')->execute([X01_CHARACTER, $account['id']]);
	}
	$q = $pdo->prepare('DELETE FROM `accounts` WHERE `name` = ? AND `email` = ?');
	$q->execute([X01_NAME, X01_EMAIL]);
}

$mode = $argv[1] ?? '';
if ($mode === 'prepare') {
	remove($pdo);
	$q = $pdo->prepare('INSERT INTO `accounts` (`name`, `password`, `email`, `created`, `creation`) VALUES (?, ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())');
	$q->execute([X01_NAME, sha1(bin2hex(random_bytes(16))), X01_EMAIL]);
	$id = account($pdo)['id'];
	$pdo->prepare('INSERT INTO `players` (`name`, `account_id`, `conditions`) VALUES (?, ?, ?)')->execute([X01_CHARACTER, $id, '']);
	echo 'the throwaway account is made: id ' . $id . ', with the character ' . X01_CHARACTER . "\n";
	exit(0);
}
if ($mode === 'attempt') {
	$client = new TibiaGameClient('127.0.0.1', 7272, TibiaGameClient::keyPath("$R/server2"));
	$entered = $client->loginWithSession(X01_EMAIL . "\nnot-the-password", 'Nobody');
	$client->close();
	echo $entered ? "the login went in (it must not)\n" : 'the login was refused: ' . trim((string)$client->refusal) . "\n";
	exit($entered ? 1 : 0);
}
if ($mode === 'check') {
	$account = account($pdo);
	if (!$account) {
		echo "no throwaway account\n";
		exit(1);
	}
	$lines = array_slice(file((string)($argv[2] ?? ''), FILE_IGNORE_NEW_LINES) ?: [], max(0, (int)($argv[3] ?? 0)));
	$text = implode("\n", $lines);
	$hashLogged = str_contains($text, (string)$account['password']);
	$idLine = str_contains($text, "Password doesn't match for account id [" . $account['id'] . ']');
	echo 'the stored hash is in the log: ' . ($hashLogged ? 'YES' : 'no') . "\n";
	echo 'the line naming the account id is in the log: ' . ($idLine ? 'yes' : 'NO') . "\n";
	exit(!$hashLogged && $idLine ? 0 : 1);
}
if ($mode === 'cleanup') {
	remove($pdo);
	$q = $pdo->prepare('SELECT COUNT(*) FROM `players` WHERE `name` = ?');
	$q->execute([X01_CHARACTER]);
	$left = account($pdo) || (int)$q->fetchColumn() > 0;
	echo $left ? "the throwaway account or character is still there\n" : "the throwaway account and character are deleted\n";
	exit($left ? 1 : 0);
}
fwrite(STDERR, "usage: x01_password_log.php prepare | attempt | check <log file> <first line> | cleanup\n");
exit(2);
