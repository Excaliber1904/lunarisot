<?php
/**
 * Calls Discord's webhook API the safe way (deploy/DISCORD.md, "How the bridge sends"; Discord's rate-limit and
 * webhook docs):
 * - /api/v10/ addresses only; every POST with ?wait=true (Discord answers with the saved message and its id);
 * - at least 2 s between two calls to the same webhook and 1 s between any two calls, and Discord's own
 *   X-RateLimit-Remaining / Reset-After respected;
 * - 429: wait retry_after / Retry-After (seconds, the larger) and try once more when that is short, else that
 *   webhook rests; a global limit stops the run;
 * - 401, 403 and 404 (Unknown Webhook) switch that webhook off until its address changes (Discord: a webhook that
 *   answered 404 must not be used again) and tell the staff channel;
 * - a Cloudflare web page instead of Discord's JSON, or 20 errors in 10 minutes: no calls for 60 minutes;
 * - a refused message (400) is never sent again.
 */
declare(strict_types=1);

namespace LunarisDiscord;

if (!defined('LUNARIS_DISCORD')) {
	http_response_code(404);
	exit(1);
}

final class Result
{
	public function __construct(
		public readonly string $kind,
		public readonly int $status = 0,
		public readonly ?array $json = null,
		public readonly string $error = '',
	) {
	}

	public function ok(): bool
	{
		return $this->kind === Discord::OK;
	}

	public function messageId(): string
	{
		return (string)($this->json['id'] ?? '');
	}
}

final class Discord
{
	public const OK = 'ok';
	public const RATE_LIMITED = 'rate limited'; // this webhook rests until Discord's wait is over
	public const STOP = 'stop';                 // no more calls in this run (global limit, Cloudflare, error storm, time)
	public const DISABLED = 'disabled';         // the webhook is gone or refused: off until its address changes
	public const UNKNOWN_MESSAGE = 'unknown message'; // 10008: the message was deleted (or is not this webhook's)
	public const EDIT_LIMIT = 'edit limit';     // 30046: too many edits of a message older than an hour
	public const REFUSED = 'refused';           // 400: Discord refused the message itself
	public const RETRY = 'retry';               // 5xx or no answer: try again in a later run

	private const SAME_HOOK_GAP = 2.0;
	private const ANY_GAP = 1.0;
	private const ERROR_LIMIT = 20;
	private const ERROR_WINDOW = 600;
	private const PAUSE = 3600;

	/** @var array<string, float> */
	private array $lastCall = [];
	private float $lastAny = 0.0;
	/** @var array<string, float> */
	private array $resetAt = [];
	private bool $stopped = false;
	private string $stopReason = '';
	private float $started;
	public int $calls = 0;

	public function __construct(
		private readonly Config $config,
		private readonly Store $store,
		private readonly Log $log,
		private readonly Health $health,
		private readonly bool $dryRun,
		private readonly string $userAgent,
	) {
		$this->started = microtime(true);
		$until = $store->int('pause_until');
		if ($until > time()) {
			$this->stopped = true;
			$this->stopReason = 'paused until ' . date('H:i', $until) . ' (' . ($store->get('pause_reason') ?? '') . ')';
		}
	}

	public function stopped(): bool
	{
		return $this->stopped;
	}

	public function stopReason(): string
	{
		return $this->stopReason;
	}

	/** Why this webhook can't be used now ('' = it can). */
	public function blocked(?Webhook $hook): string
	{
		if ($hook === null) {
			return 'not set up';
		}
		if ($this->stopped) {
			return 'stopped: ' . $this->stopReason;
		}
		$off = $this->store->json('disabled:' . $hook->name);
		if (is_array($off)) {
			if (($off['hash'] ?? '') === $hook->hash) {
				return 'switched off (Discord answered ' . ($off['status'] ?? '?') . ')';
			}
			$this->store->del('disabled:' . $hook->name);
			$this->log->line($hook->name . ': the webhook has a new address: using it again');
		}
		$rest = $this->store->int('rest_until:' . $hook->name);
		if ($rest > time()) {
			return 'resting until ' . date('H:i:s', $rest) . ' (rate limit)';
		}
		return '';
	}

	/** POST ?wait=true: the message Discord saved (with its id), or why not. */
	public function post(Webhook $hook, array $payload): Result
	{
		return $this->call($hook, 'POST', '?wait=true', $payload);
	}

	/** PATCH one of this webhook's messages. */
	public function edit(Webhook $hook, string $messageId, array $payload): Result
	{
		return $this->call($hook, 'PATCH', '/messages/' . rawurlencode($messageId), $payload);
	}

	private function call(Webhook $hook, string $method, string $suffix, array $payload, bool $retried = false): Result
	{
		if ($this->stopped) {
			return new Result(self::STOP, 0, null, $this->stopReason);
		}
		// every post and every edit: no pings at all (Discord does not keep allowed_mentions from the post on an edit)
		$payload['allowed_mentions'] = ['parse' => []];
		[$payload, $fixed] = Text::fit($payload);
		foreach ($fixed as $what) {
			$this->log->line($hook->name . ': fixed before sending: ' . $what);
		}
		$body = json_encode($payload, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_INVALID_UTF8_SUBSTITUTE);
		if ($body === false) {
			return new Result(self::REFUSED, 0, null, 'the message could not be written as JSON');
		}
		if ($this->dryRun) {
			$this->log->line('dry run: ' . $method . ' to the ' . $hook->name . ' webhook' . ($method === 'PATCH' ? ' (edit message ' . substr($suffix, 10) . ')' : '') . ': ' . $body);
			return new Result(self::OK, 200, ['id' => 'dry-run-' . (++$this->calls)]);
		}

		$wait = max(($this->lastCall[$hook->name] ?? 0.0) + self::SAME_HOOK_GAP, $this->lastAny + self::ANY_GAP, $this->resetAt[$hook->name] ?? 0.0) - microtime(true);
		if (microtime(true) + max(0.0, $wait) - $this->started > $this->config->timeBudget) {
			$this->stopped = true;
			$this->stopReason = 'this run used its ' . $this->config->timeBudget . ' s; the rest waits for the next run';
			$this->log->line('time: ' . $this->stopReason);
			return new Result(self::STOP, 0, null, $this->stopReason);
		}
		if ($wait > 0) {
			usleep((int)ceil($wait * 1000000));
		}
		[$status, $headers, $raw, $curlError] = $this->http($method, $hook->address() . $suffix, $body);
		$this->calls++;
		$this->lastCall[$hook->name] = $this->lastAny = microtime(true);

		if (isset($headers['x-ratelimit-remaining'], $headers['x-ratelimit-reset-after']) && (int)$headers['x-ratelimit-remaining'] <= 0) {
			$this->resetAt[$hook->name] = microtime(true) + min(60.0, (float)$headers['x-ratelimit-reset-after']);
		}
		if ($curlError !== '') {
			$this->countError();
			return new Result(self::RETRY, 0, null, $hook->mask('no answer: ' . $curlError));
		}
		$json = json_decode($raw, true);
		$json = is_array($json) ? $json : null;
		if ($status >= 200 && $status < 300) {
			return new Result(self::OK, $status, $json);
		}
		if ($json === null && in_array($status, [403, 429], true)) {
			// a web page instead of Discord's answer: Cloudflare in front of Discord blocks this server's address
			$this->pause(self::PAUSE, "Discord's Cloudflare answered $status with a web page (this server's address may be blocked)");
			return new Result(self::STOP, $status, null, 'Cloudflare page');
		}
		$code = (int)($json['code'] ?? 0);
		$message = Text::cut(Text::clean((string)($json['message'] ?? '')), 120);
		$what = $status . ($code !== 0 ? ' code ' . $code : '') . ($message !== '' ? ' (' . $message . ')' : '');

		if ($status === 429) {
			$scope = strtolower((string)($headers['x-ratelimit-scope'] ?? ''));
			$seconds = max((float)($json['retry_after'] ?? 0), (float)($headers['retry-after'] ?? 0), 0.5);
			if ($scope !== 'shared') {
				$this->countError();
			}
			if (!empty($json['global']) || strtolower((string)($headers['x-ratelimit-global'] ?? '')) === 'true' || $scope === 'global') {
				$this->pause((int)ceil($seconds), 'a global rate limit of ' . round($seconds, 1) . ' s', false);
				return new Result(self::STOP, 429, $json, 'global rate limit');
			}
			if (!$retried && !$this->stopped && $seconds <= 5.0 && microtime(true) + $seconds - $this->started < $this->config->timeBudget) {
				$this->log->line($hook->name . ': Discord asked to wait ' . round($seconds, 2) . ' s; waiting, then one more try');
				$this->resetAt[$hook->name] = microtime(true) + $seconds;
				return $this->call($hook, $method, $suffix, $payload, true);
			}
			$until = time() + (int)ceil($seconds);
			if (!$this->dryRun) {
				$this->store->set('rest_until:' . $hook->name, $until);
			}
			$this->log->line($hook->name . ': rate limited, resting until ' . date('H:i:s', $until));
			return new Result(self::RATE_LIMITED, 429, $json, 'rate limited for ' . round($seconds, 1) . ' s');
		}
		if ($status === 404 && $code === 10008) {
			return new Result(self::UNKNOWN_MESSAGE, 404, $json, $what);
		}
		if ($code === 30046) {
			return new Result(self::EDIT_LIMIT, $status, $json, $what);
		}
		if (in_array($status, [401, 403, 404], true)) {
			$this->countError();
			$this->disable($hook, $status, $code, $message);
			return new Result(self::DISABLED, $status, $json, $what);
		}
		$this->countError();
		if ($status >= 500 || $status === 0 || $json === null) {
			return new Result(self::RETRY, $status, $json, $what);
		}
		return new Result(self::REFUSED, $status, $json, $what . ($json['errors'] ?? null ? ' ' . Text::cut((string)json_encode($json['errors'], JSON_UNESCAPED_SLASHES), 100) : ''));
	}

	/** @return array{0: int, 1: array<string, string>, 2: string, 3: string} status, headers (lower case), body, curl error */
	private function http(string $method, string $url, string $body): array
	{
		$headers = [];
		$ch = curl_init($url);
		curl_setopt_array($ch, [
			CURLOPT_CUSTOMREQUEST => $method,
			CURLOPT_POSTFIELDS => $body,
			CURLOPT_RETURNTRANSFER => true,
			CURLOPT_HTTPHEADER => ['Content-Type: application/json', 'Accept: application/json'],
			CURLOPT_USERAGENT => $this->userAgent,
			CURLOPT_CONNECTTIMEOUT => 5,
			CURLOPT_TIMEOUT => 10,
			CURLOPT_FOLLOWLOCATION => false,
			CURLOPT_PROTOCOLS => str_starts_with($url, 'https://') ? CURLPROTO_HTTPS : CURLPROTO_HTTP,
			CURLOPT_HEADERFUNCTION => static function ($ch, string $line) use (&$headers): int {
				$parts = explode(':', $line, 2);
				if (count($parts) === 2) {
					$headers[strtolower(trim($parts[0]))] = trim($parts[1]);
				}
				return strlen($line);
			},
		]);
		$raw = curl_exec($ch);
		$error = $raw === false ? curl_error($ch) : '';
		$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
		curl_close($ch);
		return [$status, $headers, is_string($raw) ? $raw : '', $error];
	}

	/** No calls to any webhook until the time is over (this run stops now). */
	private function pause(int $seconds, string $reason, bool $tellStaff = true): void
	{
		$until = max($this->store->int('pause_until'), time() + max(1, $seconds));
		$this->stopped = true;
		$this->stopReason = $reason;
		if (!$this->dryRun) {
			$this->store->set('pause_until', $until);
			$this->store->set('pause_reason', $reason);
		}
		$this->log->line('pause: no Discord calls until ' . date('Y-m-d H:i:s', $until) . ': ' . $reason);
		if ($tellStaff) {
			$this->health->note('pause', 'Bridge: no Discord posts until ' . date('H:i', $until) . ' (server time): ' . $reason . '. News and Hall of Fame posts wait; deaths older than an hour are skipped.');
		}
	}

	/** 20 errors in 10 minutes (a bug, or a blocked server): pause for 60 minutes. */
	private function countError(): void
	{
		if ($this->dryRun) {
			return;
		}
		$now = time();
		$errors = array_values(array_filter((array)($this->store->json('errors') ?? []), static fn($t): bool => is_int($t) && $t > $now - self::ERROR_WINDOW));
		$errors[] = $now;
		if (count($errors) >= self::ERROR_LIMIT) {
			$this->store->setJson('errors', []);
			$this->pause(self::PAUSE, self::ERROR_LIMIT . ' errors from Discord in 10 minutes');
			return;
		}
		$this->store->setJson('errors', $errors);
	}

	private function disable(Webhook $hook, int $status, int $code, string $message): void
	{
		if (!$this->dryRun) {
			$this->store->setJson('disabled:' . $hook->name, ['hash' => $hook->hash, 'status' => $status, 'code' => $code, 'at' => time()]);
		}
		$channel = Config::WEBHOOKS[$hook->name] ?? $hook->name;
		$why = $status . ($code !== 0 ? ', code ' . $code : '') . ($message !== '' ? ', ' . $message : '');
		$this->log->line($hook->name . ": webhook switched off: Discord answered $why. Make a new webhook for $channel and put its address in discord.local.php.");
		if ($hook->name !== 'staff') {
			$this->health->note('disabled:' . $hook->name, "Bridge: the $channel webhook stopped working (Discord answered $why). Posts for $channel wait. Make a new webhook for $channel and put its address in discord.local.php.");
		}
	}
}
