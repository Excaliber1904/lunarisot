<?php
// Cloud T4-04 (2026-10-17): the website's server day matches the game's on the mornings the clocks change. The game
// counts a day from one server save (06:00) to the next by the clock (AntiBot.dayOf, data/libs/systems/anti_bot.lua,
// the Lua fixes chat's finding (205)) and writes lunaris_activity by it. The website took 6 hours of seconds off the
// time (Highscores::serverDay; the same sum on Admin > Anti-Bot and Admin > Economy): on 1 November from 05:00 to
// 06:00 EST it was already the new day (Experience Today empty, the week a day off), in March from 06:00 to 07:00 EDT
// still the day before. Pure logic: the PHP CLI, no server.
//   php deploy/tests/cloud_t4_server_day.php [Highscores.php to test]
//   (or CLOUD_T4_HIGHSCORES=<path>); base: git show 1ce50bcf:website/plugins/lunaris-rankings/lib/Highscores.php

require __DIR__ . '/cloud_t4_lib.php';

$highscores = cloud_t4_path(1, 'CLOUD_T4_HIGHSCORES', 'website/plugins/lunaris-rankings/lib/Highscores.php');
date_default_timezone_set('America/New_York'); // the site's zone (MyAAC's date_timezone), the VPS's and the game's

function configLua(string $key)
{
	return $key === 'globalServerSaveTime' ? '06:00:00' : null;
}
require cloud_t4_root() . '/website/system/functions_custom.php';
require $highscores;

// [the time, the server day the game writes then]
$cases = [
	['2026-10-17 05:59:59 EDT', '2026-10-16'],
	['2026-10-17 06:00:00 EDT', '2026-10-17'],
	['2026-11-01 01:30:00 EDT', '2026-10-31'], // before the clocks go back
	['2026-11-01 01:30:00 EST', '2026-10-31'], // the same hour again, after
	['2026-11-01 05:30:00 EST', '2026-10-31'],
	['2026-11-01 05:59:59 EST', '2026-10-31'],
	['2026-11-01 06:00:00 EST', '2026-11-01'],
	['2027-03-14 01:59:59 EST', '2027-03-13'], // before the clocks go forward
	['2027-03-14 05:59:59 EDT', '2027-03-13'],
	['2027-03-14 06:00:00 EDT', '2027-03-14'],
	['2027-03-14 06:30:00 EDT', '2027-03-14'],
	['2026-12-31 23:59:59 EST', '2026-12-31'],
	['2027-01-01 05:00:00 EST', '2026-12-31'], // across a year
	['2027-03-01 05:00:00 EST', '2027-02-28'], // across a month
];
foreach ($cases as [$at, $day]) {
	$got = \LunarisRankings\Highscores::serverDay(strtotime($at));
	cloud_t4_check($got === $day, "Highscores::serverDay($at) is $day (the game's day): $got");
}

cloud_t4_done('cloud_t4_server_day');
