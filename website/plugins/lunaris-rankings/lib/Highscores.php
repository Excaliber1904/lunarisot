<?php
/**
 * The website's highscores (Phase 3 #11). Every list is a snapshot in `lunaris_highscores`, rebuilt at most every TTL
 * seconds by the first visitor after that (under a lock; every other view is an indexed read), so no heavy query runs
 * per page view.
 *
 * Every character has its own place (owner, 2026-09-30): the most points first, and with the same points the character
 * created first (the lower id). The nine lists the client's Cyclopedia also shows (experience, magic level and the seven
 * skills) list the characters the game lists (Game::generateHighscoreQuery in Canary: everyone below group 4, the
 * gamemaster group, even with the starting value; the staff account's Samples are gamemasters too), with the same
 * points; the client (C++) gives equal points one shared place (1, 2, 2, 3), which `rank_all`/`rank_voc` keep for the
 * comparison test. The other lists exist only here and list characters with points. The values are the game's saved
 * data: characters online count from their last save (every hour, and at every level).
 */

namespace LunarisRankings;

final class Highscores
{
	public const TTL = 600;
	public const PER_PAGE = 50;
	public const MAX_RANKS = 1000;
	public const STAFF_GROUP = 4; // Canary: GROUP_TYPE_GAMEMASTER
	public const BESTIARY_STORAGE = 61305000;
	public const GRIZZLY_STORAGE = 2500; // POINTSSTORAGE, lib/quests/killing_in_the_name_of.lua

	/** key => [title, group, client category (Cyclopedia) or null, what the number is, what the value column says] */
	public const LISTS = [
		'experience' => ['Experience Points', 'Character', 0, 'All the experience a character has. Its level is shown beside it.', 'Points'],
		'magic' => ['Magic Level', 'Character', 8, "The character's magic level.", 'Magic Level'],
		'fist' => ['Fist Fighting', 'Character', 1, "The character's fist fighting skill.", 'Skill'],
		'club' => ['Club Fighting', 'Character', 2, "The character's club fighting skill.", 'Skill'],
		'sword' => ['Sword Fighting', 'Character', 3, "The character's sword fighting skill.", 'Skill'],
		'axe' => ['Axe Fighting', 'Character', 4, "The character's axe fighting skill.", 'Skill'],
		'distance' => ['Distance Fighting', 'Character', 5, "The character's distance fighting skill.", 'Skill'],
		'shielding' => ['Shielding', 'Character', 6, "The character's shielding skill.", 'Skill'],
		'fishing' => ['Fishing', 'Character', 7, "The character's fishing skill.", 'Skill'],
		'achievements' => ['Achievement Points', 'Collections', null, 'Points from the achievements a character has unlocked.', 'Points'],
		'bestiary' => ['Bestiary Completed', 'Collections', null, 'How many creatures a character has fully completed in the Bestiary.', 'Entries'],
		'charms' => ['Charm Points', 'Collections', null, 'All charm points a character has earned in the Bestiary, including the ones spent on charms.', 'Points'],
		'bosses' => ['Boss Points', 'Collections', null, 'Boss points from the Bosstiary, earned by killing bosses.', 'Points'],
		'grizzly' => ['Paw and Fur Points', 'Tasks', null, "Points from Grizzly Adams' hunting tasks (the Paw and Fur society).", 'Points'],
		'hunting' => ['Hunting Task Points', 'Tasks', null, 'All hunting task points a character has earned: the ones it has now plus the ones spent at Walter Jaeger.', 'Points'],
		'moonmarks' => ['Moon Marks', 'Tasks', null, "All Moon Marks a character has earned from Orion's Moon Hunts, including the ones spent in his shop. They give the hunter rank.", 'Marks'],
		'today' => ['Experience Today', 'Activity', null, 'Experience gained today. The day starts at the server save (06:00).', 'Experience'],
		'week' => ['Experience This Week', 'Activity', null, 'Experience gained in the last 7 days, today included.', 'Experience'],
		'loyalty' => ['Loyalty Points', 'Account', null, 'Loyalty points: 1 for every 30 days since the account was created, plus 1 for every 30 days of VIP bought. All characters on one account have the same number.', 'Points'],
	];

	/** URL name => [label, base vocation id or null for all] */
	public const VOCATIONS = [
		'all' => ['(all)', null],
		'none' => ['None', 0],
		'knights' => ['Knights', 4],
		'paladins' => ['Paladins', 3],
		'sorcerers' => ['Sorcerers', 1],
		'druids' => ['Druids', 2],
		'monks' => ['Monks', 9],
	];

	/** MyAAC's old list names (links from elsewhere keep working). */
	private const OLD_LISTS = ['level' => 'experience', 'shield' => 'shielding', 'maglevel' => 'magic', 'frags' => 'experience', 'balance' => 'experience'];

	public static function listKey(?string $name): string
	{
		$name = strtolower(trim((string)$name));
		$name = self::OLD_LISTS[$name] ?? $name;
		return isset(self::LISTS[$name]) ? $name : 'experience';
	}

	public static function vocationKey(?string $name): string
	{
		$name = strtolower(trim((string)$name));
		foreach (self::VOCATIONS as $key => [$label]) {
			if ($name === $key || $name . 's' === $key || $name === strtolower($label)) {
				return $key;
			}
		}
		return 'all';
	}

	public static function baseVocation(int $vocation): int
	{
		return [5 => 1, 6 => 2, 7 => 3, 8 => 4, 10 => 9][$vocation] ?? $vocation;
	}

	/** The server day (from the 06:00 save) as Y-m-d. */
	public static function serverDay(int $now): string
	{
		return \tibiaot_server_day($now); // LunarisOT (cloud T4-04): by the clock, as the game counts it (DST)
	}

	private static function db(): \PDO
	{
		global $db;
		return $db;
	}

	public static function ensureTables(): void
	{
		$pdo = self::db();
		$pdo->exec("CREATE TABLE IF NOT EXISTS `lunaris_highscores` (
			`list` VARCHAR(16) NOT NULL,
			`player_id` INT NOT NULL,
			`name` VARCHAR(255) NOT NULL,
			`level` INT UNSIGNED NOT NULL,
			`vocation` SMALLINT UNSIGNED NOT NULL,
			`vocation_base` TINYINT UNSIGNED NOT NULL,
			`value` BIGINT NOT NULL,
			`position` INT UNSIGNED NOT NULL,
			`rank_all` INT UNSIGNED NOT NULL,
			`position_voc` INT UNSIGNED NOT NULL,
			`rank_voc` INT UNSIGNED NOT NULL,
			PRIMARY KEY (`list`, `player_id`),
			KEY `list_position` (`list`, `position`),
			KEY `list_vocation` (`list`, `vocation_base`, `position_voc`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4");
		$pdo->exec("CREATE TABLE IF NOT EXISTS `lunaris_highscores_meta` (
			`list` VARCHAR(16) NOT NULL,
			`built_at` INT UNSIGNED NOT NULL,
			`total` INT UNSIGNED NOT NULL,
			`ms` INT UNSIGNED NOT NULL,
			PRIMARY KEY (`list`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4");
	}

	/**
	 * The list's rows from the game's data: [player id, name, level, vocation, value, tie-break].
	 * @return list<array{0: int, 1: string, 2: int, 3: int, 4: int, 5: int}>
	 */
	public static function source(string $list, int $now): array
	{
		$pdo = self::db();
		$staff = self::STAFF_GROUP;
		// LunarisOT (the website stability 2 chat, 2026-10-21; cloud T4's question 4): staff characters and every character on
		// a staff account (type 4+), as tibiaot_public_player_sql() says the highscores do and the page's "Not Listed: Staff
		// characters" tells players; the lists left out staff groups only
		$public = "p.`group_id` < $staff AND p.`account_id` IN (SELECT `id` FROM `accounts` WHERE `type` < $staff)";
		$base = "FROM `players` p WHERE $public";
		$skills = ['fist' => 'skill_fist', 'club' => 'skill_club', 'sword' => 'skill_sword', 'axe' => 'skill_axe', 'distance' => 'skill_dist', 'shielding' => 'skill_shielding', 'fishing' => 'skill_fishing'];
		if ($list === 'experience') {
			$sql = "SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, p.`experience` AS `v`, 0 AS `t` $base";
		} elseif ($list === 'magic') {
			$sql = "SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, p.`maglevel` AS `v`, p.`manaspent` AS `t` $base";
		} elseif (isset($skills[$list])) {
			$column = $skills[$list];
			$sql = "SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, p.`$column` AS `v`, p.`{$column}_tries` AS `t` $base";
		} elseif ($list === 'moonmarks') {
			// Moon Hunts (the game's data/libs/systems/moon_hunts.lua): Marks earned for life
			$sql = "SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, h.`earned` AS `v`, 0 AS `t` FROM `players` p JOIN `lunaris_hunts_players` h ON h.`player_id` = p.`id` WHERE $public AND h.`earned` > 0";
		} elseif ($list === 'bosses') {
			$sql = "SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, p.`boss_points` AS `v`, 0 AS `t` $base AND p.`boss_points` > 0";
		} elseif ($list === 'charms') {
			$sql = "SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, c.`max_charm_points` AS `v`, 0 AS `t` FROM `players` p JOIN `player_charms` c ON c.`player_id` = p.`id` WHERE $public AND c.`max_charm_points` > 0";
		} elseif ($list === 'grizzly') {
			$sql = "SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, s.`value` AS `v`, 0 AS `t` FROM `players` p JOIN `player_storage` s ON s.`player_id` = p.`id` AND s.`key` = " . self::GRIZZLY_STORAGE . " WHERE $public AND s.`value` > 0";
		} elseif ($list === 'bestiary') {
			// the storage range is read per character through the primary key (player_id, key)
			$sql = "SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, COUNT(*) AS `v`, 0 AS `t` FROM `players` p
				JOIN `player_storage` s ON s.`player_id` = p.`id` AND s.`key` BETWEEN " . (self::BESTIARY_STORAGE + 1) . " AND " . (self::BESTIARY_STORAGE + 65535) . "
				JOIN `lunaris_monster_races` r ON r.`race_id` = s.`key` - " . self::BESTIARY_STORAGE . " AND r.`boss_class` = '' AND r.`bestiary_class` <> '' AND r.`to_kill` > 0 AND s.`value` >= r.`to_kill`
				WHERE $public GROUP BY p.`id`, p.`name`, p.`level`, p.`vocation`";
		} elseif ($list === 'today' || $list === 'week') {
			$today = self::serverDay($now);
			$from = $list === 'today' ? $today : date('Y-m-d', strtotime($today . ' 12:00') - 6 * 86400);
			$sql = "SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, SUM(a.`experience`) AS `v`, 0 AS `t` FROM `players` p JOIN `lunaris_activity` a ON a.`player_id` = p.`id` AND a.`day` BETWEEN '$from' AND '$today' WHERE $public GROUP BY p.`id`, p.`name`, p.`level`, p.`vocation` HAVING `v` > 0";
		} elseif ($list === 'loyalty') {
			// LunarisOT's loyalty (D78) as the game counts it (server/data/libs/systems/loyalty.lua, Loyalty.compute): 1
			// point for every 30 whole days since the account was created, plus 1 for every 30 days of VIP bought
			// (accounts.vip_days_bought, which the game adds at its start); accounts without a point are not listed
			$sql = "SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, FLOOR(FLOOR(($now - a.`creation`) / 86400) / 30) + FLOOR(a.`vip_days_bought` / 30) AS `v`, 0 AS `t` FROM `players` p JOIN `accounts` a ON a.`id` = p.`account_id` WHERE $public AND a.`creation` > 0 AND a.`creation` <= $now HAVING `v` > 0";
		} elseif ($list === 'achievements' || $list === 'hunting') {
			$key = $list === 'achievements' ? 'achievements.points' : 'walter-jaeger.htp-spent';
			$sql = "SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, " . ($list === 'hunting' ? 'p.`task_points`' : '0') . " AS `v`, k.`value` AS `kv`, 0 AS `t` FROM `players` p LEFT JOIN `kv_store` k ON k.`key_name` = CONCAT('player.', p.`id`, '.$key') WHERE $public";
		} else {
			return [];
		}
		$rows = [];
		try {
			$result = $pdo->query($sql)->fetchAll(\PDO::FETCH_ASSOC);
		} catch (\PDOException $e) {
			// a table or column the game creates at its next start (lunaris_monster_races, lunaris_activity,
			// accounts.vip_days_bought): no list yet. LunarisOT (cloud T4-05): only that (MariaDB 1146, 1054); any other
			// failure (a lost connection, a statement killed) read as an empty list and wiped the snapshot for 10 minutes
			if (in_array((int)($e->errorInfo[1] ?? 0), [1146, 1054], true)) {
				return [];
			}
			throw $e;
		}
		foreach ($result as $r) {
			$value = (int)$r['v'];
			if (array_key_exists('kv', $r)) {
				$value += Kv::number($r['kv']);
				if ($value <= 0) {
					continue;
				}
			}
			$rows[] = [(int)$r['id'], (string)$r['name'], (int)$r['level'], (int)$r['vocation'], $value, (int)$r['t']];
		}
		return $rows;
	}

	/** Ranks and stores a list; returns how long it took in ms. */
	public static function rebuild(string $list, int $now): int
	{
		$started = microtime(true);
		self::ensureTables();
		$rows = self::source($list, $now);
		// every character its own place (owner): the most points first; the same points: the character created first (the lower id)
		usort($rows, static fn($a, $b) => [$b[4], $a[0]] <=> [$a[4], $b[0]]);
		// rank_all / rank_voc keep the client's shared rank (equal points share it: 1, 2, 2, 3), to compare with the client
		$rank = $position = 0;
		$last = null;
		$voc = []; // base vocation => [position, rank, last value]
		$values = [];
		foreach ($rows as $r) {
			$position++;
			if ($last !== $r[4]) {
				$rank++;
				$last = $r[4];
			}
			$base = self::baseVocation($r[3]);
			$v = $voc[$base] ?? [0, 0, null];
			$v[0]++;
			if ($v[2] !== $r[4]) {
				$v[1]++;
				$v[2] = $r[4];
			}
			$voc[$base] = $v;
			$values[] = [$r[0], $r[1], $r[2], $r[3], $base, $r[4], $position, $rank, $v[0], $v[1]];
		}
		$pdo = self::db();
		$pdo->beginTransaction();
		try {
			$pdo->prepare('DELETE FROM `lunaris_highscores` WHERE `list` = ?')->execute([$list]);
			foreach (array_chunk($values, 400) as $chunk) {
				$place = implode(', ', array_fill(0, count($chunk), '(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'));
				$args = [];
				foreach ($chunk as $v) {
					array_push($args, $list, ...$v);
				}
				$pdo->prepare("INSERT INTO `lunaris_highscores` (`list`, `player_id`, `name`, `level`, `vocation`, `vocation_base`, `value`, `position`, `rank_all`, `position_voc`, `rank_voc`) VALUES $place")->execute($args);
			}
			$ms = (int)round((microtime(true) - $started) * 1000);
			$pdo->prepare('REPLACE INTO `lunaris_highscores_meta` (`list`, `built_at`, `total`, `ms`) VALUES (?, ?, ?, ?)')->execute([$list, $now, count($values), $ms]);
			$pdo->commit();
		} catch (\Throwable $e) {
			$pdo->rollBack();
			throw $e;
		}
		return $ms;
	}

	/** The list's snapshot info, rebuilt first when older than TTL (one visitor at a time; the others read the old one). */
	public static function meta(string $list, int $now): array
	{
		$pdo = self::db();
		$meta = null;
		try {
			$stmt = $pdo->prepare('SELECT * FROM `lunaris_highscores_meta` WHERE `list` = ?');
			$stmt->execute([$list]);
			$meta = $stmt->fetch(\PDO::FETCH_ASSOC) ?: null;
		} catch (\Throwable) {
			self::ensureTables();
		}
		if ($meta === null || (int)$meta['built_at'] <= $now - self::TTL) {
			$lock = 'lunaris_hs_' . $list;
			if ((int)$pdo->query('SELECT GET_LOCK(' . $pdo->quote($lock) . ', ' . ($meta === null ? 10 : 0) . ')')->fetchColumn() === 1) {
				try {
					$stmt = $pdo->prepare('SELECT `built_at` FROM `lunaris_highscores_meta` WHERE `list` = ?');
					$stmt->execute([$list]);
					$built = (int)$stmt->fetchColumn();
					if ($built <= $now - self::TTL) {
						try {
							self::rebuild($list, $now);
						} catch (\Throwable $e) {
							// LunarisOT (cloud T4-05): the snapshot shown stays and the next try waits a TTL. The right
							// column's box asks for this list on every page, so a rebuild that threw (a deadlock, a lost
							// connection) was a blank page on the whole site, tried again by every request.
							error_log('LunarisOT highscores: the ' . $list . ' list could not be rebuilt, the last one stays (' . $e->getMessage() . ')');
							try {
								$stmt = $pdo->prepare('UPDATE `lunaris_highscores_meta` SET `built_at` = ? WHERE `list` = ?');
								$stmt->execute([$now, $list]);
								if ($stmt->rowCount() === 0) {
									$pdo->prepare('REPLACE INTO `lunaris_highscores_meta` (`list`, `built_at`, `total`, `ms`) VALUES (?, ?, 0, 0)')->execute([$list, $now]);
								}
							} catch (\Throwable) {
								// the database is not answering at all: the next request tries again
							}
						}
					}
				} finally {
					$pdo->query('SELECT RELEASE_LOCK(' . $pdo->quote($lock) . ')');
				}
			}
			$stmt = $pdo->prepare('SELECT * FROM `lunaris_highscores_meta` WHERE `list` = ?');
			$stmt->execute([$list]);
			$meta = $stmt->fetch(\PDO::FETCH_ASSOC) ?: ['list' => $list, 'built_at' => $now, 'total' => 0, 'ms' => 0];
		}
		return $meta;
	}

	/** Rows of one page, with the characters' current outfits and online state. */
	public static function page(string $list, ?int $base, int $page): array
	{
		$pdo = self::db();
		$from = ($page - 1) * self::PER_PAGE;
		if ($from >= self::MAX_RANKS) {
			return [];
		}
		$limit = min(self::PER_PAGE, self::MAX_RANKS - $from);
		$column = $base === null ? 'position' : 'position_voc';
		$sql = "SELECT h.*, p.`looktype`, p.`lookhead`, p.`lookbody`, p.`looklegs`, p.`lookfeet`, p.`lookaddons` FROM `lunaris_highscores` h LEFT JOIN `players` p ON p.`id` = h.`player_id`
			WHERE h.`list` = ?" . ($base === null ? '' : ' AND h.`vocation_base` = ?') . " AND h.`$column` > ? ORDER BY h.`$column` LIMIT $limit";
		$stmt = $pdo->prepare($sql);
		$stmt->execute($base === null ? [$list, $from] : [$list, $base, $from]);
		return $stmt->fetchAll(\PDO::FETCH_ASSOC);
	}

	/** How many characters the list has (for a vocation). */
	public static function count(string $list, ?int $base): int
	{
		$pdo = self::db();
		if ($base === null) {
			$stmt = $pdo->prepare('SELECT COUNT(*) FROM `lunaris_highscores` WHERE `list` = ?');
			$stmt->execute([$list]);
		} else {
			$stmt = $pdo->prepare('SELECT COUNT(*) FROM `lunaris_highscores` WHERE `list` = ? AND `vocation_base` = ?');
			$stmt->execute([$list, $base]);
		}
		return (int)$stmt->fetchColumn();
	}

	/** An account's characters in a list (rank overall and in their vocation), and the ones not in it. */
	public static function accountRanks(string $list, int $accountId): array
	{
		$pdo = self::db();
		$stmt = $pdo->prepare("SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, h.`value`, h.`rank_all`, h.`rank_voc`, h.`position`, h.`position_voc` FROM `players` p LEFT JOIN `lunaris_highscores` h ON h.`player_id` = p.`id` AND h.`list` = ? WHERE p.`account_id` = ? AND p.`group_id` < " . self::STAFF_GROUP . " ORDER BY h.`position` IS NULL, h.`position`, p.`name`");
		$stmt->execute([$list, $accountId]);
		return $stmt->fetchAll(\PDO::FETCH_ASSOC);
	}

	/** The right column's top 5 (experience), in the fields the template's box expects. */
	public static function box(int $limit = 5): array
	{
		$now = time();
		self::meta('experience', $now);
		$rows = self::page('experience', null, 1);
		// the website's one rule for "online": staff (and every character on a staff account) never show as online
		$online = function_exists('tibiaot_public_online_ids') ? tibiaot_public_online_ids() : [];
		$top = [];
		foreach (array_slice($rows, 0, $limit) as $r) {
			// (LunarisOT, cloud T4-07's sweep: the address from the name the snapshot has; getPlayerLink() loaded each of the
			// five characters again, five queries on every page that shows this box)
			$top[] = ['rank' => (int)$r['position'], 'name' => $r['name'], 'level' => (int)$r['level'], 'link' => getLink('characters/' . urlencode((string)$r['name'])), 'online' => isset($online[(int)$r['player_id']]), 'outfit' => self::outfit($r)];
		}
		return $top;
	}

	public static function outfit(array $r): string
	{
		return \tibiaot_outfit_url((int)($r['looktype'] ?? 0), (int)($r['lookaddons'] ?? 0), (int)($r['lookhead'] ?? 0), (int)($r['lookbody'] ?? 0), (int)($r['looklegs'] ?? 0), (int)($r['lookfeet'] ?? 0));
	}
}
