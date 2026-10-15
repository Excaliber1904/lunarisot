<?php
// Phase 3 (#2): the client's Hint panel (config.ini hintsUrl -> /client/hints, website/plugins/lunaris-client).
// Checks the hint list against a test calendar at fixed times (next events first and often, what is on now, past
// events gone, real Tibia's { title, richText } format), the real calendar and tips, and the live website address.
//   tools\php\php.exe deploy\tests\p3_client_hints.php
$root = dirname(__DIR__, 2);
require $root . '/website/plugins/lunaris-client/lib/Hints.php';
use LunarisClient\Hints;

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

$event = fn($name, $start, $end) => ['name' => $name, 'startdate' => $start, 'enddate' => $end, 'starthour' => '06:00', 'endhour' => '06:00', 'description' => "$name text."];
$file = tempnam(sys_get_temp_dir(), 'hints');
file_put_contents($file, json_encode(['events' => [
	$event('Past', '01/01/2027', '01/04/2027'),
	$event('Later', '02/05/2027', '02/08/2027'),
	$event('Now', '01/15/2027', '01/18/2027'),
	$event('Soon', '01/22/2027', '01/25/2027'),
	['name' => 'Bad date', 'startdate' => '2027-01-20', 'enddate' => '01/21/2027', 'description' => 'x'],
]]));
$now = mktime(12, 0, 0, 1, 16, 2027);
$hints = Hints::build($file, $now);
$events = array_values(array_filter($hints, fn($h) => in_array($h['title'], ['Next Event', 'Happening Now'], true)));
check($hints[0] === ['title' => 'Happening Now', 'richText' => 'Now: Now text.'], 'first hint: the event on now ("' . $hints[0]['richText'] . '")');
check($hints[1]['richText'] === 'Soon: Soon text.' && $hints[2]['richText'] === 'Later: Later text.', 'then the next events, soonest first');
check(!array_filter($hints, fn($h) => str_starts_with($h['richText'], 'Past') || str_starts_with($h['richText'], 'Bad')), 'past events and dates Canary cannot read are left out');
$gap = 0;
$maxGap = 0;
foreach (array_slice($hints, 3) as $h) {
	$gap = in_array($h['title'], ['Next Event', 'Happening Now'], true) ? 0 : $gap + 1;
	$maxGap = max($maxGap, $gap);
}
check($maxGap <= 2, "an event hint after at most two tips (longest run of tips: $maxGap)");
check(count($hints) === 3 + count(Hints::TIPS) + intdiv(count(Hints::TIPS), 2), count($hints) . ' hints in all: 3 events first, every tip, events between them');
check(Hints::build($file, mktime(12, 0, 0, 3, 1, 2027)) === array_map(fn($t) => ['title' => $t[0], 'richText' => $t[1]], Hints::TIPS), 'with no event left, only the tips');
unlink($file);

// every hint is real Tibia's format and short enough for the panel
$real = Hints::build($root . '/server/data/json/eventscheduler/events.json', mktime(12, 0, 0, 9, 28, 2026));
$format = true;
foreach ($real as $h) {
	$format = $format && array_keys($h) === ['title', 'richText'] && $h['title'] !== '' && $h['richText'] !== '' && mb_strlen($h['richText']) <= 330;
}
check($format, count($real) . ' hints from the real calendar: { title, richText }, each at most 330 letters');
check(str_starts_with($real[0]['richText'], 'LunarisOT Launch: Sat 12 Dec'), 'before the launch the first hint is the launch: "' . $real[0]['richText'] . '"');
check(!array_filter($real, fn($h) => stripos($h['richText'] . $h['title'], 'tibia.com') !== false || stripos($h['richText'], 'cipsoft') !== false), 'no hint sends players to tibia.com');

// the live address the client uses (needs the website running)
$ctx = stream_context_create(['http' => ['timeout' => 20, 'ignore_errors' => true]]);
$body = @file_get_contents('http://127.0.0.1:8080/client/hints', false, $ctx);
$status = isset($http_response_header[0]) ? $http_response_header[0] : 'no answer';
$live = $body !== false ? json_decode($body, true) : null;
check(str_contains($status, '200') && is_array($live) && count($live) === count(Hints::build($root . '/server/data/json/eventscheduler/events.json', time())), "GET /client/hints: $status, " . (is_array($live) ? count($live) : 0) . ' hints');
$types = array_filter($http_response_header ?? [], fn($h) => stripos($h, 'Content-Type: application/json') === 0);
check((bool)$types, 'served as JSON');

// the client we ship reads them from the website (playtest chat B, 2026-10-14: since the owner's D104 the Lunaris Client
// is the only one; the Standard Client's zip, whose config.ini set hintsUrl, is no longer built)
$build = file_get_contents($root . '/deploy/ltc/build-ltc.ps1');
check(str_contains($build, 'hints = `"$WebsiteUrl/client/hints`"'), 'the Lunaris Client points its hints at the website (build-ltc.ps1)');

echo $failed ? "$failed check(s) failed\n" : "The Hint panel is correct\n";
exit($failed ? 1 : 0);
