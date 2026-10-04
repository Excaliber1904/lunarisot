<?php
/**
 * The game's event calendar (server/data/json/eventscheduler/events.json, deploy/EVENT-CALENDAR.md), read exactly
 * like Canary's EventsScheduler (month/day/year, starthour/endhour or hour, default 00:00 and 23:59:59, server time).
 * Used by the Events page, the Today box and the client's Hint panel (plugins/lunaris-client). The game shows the same
 * calendar with !events (server/data/libs/systems/event_calendar.lua uses the same effect wording).
 */

namespace LunarisEvents;

final class EventCalendar
{
	/** @var array<string, array<int, array<string, mixed>>> */
	private static array $cache = [];

	public static function file(): string
	{
		global $config;
		return rtrim((string)($config['server_path'] ?? ''), '/\\') . '/data/json/eventscheduler/events.json';
	}

	/** Canary's EventsScheduler::parseDateTime; null when Canary skips the event. */
	public static function time(string $date, string $hour): ?int
	{
		if (!preg_match('#^\s*(\d+)/(\d+)/(\d+)\s*$#', $date, $d) || !preg_match('#^\s*(\d+):(\d+)(?::(\d+))?\s*$#', $hour, $h)) {
			return null;
		}
		if (!checkdate((int)$d[1], (int)$d[2], (int)$d[3]) || (int)$h[1] > 23 || (int)$h[2] > 59 || (int)($h[3] ?? 0) > 59) {
			return null;
		}
		$time = mktime((int)$h[1], (int)$h[2], (int)($h[3] ?? 0), (int)$d[1], (int)$d[2], (int)$d[3]);
		return $time === false ? null : $time;
	}

	/** An event's own sentences: the description without its leading dates and the closing "See every event" note. */
	public static function text(string $description): string
	{
		$text = preg_replace('/\n\n.*$/s', '', $description);
		return trim(preg_replace('/^\w{3} \d+ \w{3}[^.]*?\(US Eastern\)\.\s*/', '', (string)$text));
	}

	/**
	 * Every event Canary would run, soonest first (same start: the file's order).
	 * @return array<int, array{name: string, start: int, end: int, ingame: array<string, mixed>, description: string, text: string, dark: string, light: string}>
	 */
	public static function events(?string $file = null): array
	{
		$file ??= self::file();
		if (isset(self::$cache[$file])) {
			return self::$cache[$file];
		}
		$json = is_file($file) ? json_decode((string)file_get_contents($file), true) : null;
		$events = [];
		foreach ((array)($json['events'] ?? []) as $i => $e) {
			$start = self::time((string)($e['startdate'] ?? ''), (string)($e['starthour'] ?? $e['hour'] ?? '00:00'));
			$end = self::time((string)($e['enddate'] ?? ''), (string)($e['endhour'] ?? $e['hour'] ?? '23:59:59'));
			if ($start === null || $end === null || $end < $start) {
				continue;
			}
			$events[] = [
				'order' => $i,
				'name' => (string)($e['name'] ?? ''),
				'start' => $start,
				'end' => $end,
				'ingame' => is_array($e['ingame'] ?? null) ? $e['ingame'] : [],
				'description' => (string)($e['description'] ?? ''),
				'text' => self::text((string)($e['description'] ?? '')),
				'dark' => self::color($e['colors']['colordark'] ?? '', '#3a3a3a'),
				'light' => self::color($e['colors']['colorlight'] ?? '', '#5a5a5a'),
			];
		}
		usort($events, fn($a, $b) => [$a['start'], $a['order']] <=> [$b['start'], $b['order']]);
		return self::$cache[$file] = $events;
	}

	private static function color(string $color, string $default): string
	{
		return preg_match('/^#[0-9a-fA-F]{6}$/', $color) ? $color : $default;
	}

	/** Events on at $now. */
	public static function active(int $now, ?array $events = null): array
	{
		return array_values(array_filter($events ?? self::events(), fn($e) => $e['start'] <= $now && $now < $e['end']));
	}

	/** Events that start after $now, soonest first. */
	public static function upcoming(int $now, ?int $count = null, ?array $events = null): array
	{
		$list = array_values(array_filter($events ?? self::events(), fn($e) => $e['start'] > $now));
		return $count === null ? $list : array_slice($list, 0, $count);
	}

	/** Events not over at $now (on now or later), soonest first. */
	public static function current(int $now, ?array $events = null): array
	{
		return array_values(array_filter($events ?? self::events(), fn($e) => $e['end'] > $now));
	}

	/** Short plain phrases for what an event does, from the keys Canary applies (the game's !events uses the same). */
	public static function effects(array $event): array
	{
		global $config;
		$g = $event['ingame'];
		$list = [];
		$percent = fn($rate) => (int)round($rate - 100);
		if (isset($g['exprate']) && (int)$g['exprate'] !== 100) {
			$list[] = sprintf('+%d%% experience', $percent($g['exprate']));
		}
		if (isset($g['skillrate']) && (int)$g['skillrate'] !== 100) {
			$list[] = (int)$g['skillrate'] === 200 ? 'Skills twice as fast' : sprintf('Skills +%d%%', $percent($g['skillrate']));
		}
		if (isset($g['lootrate']) && (int)$g['lootrate'] !== 100) {
			$list[] = sprintf('+%d%% loot', $percent($g['lootrate']));
		}
		if (isset($g['spawnrate']) && (int)$g['spawnrate'] !== 100) {
			$times = $g['spawnrate'] / 100;
			$list[] = $times == 2 ? 'Respawn twice as fast' : sprintf('Respawn %s times faster', $times == floor($times) ? (string)(int)$times : number_format($times, 1));
		}
		if (!empty($g['doublebestiary'])) {
			$list[] = 'Bestiary kills count double';
		}
		if (!empty($g['doublebosstiary'])) {
			$list[] = 'Bosstiary kills count double';
		}
		if (!empty($g['fastexercise'])) {
			$list[] = 'Exercise twice as fast';
		}
		if (isset($g['forgechance']) && (int)$g['forgechance'] !== 100) {
			$base = (int)($config['lua']['forgeBaseSuccessRate'] ?? 50);
			$list[] = sprintf('Forge fusion success %d%%', max(0, min(100, $base + (int)$g['forgechance'] - 100)));
		}
		return $list;
	}

	/** What an event does in one sentence: its effects, or its own text for events without game effects. */
	public static function summary(array $event): string
	{
		$effects = self::effects($event);
		if (!$effects) {
			return $event['text'];
		}
		// one sentence: every part after the first starts in lower case, but the names Bestiary and Bosstiary keep their
		// capital ("+100% experience, skills twice as fast."; wording review W-46)
		foreach ($effects as $i => $effect) {
			if ($i > 0 && !preg_match('/^(Bestiary|Bosstiary)\b/', $effect)) {
				$effects[$i] = lcfirst($effect);
			}
		}
		return implode(', ', $effects) . '.';
	}

	/** "Fri 5 Feb, 06:00" */
	public static function formatTime(int $time): string
	{
		return date('D j M, H:i', $time);
	}

	/** "Fri 5 Feb" */
	public static function formatDay(int $time): string
	{
		return date('D j M', $time);
	}

	/**
	 * The zone after a time: "US Eastern", the site's one word for its times (wording review S-3), which covers summer and
	 * winter; the server runs on America/New_York (install.sh). $time is kept for the callers.
	 */
	public static function zone(?int $time = null): string
	{
		return 'US Eastern';
	}
}
