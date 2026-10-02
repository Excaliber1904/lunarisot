<?php
/**
 * One Discord webhook from the settings file. Any form Discord's app copies (discord.com, discordapp.com, ptb./canary.,
 * with or without /v10) becomes https://discord.com/api/v10/webhooks/{id}/{token}: an address without a version goes
 * to API v6, whose 429 `retry_after` is in milliseconds, not seconds. The token is never logged: the bridge names a
 * webhook (news, deaths, ...) and remembers it by a short hash.
 */
declare(strict_types=1);

namespace LunarisDiscord;

if (!defined('LUNARIS_DISCORD')) {
	http_response_code(404);
	exit(1);
}

final class Webhook
{
	private function __construct(
		public readonly string $name,
		private readonly string $url,
		public readonly string $id,
		private readonly string $token,
		public readonly string $hash,
	) {
	}

	/** The normalised address (it holds the token: only for the HTTP call, never for a log line). */
	public function address(): string
	{
		return $this->url;
	}

	/** The webhook, or why the address is refused (the address itself is never repeated: it holds the token). */
	public static function parse(string $name, string $address, bool $mock): self|string
	{
		$address = trim($address);
		if (preg_match('#^https://(?:(?:ptb|canary)\.)?discord(?:app)?\.com/api(?:/v\d{1,2})?/webhooks/(\d{15,25})/([A-Za-z0-9_-]{20,128})/?(?:\?\S*)?$#', $address, $m)) {
			return new self($name, 'https://discord.com/api/v10/webhooks/' . $m[1] . '/' . $m[2], $m[1], $m[2], self::hashOf($m[1], $m[2]));
		}
		// the local mock (deploy/tests/discord-mock): only when the settings say 'mock' => true
		if (preg_match('#^http://127\.0\.0\.1:(\d{2,5})/api(?:/v\d{1,2})?/webhooks/(\d{1,25})/([A-Za-z0-9_-]{1,128})/?(?:\?\S*)?$#', $address, $m)) {
			if (!$mock) {
				return "a local test address, allowed only with 'mock' => true";
			}
			return new self($name, 'http://127.0.0.1:' . $m[1] . '/api/v10/webhooks/' . $m[2] . '/' . $m[3], $m[2], $m[3], self::hashOf($m[2], $m[3]));
		}
		return 'not a Discord webhook address (https://discord.com/api/webhooks/<id>/<token>)';
	}

	private static function hashOf(string $id, string $token): string
	{
		return substr(hash('sha256', $id . '/' . $token), 0, 16);
	}

	/** Removes the token from a text (an error message that might repeat the address). */
	public function mask(string $text): string
	{
		return str_replace([$this->url, $this->token], ['<' . $this->name . ' webhook>', '***'], $text);
	}
}
