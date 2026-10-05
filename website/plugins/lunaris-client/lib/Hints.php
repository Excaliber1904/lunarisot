<?php
// The client's Hint panel on the login screen (real Tibia's hints.json format: a list of { title, richText }).
// It shows the next events from the game's event calendar (server/data/json/eventscheduler/events.json, whose texts
// start with their dates) between LunarisOT tips, so a player sees what is coming and when without opening anything.
namespace LunarisClient;

class Hints
{
	// Plain, short and true for LunarisOT (every value is in deploy/SERVER-INFO.md). Edit here; order does not matter.
	public const TIPS = [
		['Welcome', 'LunarisOT is the classic game on the full real map, with faster levels. Say !serverinfo in the game to see every rate and rule.'],
		['Commands', 'Say !commands in the game to see every player command and what it does.'],
		['Autoloot', 'Say !autoloot on and the loot of the monsters you kill goes straight to your backpacks, following your Quick Loot settings.'],
		['A Safe Start', 'Up to level 50 you have every blessing for free and +50% experience, so dying costs you little while you learn.'],
		['Weekend Events', 'From January, an event every weekend: Double XP, Rapid Respawn, Double Bestiary, Fast Exercise or Forge Time. Say !events in the game or open Events on the website to see when.'],
		['Full Moon', 'From the 12th to the 15th of every month, the full moon turns the bandits of Grimvale into were-creatures. On the 13th, Feroxa comes.'],
		['Boosted Creature', 'Every day one creature and one boss are boosted and give more. You see today\'s on this screen.'],
		['Daily Reward', 'Collect your daily reward at a reward shrine every day to build your streak.'],
		['Prey', 'Open the Prey window to pick creatures that give you bonus experience, loot, damage or defense while you hunt them.'],
		['Party Hunting', 'A party of different vocations shares more experience: +30% with two vocations, up to +100% with four.'],
		['Houses', 'Houses are bought by auction in the Cyclopedia. The rent is paid every week from your bank. Log in at least once a week to keep your house.'],
		['The Store', 'What you buy in the Store arrives in your Store inbox, which weighs nothing.'],
		['VIP', 'VIP: +10% experience, +2.5% critical hit chance, a 25% stronger familiar, +8% weapon proficiency, 20% shorter Gift of Life and Avatar cooldowns, imbuements paused in protection zones, first in the login queue, all 7 blessings from Henricus, faster exercise, more regeneration, an outfit and mounts. In the Store or on the website.'],
		['Fair Play', 'Bots, cavebots and selling characters or gold for real money are forbidden. You may play up to two characters at once, each by hand.'],
		['Lunaris Client Helper', 'The Lunaris Client\'s Helper heals and cures you, eats, keeps your ring and amulet on, trains and attacks monsters while you play. Drag a potion or rune onto its boxes; open it with Ctrl+J. It never walks.'],
		['Optional PvP', 'LunarisOT is an Optional PvP world: players cannot attack each other outside the arenas.'],
		['Stamina', 'Stamina also refills while you stay in a protection zone, such as a temple, a depot or your house.'],
		['Loyalty', 'Your account earns a loyalty point every 30 days, and one more for every 30 days of VIP bought. Each title raises all your skills, up to +50% at 24 points.'],
	];

	// Events that have not ended at $now, soonest first: [name, description, start, end, active], read by the events
	// plugin exactly like Canary's EventsScheduler (website/plugins/lunaris-events/lib/EventCalendar.php).
	public static function upcomingEvents(string $file, int $now): array
	{
		require_once dirname(__DIR__, 2) . '/lunaris-events/lib/EventCalendar.php';
		$list = [];
		foreach (\LunarisEvents\EventCalendar::current($now, \LunarisEvents\EventCalendar::events($file)) as $e) {
			$list[] = [$e['name'], $e['description'], $e['start'], $e['end'], $e['start'] <= $now];
		}
		return $list;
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
		// private: MyAAC also sends the visitor's session cookie with this answer, which a shared cache must never keep
		header('Cache-Control: private, max-age=300');
		echo json_encode(self::build($eventsFile, time()), JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
		exit;
	}
}
