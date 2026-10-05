<?php
/**
 * Writes the game's copy of the website's name rules (owner, 2026-10-04, D76/D77: the Store's Name Change, namelock
 * renames and hireling names follow the website's rules): the lists of website/plugins/lunaris-site/lib/NameFilter.php
 * and the defaults of Create Character's name settings (website/system/settings.php), as a Lua table in
 * data/libs/gamestore/name_rules_lists.lua, in server/ and in deploy/server-overrides/. The reading of names is ported
 * by hand (data/libs/gamestore/name_rules.lua); deploy/tests/p5_name_rules_game.php proves both give the website's
 * answers.
 *
 *   tools\php\php.exe tools\name-rules-lua.php           write both copies
 *   tools\php\php.exe tools\name-rules-lua.php --check   exit 1 when a copy is missing or out of date
 */

$root = dirname(__DIR__);
$targets = ["$root/server/data/libs/gamestore/name_rules_lists.lua", "$root/deploy/server-overrides/data/libs/gamestore/name_rules_lists.lua"];

define('MYAAC', true);
require "$root/website/plugins/lunaris-site/lib/NameFilter.php";
$c = (new ReflectionClass(\LunarisSite\NameFilter::class))->getConstants();

if (!preg_match('/^\(\?:(.+)\)\?$/', (string)$c['ENDINGS'], $m)) {
	fwrite(STDERR, "NameFilter::ENDINGS has an unexpected form: {$c['ENDINGS']}\n");
	exit(2);
}
$endings = array_merge([''], explode('|', $m[1]));

// Create Character's name settings, as MyAAC stores them (the value Admin > Settings would save): the game reads the
// database's value when there is one (myaac_settings), otherwise this default
$settingsFile = (string)file_get_contents("$root/website/system/settings.php");
$settingKeys = ['create_character_name_min_length', 'create_character_name_max_length', 'create_character_name_blocked_prefix',
	'create_character_name_blocked_names', 'create_character_name_blocked_words', 'create_character_name_require_vowels',
	'create_character_name_monsters_check', 'create_character_name_spells_check', 'create_character_name_npc_check'];
$settings = [];
foreach ($settingKeys as $key) {
	$at = strpos($settingsFile, "'$key' => [");
	if ($at === false || !preg_match('/\'default\'\s*=>\s*(\'(?:[^\'\\\\]|\\\\.)*\'|"(?:[^"\\\\]|\\\\.)*"|true|false|-?\d+)\s*,/', $settingsFile, $d, 0, $at)) {
		fwrite(STDERR, "website/system/settings.php: no default found for $key\n");
		exit(2);
	}
	$literal = $d[1];
	$settings[$key] = match (true) {
		$literal === 'true', $literal === 'false' => $literal,
		$literal[0] === "'" => str_replace(["\\'", '\\\\'], ["'", '\\'], substr($literal, 1, -1)),
		$literal[0] === '"' => stripcslashes(substr($literal, 1, -1)),
		default => $literal,
	};
}
// ...and where our bootstrap sets one (setup/myaac-bootstrap.php apply_tibiaot_settings: names 3 to 29 characters), its
// value, as every install has it
$bootstrap = (string)file_get_contents("$root/setup/myaac-bootstrap.php");
foreach ($settingKeys as $key) {
	if (preg_match('/\'' . preg_quote($key, '/') . '\'\s*=>\s*\'([^\']*)\'/', $bootstrap, $b)) {
		$settings[$key] = $b[1];
	}
}

$lua = static fn(string $s): string => '"' . addcslashes($s, "\\\"\n\r\t") . '"';
$list = static function (string $name, array $items) use ($lua): string {
	$lines = [];
	$line = "\t$name = {";
	foreach ($items as $item) {
		$piece = ' ' . $lua((string)$item) . ',';
		if (strlen($line) + strlen($piece) > 118) {
			$lines[] = $line;
			$line = "\t\t" . ltrim($piece);
		} else {
			$line .= $piece;
		}
	}
	$lines[] = rtrim($line, ',') . ' },';
	return implode("\n", $lines);
};
$map = static function (string $name, array $pairs, bool $onePerLine = false) use ($lua): string {
	$lines = [];
	$line = "\t$name = {";
	foreach ($pairs as $k => $v) {
		$piece = ' [' . $lua((string)$k) . '] = ' . $lua((string)$v) . ',';
		if ($onePerLine || strlen($line) + strlen($piece) > 118) {
			$lines[] = $line;
			$line = "\t\t" . ltrim($piece);
		} else {
			$line .= $piece;
		}
	}
	$lines[] = $onePerLine ? $line : rtrim($line, ',') . ' },';
	if ($onePerLine) {
		$lines[] = "\t},";
	}
	return implode("\n", $lines);
};

$out = [];
$out[] = '-- Made by tools/name-rules-lua.php from website/plugins/lunaris-site/lib/NameFilter.php (the name rules) and';
$out[] = '-- website/system/settings.php (the defaults of Create Character\'s name settings): don\'t edit it by hand. After a';
$out[] = '-- change there, run: tools\\php\\php.exe tools\\name-rules-lua.php (deploy/tests/p5_name_rules_game.php checks it).';
$out[] = 'return {';
$out[] = "\tSTAFF_MESSAGE = " . $lua($c['STAFF_MESSAGE']) . ',';
$out[] = "\tVULGAR_MESSAGE = " . $lua($c['VULGAR_MESSAGE']) . ',';
foreach (['STAFF', 'STAFF_START', 'STAFF_END', 'STAFF_INSIDE', 'STAFF_JOINED', 'STAFF_ALLOWED', 'ANY', 'WORD', 'START', 'END', 'EDGE', 'RAW_ANY',
	'RAW_WORD', 'ALLOWED'] as $name) {
	$out[] = $list($name, $c[$name]);
}
$out[] = $map('NOT_BEFORE', $c['NOT_BEFORE']);
$out[] = $map('DIGITS', $c['DIGITS']);
$out[] = $list('ENDINGS', $endings);
$out[] = $map('SETTINGS', $settings, true);
$out[] = '}';
$content = implode("\n", $out) . "\n";

$check = in_array('--check', $argv, true);
$stale = [];
foreach ($targets as $target) {
	$current = is_file($target) ? str_replace("\r\n", "\n", (string)file_get_contents($target)) : null;
	if ($current === $content) {
		continue;
	}
	if ($check) {
		$stale[] = substr($target, strlen($root) + 1) . ($current === null ? ' (missing)' : ' (out of date)');
		continue;
	}
	if (!is_dir(dirname($target))) {
		mkdir(dirname($target), 0777, true);
	}
	file_put_contents($target, $content);
	echo 'wrote ', substr($target, strlen($root) + 1), "\n";
}
if ($check) {
	if ($stale) {
		echo 'The game\'s copy of the name rules is stale: ', implode(', ', $stale), ". Run: tools\\php\\php.exe tools\\name-rules-lua.php\n";
		exit(1);
	}
	echo "The game's copy of the name rules is current (", count($targets), " files).\n";
}
