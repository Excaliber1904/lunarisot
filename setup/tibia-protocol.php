<?php
// Minimal Tibia 15.11 game-protocol client for Canary, used by test-game-login.php and bot.php.
// Implements: the session from the login server (as the clients get it), login challenge, RSA login packet,
// XTEA + sequence-checksum framing, (de)compression.

declare(strict_types=1);

final class TibiaGameClient
{
	public const CLIENT_VERSION = 1511;
	private const CLIENTOS_NEW_WINDOWS = 5;
	// (the livestream viewer chat, 2026-10-08) TIBIAOT_BOT_OTCR=1: log in as an OTClient Redemption client, as the
	// Lunaris Client does (operating system 10): Canary then builds this client's packets in that client's layout
	// (its extra outfit and item fields), which a livestream test needs for a streamer whose viewer is the Lunaris Client
	private const CLIENTOS_OTCLIENT_LINUX = 10;
	private const XTEA_DELTA = 0x61C88647;

	/** @var resource */
	private $sock;
	private array $key = [];
	private int $sequence = 0;
	private string $buffer = '';
	/** Everything the server sent while logging in (login() reads it itself). */
	public array $loginMessages = [];
	public array $opcodes = [];
	public ?string $refusal = null;

	/** The login server the session comes from (as the clients do); TIBIAOT_LOGIN_URL overrides it. */
	private string $loginUrl;

	/**
	 * $keyPemPath: the game key's PUBLIC half (server/key.pub.pem) or, for older setups, server/key.pem (only its public
	 * half is used). keyPath() picks the public file when it exists.
	 */
	public function __construct(private string $host, private int $port, private string $keyPemPath, ?string $loginUrl = null)
	{
		$this->loginUrl = $loginUrl ?? ((string)getenv('TIBIAOT_LOGIN_URL') ?: 'http://127.0.0.1:8088/login');
	}

	/** The game key file to give the constructor: the public half when the server folder has one. */
	public static function keyPath(string $serverDir): string
	{
		$serverDir = rtrim($serverDir, '/\\');
		return is_file($serverDir . '/key.pub.pem') ? $serverDir . '/key.pub.pem' : $serverDir . '/key.pem';
	}

	/**
	 * The session key for the game login, from the login server as the clients get it (client launch chat,
	 * 2026-10-04): "<e-mail>\n<password>" while Canary runs authType "password", a random key in "session" mode,
	 * "@livestream\n<password>" for a livestream viewer. Null (and $refusal) when the login server refuses or is
	 * unreachable; a busy answer (HTTP 429) is retried a few times.
	 */
	private function session(string $email, string $password): ?string
	{
		$body = json_encode(['type' => 'login', 'email' => $email, 'password' => $password]);
		$reply = null;
		foreach ([0, 300000, 800000, 1500000, 2500000] as $wait) {
			usleep($wait);
			$ctx = stream_context_create(['http' => ['method' => 'POST', 'timeout' => 10, 'ignore_errors' => true,
				'header' => "Content-Type: application/json\r\n", 'content' => $body]]);
			$text = @file_get_contents($this->loginUrl, false, $ctx);
			$status = isset($http_response_header[0]) && preg_match('/\s(\d{3})\s/', $http_response_header[0], $m) ? (int)$m[1] : 0;
			if ($status === 429 || $text === false) {
				continue;
			}
			$reply = json_decode((string)$text, true);
			break;
		}
		$key = is_array($reply) ? ($reply['session']['sessionkey'] ?? null) : null;
		if (!is_string($key) || $key === '') {
			$this->refusal = is_array($reply) && isset($reply['errorMessage']) ? (string)$reply['errorMessage'] : 'the login server did not answer (' . $this->loginUrl . ')';
			return null;
		}
		return $key;
	}

	private static function u16(int $v): string { return pack('v', $v); }
	private static function u32(int $v): string { return pack('V', $v); }
	private static function str16(string $s): string { return self::u16(strlen($s)) . $s; }

	private function readExact(int $len, float $timeout = 10.0): string
	{
		$deadline = microtime(true) + $timeout;
		while (strlen($this->buffer) < $len) {
			$left = $deadline - microtime(true);
			if ($left <= 0) {
				throw new RuntimeException('timed out waiting for server');
			}
			$r = [$this->sock];
			$w = $e = null;
			if (stream_select($r, $w, $e, (int)$left, (int)(fmod($left, 1) * 1e6)) === 0) {
				continue;
			}
			$chunk = fread($this->sock, 65536);
			if ($chunk === '' || $chunk === false) {
				throw new RuntimeException('connection closed by server');
			}
			$this->buffer .= $chunk;
		}
		$out = substr($this->buffer, 0, $len);
		$this->buffer = (string)substr($this->buffer, $len);
		return $out;
	}

	/** Returns [sequence/checksum, body] of one server frame. */
	private function readFrame(float $timeout = 10.0): array
	{
		$blocks = unpack('v', $this->readExact(2, $timeout))[1];
		$body = $this->readExact($blocks * 8 + 4, $timeout);
		return [unpack('V', substr($body, 0, 4))[1], substr($body, 4)];
	}

	private function xtea(string $data, bool $encrypt): string
	{
		$k = $this->key;
		$out = '';
		for ($i = 0; $i < strlen($data); $i += 8) {
			[, $v0, $v1] = unpack('V2', substr($data, $i, 8));
			if ($encrypt) {
				$sum = 0;
				for ($r = 0; $r < 32; $r++) {
					$v0 = ($v0 + (((($v1 << 4) ^ ($v1 >> 5)) + $v1) ^ (($sum + $k[$sum & 3]) & 0xFFFFFFFF))) & 0xFFFFFFFF;
					$sum = ($sum - self::XTEA_DELTA) & 0xFFFFFFFF;
					$v1 = ($v1 + (((($v0 << 4) ^ ($v0 >> 5)) + $v0) ^ (($sum + $k[($sum >> 11) & 3]) & 0xFFFFFFFF))) & 0xFFFFFFFF;
				}
			} else {
				$sum = 0xC6EF3720;
				for ($r = 0; $r < 32; $r++) {
					$v1 = ($v1 - (((($v0 << 4) ^ ($v0 >> 5)) + $v0) ^ (($sum + $k[($sum >> 11) & 3]) & 0xFFFFFFFF))) & 0xFFFFFFFF;
					$sum = ($sum + self::XTEA_DELTA) & 0xFFFFFFFF;
					$v0 = ($v0 - (((($v1 << 4) ^ ($v1 >> 5)) + $v1) ^ (($sum + $k[$sum & 3]) & 0xFFFFFFFF))) & 0xFFFFFFFF;
				}
			}
			$out .= pack('V2', $v0, $v1);
		}
		return $out;
	}

	/** The last login's RSA block, before and after encryption (tests check what a recorded login reveals). */
	public ?string $lastRsaPlain = null;
	public ?string $lastRsaCipher = null;

	/** Logs in. Returns true when the character entered the world; otherwise $refusal says why. */
	public function login(string $email, string $password, string $character): bool
	{
		$sessionKey = $this->session($email, $password);
		if ($sessionKey === null) {
			return false;
		}
		return $this->loginWithSession($sessionKey, $character);
	}

	/**
	 * Logs in with a session string given as it is, without the login server (tests: a wrong or forged session must
	 * be refused). Returns true when the character entered the world; otherwise $refusal says why.
	 */
	public function loginWithSession(string $sessionKey, string $character): bool
	{
		$pem = (string)@file_get_contents($this->keyPemPath);
		$pub = openssl_pkey_get_public($pem);
		if ($pub === false) {
			$priv = openssl_pkey_get_private($pem);
			if ($priv === false) {
				throw new RuntimeException('cannot read RSA key ' . $this->keyPemPath);
			}
			$pub = openssl_pkey_get_public(openssl_pkey_get_details($priv)['key']);
		}

		$sock = @stream_socket_client("tcp://{$this->host}:{$this->port}", $errno, $errstr, 5);
		if (!$sock) {
			throw new RuntimeException("cannot connect to {$this->host}:{$this->port} ({$errstr})");
		}
		$this->sock = $sock;
		stream_set_blocking($this->sock, false);

		// Login challenge (unencrypted): [pad][0x1F][u32 timestamp][u8 random]
		[, $body] = $this->readFrame();
		if (ord($body[1]) !== 0x1F) {
			throw new RuntimeException(sprintf('unexpected first packet 0x%02X', ord($body[1])));
		}
		$timestamp = unpack('V', substr($body, 2, 4))[1];
		$random = ord($body[6]);

		$this->key = [random_int(0, 0x7FFFFFFF), random_int(0, 0x7FFFFFFF), random_int(0, 0x7FFFFFFF), random_int(0, 0x7FFFFFFF)];
		$rsa = "\x00" . pack('V4', ...$this->key) . "\x00"
			. self::str16($sessionKey) . self::str16($character)
			. self::u32($timestamp) . chr($random) . self::u16(0);
		if (strlen($rsa) > 128) {
			throw new RuntimeException('credentials too long for one RSA block');
		}
		$rsa .= random_bytes(128 - strlen($rsa));
		if (!openssl_public_encrypt($rsa, $cipher, $pub, OPENSSL_NO_PADDING)) {
			throw new RuntimeException('RSA encryption failed');
		}
		$this->lastRsaPlain = $rsa;
		$this->lastRsaCipher = $cipher;
		$os = getenv('TIBIAOT_BOT_OTCR') === '1' ? self::CLIENTOS_OTCLIENT_LINUX : self::CLIENTOS_NEW_WINDOWS;
		$payload = self::u16($os) . self::u16(self::CLIENT_VERSION) . self::u32(self::CLIENT_VERSION)
			. self::str16('15.11.c9d1cf') . self::str16('tibiaot-test') . "\x00" . $cipher;
		// Server skips 2 bytes after the checksum (padding amount + protocol id).
		$inner = "\x00\x0A" . $payload;
		$pad = (8 - strlen($inner) % 8) % 8;
		$inner[0] = chr($pad);
		$inner .= str_repeat("\x00", $pad);
		$this->write(self::u16(intdiv(strlen($inner), 8)) . self::u32(0) . $inner);

		$deadline = microtime(true) + 10;
		while (microtime(true) < $deadline) {
			$data = $this->readMessage(10);
			if ($data === null) {
				continue;
			}
			$this->loginMessages[] = $data;
			$op = ord($data[0]);
			if ($op === 0x14 || $op === 0x16) { // refused / waiting list
				$len = unpack('v', substr($data, 1, 2))[1];
				$this->refusal = substr($data, 3, $len);
				return false;
			}
			if (strlen($data) > 1000) { // world / map data arrived
				return true;
			}
		}
		$this->refusal = 'no world data received';
		return false;
	}

	/** Reads and decodes one encrypted server frame (null on timeout). */
	public function readMessage(float $timeout): ?string
	{
		try {
			[$seq, $enc] = $this->readFrame($timeout);
		} catch (RuntimeException $e) {
			if ($e->getMessage() === 'timed out waiting for server') {
				return null;
			}
			throw $e;
		}
		$plain = $this->xtea($enc, false);
		$padAmount = ord($plain[0]);
		$data = substr($plain, 1, strlen($plain) - 1 - $padAmount);
		if ($seq & 0x80000000) {
			$data = gzinflate($data);
			if ($data === false) {
				throw new RuntimeException('could not inflate compressed packet');
			}
		}
		$this->opcodes[] = ord($data[0]);
		return $data;
	}

	/** Drains everything the server sent so far; throws if the server disconnected us. */
	public function drain(): array
	{
		$messages = [];
		while (($m = $this->readMessage(0.001)) !== null) {
			$messages[] = $m;
			if (ord($m[0]) === 0x14) {
				$len = unpack('v', substr($m, 1, 2))[1];
				throw new RuntimeException('disconnected by server: ' . substr($m, 3, $len));
			}
		}
		return $messages;
	}

	/** Sends one game packet (opcode + payload), XTEA-encrypted with the sequence checksum. */
	public function send(string $packet): void
	{
		$pad = (8 - (strlen($packet) + 1) % 8) % 8;
		$plain = chr($pad) . $packet . str_repeat("\x00", $pad);
		$enc = $this->xtea($plain, true);
		$this->sequence++;
		$this->write(self::u16(intdiv(strlen($enc), 8)) . self::u32($this->sequence) . $enc);
	}

	private function write(string $data): void
	{
		$written = 0;
		$deadline = microtime(true) + 5;
		while ($written < strlen($data)) {
			$n = @fwrite($this->sock, substr($data, $written));
			if ($n === false) {
				throw new RuntimeException('connection lost while sending');
			}
			$written += $n;
			if ($written < strlen($data)) {
				if (microtime(true) > $deadline) {
					throw new RuntimeException('send timed out');
				}
				usleep(1000);
			}
		}
	}

	public function pingBack(): void { $this->send("\x1D"); }
	public function ping(): void { $this->send("\x1E"); }
	public function walk(int $dir): void { $this->send(chr(0x65 + ($dir & 3))); } // 0=N 1=E 2=S 3=W
	public function turn(int $dir): void { $this->send(chr(0x6F + ($dir & 3))); }
	public function say(string $text): void { $this->send("\x96\x01" . self::str16($text)); } // TALKTYPE_SAY
	private static function pos(int $x, int $y, int $z): string { return self::u16($x) . self::u16($y) . chr($z); }
	/** Uses the item (id, stack position) on a map square, as a double click does. */
	public function useItem(int $x, int $y, int $z, int $itemId, int $stackpos, int $index = 0): void { $this->send("\x82" . self::pos($x, $y, $z) . self::u16($itemId) . chr($stackpos) . chr($index)); }
	/** Rotates the item (id, stack position) on a map square. */
	// fight modes (0xA0): 1 offensive / 2 balanced / 3 defensive, chase, secure mode (true = can't attack unmarked
	// players; the server stores the byte as Player::secureMode, whatever its parse comment says)
	public function setFightModes(int $fightMode, bool $chase, bool $secure): void { $this->send("\xA0" . chr($fightMode) . chr($chase ? 1 : 0) . chr($secure ? 1 : 0)); }
	public function rotateItem(int $x, int $y, int $z, int $itemId, int $stackpos): void { $this->send("\x85" . self::pos($x, $y, $z) . self::u16($itemId) . chr($stackpos)); }
	public function logout(): void { $this->send("\x14"); }

	public function close(): void
	{
		if (is_resource($this->sock)) {
			fclose($this->sock);
		}
	}
}

/** Players online according to the server's status protocol (null if unreachable). */
function tibia_status_online(string $host, int $port = 7171): ?int
{
	$s = @stream_socket_client("tcp://{$host}:{$port}", $errno, $errstr, 3);
	if (!$s) {
		return null;
	}
	stream_set_timeout($s, 3);
	fwrite($s, "\x06\x00\xFF\xFFinfo");
	$xml = stream_get_contents($s);
	fclose($s);
	return preg_match('/<players online="(\d+)"/', (string)$xml, $m) ? (int)$m[1] : null;
}
