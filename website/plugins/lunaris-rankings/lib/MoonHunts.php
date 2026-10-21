<?php
/**
 * Moon Hunts for the website (Phase 3 #5, D27). The game (data/libs/systems/moon_hunts.lua) writes the lists, hunts,
 * ranks and shop to `lunaris_hunts_catalog`, `_ranks`, `_offers` and `_meta` at every start, so the page shows exactly
 * what Orion gives. Each character's Marks are in `lunaris_hunts_players` (written at every claim and purchase) and its
 * hunts in `lunaris_hunts_progress` (kills written at least every minute while the character is online).
 * Earned = Marks to spend + spent, always.
 */

namespace LunarisRankings;

final class MoonHunts
{
	private static function db(): \PDO
	{
		global $db;
		return $db;
	}

	/** The game has started with Moon Hunts at least once (its tables exist and are filled). */
	public static function ready(): bool
	{
		try {
			return (int)self::db()->query('SELECT COUNT(*) FROM `lunaris_hunts_catalog`')->fetchColumn() > 0;
		} catch (\PDOException) {
			return false;
		}
	}

	/** @return array<string, string> slots, rest_hours, exp_share, wildcards_per_week, npc */
	public static function meta(): array
	{
		$meta = [];
		foreach (self::db()->query('SELECT `name`, `value` FROM `lunaris_hunts_meta`') as $r) {
			$meta[(string)$r['name']] = (string)$r['value'];
		}
		return $meta;
	}

	/** @return list<array{position: int, name: string, earned: int}> */
	public static function ranks(): array
	{
		$ranks = [];
		foreach (self::db()->query('SELECT `position`, `name`, `earned` FROM `lunaris_hunts_ranks` ORDER BY `position`') as $r) {
			$ranks[] = ['position' => (int)$r['position'], 'name' => (string)$r['name'], 'earned' => (int)$r['earned']];
		}
		return $ranks;
	}

	public static function rankOf(int $earned, array $ranks): array
	{
		$current = $ranks[0] ?? ['position' => 1, 'name' => '', 'earned' => 0];
		foreach ($ranks as $rank) {
			if ($earned >= $rank['earned']) {
				$current = $rank;
			}
		}
		return $current;
	}

	/** @return list<array<string, mixed>> the shop in Orion's order */
	public static function offers(): array
	{
		return self::db()->query('SELECT * FROM `lunaris_hunts_offers` ORDER BY `position`')->fetchAll(\PDO::FETCH_ASSOC);
	}

	/** @return array<int, list<array{id: string, name: string, kills: int, marks: int, level: int, creatures: list<string>}>> list => hunts */
	public static function lists(): array
	{
		$lists = [];
		foreach (self::db()->query('SELECT * FROM `lunaris_hunts_catalog` ORDER BY `list`, `position`') as $r) {
			$lists[(int)$r['list']][] = [
				'id' => (string)$r['hunt_id'],
				'name' => (string)$r['name'],
				'kills' => (int)$r['kills'],
				'marks' => (int)$r['marks'],
				'level' => (int)$r['min_level'],
				'creatures' => array_values(array_filter(explode('|', (string)$r['creatures']), 'strlen')),
			];
		}
		return $lists;
	}

	/** The characters with the most Marks earned (staff not listed), the older character first on a tie. */
	public static function top(int $limit = 10): array
	{
		// (LunarisOT, the website stability 2 chat, 2026-10-21: staff accounts left out too, as the highscores, S-02)
		$stmt = self::db()->prepare('SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, h.`earned`, h.`finished` FROM `lunaris_hunts_players` h JOIN `players` p ON p.`id` = h.`player_id` WHERE p.`group_id` < 4 AND p.`account_id` IN (SELECT `id` FROM `accounts` WHERE `type` < 4) AND h.`earned` > 0 ORDER BY h.`earned` DESC, p.`id` ASC LIMIT ' . max(1, $limit));
		$stmt->execute();
		return $stmt->fetchAll(\PDO::FETCH_ASSOC);
	}

	/** One character's Marks and running hunts, or null when it never took a hunt. */
	public static function ofCharacter(int $playerId): ?array
	{
		$stmt = self::db()->prepare('SELECT `marks`, `earned`, `spent`, `finished`, `first_clears`, `updated_at` FROM `lunaris_hunts_players` WHERE `player_id` = ?');
		$stmt->execute([$playerId]);
		$row = $stmt->fetch(\PDO::FETCH_ASSOC) ?: null;
		$stmt = self::db()->prepare('SELECT g.`hunt_id`, g.`slot`, g.`kills`, c.`name`, c.`kills` AS `needed`, c.`list` FROM `lunaris_hunts_progress` g JOIN `lunaris_hunts_catalog` c ON c.`hunt_id` = g.`hunt_id` WHERE g.`player_id` = ? AND g.`slot` > 0 ORDER BY g.`slot`');
		$stmt->execute([$playerId]);
		$running = $stmt->fetchAll(\PDO::FETCH_ASSOC);
		if ($row === null && !$running) {
			return null;
		}
		$row = $row ?? ['marks' => 0, 'earned' => 0, 'spent' => 0, 'finished' => 0, 'first_clears' => 0, 'updated_at' => 0];
		foreach (['marks', 'earned', 'spent', 'finished', 'first_clears', 'updated_at'] as $key) {
			$row[$key] = (int)$row[$key];
		}
		$row['running'] = array_map(static fn($r) => ['name' => (string)$r['name'], 'kills' => min((int)$r['kills'], (int)$r['needed']), 'needed' => (int)$r['needed'], 'list' => (int)$r['list']], $running);
		return $row;
	}

	/** @return list<array{id: int, name: string, level: int}> an account's characters, oldest first */
	public static function accountCharacters(int $accountId): array
	{
		$stmt = self::db()->prepare('SELECT `id`, `name`, `level` FROM `players` WHERE `account_id` = ? AND `deletion` = 0 ORDER BY `id`');
		$stmt->execute([$accountId]);
		return array_map(static fn($r) => ['id' => (int)$r['id'], 'name' => (string)$r['name'], 'level' => (int)$r['level']], $stmt->fetchAll(\PDO::FETCH_ASSOC));
	}

	/**
	 * The picture of an offer: an outfit (with its addon, or $addons) or a mount (our animated pictures,
	 * tibiaot_outfit_url), the item, or the store's own prey wildcard picture.
	 */
	public static function offerPicture(array $offer, ?int $addons = null): ?string
	{
		$kind = (string)$offer['kind'];
		if ($kind === 'wildcards') {
			return 'images/store/64/Prey_Bonus_Reroll.png';
		}
		if ($kind === 'outfit' || $kind === 'addon') {
			$addons ??= $kind === 'addon' ? (int)$offer['addon'] : 0;
			return \tibiaot_outfit_url((int)$offer['look_male'], $addons, 78, 88, 95, 114, true);
		}
		if ($kind === 'mount' && (int)$offer['mount_look'] > 0) {
			return \tibiaot_outfit_url((int)$offer['mount_look'], 0, 0, 0, 0, 0, true); // trimmed: icons, not placed pictures
		}
		if ($kind === 'item' && (int)$offer['item_id'] > 0) {
			return setting('core.item_images_url') . (int)$offer['item_id'] . setting('core.item_images_extension');
		}
		return null;
	}
}
