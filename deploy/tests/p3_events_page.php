<?php
// Phase 3 (#2): the website's Event Schedule (/events) and the "today" box (website/plugins/lunaris-events,
// templates/tibiacom/boxes/events.php; the header monster went with the Phase 5 theme). Checks the calendar reader
// against the real events.json, the page's sections, month choice and navigation, today's boosts and the weekly raids
// against the database, the box and the menu link. Needs the website and the database.
//   tools\php\php.exe deploy\tests\p3_events_page.php
$root = dirname(__DIR__, 2);
require $root . '/website/plugins/lunaris-events/lib/EventCalendar.php';
use LunarisEvents\EventCalendar;

date_default_timezone_set('America/New_York'); // the website's own setting (setup/myaac-bootstrap.php)
$failed = 0;
function check(bool $ok, string $text): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
}
function get(string $path): array
{
	$ctx = stream_context_create(['http' => ['timeout' => 30, 'ignore_errors' => true]]);
	$body = @file_get_contents('http://127.0.0.1:8080' . $path, false, $ctx);
	return [$http_response_header[0] ?? 'no answer', (string)$body];
}
function between(string $html, string $from, string $to): string
{
	$a = strpos($html, $from);
	if ($a === false) {
		return '';
	}
	$b = strpos($html, $to, $a + strlen($from));
	return substr($html, $a, ($b === false ? strlen($html) : $b) - $a);
}

// the reader, like Canary and like the game's EventCalendar
$file = $root . '/server/data/json/eventscheduler/events.json';
$events = EventCalendar::events($file);
$count = substr_count((string)file_get_contents($file), '"name"');
check(count($events) === $count && $events[0]['name'] === 'LunarisOT Launch' && $events[0]['start'] === mktime(0, 0, 0, 12, 12, 2026), sprintf('%d of %d events read; first the launch, Sat 12 Dec 00:00', count($events), $count));
$byName = [];
foreach ($events as $e) {
	$byName[$e['name']] ??= $e;
}
check(EventCalendar::effects($byName['Double Bestiary']) === ['Respawn 1.5 times faster', 'Bestiary kills count double', 'Bosstiary kills count double'], 'Double Bestiary: the same effect wording as !events');
check(EventCalendar::effects($byName['Holiday Double XP & Skill']) === ['+100% experience', 'Skills twice as fast'] && EventCalendar::effects($byName['Fast Respawn']) === ['Respawn twice as fast'], 'Double XP & Skill and Fast Respawn wording');
check($byName['Full Moon']['text'] === 'The full moon rises over Grimvale, and its bandits turn into were-creatures.', "an event's own text, without dates and the closing note");
$jan9 = mktime(12, 0, 0, 1, 9, 2027);
check(array_column(EventCalendar::active($jan9, $events), 'name') === ['Rapid Respawn'] && array_column(EventCalendar::upcoming($jan9, 2, $events), 'name') === ['Full Moon', 'Feroxa'], '9 Jan: Rapid Respawn on, then the Full Moon and Feroxa');

// the page
[$status, $html] = get('/events');
check(str_contains($status, '200'), "GET /events: $status");
foreach (['Happening Now', 'Event Schedule', 'Coming Up', 'Today&#039;s Boosts', 'Weekly Raids', 'How Events Work'] as $section) {
	check(str_contains($html, $section), "the page has '" . html_entity_decode($section, ENT_QUOTES) . "'");
}
$now = time();
$next = EventCalendar::current($now, $events)[0] ?? null;
$expected = $next && $next['start'] >= strtotime('+1 month', mktime(0, 0, 0, (int)date('n'), 1)) ? date('F Y', $next['start']) : date('F Y');
check(str_contains($html, '<span>' . $expected . '</span>'), "it opens on $expected (this month, or the next event's when this month has none)");
// the mark of an event that starts or ends at that day's server save: a small crescent (it was a "*")
check(str_contains($html, '&#9789;</span>LunarisOT Launch</div>') || !str_contains($expected, 'December 2026'), 'the launch is marked on its day');
[, $jan] = get('/events?month=2027-01');
$grid = between($jan, '<table class="lunaris-grid">', '</table>');
check(str_contains($jan, '<span>January 2027</span>') && preg_match_all('#(>|&\#9789;</span>)Rapid Respawn</div>#', $grid) === 4 && str_contains($grid, '&#9789;</span>Feroxa</div>'), '?month=2027-01: January, Rapid Respawn on 8-11 Jan, Feroxa marked');
[$badStatus, $bad] = get('/events?month=2027-13');
check(str_contains($badStatus, '200') && str_contains($bad, '<span>' . $expected . '</span>'), 'a wrong month falls back to the default');
$coming = between($html, 'Coming Up', 'Today&#039;s Boosts');
$wanted = array_column(EventCalendar::upcoming($now, 3, $events), 'name');
$found = array_filter($wanted, fn($n) => str_contains($coming, '<b>' . htmlspecialchars($n, ENT_QUOTES) . '</b>'));
check(count($wanted) > 0 && count($found) === count($wanted), 'Coming Up lists the next events: ' . implode(', ', $wanted));
check(preg_match_all('/<time class="lunaris-time" datetime="\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d[-+]\d\d:\d\d"/', $html) >= 10 && str_contains($html, 'your time: '), 'times carry their exact moment, and the page shows visitors their own time');

// today's boosts and raids against the database
$lua = (string)file_get_contents($root . '/server/config.lua');
preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $lua, $m);
$db = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$creatureRow = $db->query('SELECT * FROM boosted_creature')->fetch(PDO::FETCH_ASSOC) ?: [];
$bossRow = $db->query('SELECT * FROM boosted_boss')->fetch(PDO::FETCH_ASSOC) ?: [];
$creature = (string)($creatureRow['boostname'] ?? '');
$boss = (string)($bossRow['boostname'] ?? '');
// both always pictured (tibiaot_creature_image: item-shaped creatures too since 2026-10-02, e.g. Brain Head), and from
// our own animated picture when the client draws one
$pictures = 2;
$animatedOf = fn(array $row): string => 'images/monsters/animated/' . rawurlencode(strtolower(str_replace(' ', '', (string)($row['boostname'] ?? '')))) . '.gif';
$boosts = between($html, 'Today&#039;s Boosts', 'Weekly Raids');
check($creature !== '' && str_contains($boosts, '>' . htmlspecialchars($creature, ENT_QUOTES) . '</a>') && str_contains($boosts, '>' . htmlspecialchars($boss, ENT_QUOTES) . '</a>') && substr_count($boosts, '<img src=') === $pictures, "today's boosts with links and $pictures picture(s): $creature, $boss");
foreach ([$creatureRow, $bossRow] as $row) {
	$src = $animatedOf($row);
	if (is_file($root . '/website/' . rawurldecode($src))) {
		check(str_contains($boosts, 'src="' . $src . '"'), (string)$row['boostname'] . ': its animated picture');
	}
}
$raids = $db->query('SELECT title FROM lunaris_raid_schedule ORDER BY position')->fetchAll(PDO::FETCH_COLUMN);
$raidBox = between($html, 'Weekly Raids', 'How Events Work');
check(count($raids) === 6 && count(array_filter(array_unique($raids), fn($r) => str_contains($raidBox, '<b>' . htmlspecialchars($r, ENT_QUOTES) . '</b>'))) === count(array_unique($raids)) && str_contains($raidBox, 'Lich Hell'), 'the weekly raids from the game (' . count($raids) . ')');

// the box and the menu
[, $home] = get('/');
$box = between($home, '<div id="LunarisTodayBox">', '</section>');
check($box !== '' && str_contains($box, htmlspecialchars($creature, ENT_QUOTES)) && str_contains($box, htmlspecialchars($boss, ENT_QUOTES)) && str_contains($box, 'Event Schedule &raquo;'), 'the front page has the today box: boosts, the next event, the link');
check(str_contains($box, $next && $next['start'] <= $now ? 'Event On Now' : 'Next Event') && ($next === null || str_contains($box, htmlspecialchars($next['name'], ENT_QUOTES))), 'the box names the event on now or the next one');
check(preg_match_all('#<a class="lx-today__link" href="[^"]*monsters\?name=[^"]+">#', $box) === 2 && str_contains($box, 'name=' . urlencode($creature) . '"') && str_contains($box, 'name=' . urlencode($boss) . '"'), "the box links both boosts to their creature pages");
check((bool)preg_match("#<a href=['\"][^'\"]*/events['\"][^>]*>\s*(<[^>]+>\s*)*Event Schedule#", $home), 'the menu links the Event Schedule');

echo $failed ? "$failed check(s) failed\n" : "The Event Schedule page is correct\n";
exit($failed ? 1 : 0);
