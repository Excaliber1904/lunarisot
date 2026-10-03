<?php
/**
 * LunarisOT GM tools: shared helpers for the admin pages. The game server creates and fills the tables
 * (server/data/libs/systems/anti_bot.lua); the pages only read them and record the GMs' reviews.
 */
namespace LunarisGm;

defined('MYAAC') or die('Direct access not allowed!');

final class Gm
{
	public static function db(): \PDO
	{
		global $db;
		return $db;
	}

	/** Tables the game server has not created yet (it creates them at its first start). */
	public static function missingTables(array $tables): array
	{
		$missing = [];
		foreach ($tables as $table) {
			$stmt = self::db()->prepare('SELECT COUNT(*) FROM `information_schema`.`tables` WHERE `table_schema` = DATABASE() AND `table_name` = ?');
			$stmt->execute([$table]);
			if ((int)$stmt->fetchColumn() === 0) {
				$missing[] = $table;
			}
		}
		return $missing;
	}

	/** Canary keeps an IPv4 address as a number in memory byte order (127.0.0.1 = 16777343). */
	public static function ip(int $ip): string
	{
		return $ip === 0 ? '-' : (string)inet_ntop(pack('V', $ip));
	}

	public static function ipNumber(string $text): ?int
	{
		$packed = @inet_pton(trim($text));
		if ($packed === false || strlen($packed) !== 4) {
			return null;
		}
		return unpack('V', $packed)[1];
	}

	/** Number settings from a Lua settings table in the server's datapack (e.g. AntiBot.settings), so the page shows the live values. */
	public static function luaSettings(string $relativePath): array
	{
		global $config;
		$file = rtrim((string)($config['server_path'] ?? ''), '/\\') . '/' . $relativePath;
		$lua = @file_get_contents($file);
		if ($lua === false || !preg_match('/settings\s*=\s*\{(.*?)\n\t\}/s', $lua, $m)) {
			return [];
		}
		preg_match_all('/^\s*(\w+)\s*=\s*(\d+(?:\.\d+)?)\s*,/m', $m[1], $pairs, PREG_SET_ORDER);
		$settings = [];
		foreach ($pairs as $pair) {
			$settings[$pair[1]] = $pair[2] + 0;
		}
		return $settings;
	}

	public static function when(int $time): string
	{
		return $time > 0 ? date('D j M, H:i', $time) : '-';
	}

	public static function hours(int $minutes): string
	{
		return sprintf('%d:%02d h', intdiv($minutes, 60), $minutes % 60);
	}

	public static function vocation(int $id): string
	{
		$names = function_exists('config') ? (config('vocations') ?? []) : [];
		return (string)($names[$id] ?? ('vocation ' . $id));
	}

	public static function e($text): string
	{
		return htmlspecialchars((string)$text, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8'); // invalid UTF-8 shows, not blanks
	}

	/**
	 * The GM audit log (website chat 2, Part 9; Phase 5 chat 1 finding (1); owner D-W22): every change a GM makes on these
	 * pages (a Hall of Fame void or restore, a flag review, a known-home mark added or removed, an economy alert
	 * reviewed) with the row before and after, who and when. The pages overwrite their rows (a restore wiped who voided
	 * and why), so this is the history. A website table of its own, made on first use; never cut down by the pages.
	 */
	private static function auditTable(): void
	{
		static $done = false;
		if (!$done) {
			self::db()->exec('CREATE TABLE IF NOT EXISTS `myaac_lunaris_gm_audit` (
				`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
				`created_at` INT UNSIGNED NOT NULL,
				`account_id` INT UNSIGNED NOT NULL,
				`page` VARCHAR(20) NOT NULL,
				`action` VARCHAR(30) NOT NULL,
				`subject` VARCHAR(190) NOT NULL,
				`before` TEXT NULL,
				`after` TEXT NULL,
				PRIMARY KEY (`id`),
				KEY `page_time` (`page`, `created_at`)
			) ENGINE=InnoDB DEFAULT CHARACTER SET=utf8mb4');
			$done = true;
		}
	}

	/** Records one change; $before and $after are the changed columns (null = there was no row / there is none now). */
	public static function audit(int $accountId, string $page, string $action, string $subject, ?array $before, ?array $after): void
	{
		self::auditTable();
		$json = static fn(?array $row): ?string => $row === null ? null : json_encode($row, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE);
		self::db()->prepare('INSERT INTO `myaac_lunaris_gm_audit` (`created_at`, `account_id`, `page`, `action`, `subject`, `before`, `after`) VALUES (?, ?, ?, ?, ?, ?, ?)')
			->execute([time(), $accountId, $page, $action, mb_substr($subject, 0, 190), $json($before), $json($after)]);
	}

	/** "Recent Changes" for one page: the last $limit changes, newest first, with the values before and after. */
	public static function auditBox(string $page, int $limit = 20): string
	{
		self::auditTable();
		$stmt = self::db()->prepare('SELECT a.*, (SELECT p.`name` FROM `players` p WHERE p.`account_id` = a.`account_id` ORDER BY p.`level` DESC LIMIT 1) AS `gm`
			FROM `myaac_lunaris_gm_audit` a WHERE a.`page` = ? ORDER BY a.`id` DESC LIMIT ' . max(1, min(200, $limit)));
		$stmt->execute([$page]);
		$rows = $stmt->fetchAll(\PDO::FETCH_ASSOC);
		$show = static function (?string $json): string {
			if ($json === null) {
				return '<span class="text-muted">none</span>';
			}
			$parts = [];
			foreach ((array)json_decode($json, true) as $key => $value) {
				$value = is_scalar($value) || $value === null ? (string)$value : json_encode($value);
				if (str_ends_with((string)$key, '_at') && ctype_digit($value) && (int)$value > 0) {
					$value = self::when((int)$value);
				}
				$parts[] = '<b>' . self::e($key) . ':</b> ' . self::e($value === '' ? '-' : $value);
			}
			return implode('<br>', $parts);
		};
		$body = '';
		foreach ($rows as $r) {
			$body .= '<tr><td class="text-nowrap">' . self::e(self::when((int)$r['created_at'])) . '</td><td>' . self::e(($r['gm'] ?? '') !== '' ? $r['gm'] : 'account ' . $r['account_id'])
				. '</td><td>' . self::e($r['action']) . '</td><td>' . self::e($r['subject']) . '</td><td class="small">' . $show($r['before']) . '</td><td class="small">' . $show($r['after']) . '</td></tr>';
		}
		return '<div class="card"><div class="card-header"><h5 class="m-0">Recent Changes on This Page</h5></div><div class="card-body">'
			. '<p class="text-muted small">Every change a GM makes here, newest first (the last ' . (int)$limit . '), with the values before and after. The whole history stays in the table myaac_lunaris_gm_audit.</p>'
			. ($rows ? '<div class="table-responsive"><table class="table table-sm table-striped"><thead><tr><th>When</th><th>GM</th><th>What</th><th>Of</th><th>Before</th><th>After</th></tr></thead><tbody>' . $body . '</tbody></table></div>'
				: '<p class="mb-0">No changes yet.</p>')
			. '</div></div>';
	}
}
