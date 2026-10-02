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
}
