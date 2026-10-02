<?php
/**
 * One run of the bridge: settings, database, the lock, then the feeds (status, news, Hall of Fame, deaths, staff).
 * A feed that fails is logged and the others still run.
 */
declare(strict_types=1);

namespace LunarisDiscord;

if (!defined('LUNARIS_DISCORD')) {
	http_response_code(404);
	exit(1);
}

final class Bridge
{
	public const USAGE = <<<'TXT'
		LunarisOT Discord bridge (website/plugins/lunaris-discord, deploy/DISCORD.md)
		  php bridge.php --once                    one pass (what cron runs every minute)
		  php bridge.php --once --dry-run          print what would be sent; nothing is sent or written
		  php bridge.php --once --backfill-news N  also post the newest N visible news (once, after the first run)
		  php bridge.php --config <file>           the settings file (template deploy/discord.example.php); default
		                                           /opt/tibiaot/discord.local.php on the VPS, <repo>/discord.local.php here
		  php bridge.php --db <database>           another database (tests)
		  Without --once it keeps running: one pass a minute.

		TXT;

	public static function main(array $argv): int
	{
		$opts = self::options($argv);
		if (is_string($opts)) {
			fwrite(STDERR, $opts . PHP_EOL . PHP_EOL . self::USAGE);
			return 2;
		}
		if ($opts['help']) {
			echo self::USAGE;
			return 0;
		}
		$web = dirname(__DIR__, 3);
		$file = $opts['config'] ?? (is_dir('/opt/tibiaot') ? '/opt/tibiaot/discord.local.php' : dirname($web) . '/discord.local.php');
		$log = new Log();
		while (true) {
			$started = time();
			$code = self::once($file, $web, $opts, $log);
			if ($opts['once']) {
				return $code;
			}
			sleep(max(1, 60 - (time() - $started)));
		}
	}

	/** @return array{config: ?string, db: ?string, dry-run: bool, once: bool, backfill-news: int, help: bool}|string */
	private static function options(array $argv): array|string
	{
		$opts = ['config' => null, 'db' => null, 'dry-run' => false, 'once' => false, 'backfill-news' => 0, 'help' => false];
		$args = array_slice($argv, 1);
		while ($args) {
			$arg = (string)array_shift($args);
			$value = null;
			if (str_contains($arg, '=')) {
				[$arg, $value] = explode('=', $arg, 2);
			}
			switch ($arg) {
				case '--once':
				case '--dry-run':
				case '--help':
					$opts[substr($arg, 2)] = true;
					break;
				case '--config':
				case '--db':
				case '--backfill-news':
					$value ??= array_shift($args);
					if ($value === null || $value === '') {
						return "$arg needs a value";
					}
					$opts[substr($arg, 2)] = $value;
					break;
				default:
					return "unknown option: $arg";
			}
		}
		if ($opts['db'] !== null && !preg_match('/^[A-Za-z0-9_]{1,64}$/', $opts['db'])) {
			return '--db takes a database name (letters, digits, _)';
		}
		if (!preg_match('/^\d{1,2}$/', (string)$opts['backfill-news']) || (int)$opts['backfill-news'] > 20) {
			return '--backfill-news takes a number from 1 to 20';
		}
		$opts['backfill-news'] = (int)$opts['backfill-news'];
		return $opts;
	}

	/** The website's own settings (database, site address): website/config.local.php. */
	private static function website(string $web): array
	{
		$file = $web . '/config.local.php';
		if (!is_file($file)) {
			return [];
		}
		$config = [];
		require $file;
		return is_array($config) ? $config : [];
	}

	private static function once(string $file, string $web, array $opts, Log $log): int
	{
		if (!is_file($file)) {
			$log->line("settings: no file $file (copy deploy/discord.example.php there)");
			return 1;
		}
		$website = self::website($web);
		try {
			$config = Config::load($file, $website);
		} catch (\Throwable $e) {
			$log->line('settings: ' . $e->getMessage());
			return 1;
		}
		$dry = $opts['dry-run'];
		if (!$config->enabled && !$dry) {
			return 0; // switched off: a quiet minute
		}
		$db = [
			'host' => $config->database['host'] ?? (string)($website['database_host'] ?? '127.0.0.1'),
			'port' => $config->database['port'] ?? (string)($website['database_port'] ?? '3306'),
			'name' => $opts['db'] ?? $config->database['name'] ?? (string)($website['database_name'] ?? ''),
			'user' => $config->database['user'] ?? (string)($website['database_user'] ?? ''),
			'password' => $config->database['password'] ?? (string)($website['database_password'] ?? ''),
		];
		try {
			$store = Store::connect($db, $dry);
		} catch (\Throwable $e) {
			$log->line('database: ' . $e->getMessage());
			return 1;
		}
		if (!$store->lock()) {
			$log->line('busy: another run of the bridge holds the lock; this one stops');
			return 0;
		}
		try {
			$store->ensureTables();
			self::timezone($config, $store);
			$health = new Health($store, $log);
			$userAgent = 'DiscordBot (' . ($config->siteUrl !== '' ? $config->siteUrl : 'https://lunarisot.invalid') . ', 1.0)';
			$discord = new Discord($config, $store, $log, $health, $dry, $userAgent);
			$feeds = new Feeds($config, $store, $discord, $health, $log, $opts['backfill-news']);
			foreach ($config->problems as $problem) {
				$feeds->notice('settings:' . substr(md5($problem), 0, 12), 'settings: ' . $problem);
			}
			if ($dry && !$config->enabled) {
				$log->line("dry run: 'enabled' is false in the settings; this shows what would be sent once it is true");
			}
			if ($discord->stopped()) {
				$feeds->notice('pause:' . $store->int('pause_until'), 'pause: ' . $discord->stopReason(), 86400);
				return 0;
			}
			foreach (['status', 'news', 'hallOfFame', 'deaths', 'staff'] as $feed) {
				try {
					$feeds->$feed();
				} catch (\Throwable $e) {
					$log->line("$feed: error: " . $e->getMessage() . ' (' . basename($e->getFile()) . ':' . $e->getLine() . ')');
				}
			}
			return 0;
		} catch (\Throwable $e) {
			$log->line('error: ' . $e->getMessage() . ' (' . basename($e->getFile()) . ':' . $e->getLine() . ')');
			return 1;
		} finally {
			$store->unlock();
		}
	}

	/** The website's time zone (MyAAC's setting), so "Mon 5 Oct" and the quiet hours follow the server's clock. */
	private static function timezone(Config $config, Store $store): void
	{
		$zone = $config->timezone;
		if ($zone === '' && $store->hasTable('myaac_settings')) {
			$zone = (string)($store->value("SELECT `value` FROM `myaac_settings` WHERE `name` = 'core' AND `key` = 'date_timezone' LIMIT 1") ?: '');
		}
		if ($zone !== '' && in_array($zone, \DateTimeZone::listIdentifiers(), true)) {
			date_default_timezone_set($zone);
		}
	}
}
