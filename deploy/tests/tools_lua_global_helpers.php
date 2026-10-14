<?php
// No global helper function is defined differently in two datapack files while code calls it by name (quest lane 1,
// P0-H1, 2026-10-14; lesson L74): four files defined a global `spellCallback`, and each file's `onTargetTile` called
// whichever file loaded last: the gnomes' rockfall in the Gnome Deep Hub hit like a Soul War wave, and Soul War's waves
// like each other. (A function only named in `combat:setCallback(..., "name")` is bound when its file loads: those
// stay allowed, as the 100 runes' `onGetFormulaValues`.) Reads every .lua file of server/data and
// server/data-otservbr-global; a top-level `function name(` runs to the next line "end" at column 0.
//   tools\php\php.exe deploy\tests\tools_lua_global_helpers.php [--root=<folder>]   (in deploy\tests\tools-suite.ps1)
//   --root: check only this folder (to see the check fail on old copies)
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$roots = ["$R/server/data", "$R/server/data-otservbr-global"];
foreach ($argv as $a) {
	if (str_starts_with($a, '--root=')) {
		$roots = [substr($a, 7)];
	}
}

// names whose definitions differ in words but not in results (checked by reading them)
const EQUIVALENT = [
	// data/libs/functions/bit.lua (bit.bor) and bitwise_flags.lua (arithmetic): both set a flag's bit (2026-10-14)
	'setFlag' => true,
];

// [name => [[file, body], ...]] and the code of every file without its comments
function scan(array $roots): array
{
	$defs = [];
	$code = [];
	foreach ($roots as $root) {
		if (!is_dir($root)) {
			continue;
		}
		$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($root, FilesystemIterator::SKIP_DOTS));
		foreach ($it as $f) {
			if (strtolower($f->getExtension()) !== 'lua') {
				continue;
			}
			$path = str_replace('\\', '/', $f->getPathname());
			$lines = preg_split('/\r?\n/', (string)file_get_contents($path));
			$code[$path] = implode("\n", array_map(fn($l) => preg_replace('/--.*$/', '', $l), $lines));
			foreach ($lines as $i => $line) {
				if (!preg_match('/^function ([A-Za-z_]\w*)\s*\(/', $line, $m)) {
					continue;
				}
				$body = [$line];
				for ($j = $i + 1; $j < count($lines); $j++) {
					$body[] = $lines[$j];
					if (preg_match('/^end\b/', $lines[$j])) {
						break;
					}
				}
				$defs[$m[1]][] = [$path, preg_replace('/\s+/', ' ', implode("\n", $body))];
			}
		}
	}
	return [$defs, $code];
}

// the names defined in two files or more with different bodies and called by name somewhere
function clashes(array $defs, array $code): array
{
	$out = [];
	foreach ($defs as $name => $list) {
		$files = array_unique(array_column($list, 0));
		$bodies = array_unique(array_column($list, 1));
		if (count($files) < 2 || count($bodies) < 2) {
			continue;
		}
		if (isset(EQUIVALENT[$name])) {
			continue;
		}
		$called = false;
		foreach ($code as $text) {
			// a call or a value use (addEvent(name, ...)), not a definition (indented or local too), not a string
			if (preg_match('/(?<![\w.:"\'])' . preg_quote($name, '/') . '\s*[(,)]/', preg_replace('/^\s*(local\s+)?function\s+' . preg_quote($name, '/') . '\s*\(.*$/m', '', $text))) {
				$called = true;
				break;
			}
		}
		if ($called) {
			$out[$name] = $files;
		}
	}
	ksort($out);
	return $out;
}

$failed = 0;
// the check on a sample: two files' different helpers called by name are found; bound-by-name callbacks and identical
// copies are not
$tmp = sys_get_temp_dir() . '/tools_lua_global_helpers_' . getmypid();
@mkdir($tmp, 0777, true);
file_put_contents("$tmp/a.lua", "function helper(p)\n\treturn 1\nend\nfunction onTargetTile(c, p)\n\thelper(p)\nend\ncombat:setCallback(CALLBACK_PARAM_TARGETTILE, \"onTargetTile\")\nfunction same()\n\treturn 3\nend\n");
file_put_contents("$tmp/b.lua", "function helper(p)\n\treturn 2\nend\nfunction onTargetTile(c, p)\n\thelper(p)\n\treturn true\nend\ncombat:setCallback(CALLBACK_PARAM_TARGETTILE, \"onTargetTile\")\nfunction same()\n\treturn 3\nend\nsame()\n");
[$d, $c] = scan([$tmp]);
$found = clashes($d, $c);
$ok = array_keys($found) === ['helper'];
echo ($ok ? 'PASS' : 'FAIL') . " the check finds two files' different `helper` called by name, not the bound onTargetTile nor the identical `same`\n";
if (!$ok) {
	$failed++;
}
@unlink("$tmp/a.lua");
@unlink("$tmp/b.lua");
@rmdir($tmp);

[$defs, $code] = scan($roots);
foreach (clashes($defs, $code) as $name => $files) {
	echo "FAIL global `$name` is defined differently in " . count($files) . " files and called by name: " . implode(', ', array_map(fn($p) => str_replace(str_replace('\\', '/', $R) . '/', '', $p), $files)) . "\n";
	$failed++;
}
echo 'tools_lua_global_helpers: ' . count($code) . ' Lua files, ' . ($failed ? "$failed failed" : 'all passed') . "\n";
exit($failed ? 1 : 0);
