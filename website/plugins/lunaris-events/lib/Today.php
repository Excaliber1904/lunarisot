<?php
/**
 * What is on today in the game: the boosted creature and boss (Canary's boosted_creature / boosted_boss rows, picked
 * like real Tibia by server/data/libs/systems/daily_boosts.lua), the players online (as the client's login screen
 * counts them: staff not counted) and the weekly raid timetable (lunaris_raid_schedule, written by the game at start).
 */

namespace LunarisEvents;

final class Today
{
	/** @return array{name: string, image: ?string, link: ?string}|null */
	private static function boosted(string $table): ?array
	{
		global $db;
		try {
			$row = $db->query("SELECT * FROM `$table` LIMIT 1")->fetch(\PDO::FETCH_ASSOC);
		} catch (\Throwable) {
			return null;
		}
		if (!$row || trim((string)($row['boostname'] ?? '')) === '') {
			return null;
		}
		$name = (string)$row['boostname'];
		return ['name' => $name, 'image' => self::image($name, $row), 'link' => function_exists('getMonsterLink') ? getMonsterLink($name, false) : null];
	}

	/** The creature's picture, the same as its creature page (tibiaot_creature_image in system/functions_custom.php): always one. */
	private static function image(string $name, array $row): ?string
	{
		return \tibiaot_creature_image($name, $row);
	}

	public static function creature(): ?array
	{
		return self::boosted('boosted_creature');
	}

	public static function boss(): ?array
	{
		return self::boosted('boosted_boss');
	}

	public static function playersOnline(): int
	{
		global $db;
		try {
			return (int)$db->query('SELECT COUNT(*) FROM `players_online` o INNER JOIN `players` p ON p.`id` = o.`player_id` WHERE p.`group_id` <= 3')->fetchColumn();
		} catch (\Throwable) {
			return 0;
		}
	}

	/** @return array<int, array{day: string, time: string, title: string, place: string}> */
	public static function raids(): array
	{
		global $db;
		try {
			return $db->query('SELECT `day`, `time`, `title`, `place` FROM `lunaris_raid_schedule` ORDER BY `position`')->fetchAll(\PDO::FETCH_ASSOC);
		} catch (\Throwable) {
			return [];
		}
	}
}
