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
	$zone = EventCalendar::zone();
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
		return '<div class="lunaris-chip" style="background:' . Ui::e($e['light']) . ';border-left-color:' . Ui::e($e['dark']) . '" title="' . Ui::e($tip) . '">' . $mark . Ui::e($e['name']) . '</div>';
	};

	$html = '<style>
.lunaris-events p { margin: 4px 0 8px; }
.lunaris-events ul { margin: 4px 0 4px 18px; padding: 0; }
.lunaris-grid { width: 100%; border-collapse: separate; border-spacing: 1px; table-layout: fixed; }
.lunaris-grid th { background: #505050; color: #fff; font-size: 11px; padding: 3px; }
.lunaris-grid td { vertical-align: top; height: 62px; padding: 2px; background: #F1E0C6; font-size: 10px; }
.lunaris-grid td.other { background: #E2D2B4; color: #8a7b62; }
.lunaris-grid td.today { box-shadow: inset 0 0 0 2px #7a1f1f; }
.lunaris-grid .day { font-weight: bold; font-size: 11px; margin-bottom: 1px; }
.lunaris-chip { color: #fff; border-left: 3px solid; padding: 1px 3px; margin: 1px 0; border-radius: 2px; line-height: 1.2; overflow-wrap: anywhere; cursor: help; text-shadow: 1px 1px 0 rgba(0,0,0,.4); }
.lunaris-nav { display: flex; justify-content: space-between; align-items: center; margin-bottom: 6px; font-weight: bold; }
.lunaris-now { border-left: 4px solid; padding: 6px 8px; margin-bottom: 6px; background: #F1E0C6; }
.lunaris-now b { font-size: 13px; }
.lunaris-local { color: #6b5a3e; font-size: 10px; }
.lunaris-boosts { display: flex; gap: 8px; }
.lunaris-boost { flex: 1; text-align: center; background: #F1E0C6; padding: 8px; }
.lunaris-boost img { width: 64px; height: 64px; object-fit: scale-down; image-rendering: pixelated; }
.lunaris-muted { color: #6b5a3e; font-size: 10px; }
</style><div class="lunaris-events">';

	// Happening Now
	$active = EventCalendar::active($now, $events);
	$body = '';
	foreach ($active as $e) {
		$body .= '<div class="lunaris-now" style="border-left-color:' . Ui::e($e['light']) . '"><b>' . Ui::e($e['name']) . '</b><br/>'
			. Ui::e(EventCalendar::summary($e)) . '<br/><span class="lunaris-muted">Until ' . Ui::time($e['end']) . ' ' . Ui::e($zone) . '</span></div>';
	}
	if (!$active) {
		$next = EventCalendar::upcoming($now, 1, $events)[0] ?? null;
		$body = '<p>No event is on right now.' . ($next ? ' The next one is <b>' . Ui::e($next['name']) . '</b>, from ' . Ui::time($next['start']) . ' ' . Ui::e($zone) . '.' : '') . '</p>';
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
			foreach ($events as $e) {
				if ($e['start'] < $dayEnd && $e['end'] > $day) {
					$edge = ($e['start'] >= $day && $e['start'] < $dayEnd) || ($e['end'] > $day && $e['end'] <= $dayEnd);
					$grid .= $chip($e, $edge ? '*' : '');
				}
			}
			$grid .= '</td>';
			$day = $dayEnd;
		}
		$grid .= '</tr>';
	}
	$grid .= '</table><p class="lunaris-muted">* The event starts or ends at the server save of that day (' . Ui::e($saveHour . ' ' . $zone) . '). Hover over an event for its details.</p>';
	$html .= Ui::box('Event Schedule', $grid, 'calendar');

	// Coming Up
	$rows = [];
	foreach (EventCalendar::upcoming($now, 10, $events) as $e) {
		$when = $e['end'] - $e['start'] <= 86400 ? Ui::time($e['start']) : Ui::time($e['start']) . '<br/>to ' . Ui::time($e['end']);
		$rows[] = [$when, '<b>' . Ui::e($e['name']) . '</b>', Ui::e(EventCalendar::summary($e))];
	}
	$html .= Ui::box('Coming Up', $rows ? Ui::table($rows, ['When (' . Ui::e($zone) . ')', 'Event', 'What it does'], ['36%', '22%']) : '<p>Nothing planned yet.</p>');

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
		. $boost(Today::boss(), 'Boosted Boss', 'More loot, three bosstiary kills per kill, and your cooldown is reset.')
		. '</div><p class="lunaris-muted">New ones every day at the server save. In the game: say !events.</p>', 'today');

	// Weekly Raids
	$rows = [];
	foreach (Today::raids() as $raid) {
		$rows[] = [Ui::e($raid['day']), Ui::e($raid['time']), '<b>' . Ui::e($raid['title']) . '</b>', Ui::e($raid['place'])];
	}
	if ($rows) {
		$html .= Ui::box('Weekly Raids', Ui::table($rows, ['Day', 'Time (' . Ui::e($zone) . ')', 'Raid', 'Where']) . '<p class="lunaris-muted">These raids come every week at these times. Other raids and world bosses come at random.</p>');
	}

	// How Events Work
	$html .= Ui::box('How Events Work', '<ul>'
		. '<li>There is an event <b>every weekend</b>: Double XP &amp; Skill or Rapid Respawn on the first weekend of the month, then Double Bestiary, Fast Exercise and Forge Time.</li>'
		. '<li>Events begin and end at the <b>server save</b> (' . Ui::e($saveHour . ' ' . $zone) . '), usually from Friday to Monday.</li>'
		. '<li>The <b>full moon</b> rises over Grimvale from the 12th to the 15th of every month. On the 13th, Feroxa comes.</li>'
		. '<li>In the game, say <b>!events</b>. In the client, the <b>Event Schedule</b> on the login screen shows the same calendar.</li>'
		. '</ul>');

	return $html . '</div>' . Ui::localTimeScript();
})();
