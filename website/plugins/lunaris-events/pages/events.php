<?php
/**
 * /events: the game's event calendar for players (the same file the game and the client's Event Schedule use):
 * what is on now, a month view (opening on the month of the next event, not an empty one), what comes next, today's
 * boosted creature and boss, and the weekly raids. Every event text in the client points here.
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisEvents\EventCalendar;
use LunarisEvents\Today;
use LunarisEvents\Ui;

require_once PLUGINS . 'lunaris-events/lib/bootstrap.php';

$title = 'Event Schedule';

echo (static function (): string {
	$now = time();
	$events = EventCalendar::events();
	// one label for times in several months: US Eastern time (EST in winter, EDT in summer); single times carry
	// their own zone (Ui::time with $withZone)
	$zone = 'US Eastern';
	$saveHour = substr((string)(configLua('globalServerSaveTime') ?? '06:00'), 0, 5);

	// the month to show: ?month=YYYY-MM, else this month if it has an event still to come or on, else the next event's
	$month = null;
	if (is_string($_GET['month'] ?? null) && preg_match('/^(\d{4})-(\d{2})$/', $_GET['month'], $m) && (int)$m[2] >= 1 && (int)$m[2] <= 12) {
		$month = mktime(0, 0, 0, (int)$m[2], 1, (int)$m[1]);
	}
	if ($month === null) {
		$month = mktime(0, 0, 0, (int)date('n', $now), 1, (int)date('Y', $now));
		$next = EventCalendar::current($now)[0] ?? null;
		$monthEnd = strtotime('+1 month', $month);
		if ($next !== null && $next['start'] >= $monthEnd && $next['end'] > $now) {
			$month = mktime(0, 0, 0, (int)date('n', $next['start']), 1, (int)date('Y', $next['start']));
		}
	}
	$monthEnd = strtotime('+1 month', $month);
	$monthLink = fn(int $time) => getLink('events') . '?month=' . date('Y-m', $time) . '#calendar';

	$chip = function (array $e, string $mark = '') {
		$tip = $e['name'] . ': ' . EventCalendar::formatTime($e['start']) . ' to ' . EventCalendar::formatTime($e['end']) . '. ' . EventCalendar::summary($e);
		// the event's colours as custom properties: the theme tints the chip with them (dark text on a light tint)
		return '<div class="lunaris-chip" style="--chip:' . Ui::e($e['light']) . ';--chip-edge:' . Ui::e($e['dark']) . '" title="' . Ui::e($tip) . '">' . $mark . Ui::e($e['name']) . '</div>';
	};

	// colours from the site theme's tokens (templates/tibiacom/lunaris.css), with the old values as fallbacks; below
	// 600 px the month grid becomes a list of the days that have events (.lunaris-list), the grid stays for wide screens
	$html = '<style>
.lunaris-events p { margin: 4px 0 8px; }
.lunaris-events ul { margin: 4px 0 4px 18px; padding: 0; }
.lunaris-grid { width: 100%; border-collapse: separate; border-spacing: 1px; table-layout: fixed; }
.lunaris-grid th { background: var(--lx-indigo-2, #2e3a6b); color: #f3eedb; font-size: 12px; padding: 5px 3px; }
.lunaris-grid td { vertical-align: top; height: 66px; padding: 3px; background: var(--lx-paper-4, #F1E0C6); font-size: 11.5px; }
.lunaris-grid td.other { background: var(--lx-paper-3, #E2D2B4); color: #8a7b62; }
.lunaris-grid td.today { box-shadow: inset 0 0 0 2px var(--lx-gold-dark, #a8822e); }
.lunaris-grid .day { font-weight: bold; font-size: 12.5px; margin-bottom: 2px; }
.lunaris-chip { margin: 2px 0; padding: 2px 5px; border-left: 3px solid var(--chip-edge, #1b2340); border-radius: 3px; background: var(--chip, #e7d6b8); background: color-mix(in srgb, var(--chip, #e7d6b8) 26%, #fffaf0); color: var(--lx-ink, #2b2115); font-weight: 600; line-height: 1.25; overflow-wrap: anywhere; cursor: help; }
.lunaris-nav { display: flex; justify-content: space-between; align-items: center; margin-bottom: 6px; font-weight: bold; }
.lunaris-now { border-left: 4px solid; padding: 6px 8px; margin-bottom: 6px; background: var(--lx-paper, #F1E0C6); }
.lunaris-now b { font-size: 13px; }
.lunaris-local { color: var(--lx-ink-soft, #6b5a3e); font-size: 12px; }
.lunaris-boosts { display: flex; gap: 8px; }
.lunaris-boost { flex: 1; text-align: center; background: var(--lx-paper, #F1E0C6); padding: 8px; }
.lunaris-boost img { width: 64px; height: 64px; object-fit: scale-down; image-rendering: pixelated; }
.lunaris-muted { color: var(--lx-ink-soft, #6b5a3e); font-size: 12.5px; }
.lunaris-list { display: none; margin: 0 0 6px; padding: 0; list-style: none; }
.lunaris-list li { display: flex; align-items: flex-start; gap: 8px; padding: 6px 4px; border-bottom: 1px solid rgba(43, 33, 21, .15); }
.lunaris-list li.today { box-shadow: inset 3px 0 0 var(--lx-gold-dark, #a8822e); }
.lunaris-list__date { flex: none; width: 64px; padding-top: 3px; font-weight: bold; font-size: 12px; }
.lunaris-list__events { display: flex; flex: 1 1 auto; flex-wrap: wrap; gap: 4px; min-width: 0; }
.lunaris-list .lunaris-chip { margin: 0; padding: 4px 8px; font-size: 13px; }
@media (max-width: 600px) {
	.lunaris-grid { display: none; }
	.lunaris-list { display: block; }
	.lunaris-nav a { display: inline-flex; align-items: center; min-height: 40px; }
	.Content .BoxContent .lunaris-raids td { padding: 3px 4px; font-size: 12px; }
	/* Coming Up: one block per event (when, name, what it does) under the "When (US Eastern time)" heading */
	.lunaris-coming table, .lunaris-coming tbody, .lunaris-coming tr, .lunaris-coming td { display: block; width: auto !important; }
	.lunaris-coming tr { padding: 6px 2px; }
	.lunaris-coming tr.LabelH td:not(:first-child) { display: none; }
	.Content .BoxContent .lunaris-coming td { padding: 1px 6px; }
}
</style><div class="lunaris-events">';

	// Happening Now
	$active = EventCalendar::active($now, $events);
	$body = '';
	foreach ($active as $e) {
		$body .= '<div class="lunaris-now" style="border-left-color:' . Ui::e($e['light']) . '"><b>' . Ui::e($e['name']) . '</b><br/>'
			. Ui::e(EventCalendar::summary($e)) . '<br/><span class="lunaris-muted">Until ' . Ui::time($e['end'], true, true) . '</span></div>';
	}
	if (!$active) {
		$next = EventCalendar::upcoming($now, 1, $events)[0] ?? null;
		$body = '<p>No event is on right now.' . ($next ? ' The next one is <b>' . Ui::e($next['name']) . '</b>, from ' . Ui::time($next['start'], true, true) . '.' : '') . '</p>';
	}
	$html .= Ui::box('Happening Now', $body, 'now');

	// the month
	$grid = '<div class="lunaris-nav"><a href="' . Ui::e($monthLink(strtotime('-1 month', $month))) . '">&laquo; ' . date('F', strtotime('-1 month', $month)) . '</a><span>' . date('F Y', $month) . '</span><a href="' . Ui::e($monthLink($monthEnd)) . '">' . date('F', $monthEnd) . ' &raquo;</a></div>';
	$grid .= '<table class="lunaris-grid"><tr>';
	foreach (['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'] as $dayName) {
		$grid .= '<th>' . $dayName . '</th>';
	}
	$grid .= '</tr>';
	$day = strtotime('-' . ((int)date('N', $month) - 1) . ' days', $month);
	$todayStart = mktime(0, 0, 0, (int)date('n', $now), (int)date('j', $now), (int)date('Y', $now));
	$list = ''; // the same month as a list of the days that have events, for phones
	while ($day < $monthEnd) {
		$grid .= '<tr>';
		for ($i = 0; $i < 7; $i++) {
			$dayEnd = strtotime('+1 day', $day);
			$classes = [];
			if ($day < $month || $day >= $monthEnd) {
				$classes[] = 'other';
			}
			if ($day === $todayStart) {
				$classes[] = 'today';
			}
			$grid .= '<td' . ($classes ? ' class="' . implode(' ', $classes) . '"' : '') . '><div class="day">' . date('j', $day) . '</div>';
			$chips = '';
			foreach ($events as $e) {
				if ($e['start'] < $dayEnd && $e['end'] > $day) {
					$edge = ($e['start'] >= $day && $e['start'] < $dayEnd) || ($e['end'] > $day && $e['end'] <= $dayEnd);
					$chips .= $chip($e, $edge ? '<span class="lunaris-edge" title="Starts or ends this day">&#9789;</span>' : '');
				}
			}
			$grid .= $chips . '</td>';
			if ($chips !== '' && $day >= $month && $day < $monthEnd) {
				$list .= '<li' . ($day === $todayStart ? ' class="today"' : '') . '><span class="lunaris-list__date">' . date('D j', $day) . '</span><div class="lunaris-list__events">' . $chips . '</div></li>';
			}
			$day = $dayEnd;
		}
		$grid .= '</tr>';
	}
	$grid .= '</table><ol class="lunaris-list">' . ($list !== '' ? $list : '<li>No events this month.</li>') . '</ol>';
	// the launch is the one event that does not start at the server save (deploy/EVENT-CALENDAR.md); "point at" does
	// nothing on a phone, so the details are sent to Coming Up (wording review W-06)
	$grid .= '<p class="lunaris-muted"><span class="lunaris-edge">&#9789;</span>The event starts or ends that day, at the server save (' . Ui::e($saveHour . ' ' . $zone) . '); the launch starts at 00:00. The next events and what they do are under Coming Up.</p>';
	$html .= Ui::box('Calendar', $grid, 'calendar'); // not the page title again

	// Coming Up
	$rows = [];
	foreach (EventCalendar::upcoming($now, 10, $events) as $e) {
		$when = $e['end'] - $e['start'] <= 86400 ? Ui::time($e['start']) : Ui::time($e['start']) . '<br/>to ' . Ui::time($e['end']);
		$rows[] = [$when, '<b>' . Ui::e($e['name']) . '</b>', Ui::e(EventCalendar::summary($e))];
	}
	$html .= Ui::box('Coming Up', $rows ? '<div class="lunaris-coming">' . Ui::table($rows, ['When (' . Ui::e($zone) . ' Time)', 'Event', 'What It Does'], ['36%', '22%']) . '</div>' : '<p>Nothing planned yet.</p>');

	// Today's Boosts
	$boost = function (?array $b, string $label, string $gives) {
		if ($b === null) {
			return '<div class="lunaris-boost"><b>' . $label . '</b><br/>-</div>';
		}
		$image = $b['image'] ? '<img src="' . Ui::e($b['image']) . '" alt="' . Ui::e($b['name']) . '"/><br/>' : '';
		$name = $b['link'] ? '<a href="' . Ui::e($b['link']) . '">' . Ui::e($b['name']) . '</a>' : Ui::e($b['name']);
		return '<div class="lunaris-boost"><b>' . $label . '</b><br/>' . $image . $name . '<br/><span class="lunaris-muted">' . $gives . '</span></div>';
	};
	$html .= Ui::box("Today's Boosts", '<div class="lunaris-boosts">'
		. $boost(Today::creature(), 'Boosted Creature', 'Double experience and loot, respawns twice as fast.')
		. $boost(Today::boss(), 'Boosted Boss', 'More loot, each kill counts three times in the Bosstiary, and your cooldown for it is reset.')
		. '</div><p class="lunaris-muted">New ones every day at the server save. In the game: say !events.</p>', 'today');

	// Weekly Raids
	$rows = [];
	foreach (Today::raids() as $raid) {
		$rows[] = [Ui::e($raid['day']), Ui::e($raid['time']), '<b>' . Ui::e($raid['title']) . '</b>', Ui::e($raid['place'])];
	}
	if ($rows) {
		$html .= Ui::box('Weekly Raids', '<div class="lunaris-raids">' . Ui::table($rows, ['Day', 'Time (' . Ui::e($zone) . ')', 'Raid', 'Where']) . '</div><p class="lunaris-muted">These raids come every week at these times. Other raids and world bosses come at random.</p>');
	}

	// How Events Work
	$html .= Ui::box('How Events Work', '<ul>'
		// "from January": the weekend of 19-20 December has none (D20; wording review W-05)
		. '<li>From January there is an event <b>every weekend</b>: Double XP &amp; Skill or Rapid Respawn on the first weekend of the month, then Double Bestiary, Fast Exercise and Forge Time.</li>'
		. '<li>Events begin and end at the <b>server save</b> (' . Ui::e($saveHour . ' ' . $zone) . ' time), usually from Friday to Monday.</li>'
		. '<li>The <b>full moon</b> rises over Grimvale from the 12th to the 15th of every month. On the 13th, Feroxa comes.</li>'
		. '<li>In the game, say <b>!events</b>. In the client, the <b>Event Schedule</b> on the login screen shows the same calendar.</li>'
		. '</ul>');

	return $html . '</div>' . Ui::localTimeScript();
})();
