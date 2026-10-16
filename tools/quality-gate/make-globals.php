<?php
// Writes tools/quality-gate/luacheckrc.lua, the quality gate's luacheck config for the datapack (part B of
// deploy/QUALITY-GATE-CHAT-PROMPT.md), with its globals list GENERATED, never typed by hand, from four sources:
//   1. Canary's own API documentation, server\docs\lua-api\lua_api.json (its classes; git-ignored, written by a Canary
//      start while generateLuaApiDocs was on: read as it is, never regenerated for this);
//   2. the engine's constants as the quest audit reads them (tools/quest-audit's qaEngineConstants: the run writes
//      <out>\lua\engine-constants.lua; run here with --out in a temporary folder and --no-log);
//   3. the names Canary registers for Lua in server\src (lua_register, registerGlobalMethod, registerGlobalBoolean,
//      registerGlobalVariable, registerTable, registerClass, registerSharedClass, lua_setglobal: addEvent,
//      doTargetCombatHealth, configKeys ...), read only;
//   4. the datapack's own globals: every name a file of server\data or server\data-otservbr-global sets as a global
//      (luacheck's W111 pass, the way deploy\ltc\check-lua.ps1 builds the client's list).
//   tools\php\php.exe tools\quality-gate\make-globals.php [--check]
// --check writes nothing: exit 1 when the config in the repository differs from what the sources give now (a new global
// in the datapack, a new engine function). Run it again after such a change, then refresh the baseline
// (tools\php\php.exe tools\quality-gate\luacheck-baseline.php --write).

declare(strict_types=1);
$ROOT = str_replace('\\', '/', dirname(__DIR__, 2));
$PHP = PHP_BINARY;
$LUACHECK = "$ROOT/tools/luacheck/luacheck.exe";
$OUTFILE = "$ROOT/tools/quality-gate/luacheckrc.lua";
$check = in_array('--check', $argv, true);

$tmp = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/make-globals-' . getmypid();
@mkdir($tmp, 0777, true);
register_shutdown_function(function () use ($tmp) {
	if (!is_dir($tmp)) return;
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($tmp, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST);
	foreach ($it as $f) $f->isDir() ? @rmdir($f->getPathname()) : @unlink($f->getPathname());
	@rmdir($tmp);
});

function run(array $cmd, string $log): int
{
	global $ROOT;
	$p = proc_open($cmd, [0 => ['pipe', 'r'], 1 => ['file', $log, 'w'], 2 => ['redirect', 1]], $pipes, $ROOT);
	fclose($pipes[0]);
	return proc_close($p);
}

$names = [];
$from = [];
$add = function (string $n, string $src) use (&$names, &$from) {
	if (!preg_match('/^[A-Za-z_][A-Za-z0-9_]*$/', $n)) return;
	if (!isset($names[$n])) { $names[$n] = true; $from[$src] = ($from[$src] ?? 0) + 1; }
};

// 1. lua_api.json
$api = "$ROOT/server/docs/lua-api/lua_api.json";
$j = is_file($api) ? json_decode((string)file_get_contents($api), true) : null;
if (!is_array($j) || !isset($j['classes'])) { fwrite(STDERR, "make-globals: cannot read $api (classes)\n"); exit(2); }
foreach (array_keys($j['classes']) as $c) $add($c, 'lua_api.json');
foreach (array_keys($j['classParents'] ?? []) as $c) $add($c, 'lua_api.json');
foreach ($j['globals'] ?? [] as $g) $add(is_array($g) ? (string)($g['name'] ?? '') : (string)$g, 'lua_api.json');

// 2. the engine's constants (quest-audit's qaEngineConstants)
$qa = "$tmp/qa";
$rc = run([$PHP, "$ROOT/tools/quest-audit/quest-audit.php", "--out=$qa", '--no-log'], "$tmp/qa.txt");
$consts = "$qa/lua/engine-constants.lua";
if (!is_file($consts)) { fwrite(STDERR, "make-globals: quest-audit wrote no engine-constants.lua (exit $rc):\n" . file_get_contents("$tmp/qa.txt")); exit(2); }
preg_match_all('/^\t([A-Z][A-Z0-9_]*) = /m', (string)file_get_contents($consts), $m);
foreach ($m[1] as $c) $add($c, 'engine constants');

// 3. what server\src registers
$re = '/\b(?:lua_register|Lua::registerGlobalMethod|registerGlobalMethod|Lua::registerGlobalBoolean|registerGlobalBoolean|Lua::registerGlobalVariable|registerGlobalVariable|Lua::registerTable|registerTable|Lua::registerClass|registerClass|Lua::registerSharedClass|registerSharedClass|lua_setglobal)\(\s*L\s*,\s*"([A-Za-z_][A-Za-z0-9_]*)"/';
$src = [];
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator("$ROOT/server/src", FilesystemIterator::SKIP_DOTS));
foreach ($it as $f) {
	if (!preg_match('/\.(cpp|hpp|h)$/', $f->getFilename())) continue;
	$code = (string)file_get_contents($f->getPathname());
	$code = preg_replace('#//[^\n]*#', '', preg_replace('#/\*.*?\*/#s', '', $code));
	$src[$f->getPathname()] = $code;
	if (preg_match_all($re, $code, $m)) foreach ($m[1] as $n) $add($n, 'server\\src registrations');
}
// ... and the enums lua_enums.cpp registers (registerEnum, registerEnumNamespace, and magic_enum's loops over a whole
// enum, registerMagicEnum and registerMagicEnumNamespace: each member's name, with its namespace's prefix)
$enums = [];
foreach ($src as $code) {
	if (!preg_match_all('/\benum\s+(?:class\s+|struct\s+)?(\w+)\s*(?::\s*[\w:]+)?\s*\{([^{}]*)\}/s', $code, $em, PREG_SET_ORDER)) continue;
	foreach ($em as $e) {
		foreach (explode(',', $e[2]) as $member) {
			if (preg_match('/^\s*([A-Za-z_]\w*)/', $member, $mm)) $enums[$e[1]][] = $mm[1];
		}
	}
}
foreach ($src as $code) {
	if (strpos($code, 'registerEnum') === false && strpos($code, 'registerMagicEnum') === false) continue;
	// a namespace variable's value where it is used: its last assignment above that place (luaNamespace = "..." again)
	$assigns = [];
	if (preg_match_all('/\b(\w+)\s*=\s*"([^"]*)"/', $code, $vm, PREG_SET_ORDER | PREG_OFFSET_CAPTURE)) {
		foreach ($vm as $v) $assigns[$v[1][0]][] = [$v[0][1], $v[2][0]];
	}
	$ns = function (string $x, int $at) use ($assigns) {
		if ($x[0] === '"') return trim($x, '"');
		$val = null;
		foreach ($assigns[$x] ?? [] as [$pos, $s]) if ($pos < $at) $val = $s;
		return $val;
	};
	$last = fn(string $v) => substr($v, (int)strrpos(':' . $v, ':'));
	if (preg_match_all('/\bregisterEnum\(\s*L\s*,\s*([\w:]+)\s*\)/', $code, $m)) {
		foreach ($m[1] as $v) $add($last($v), 'server\\src enums');
	}
	if (preg_match_all('/\bregisterEnumNamespace\(\s*L\s*,\s*(\w+|"[^"]*")\s*,\s*([\w:]+)\s*\)/', $code, $m, PREG_SET_ORDER | PREG_OFFSET_CAPTURE)) {
		foreach ($m as $r) if (($p = $ns($r[1][0], $r[0][1])) !== null) $add($p . $last($r[2][0]), 'server\\src enums');
	}
	// a loop over a whole enum: each member, with the prefix its registration adds (a macro's namespace, or a name built
	// in the loop: "ITEM_ATTRIBUTE_" + magic_enum::enum_name(value))
	if (preg_match_all('/enum_values<\s*([\w:]+)\s*>\(\)\s*\)\s*\{(.{0,600}?)\n\t\}/s', $code, $m, PREG_SET_ORDER | PREG_OFFSET_CAPTURE)) {
		foreach ($m as $r) {
			$type = $last($r[1][0]);
			$body = $r[2][0];
			if (preg_match('/registerMagicEnumNamespace\(\s*L\s*,\s*(\w+|"[^"]*")\s*,/', $body, $b)) {
				$p = $ns($b[1], $r[0][1]);
			} elseif (preg_match('/"([A-Za-z_]\w*)"\s*\+\s*std::string\(\s*magic_enum::enum_name/', $body, $b)) {
				$p = $b[1];
			} elseif (preg_match('/registerMagicEnum\(\s*L\s*,/', $body)) {
				$p = '';
			} else {
				continue;
			}
			if ($p === null) continue;
			foreach ($enums[$type] ?? [] as $member) $add($p . $member, 'server\\src enums');
		}
	}
}

// 4. the datapack's own globals (W111: a global a file sets)
$cfg = "$tmp/pass1.lua";
file_put_contents($cfg, "std = \"luajit\"\n");
$log = "$tmp/w111.txt";
// (luacheck.exe finds a config only by a path written with backslashes)
$rc = run([$LUACHECK, 'server/data', 'server/data-otservbr-global', '--config', str_replace('/', '\\', $cfg), '--only', '111', '142', '--codes', '--no-color', '--formatter', 'plain', '--no-cache'], $log);
if ($rc > 2) { fwrite(STDERR, "make-globals: luacheck exit $rc\n" . substr((string)file_get_contents($log), 0, 600)); exit(2); }
preg_match_all("/\\(W111\\) setting non-standard global variable '([^']+)'/", (string)file_get_contents($log), $m);
foreach ($m[1] as $n) $add($n, 'the datapack (W111)');
// ... and the fields it adds to Lua's own tables (W142: table.contains, string.trim ...), so a use is no W143
$stdFields = [];
preg_match_all("/\\(W142\\) setting undefined field '([^']+)' of global '(string|table|math|os|io|bit|debug|coroutine|jit)'/", (string)file_get_contents($log), $m, PREG_SET_ORDER);
foreach ($m as $r) if (preg_match('/^[A-Za-z_]\w*$/', $r[1])) $stdFields[$r[2]][$r[1]] = true;
ksort($stdFields);

$list = array_keys($names);
sort($list, SORT_STRING);
$counts = [];
foreach ($from as $s => $n) $counts[] = "$s $n";
$body = "-- The quality gate's luacheck config for the datapack (tools/quality-gate/gate.php, check luacheck; passed with\n"
	. "-- --config, so no .luacheckrc at the root that Canary's or OTClient's trees could pick up).\n"
	. "-- GENERATED by tools/quality-gate/make-globals.php: never edit it by hand; run the generator again.\n"
	. "-- Its globals: " . count($list) . " names (" . implode(', ', $counts) . ").\n"
	. "-- Its fields of Lua's own tables, set by the datapack: " . implode(', ', array_map(fn($t) => "$t " . count($stdFields[$t]), array_keys($stdFields))) . ".\n"
	. "stds.datapack = {\n\tglobals = {\n";
foreach ($stdFields as $t => $fs) {
	$fl = array_keys($fs);
	sort($fl, SORT_STRING);
	$body .= "\t\t$t = { fields = { " . implode(', ', array_map(fn($n) => '"' . $n . '"', $fl)) . " } },\n";
}
$body .= "\t},\n}\n"
	. "std = \"luajit+datapack\"\n"
	. "-- the line length is no finding (W631), nor an unused argument: a callback's signature is the engine's\n"
	. "max_line_length = false\n"
	. "unused_args = false\n"
	. "-- an empty branch that holds only a comment is deliberate (W542; upstream's reviewdog flags ignore it too)\n"
	. "ignore = { \"542\" }\n"
	. "globals = {\n";
foreach (array_chunk($list, 8) as $chunk) $body .= "\t" . implode(', ', array_map(fn($n) => '"' . $n . '"', $chunk)) . ",\n";
$body .= "}\n";

if ($check) {
	$now = is_file($OUTFILE) ? (string)file_get_contents($OUTFILE) : '';
	// the counts line may differ only when a name moved between sources: compare the lists
	$a = preg_replace('/^-- Its globals: .*$/m', '', $now);
	$b = preg_replace('/^-- Its globals: .*$/m', '', $body);
	if ($a === $b) { echo "make-globals: the config is current (" . count($list) . " globals)\n"; exit(0); }
	echo "make-globals: tools/quality-gate/luacheckrc.lua is not what the sources give now: run tools\\php\\php.exe tools\\quality-gate\\make-globals.php\n";
	exit(1);
}
file_put_contents($OUTFILE, $body);
echo "make-globals: " . count($list) . " globals (" . implode(', ', $counts) . ") -> tools/quality-gate/luacheckrc.lua\n";
