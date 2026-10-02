<?php
/**
 * The sign-up captcha: ALTCHA (MIT, altcha@3.2.4, the widget files in ../altcha) with our own server side in plain
 * PHP. No outside service, no cookies, no data leaves the site. Owner decision D-W3 (deploy/WEBSITE-PLAN.md).
 *
 * Protocol (ALTCHA v3, as in the official altcha-lib-php): the server picks a counter, derives
 * PBKDF2-SHA256(password = nonce bytes . counter as 4-byte big-endian, salt, cost) and sends the first bytes of that
 * key as keyPrefix, with the parameters signed (HMAC-SHA256 over their sorted JSON). The browser counts up from 0
 * until its key starts with keyPrefix (the work grows with the counter we picked) and sends back
 * base64(JSON {challenge: {parameters, signature}, solution: {counter, derivedKey, ...}}). We check the signature,
 * the expiry and the key, and accept each challenge once.
 * It makes every sign-up cost a little computer time; it does not prove a human. The per-IP sign-up cooldown and
 * nginx's rate limits stay; Cloudflare Turnstile is the fallback if bots get through after the launch.
 */

namespace LunarisSecurity;

defined('MYAAC') or die('Direct access not allowed!');

final class Captcha
{
	public const ALGORITHM = 'PBKDF2/SHA-256';
	public const COST = 200; // PBKDF2 rounds per try
	public const KEY_LENGTH = 32;
	public const PREFIX_BYTES = 16;
	public const COUNTER_MIN = 2000; // the browser's tries: about 0.5-2 s on a phone (measured in the test)
	public const COUNTER_MAX = 12000;
	public const TTL = 600; // seconds a challenge stays valid
	public const FIELD = 'altcha';

	/** A new signed challenge, as the widget expects it. */
	public static function challenge(): array
	{
		$nonce = bin2hex(random_bytes(16));
		$salt = bin2hex(random_bytes(16));
		$counter = random_int(self::COUNTER_MIN, self::COUNTER_MAX);
		$key = self::derive($nonce, $salt, $counter, self::COST, self::KEY_LENGTH);
		$parameters = [
			'algorithm' => self::ALGORITHM,
			'cost' => self::COST,
			'expiresAt' => time() + self::TTL,
			'keyLength' => self::KEY_LENGTH,
			'keyPrefix' => bin2hex(substr($key, 0, self::PREFIX_BYTES)),
			'nonce' => $nonce,
			'salt' => $salt,
		];
		return ['parameters' => $parameters, 'signature' => self::sign($parameters)];
	}

	/** True, or the reason the payload is refused (shown to the player). */
	public static function verify($payload): bool|string
	{
		if (!is_string($payload) || $payload === '' || strlen($payload) > 8192) {
			return 'Please tick the robot check and wait for its check mark.';
		}
		$data = json_decode((string)base64_decode($payload, true), true);
		$parameters = $data['challenge']['parameters'] ?? null;
		$signature = $data['challenge']['signature'] ?? null;
		$counter = $data['solution']['counter'] ?? null;
		if (!is_array($parameters) || !is_string($signature) || !is_int($counter) || $counter < 0) {
			return 'The robot check did not work. Please try again.';
		}
		// our own parameters only: the signature covers them, these checks keep the work bounded before deriving
		if (!hash_equals(self::sign($parameters), $signature)
			|| ($parameters['algorithm'] ?? '') !== self::ALGORITHM || ($parameters['cost'] ?? 0) !== self::COST
			|| ($parameters['keyLength'] ?? 0) !== self::KEY_LENGTH || $counter > self::COUNTER_MAX) {
			return 'The robot check did not work. Please try again.';
		}
		if ((int)($parameters['expiresAt'] ?? 0) < time()) {
			return 'The robot check expired. Please tick it again.';
		}
		$key = bin2hex(self::derive((string)$parameters['nonce'], (string)$parameters['salt'], $counter, self::COST, self::KEY_LENGTH));
		if (!str_starts_with($key, (string)$parameters['keyPrefix'])) {
			return 'The robot check did not work. Please try again.';
		}
		if (!self::useOnce($signature, (int)$parameters['expiresAt'])) {
			return 'This robot check was already used. Please tick it again.';
		}
		return true;
	}

	public static function derive(string $nonceHex, string $saltHex, int $counter, int $cost, int $length): string
	{
		$nonce = preg_match('/\A(?:[0-9a-f]{2})+\z/', $nonceHex) ? hex2bin($nonceHex) : '';
		$salt = preg_match('/\A(?:[0-9a-f]{2})*\z/', $saltHex) ? hex2bin($saltHex) : '';
		return hash_pbkdf2('sha256', $nonce . pack('N', $counter), (string)$salt, max(1, $cost), $length, true);
	}

	/** HMAC-SHA256 over the parameters' JSON with sorted keys (altcha-lib-php's canonical form). */
	public static function sign(array $parameters): string
	{
		ksort($parameters);
		return hash_hmac('sha256', (string)json_encode($parameters, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE), self::secret());
	}

	/** The signing key: config.local.php's lunaris_captcha_secret, else one derived from the site's database
	 * password (secret to the server, no extra file to keep). */
	private static function secret(): string
	{
		global $config;
		$set = (string)($config['lunaris_captcha_secret'] ?? '');
		return $set !== '' ? $set : hash('sha256', 'lunaris-captcha|' . ($config['database_password'] ?? '') . '|' . ($config['database_name'] ?? ''));
	}

	/** Records a solved challenge; false when it was used before (a replay). Old rows are dropped as we go. */
	private static function useOnce(string $signature, int $expiresAt): bool
	{
		global $db;
		$pdo = $db; // MyAAC's PDO
		$pdo->exec('CREATE TABLE IF NOT EXISTS `lunaris_captcha_used` (`signature` CHAR(64) NOT NULL PRIMARY KEY, `expires_at` INT UNSIGNED NOT NULL, KEY `expires_at` (`expires_at`)) ENGINE=InnoDB');
		if (random_int(1, 20) === 1) {
			$pdo->prepare('DELETE FROM `lunaris_captcha_used` WHERE `expires_at` < ?')->execute([time()]);
		}
		$stmt = $pdo->prepare('INSERT IGNORE INTO `lunaris_captcha_used` (`signature`, `expires_at`) VALUES (?, ?)');
		$stmt->execute([$signature, $expiresAt]);
		return $stmt->rowCount() === 1;
	}

	/** The widget for the sign-up form (inside its table, before the submit button). */
	public static function widget(): string
	{
		$base = rtrim((string)parse_url(BASE_URL, PHP_URL_PATH), '/') . '/';
		$dir = $base . 'plugins/lunaris-security/altcha/';
		return '<link rel="stylesheet" href="' . htmlspecialchars($dir . 'altcha.css') . '"/>'
			. '<script type="module" src="' . htmlspecialchars($dir . 'altcha.min.js') . '"></script>'
			// the external build has no workers inside: tell it where ours is (allowed by worker-src 'self')
			. '<script type="module">globalThis.$altcha.algorithms.set(' . json_encode(self::ALGORITHM) . ', () => new Worker(' . json_encode($dir . 'pbkdf2.js') . '));</script>'
			. '<div class="lx-captcha"><altcha-widget challenge="' . htmlspecialchars($base . 'captcha/challenge') . '" name="' . self::FIELD . '" language="en"></altcha-widget></div>';
	}
}
