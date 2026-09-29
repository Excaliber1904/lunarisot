<?php
// The client's Hint panel on the login screen (real Tibia's hints.json format: a list of { title, richText }).
// It shows the next events from the game's event calendar (server/data/json/eventscheduler/events.json, whose texts
// start with their dates) between LunarisOT tips, so a player sees what is coming and when without opening anything.
namespace LunarisClient;

class Hints
{
	// Plain, short and true for LunarisOT (every value is in deploy/SERVER-INFO.md). Edit here; order does not matter.
	public const TIPS = [
		['Welcome', 'LunarisOT is real Tibia on the full map, with faster levels. Say !serverinfo in the game to see every rate and rule.'],
		['Commands', 'Say !commands in the game to see every player command and what it does.'],
		['Autoloot', 'Say !autoloot on and the loot of the monsters you kill goes straight to your backpacks, following your Quick Loot settings.'],
		['A Safe Start', 'Up to level 50 you have every blessing for free and +50% experience, so dying costs you little while you learn.'],
		['Weekend Events', 'There is an event every weekend: Double XP, Rapid Respawn, Double Bestiary, Fast Exercise or Forge Time. Hover over the Event Schedule to see when.'],
		['Full Moon', 'From the 12th to the 15th of every month, the full moon turns the bandits of Grimvale into were-creatures. On the 13th, Feroxa comes.'],
		['Boosted Creature', 'Every day one creature and one boss are boosted and give more. You see today\'s on this screen.'],
		['Daily Reward', 'Collect your daily reward at a reward shrine every day to build your streak.'],
		['Prey', 'Open the Prey window to pick creatures that give you bonus experience, loot, damage or defence while you hunt them.'],
		['Party Hunting', 'A party of different vocations shares more experience: +30% with two vocations, up to +100% with four.'],
		['Houses', 'Houses are bought by auction in the Cyclopedia. The rent is paid every week from your bank. Log in at least once a week to keep your house.'],
		['The Store', 'What you buy in the Store arrives in your Store inbox, which weighs nothing.'],
		['VIP', 'VIP gives +10% experience, faster exercise training, extra regeneration, and its own outfit and mounts. Get it on the website.'],
		['Fair Play', 'Bots and selling characters or gold for real money are forbidden. You may play up to two characters at once, each by hand.'],
		['Optional PvP', 'LunarisOT is an Optional PvP world: players cannot attack each other outside the arenas.'],
		['Stamina', 'Stamina also refills while you stay in a protection zone, such as a temple, a depot or your house.'],
		['Loyalty', 'Your account earns loyalty every day, which slowly raises your skills. It is earned with time only, never bought.'],
	];

	// Events that have not ended at $now, soonest first: [name, description, start, end, active]. Dates are read like
	// Canary's EventsScheduler (month/day/year, starthour/endhour or hour, default 00:00 and 23:59:59).
	public static function upcomingEvents(string $file, int $now): array
	{
		$json = is_file($file) ? json_decode((string)file_get_contents($file), true) : null;
		$events = [];
		foreach ((array)($json['events'] ?? []) as $event) {
			$startHour = $event['starthour'] ?? $event['hour'] ?? '00:00';
			$endHour = $event['endhour'] ?? $event['hour'] ?? '23:59:59';
			$start = self::time((string)($event['startdate'] ?? ''), (string)$startHour);
			$end = self::time((string)($event['enddate'] ?? ''), (string)$endHour);
			if ($start === null || $end === null || $end < $start || $end <= $now) {
				continue;
			}
			$events[] = [(string)($event['name'] ?? ''), (string)($event['description'] ?? ''), $start, $end, $start <= $now];
		}
		usort($events, fn($a, $b) => $a[2] <=> $b[2]);
		return $events;
	}

	private static function time(string $date, string $hour): ?int
	{
		if (!preg_match('#^\s*(\d+)/(\d+)/(\d+)\s*$#', $date, $d) || !preg_match('#^\s*(\d+):(\d+)(?::(\d+))?\s*$#', $hour, $h)) {
			return null;
		}
		if (!checkdate((int)$d[1], (int)$d[2], (int)$d[3])) {
			return null;
		}
		$time = mktime((int)$h[1], (int)$h[2], (int)($h[3] ?? 0), (int)$d[1], (int)$d[2], (int)$d[3]);
		return $time === false ? null : $time;
	}

	// The hint list: what is on now and the next events first, then one event hint after every two tips, so the
	// client shows them often whichever hint it starts with.
	public static function build(string $eventsFile, int $now): array
	{
		$eventHints = [];
		foreach (array_slice(self::upcomingEvents($eventsFile, $now), 0, 4) as [$name, $description, , , $active]) {
			$eventHints[] = ['title' => $active ? 'Happening Now' : 'Next Event', 'richText' => $name . ': ' . $description];
		}
		$tips = array_map(fn($tip) => ['title' => $tip[0], 'richText' => $tip[1]], self::TIPS);
		if (!$eventHints) {
			return $tips;
		}
		$hints = $eventHints;
		foreach ($tips as $i => $tip) {
			$hints[] = $tip;
			if ($i % 2 === 1) {
				$hints[] = $eventHints[intdiv($i, 2) % count($eventHints)];
			}
		}
		return $hints;
	}

	public static function serve(string $eventsFile): void
	{
		header('Content-Type: application/json; charset=utf-8');
		header('Cache-Control: public, max-age=300');
		echo json_encode(self::build($eventsFile, time()), JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
		exit;
	}
}
