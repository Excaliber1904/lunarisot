<?php
// Cloud T4-08 (2026-10-17): a guild page never crashes on a field sent as an array. index.php drops array values of
// the plain-text fields every public page reads (Phase 5), but not the guild pages' own: `?subtopic=guilds&action=
// show&guild[]=x` (and every other guild action: invite, leave, kick_player, manager, ...) ran urldecode() on an array,
// a TypeError, a blank 500, no login needed; `player[]` on pass_leadership the same, and rank_name, nick, description
// and motd (POST with the page's token) likewise. Runs index.php's own guard (the block read from the file) and checks
// every field the guild pages read through a string function. PHP CLI only.
//   php deploy/tests/cloud_t4_guild_arrays.php [index.php to test]
//   (or CLOUD_T4_INDEX=<path>); base: git show 1ce50bcf:website/index.php

require __DIR__ . '/cloud_t4_lib.php';

$index = cloud_t4_path(1, 'CLOUD_T4_INDEX', 'website/index.php');
$guilds = cloud_t4_root() . '/website/system/pages/guilds/';

// the guard: index.php's foreach over the plain-text fields, as it is in the file
if (!preg_match('/\nforeach \(\[\'p\', \'subtopic\'.*?\nunset\(\$field\);/s', (string)file_get_contents($index), $m)) {
	cloud_t4_check(false, 'index.php has its guard of plain-text fields');
	cloud_t4_done('cloud_t4_guild_arrays');
}
$guard = $m[0];
/** index.php's guard on these request fields, in a scope of its own (it uses and unsets $field). */
$runGuard = static function (array $fields) use ($guard): void {
	$_GET = $_POST = $_REQUEST = $fields;
	eval($guard);
};

// the fields the guild pages hand to a string function (urldecode, stripslashes, trim, substr) or keep as a string
$fields = [];
foreach (glob($guilds . '*.php') as $file) {
	$code = (string)file_get_contents($file);
	preg_match_all('/(?:urldecode|stripslashes|trim|substr)\(\$_(?:REQUEST|POST|GET)\[\'(\w+)\'\]/', $code, $a);
	preg_match_all('/=\s*\$_(?:REQUEST|POST|GET)\[\'(\w+)\'\]\s*\?\?\s*null;/i', $code, $b);
	foreach (array_merge($a[1], $b[1]) as $field) {
		$fields[$field][] = basename($file);
	}
}
ksort($fields);
cloud_t4_check(isset($fields['guild'], $fields['player'], $fields['rank_name']), 'the guild pages\' text fields found: ' . implode(', ', array_keys($fields)));

try {
	urldecode(['x']);
	$typeError = false;
} catch (TypeError) {
	$typeError = true;
}
cloud_t4_check($typeError, 'urldecode() of an array is a TypeError on this PHP (' . PHP_VERSION . '): the blank 500');

foreach ($fields as $key => $files) {
	$runGuard([$key => ['x']]);
	cloud_t4_check(!isset($_GET[$key]) && !isset($_POST[$key]) && !isset($_REQUEST[$key]),
		"\"{$key}[]=x\" never reaches " . implode(', ', array_unique($files)));
}

// plain strings still pass
$runGuard(['guild' => 'Moon Riders', 'player' => 'Aldo']);
cloud_t4_check(($_REQUEST['guild'] ?? null) === 'Moon Riders' && ($_GET['player'] ?? null) === 'Aldo', 'a guild name and a player name as text pass');

cloud_t4_done('cloud_t4_guild_arrays');
