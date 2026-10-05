<?php
// The name rules are not too strict (owner, 2026-10-04: "not too restrictive", then "check thoroughly ... so players cant
// just immitate staff or create offenssive names"): thousands of innocent names must pass
// website/plugins/lunaris-site/lib/NameFilter.php. Four lists: real first names and surnames (English, Portuguese,
// Spanish, Polish, German, Swedish) with words known to trip filters, every NPC and every creature name of the server
// (read from server/data-otservbr-global, so new ones count too), and every single word of the name ideas. The few names
// refused on purpose are listed below, so a change either way is noticed. deploy/tests/p5_name_rules.php checks the
// other side: the staff look-alikes and offensive tricks that must be refused. No server or database needed.
//   tools\php\php.exe deploy\tests\p5_name_corpus.php
$root = dirname(__DIR__, 2);
$failed = 0;
$passed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}

define('MYAAC', true);
require "$root/website/plugins/lunaris-site/lib/NameFilter.php";
require "$root/website/plugins/lunaris-site/lib/NameIdeas.php";
use LunarisSite\NameFilter;
use LunarisSite\NameIdeas;
$samples = require __DIR__ . '/name_samples.php';
// [the names, the ones refused on purpose (each: why)]
$lists = [
	'real first names, surnames and words known to trip filters' => [$samples['real'], [
		'Dick' => 'WORD dick', 'Cumming' => 'cum + ing', 'Shitara' => 'START shit', 'Dyke' => 'a slur', 'Coon' => 'a slur',
		'Dikshit' => 'END shit', 'Fuka' => 'fuk + a',
	]],
	'NPC names (server/data-otservbr-global/npc)' => [$samples['npcs'], [
		'Test Server' => 'staff word server',
	]],
	'creature names (server/data-otservbr-global/monster)' => [$samples['creatures'], [
		'Snake God Essence' => 'staff word god', 'The False God' => 'staff word god', 'Hacker' => 'Tibia\'s Rule 1d: hack',
	]],
	'every single word of the name ideas' => [array_merge(NameIdeas::MALE, NameIdeas::FEMALE, NameIdeas::FAMILY, NameIdeas::NICKNAMES), []],
];
foreach ($lists as $label => [$names, $onPurpose]) {
	$refused = array_values(array_filter($names, static fn(string $n): bool => NameFilter::check($n) !== null));
	$unexpected = array_diff($refused, array_keys($onPurpose));
	$nowPassing = array_diff(array_keys($onPurpose), $refused);
	check(count($names) > 50 && !$unexpected && !$nowPassing, sprintf('%s: %d names, %d pass%s%s%s', $label, count($names), count($names) - count($refused),
		$onPurpose ? '; refused on purpose: ' . implode(', ', array_map(static fn($n, $why) => "$n ($why)", array_keys($onPurpose), $onPurpose)) : '',
		$unexpected ? '; REFUSED: ' . implode(', ', $unexpected) : '', $nowPassing ? '; NOW PASSING: ' . implode(', ', $nowPassing) : ''));
}

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
