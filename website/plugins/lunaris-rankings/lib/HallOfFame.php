<?php
/**
 * The Hall of Fame on the website (Phase 3 #6). The game records (server/data/libs/systems/hall_of_fame.lua):
 * `lunaris_hof_marks` = one row per character and mark (level, skill, quest, hunting), in the order they happened;
 * `lunaris_hof_kills` + `lunaris_hof_kill_members` = the first kills of every Bosstiary boss with their team. The first
 * of a mark is its earliest row that no GM voided; the first of a vocation is the earliest of that vocation. A void
 * is kept (who, when, why) and only moves the next one up.
 */

namespace LunarisRankings;

final class HallOfFame
{
	public const SKILLS = ['magic' => 'Magic Level', 'fist' => 'Fist Fighting', 'club' => 'Club Fighting', 'sword' => 'Sword Fighting', 'axe' => 'Axe Fighting', 'distance' => 'Distance Fighting', 'shielding' => 'Shielding'];
	public const VOCATIONS = [4 => 'Knight', 3 => 'Paladin', 1 => 'Sorcerer', 2 => 'Druid', 9 => 'Monk'];
	public const CLASSES = ['nemesis' => 'Nemesis', 'archfoe' => 'Archfoe', 'bane' => 'Bane'];
	public const LEVEL_MARKS = [100, 150, 200, 250, 300, 350, 400, 450, 500]; // then every 100 (hall_of_fame.lua)

	private static function db(): \PDO
	{
		global $db;
		return $db;
	}

	public static function ready(): bool
	{
		try {
			self::db()->query('SELECT 1 FROM `lunaris_hof_marks` LIMIT 1');
			self::db()->query('SELECT 1 FROM `lunaris_hof_kills` LIMIT 1');
			return true;
		} catch (\Throwable) {
			return false;
		}
	}

	/** "Level 200", "Magic Level 100", "The Inquisition", "Elite Hunter" */
	public static function title(string $subject, array $titles): string
	{
		[$kind, $value] = array_pad(explode(':', $subject, 2), 2, '');
		if ($kind === 'level') {
			return 'Level ' . number_format((int)$value);
		}
		if (isset(self::SKILLS[$kind])) {
			return self::SKILLS[$kind] . ' ' . (int)$value;
		}
		return $titles[$subject]['title'] ?? $subject;
	}

	/** Quest and hunting titles, written by the game at start-up. */
	public static function titles(): array
	{
		try {
			$rows = self::db()->query('SELECT `subject`, `title`, `kind`, `position` FROM `lunaris_hof_subjects` ORDER BY `kind`, `position`')->fetchAll(\PDO::FETCH_ASSOC);
		} catch (\Throwable) {
			return [];
		}
		$titles = [];
		foreach ($rows as $r) {
			$titles[$r['subject']] = ['title' => $r['title'], 'kind' => $r['kind'], 'position' => (int)$r['position']];
		}
		return $titles;
	}

	/**
	 * Every mark with its first three (not voided), how many reached it, and the first of each vocation (levels).
	 * @return array<string, array{subject: string, kind: string, podium: list<array>, reached: int, vocations: array<int, array>}>
	 */
	public static function marks(): array
	{
		$pdo = self::db();
		$marks = [];
		$sql = 'SELECT x.*, p.`name` AS `current_name` FROM (SELECT m.*, ROW_NUMBER() OVER (PARTITION BY m.`subject` ORDER BY m.`id`) AS `place`, COUNT(*) OVER (PARTITION BY m.`subject`) AS `reached`
			FROM `lunaris_hof_marks` m WHERE m.`voided_at` = 0) x LEFT JOIN `players` p ON p.`id` = x.`player_id` WHERE x.`place` <= 3 ORDER BY x.`subject`, x.`place`';
		foreach ($pdo->query($sql)->fetchAll(\PDO::FETCH_ASSOC) as $r) {
			$s = $r['subject'];
			$marks[$s] ??= ['subject' => $s, 'kind' => $r['kind'], 'podium' => [], 'reached' => (int)$r['reached'], 'vocations' => []];
			$marks[$s]['podium'][] = $r;
		}
		$sql = "SELECT x.*, p.`name` AS `current_name` FROM (SELECT m.*, ROW_NUMBER() OVER (PARTITION BY m.`subject`, m.`vocation_base` ORDER BY m.`id`) AS `place`
			FROM `lunaris_hof_marks` m WHERE m.`voided_at` = 0 AND m.`kind` = 'level') x LEFT JOIN `players` p ON p.`id` = x.`player_id` WHERE x.`place` = 1";
		foreach ($pdo->query($sql)->fetchAll(\PDO::FETCH_ASSOC) as $r) {
			if (isset($marks[$r['subject']]) && isset(self::VOCATIONS[(int)$r['vocation_base']])) {
				$marks[$r['subject']]['vocations'][(int)$r['vocation_base']] = $r;
			}
		}
		return $marks;
	}

	/**
	 * Every Bosstiary boss with its kept kills (not voided; the first is the first kill) and their teams.
	 * @return array<int, array{race: int, name: string, class: string, kills: list<array>}>
	 */
	public static function bosses(): array
	{
		$pdo = self::db();
		$bosses = [];
		try {
			foreach ($pdo->query("SELECT `race_id`, `name`, `boss_class` FROM `lunaris_monster_races` WHERE `boss_class` <> '' ORDER BY `name`")->fetchAll(\PDO::FETCH_ASSOC) as $r) {
				$bosses[(int)$r['race_id']] = ['race' => (int)$r['race_id'], 'name' => $r['name'], 'class' => $r['boss_class'], 'kills' => []];
			}
		} catch (\Throwable) {
			return [];
		}
		$kills = $pdo->query('SELECT k.* FROM `lunaris_hof_kills` k WHERE k.`voided_at` = 0 ORDER BY k.`race_id`, k.`id`')->fetchAll(\PDO::FETCH_ASSOC);
		$members = [];
		if ($kills) {
			$ids = implode(',', array_map(static fn($k) => (int)$k['id'], $kills));
			foreach ($pdo->query("SELECT m.*, p.`name` AS `current_name` FROM `lunaris_hof_kill_members` m LEFT JOIN `players` p ON p.`id` = m.`player_id` WHERE m.`kill_id` IN ($ids) ORDER BY m.`kill_id`, m.`share` DESC, m.`name`")->fetchAll(\PDO::FETCH_ASSOC) as $m) {
				$members[(int)$m['kill_id']][] = $m;
			}
		}
		foreach ($kills as $k) {
			$race = (int)$k['race_id'];
			$bosses[$race] ??= ['race' => $race, 'name' => $k['boss'], 'class' => $k['class'], 'kills' => []];
			$k['team'] = $members[(int)$k['id']] ?? [];
			$bosses[$race]['kills'][] = $k;
		}
		return $bosses;
	}

	/** The latest firsts of every kind (overall marks, vocation firsts, first boss kills), newest first. */
	public static function latest(array $marks, array $bosses, array $titles, int $limit = 10): array
	{
		$list = [];
		foreach ($marks as $mark) {
			$first = $mark['podium'][0];
			$list[] = ['time' => (int)$first['achieved_at'], 'order' => (int)$first['id'], 'who' => [$first], 'text' => 'first to ' . self::verb($mark['subject'], $titles), 'beta' => (int)$first['beta']];
			foreach ($mark['vocations'] as $base => $row) {
				if ((int)$row['id'] !== (int)$first['id']) {
					$list[] = ['time' => (int)$row['achieved_at'], 'order' => (int)$row['id'], 'who' => [$row], 'text' => 'first ' . strtolower(self::VOCATIONS[$base]) . ' to ' . self::verb($mark['subject'], $titles), 'beta' => (int)$row['beta']];
				}
			}
		}
		foreach ($bosses as $boss) {
			if ($boss['kills']) {
				$kill = $boss['kills'][0];
				$list[] = ['time' => (int)$kill['killed_at'], 'order' => (int)$kill['id'], 'who' => $kill['team'], 'text' => 'first to defeat ' . $boss['name'], 'beta' => (int)$kill['beta']];
			}
		}
		usort($list, static fn($a, $b) => [$b['time'], $b['order']] <=> [$a['time'], $a['order']]);
		return array_slice($list, 0, $limit);
	}

	/** "reach level 200", "complete The Inquisition" */
	public static function verb(string $subject, array $titles): string
	{
		[$kind, $value] = array_pad(explode(':', $subject, 2), 2, '');
		if ($kind === 'level') {
			return 'reach level ' . number_format((int)$value);
		}
		if (isset(self::SKILLS[$kind])) {
			return 'reach ' . strtolower(self::SKILLS[$kind]) . ' ' . (int)$value;
		}
		if ($subject === 'hunt:elite-hunter') {
			return 'become an Elite Hunter';
		}
		if (str_starts_with($subject, 'hunt:moon-')) {
			// "Moon Hunts: Night Warden" (the game's title) -> "become a Night Warden of the Moon Hunts"
			$rank = preg_replace('/^Moon Hunts: /', '', $titles[$subject]['title'] ?? $subject);
			return 'become a ' . $rank . ' of the Moon Hunts';
		}
		if ($subject === 'bestiary:all') {
			return 'complete the whole bestiary';
		}
		if ($kind === 'bestiary') {
			return 'complete ' . (int)$value . ' bestiary entries';
		}
		return 'complete ' . ($titles[$subject]['title'] ?? $subject);
	}

	/**
	 * One character's firsts (for its page): overall marks, vocation firsts, first boss kills.
	 * @return list<array{time: int, text: string, beta: int}>
	 */
	public static function ofCharacter(int $playerId): array
	{
		if (!self::ready()) {
			return [];
		}
		$pdo = self::db();
		$titles = self::titles();
		$list = [];
		$stmt = $pdo->prepare('SELECT m.* FROM `lunaris_hof_marks` m WHERE m.`player_id` = ? AND m.`voided_at` = 0 AND NOT EXISTS (SELECT 1 FROM `lunaris_hof_marks` o WHERE o.`subject` = m.`subject` AND o.`voided_at` = 0 AND o.`id` < m.`id`)');
		$stmt->execute([$playerId]);
		$overall = [];
		foreach ($stmt->fetchAll(\PDO::FETCH_ASSOC) as $r) {
			$overall[$r['subject']] = true;
			$list[] = ['time' => (int)$r['achieved_at'], 'text' => 'First to ' . self::verb($r['subject'], $titles), 'beta' => (int)$r['beta']];
		}
		$stmt = $pdo->prepare("SELECT m.* FROM `lunaris_hof_marks` m WHERE m.`player_id` = ? AND m.`voided_at` = 0 AND m.`kind` = 'level' AND NOT EXISTS (SELECT 1 FROM `lunaris_hof_marks` o WHERE o.`subject` = m.`subject` AND o.`vocation_base` = m.`vocation_base` AND o.`voided_at` = 0 AND o.`id` < m.`id`)");
		$stmt->execute([$playerId]);
		foreach ($stmt->fetchAll(\PDO::FETCH_ASSOC) as $r) {
			if (!isset($overall[$r['subject']]) && isset(self::VOCATIONS[(int)$r['vocation_base']])) {
				$list[] = ['time' => (int)$r['achieved_at'], 'text' => 'First ' . strtolower(self::VOCATIONS[(int)$r['vocation_base']]) . ' to ' . self::verb($r['subject'], $titles), 'beta' => (int)$r['beta']];
			}
		}
		$stmt = $pdo->prepare('SELECT k.*, (SELECT COUNT(*) FROM `lunaris_hof_kill_members` x WHERE x.`kill_id` = k.`id`) AS `team` FROM `lunaris_hof_kills` k JOIN `lunaris_hof_kill_members` m ON m.`kill_id` = k.`id` AND m.`player_id` = ? WHERE k.`voided_at` = 0 AND NOT EXISTS (SELECT 1 FROM `lunaris_hof_kills` o WHERE o.`race_id` = k.`race_id` AND o.`voided_at` = 0 AND o.`id` < k.`id`)');
		$stmt->execute([$playerId]);
		foreach ($stmt->fetchAll(\PDO::FETCH_ASSOC) as $r) {
			$list[] = ['time' => (int)$r['killed_at'], 'text' => 'First to defeat ' . $r['boss'] . ((int)$r['team'] > 1 ? ' (team of ' . (int)$r['team'] . ')' : ''), 'beta' => (int)$r['beta']];
		}
		usort($list, static fn($a, $b) => $a['time'] <=> $b['time']);
		return $list;
	}

	/** The next level mark after the highest one reached. */
	public static function nextLevelMark(array $marks): int
	{
		$highest = 0;
		foreach ($marks as $subject => $m) {
			if (str_starts_with($subject, 'level:')) {
				$highest = max($highest, (int)substr($subject, 6));
			}
		}
		foreach (self::LEVEL_MARKS as $mark) {
			if ($mark > $highest) {
				return $mark;
			}
		}
		return $highest + 100;
	}

	/**
	 * Our own creature picture, the same as the creature pages (tibiaot_creature_image: the animated one, else the
	 * still one), or none. Used by the Hall of Fame and Moon Hunts (owner, 2026-10-02: they showed still pictures).
	 */
	public static function picture(string $name): ?string
	{
		$src = \tibiaot_creature_image($name, []);
		return str_starts_with($src, 'images/monsters/') ? $src : null;
	}
}
