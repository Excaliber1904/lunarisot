<?php
/**
 * The bridge's settings: the owner's discord.local.php (template deploy/discord.example.php) on top of safe defaults.
 * A wrong value never stops the other feeds: it is reported (problems) and that part stays off.
 */
declare(strict_types=1);

namespace LunarisDiscord;

if (!defined('LUNARIS_DISCORD')) {
	http_response_code(404);
	exit(1);
}

final class Config
{
	/** Webhook name => the channel it posts to (deploy/DISCORD.md). */
	public const WEBHOOKS = ['news' => '#announcements', 'deaths' => '#deaths', 'halloffame' => '#hall-of-fame', 'status' => '#server-status', 'staff' => '#staff-reports'];
	/** Messages per run (one run a minute); Discord's hidden limit is about 30 a minute per channel. */
	public const CAPS = ['news' => 2, 'deaths' => 3, 'halloffame' => 5, 'status' => 1, 'staff' => 3];
	private const CAP_MAX = ['news' => 5, 'deaths' => 5, 'halloffame' => 10, 'status' => 1, 'staff' => 5];

	public bool $enabled = false;
	public bool $mock = false;
	/** @var array<string, Webhook> */
	public array $webhooks = [];
	/** @var list<string> */
	public array $problems = [];
	public int $deathMinLevel = 150;
	public string $siteUrl = '';
	/** Links in messages: off when the site address is a bare IP (no IPs on Discord) or missing. */
	public bool $links = false;
	/** @var array<string, int> */
	public array $caps = self::CAPS;
	public int $statusEveryMinutes = 5;
	/** @var array{0: int, 1: int}|null minutes after midnight [from, to): posts in this window are silent */
	public ?array $quietHours = null;
	public string $username = 'LunarisOT';
	public string $avatarUrl = '';
	public int $launchAt = 0;
	public string $timezone = '';
	/** @var array<string, string> */
	public array $database = [];
	public int $timeBudget = 40;

	/** @param array<string, mixed> $website the website's config.local.php values */
	public static function load(string $file, array $website): self
	{
		$raw = (static function (string $file) {
			return require $file;
		})($file);
		if (!is_array($raw)) {
			throw new \RuntimeException('the settings file must return an array (see deploy/discord.example.php)');
		}
		$c = new self();
		$c->enabled = ($raw['enabled'] ?? false) === true;
		$c->mock = ($raw['mock'] ?? false) === true;

		$hooks = is_array($raw['webhooks'] ?? null) ? $raw['webhooks'] : [];
		foreach ($hooks as $name => $address) {
			if (!isset(self::WEBHOOKS[$name])) {
				$c->problems[] = "webhooks: '$name' is not one of " . implode(', ', array_keys(self::WEBHOOKS));
				continue;
			}
			if (!is_string($address) || trim($address) === '') {
				continue; // not set up yet: that feed stays off
			}
			$hook = Webhook::parse((string)$name, $address, $c->mock);
			if (is_string($hook)) {
				$c->problems[] = "webhooks.$name: $hook";
				continue;
			}
			foreach ($c->webhooks as $other) {
				if ($other->hash === $hook->hash) {
					$c->problems[] = "webhooks.$name is the same webhook as webhooks.{$other->name}: give each channel its own";
					continue 2;
				}
			}
			$c->webhooks[$name] = $hook;
		}

		$c->deathMinLevel = max(1, (int)($raw['death_min_level'] ?? 150));

		$site = trim((string)($raw['site_url'] ?? ''));
		if ($site === '') {
			$site = trim((string)($website['site_url'] ?? ''));
		}
		$c->siteUrl = rtrim($site, '/');
		$host = (string)parse_url($c->siteUrl, PHP_URL_HOST);
		$scheme = (string)parse_url($c->siteUrl, PHP_URL_SCHEME);
		$c->links = $host !== '' && in_array($scheme, ['http', 'https'], true) && filter_var(trim($host, '[]'), FILTER_VALIDATE_IP) === false;
		if ($c->siteUrl !== '' && !$c->links) {
			$c->problems[] = 'site_url: no domain name (an IP address is never posted), so messages carry no links';
		}
		Text::$siteHost = $c->links ? $host : '';

		$caps = is_array($raw['caps'] ?? null) ? $raw['caps'] : [];
		foreach (self::CAPS as $name => $default) {
			$c->caps[$name] = max(0, min(self::CAP_MAX[$name], (int)($caps[$name] ?? $default)));
		}
		$c->statusEveryMinutes = max(5, (int)($raw['status_every_minutes'] ?? 5));

		$quiet = $raw['quiet_hours'] ?? null;
		if (is_array($quiet) && count($quiet) === 2) {
			$from = self::minutes((string)array_values($quiet)[0]);
			$to = self::minutes((string)array_values($quiet)[1]);
			if ($from === null || $to === null || $from === $to) {
				$c->problems[] = "quiet_hours: use null (none) or ['22:00', '08:00']";
			} else {
				$c->quietHours = [$from, $to];
			}
		} elseif ($quiet !== null && $quiet !== 'none' && $quiet !== false) {
			$c->problems[] = "quiet_hours: use null (none) or ['22:00', '08:00']";
		}

		$username = trim((string)($raw['username'] ?? 'LunarisOT'));
		if ($username === '' || mb_strlen($username) > 80 || preg_match('/discord|clyde/i', $username)) {
			$c->problems[] = "username: 1-80 characters without 'discord' or 'clyde' (Discord refuses those); using LunarisOT";
		} else {
			$c->username = $username;
		}
		$avatar = trim((string)($raw['avatar_url'] ?? ''));
		if ($avatar !== '' && !preg_match('#^https://[^\s/]+/\S+$#', $avatar)) {
			$c->problems[] = 'avatar_url: an https:// picture address on our own site, or empty';
		} else {
			$c->avatarUrl = $avatar;
		}
		$c->launchAt = max(0, (int)($raw['launch_at'] ?? 0));
		$c->timezone = trim((string)($raw['timezone'] ?? ''));
		if ($c->timezone !== '' && !in_array($c->timezone, \DateTimeZone::listIdentifiers(), true)) {
			$c->problems[] = "timezone: '{$c->timezone}' is not a time zone name";
			$c->timezone = '';
		}
		foreach (['host', 'port', 'name', 'user', 'password'] as $key) {
			if (isset($raw['database'][$key]) && (string)$raw['database'][$key] !== '') {
				$c->database[$key] = (string)$raw['database'][$key];
			}
		}
		$c->timeBudget = max(10, min(50, (int)($raw['time_budget'] ?? 40)));
		return $c;
	}

	private static function minutes(string $time): ?int
	{
		if (!preg_match('/^([01]?\d|2[0-3]):([0-5]\d)$/', trim($time), $m)) {
			return null;
		}
		return (int)$m[1] * 60 + (int)$m[2];
	}

	/** Is $time inside the quiet hours (posts are silent then)? */
	public function quiet(int $time): bool
	{
		if ($this->quietHours === null) {
			return false;
		}
		[$from, $to] = $this->quietHours;
		$now = (int)date('G', $time) * 60 + (int)date('i', $time);
		return $from < $to ? ($now >= $from && $now < $to) : ($now >= $from || $now < $to);
	}

	/** A link to a page of our website, or null when messages carry no links. */
	public function link(string $path): ?string
	{
		return $this->links ? $this->siteUrl . '/' . ltrim($path, '/') : null;
	}
}
