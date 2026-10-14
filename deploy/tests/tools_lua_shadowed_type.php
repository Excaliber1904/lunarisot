<?php
// No datapack function calls Lua's type() while a parameter of its own is named `type` (quest lane 1, P0-H1,
// 2026-10-14; lesson L72): the NPC callbacks' third parameter is the talk type, a number, and Gnomally's trade called
// type(...) inside such a callback ("attempt to call local 'type' (a number value)"): every token and renown trade
// failed. Reads every .lua file of server/data, server/data-otservbr-global and deploy/server-overrides; a function's
// body runs from its line to the first later line that is "end" at the function line's indentation (stylua's layout).
//   tools\php\php.exe deploy\tests\tools_lua_shadowed_type.php [--root=<folder>]   (in deploy\tests\tools-suite.ps1)
//   --root: check only this folder (to see the check fail on an old copy)
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$roots = ["$R/server/data", "$R/server/data-otservbr-global", "$R/deploy/server-overrides"];
foreach ($argv as $a) {
	if (str_starts_with($a, '--root=')) {
		$roots = [substr($a, 7)];
	}
}

// the hits in one file's text: [line number, function line]
function shadowedType(string $text): array
{
	$lines = preg_split('/\r?\n/', $text);
	$hits = [];
	foreach ($lines as $i => $line) {
		if (!preg_match('/^(\s*).*\bfunction\b[^(]*\(([^)]*)\)/', $line, $m)) {
			continue;
		}
		$params = array_map('trim', explode(',', $m[2]));
		if (!in_array('type', $params, true)) {
			continue;
		}
		$indent = $m[1];
		for ($j = $i + 1; $j < count($lines); $j++) {
			if (preg_match('/^' . preg_quote($indent, '/') . 'end\b/', $lines[$j])) {
				break;
			}
			$code = preg_replace('/--.*$/', '', $lines[$j]);
			if (preg_match('/(?<![\w.:])type\s*\(/', $code)) {
				$hits[] = [$j + 1, trim($line)];
				break;
			}
		}
	}
	return $hits;
}

$failed = 0;
$files = 0;
// the check itself, on a sample: Gnomally's old callback is found, a function without the parameter is not
$sample = "local function cb(npc, creature, type, message)\n\tif type(x) == \"table\" then\n\tend\nend\nlocal function ok(npc, creature, talkType, message)\n\tif type(x) == \"table\" then\n\tend\nend\n";
$found = shadowedType($sample);
echo (count($found) === 1 && $found[0][0] === 2 ? 'PASS' : 'FAIL') . " the check finds a sample's shadowed type() and passes its fixed twin\n";
if (!(count($found) === 1 && $found[0][0] === 2)) {
	$failed++;
}
foreach ($roots as $root) {
	if (!is_dir($root)) {
		continue;
	}
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($root, FilesystemIterator::SKIP_DOTS));
	foreach ($it as $f) {
		if (strtolower($f->getExtension()) !== 'lua') {
			continue;
		}
		$files++;
		foreach (shadowedType((string)file_get_contents($f->getPathname())) as [$n, $fn]) {
			echo "FAIL " . str_replace('\\', '/', substr($f->getPathname(), strlen($R) + 1)) . ":$n calls type() inside \"$fn\"\n";
			$failed++;
		}
	}
}
echo "tools_lua_shadowed_type: $files Lua files, " . ($failed ? "$failed failed" : 'all passed') . "\n";
exit($failed ? 1 : 0);
