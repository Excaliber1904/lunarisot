<?php
/**
 * LunarisOT's loyalty (D78, owner 2026-10-04) for the website: the game's ladder (server/data/libs/systems/loyalty.lua;
 * deploy/tests/p5_vip_loyalty_page.php requires the same rows and the same 30 days) and an account's points as the game
 * counts them: 1 for every 30 whole days since the account was created, plus 1 for every 30 days of VIP bought
 * (accounts.vip_days_bought: the Store, this website, a Founder pack; a GM's gift doesn't count). The highest title
 * reached gives its bonus, a share of all skill progress added to every skill and magic level.
 */

namespace LunarisPayments;

defined('MYAAC') or die('Direct access not allowed!');

final class Loyalty
{
	public const DAYS_PER_POINT = 30;

	/**
	 * The owner's ladder: [title, points, bonus %] (moon titles, +4% a title up to Moonsworn Ranger, then +5% a title, up
	 * to +50%: owner, 2026-10-05).
	 */
	public const TITLES = [
		['Moonlit Wanderer', 1, 4],
		['Night Watcher', 2, 8],
		['Lantern Bearer', 3, 12],
		['Crescent Guardian', 5, 16],
		['Moonsworn Ranger', 7, 20],
		['Silver Sentinel', 9, 25],
		['Keeper of the Tides', 12, 30],
		['Starwarden', 15, 35],
		['Eclipse Sage', 18, 40],
		['Celestial Savant', 21, 45],
		['Luminary of Lunaris', 24, 50],
	];

	/**
	 * An account's loyalty from its creation time and the VIP days it bought, as Loyalty.compute does in the game.
	 * @return array{ageDays: int, timePoints: int, vipPoints: int, points: int, title: ?array, next: ?array}
	 */
	public static function compute(int $creation, int $vipDaysBought, int $now): array
	{
		$ageDays = max(0, intdiv($now - $creation, 86400));
		$timePoints = intdiv($ageDays, self::DAYS_PER_POINT);
		$vipPoints = intdiv(max(0, $vipDaysBought), self::DAYS_PER_POINT);
		$points = $timePoints + $vipPoints;
		$title = null;
		$next = null;
		foreach (self::TITLES as $row) {
			if ($points >= $row[1]) {
				$title = $row;
			} elseif ($next === null) {
				$next = $row;
			}
		}
		return ['ageDays' => $ageDays, 'timePoints' => $timePoints, 'vipPoints' => $vipPoints, 'points' => $points, 'title' => $title, 'next' => $next];
	}

	/**
	 * An account's creation time and VIP days bought, or null when there is no such account. Before the game first
	 * started with D78 (the column comes with it or the installer) the VIP days count as 0.
	 * @return array{creation: int, vipDaysBought: int}|null
	 */
	public static function account(int $accountId): ?array
	{
		$pdo = Payments::db();
		try {
			$stmt = $pdo->prepare('SELECT `creation`, `vip_days_bought` FROM `accounts` WHERE `id` = ?');
			$stmt->execute([$accountId]);
			$row = $stmt->fetch(\PDO::FETCH_ASSOC);
		} catch (\PDOException) {
			$stmt = $pdo->prepare('SELECT `creation`, 0 AS `vip_days_bought` FROM `accounts` WHERE `id` = ?');
			$stmt->execute([$accountId]);
			$row = $stmt->fetch(\PDO::FETCH_ASSOC);
		}
		return $row ? ['creation' => (int)$row['creation'], 'vipDaysBought' => (int)$row['vip_days_bought']] : null;
	}

	/** When the next title comes by time alone (the account's creation + its time points then x 30 days), or null at the top. */
	public static function nextByTime(int $creation, array $loyalty): ?int
	{
		if ($loyalty['next'] === null) {
			return null;
		}
		$needed = $loyalty['next'][1] - $loyalty['points'];
		return $creation + ($loyalty['timePoints'] + $needed) * self::DAYS_PER_POINT * 86400;
	}

	/** Months until a title by time alone: 1 point a month. */
	public static function monthsByTime(int $points): int
	{
		return $points;
	}

	/**
	 * Months until a title with 30 days of VIP bought at the start of every month: that VIP point comes at once each
	 * month, the time point at its end, so month n has n + (n + 1) points.
	 */
	public static function monthsWithVip(int $points): int
	{
		return (int)ceil(max(0, $points - 1) / 2);
	}

	/** "right away", "1 month", "15 months", "1 year", "2 years" */
	public static function months(int $months): string
	{
		if ($months === 0) {
			return 'right away';
		}
		if ($months % 12 === 0) {
			return ($months / 12) . ($months === 12 ? ' year' : ' years');
		}
		return $months . ($months === 1 ? ' month' : ' months');
	}
}
