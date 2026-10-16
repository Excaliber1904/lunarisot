<?php
// The game login key and the login fixes (client launch chat, 2026-10-04; brief Security 10-12; engine fixes f01-f04),
// against the running server:
//   1. the server has its own key (server\key.pub.pem, not the OTServ key) and a bot logs in with it;
//   2. the recorded RSA block of that login cannot be read with the OTServ key, and reads back with ours;
//   3. f01: a stranger who sends the online bot's name with a wrong session no longer disconnects it;
//   4. f03: that refused login leaves no e-mail or password in Canary's log, only the address and a short key;
//   5. a login made with the OTServ key (a valid session from the login server) is refused: "RSA Decrypt Failed".
// Bot Tester 10 (@bot10) and Bot Tester 9 (@bot9) log in and out; nothing else changes. Works in both login modes
// (authType "password" and "session"). Prints PASS/FAIL, exit 1 on a failure.
//   tools\php\php.exe deploy\tests\gamekey-check.php
declare(strict_types=1);
$root = dirname(__DIR__, 2);
require $root . '/setup/tibia-protocol.php';
$failed = 0;
function check(bool $ok, string $text): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
}
$OT_MODULUS = '9B646903B45B07AC956568D87353BD7165139DD7940703B03E6DD079399661B4A837AA60561D7CCB9452FA0080594909882AB5BCA58A1A1B35F8B1059B72B1212611C6152AD3DBB3CFBEE7ADC142A75D3D75971509C321C5C24A5BD51FD460F01B4E15BEB0DE1930528A5D3F15C1E3CBF5C401D6777E10ACAAB33DBE8D5B7FF5';
$password = preg_match('/password: (\S+)/', (string)file_get_contents("$root/setup/bot-accounts.local.sql"), $m) ? $m[1] : '';
if ($password === '') {
	fwrite(STDERR, "no bot password in setup/bot-accounts.local.sql\n");
	exit(2);
}

// the OTServ key pair as Canary ships it (public knowledge: every OT server has it), from the release's source zip
$zip = new ZipArchive();
if ($zip->open("$root/_downloads/canary-src.zip") !== true) {
	fwrite(STDERR, "cannot open _downloads/canary-src.zip\n");
	exit(2);
}
$otPem = '';
for ($i = 0; $i < $zip->numFiles; $i++) {
	if (preg_match('#^[^/]+/key\.pem$#', (string)$zip->getNameIndex($i))) {
		$otPem = (string)$zip->getFromIndex($i);
		break;
	}
}
$zip->close();
$otKey = openssl_pkey_get_private($otPem);
$otDetails = $otKey ? openssl_pkey_get_details($otKey) : null;
check($otDetails !== null && strtoupper(bin2hex($otDetails['rsa']['n'])) === $OT_MODULUS, 'the test has the OTServ key pair (from canary-src.zip)');
$otPublicFile = tempnam(sys_get_temp_dir(), 'otkey');
file_put_contents($otPublicFile, $otDetails['key'] ?? '');

// 1. our key: the server's public half, not the OTServ modulus
$ourModulus = '';
if (is_file("$root/server/key.pub.pem")) {
	$pub = openssl_pkey_get_public((string)file_get_contents("$root/server/key.pub.pem"));
	$ourModulus = $pub ? strtoupper(bin2hex(openssl_pkey_get_details($pub)['rsa']['n'])) : '';
}
check(strlen($ourModulus) === 256 && $ourModulus !== $OT_MODULUS, 'the server has its own 1024-bit game key (server\\key.pub.pem, not the OTServ key)');

// Canary's log from here on
$logs = array_values(array_filter(glob("$root/logs/canary-2*.log") ?: [], fn($f) => !str_ends_with($f, '.err.log')));
usort($logs, fn($x, $y) => filemtime($x) <=> filemtime($y));
$log = end($logs) ?: '';
$logFrom = $log !== '' ? (int)filesize($log) : 0;
$newLog = function () use ($log, $logFrom): string {
	clearstatcache();
	return $log !== '' ? (string)file_get_contents($log, false, null, $logFrom) : '';
};

$a = new TibiaGameClient('127.0.0.1', 7172, TibiaGameClient::keyPath("$root/server"));
$in = false;
try {
	$in = $a->login('@bot10', $password, 'Bot Tester 10');
} catch (RuntimeException $e) {
	$a->refusal = $e->getMessage();
}
check($in, "a bot logs in with the server's key" . ($in ? '' : ': ' . $a->refusal));

if ($in) {
	// 2. what a recorded login shows: nothing with the OTServ key, everything with ours
	openssl_private_decrypt((string)$a->lastRsaCipher, $withOt, $otKey, OPENSSL_NO_PADDING);
	// (R1, 2026-10-16: with no padding OpenSSL refuses a block whose number is larger than the OTServ key's modulus;
	// that refusal is a pass too, and the check counted it as a failure: our modulus is larger, so about one login in five)
	check(!is_string($withOt) || substr($withOt, 1, 16) !== substr((string)$a->lastRsaPlain, 1, 16), 'the recorded login block does not decrypt with the OTServ key (the XTEA key and the session stay hidden)');
	$ourPrivate = openssl_pkey_get_private((string)@file_get_contents("$root/server/key.pem"));
	$withOurs = null;
	if ($ourPrivate) {
		openssl_private_decrypt((string)$a->lastRsaCipher, $withOurs, $ourPrivate, OPENSSL_NO_PADDING);
	}
	check($withOurs === $a->lastRsaPlain, 'the same block decrypts with our private key (server\\key.pem)');

	// 3. f01: a stranger sends the online bot's name with a wrong session
	$intruder = new TibiaGameClient('127.0.0.1', 7172, TibiaGameClient::keyPath("$root/server"));
	$intruderIn = false;
	try {
		$intruderIn = $intruder->loginWithSession("intruder@lunarisot.invalid\nnot-the-password", 'Bot Tester 10');
	} catch (RuntimeException $e) {
		$intruder->refusal = $e->getMessage();
	}
	$intruder->close();
	check(!$intruderIn, 'the stranger is refused (' . ($intruderIn ? 'entered!' : $intruder->refusal) . ')');
	$alive = true;
	$why = '';
	try {
		$a->drain();
		$a->ping();
		$until = microtime(true) + 3;
		while (microtime(true) < $until) {
			$msg = $a->readMessage(0.5);
			if ($msg !== null && ord($msg[0]) === 0x14) {
				throw new RuntimeException('disconnected by server: ' . substr($msg, 3, unpack('v', substr($msg, 1, 2))[1]));
			}
		}
	} catch (RuntimeException $e) {
		$alive = false;
		$why = ': ' . $e->getMessage();
	}
	check($alive, 'the bot stays connected (f01: no disconnect before the login is checked)' . $why);

	// 4. f03: the refused login in Canary's log: the address and a short key, never the e-mail or the password
	// (R1, 2026-10-16: the line waited for, up to 3 s, instead of one read after 0.3 s; in one of about 18 runs that night
	// it never came at all, cause not found: finding (4) of "Findings (R1, the beta readiness chat, 2026-10-16)")
	for ($i = 0; $i < 10; $i++) {
		usleep(300000);
		$text = $newLog();
		if (str_contains($text, "Couldn't load account (login from IP [127.0.0.1], key ")) {
			break;
		}
	}
	check(!str_contains($text, 'intruder@lunarisot.invalid') && !str_contains($text, 'not-the-password'), "Canary's log holds neither the e-mail nor the password of the refused login (f03)");
	check(str_contains($text, "Couldn't load account (login from IP [127.0.0.1], key "), 'Canary logs the refused login by address and a short key (f03)');
	if ($alive) {
		try {
			$a->logout();
			usleep(500000);
		} catch (RuntimeException $e) {
		}
	}
}
$a->close();

// 5. a login made with the OTServ key: a valid session from the login server, only the key is wrong. A wrong key
// decrypts to noise, which starts with a zero byte about once in 128 tries (then Canary reads on and refuses it
// without that log line), so up to 5 tries for the line; every try must be refused.
$otRefused = true;
$otWhy = '';
$rsaLogged = false;
for ($try = 1; $try <= 5 && !$rsaLogged && $otRefused; $try++) {
	$o = new TibiaGameClient('127.0.0.1', 7172, $otPublicFile);
	$otIn = false;
	try {
		$otIn = $o->login('@bot9', $password, 'Bot Tester 9');
	} catch (RuntimeException $e) {
		$o->refusal = $e->getMessage();
	}
	if ($otIn) {
		$otRefused = false;
		try {
			$o->logout();
			usleep(500000);
		} catch (RuntimeException $e) {
		}
	}
	$otWhy = $otIn ? 'entered!' : (string)$o->refusal;
	$o->close();
	usleep(500000);
	$rsaLogged = str_contains($newLog(), 'RSA Decrypt Failed');
}
check($otRefused, "a login made with the OTServ key is refused ($otWhy)");
check($rsaLogged, 'Canary logs "RSA Decrypt Failed" for it');
@unlink($otPublicFile);
echo $failed === 0 ? "DONE all passed\n" : "DONE $failed failed\n";
exit($failed === 0 ? 0 : 1);
