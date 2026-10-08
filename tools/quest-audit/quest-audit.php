<?php
// The quest audit (LunarisOT, Q0 quest foundation chat, 2026-10-05): a static checker for quests, run before a
// quest commit and before every beta build. It prints "0 new problems" when nothing new is wrong; problems already
// known are listed in baseline.tsv, each pointing to its register row or tracker finding. README.md explains it.
//
//   tools\php\php.exe tools\quest-audit\quest-audit.php [options]
//     --out=<dir>        where the run's files go (default logs\quest-audit-YYYYMMDD)
//     --write-baseline   write baseline.tsv from this run (keeps the pointers and notes of known problems)
//     --reuse            reuse the map and Lua dumps already in --out (only re-run the checks)
//     --log=<file>       also check a Canary startup log (default: the newest logs\canary-*.log with a startup)
//     --no-log           skip the startup-log check
//     --baseline=<file>  compare with another baseline file (tests)
//
// Exit code 0 = no new problems, 1 = new problems (listed), 2 = the tool itself failed.
ini_set('memory_limit', '3G');
error_reporting(E_ALL);
set_error_handler(function ($no, $str, $file, $line) {
    if (!(error_reporting() & $no)) {
        return false; // silenced with @
    }
    throw new ErrorException($str, 0, $no, $file, $line);
});

$ROOT = str_replace('\\', '/', dirname(__DIR__, 2));
$TOOL = str_replace('\\', '/', __DIR__);
$SERVER = "$ROOT/server";
$opts = getopt('', ['out:', 'write-baseline', 'reuse', 'log:', 'no-log', 'baseline:']);
$OUT = str_replace('\\', '/', $opts['out'] ?? ("$ROOT/logs/quest-audit-" . date('Ymd')));
if (!preg_match('#^([A-Za-z]:)?/#', $OUT)) {
    $OUT = "$ROOT/$OUT";
}
foreach (["$OUT/map", "$OUT/lua"] as $d) {
    if (!is_dir($d)) mkdir($d, 0777, true);
}

function say($s) { fwrite(STDOUT, $s . "\n"); }
function fail($s) { fwrite(STDERR, "quest-audit: $s\n"); exit(2); }
function run($cmd, $cwd = null) {
    $p = proc_open($cmd, [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes, $cwd);
    if (!is_resource($p)) fail("cannot start: $cmd");
    $out = stream_get_contents($pipes[1]);
    $err = stream_get_contents($pipes[2]);
    fclose($pipes[1]);
    fclose($pipes[2]);
    $rc = proc_close($p);
    return [$rc, $out, $err];
}
function win($p) { return str_replace('/', '\\', $p); }

// ---------------------------------------------------------------- 1. the Lua side (harness.lua)
// (before the maps: mapaudit says what stands on the squares the scripts register Actions on, squares.tsv)
// Canary's order (Scripts::loadScripts): a recursive walk, each folder's entries in name order, files starting with
// '#' disabled, and outside the lib phases files in folders named "lib" or "events" skipped.
function walkLua($dir, $isLib, &$out, $phase) {
    $entries = scandir($dir);
    usort($entries, 'strcasecmp');
    foreach ($entries as $e) {
        if ($e === '.' || $e === '..') continue;
        $p = "$dir/$e";
        if (is_dir($p)) {
            walkLua($p, $isLib, $out, $phase);
            continue;
        }
        if (strtolower(pathinfo($e, PATHINFO_EXTENSION)) !== 'lua' || $e[0] === '#') continue;
        $folder = basename($dir);
        if (!$isLib && ($folder === 'lib' || $folder === 'events')) continue;
        $out[] = [$phase, $p];
    }
}
// The engine's constants (C++ enums the Lua side sees as globals: ITEM_GOLD_COIN = 3031 ...), so registrations made
// with them record the real numbers. Explicit and sequential enum values, #define and constexpr numbers.
function qaEvalConst(string $expr, array $vals): ?int {
    $expr = preg_replace('/static_cast<[^>]+>|\b(?:u?int\d+_t|unsigned|signed)\b/', '', $expr);
    $expr = preg_replace_callback('/\b([A-Za-z_]\w*)\b/', fn($m) => isset($vals[$m[1]]) ? '(' . $vals[$m[1]] . ')' : $m[0], $expr);
    $expr = preg_replace('/\b(0[xX][0-9a-fA-F]+|\d+)[uUlL]+\b/', '$1', $expr);
    if (trim($expr) === '' || !preg_match('/^[0-9xXa-fA-F\s|&<>+\-~()*]+$/', $expr) || preg_match('/[a-wyzA-WYZ]/', preg_replace('/0[xX][0-9a-fA-F]+/', '', $expr))) return null;
    try {
        $v = eval("return ($expr);");
    } catch (Throwable $t) {
        return null;
    }
    return is_int($v) ? $v : null;
}
function qaEngineConstants(string $srcDir): array {
    $vals = [];
    $it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($srcDir, FilesystemIterator::SKIP_DOTS));
    $files = [];
    foreach ($it as $f) if (preg_match('/\.(hpp|h)$/', $f->getFilename())) $files[] = $f->getPathname();
    sort($files);
    foreach ($files as $file) {
        $code = file_get_contents($file);
        $code = preg_replace('#/\*.*?\*/#s', '', $code);
        $code = preg_replace('#//[^\n]*#', '', $code);
        if (preg_match_all('/^\s*#\s*define\s+([A-Z][A-Z0-9_]+)\s+(-?(?:0[xX][0-9a-fA-F]+|\d+))\s*$/m', $code, $dm, PREG_SET_ORDER)) {
            foreach ($dm as $d) $vals[$d[1]] ??= intval($d[2], 0);
        }
        if (preg_match_all('/\bconstexpr\s+[\w:]+\s+([A-Z][A-Z0-9_]+)\s*=\s*([^;]+);/', $code, $cm, PREG_SET_ORDER)) {
            foreach ($cm as $c) if (($v = qaEvalConst($c[2], $vals)) !== null) $vals[$c[1]] ??= $v;
        }
        if (!preg_match_all('/\benum\s+(class\s+|struct\s+)?(\w+)?\s*(?::\s*[\w:]+)?\s*\{([^{}]*)\}/s', $code, $em, PREG_SET_ORDER)) continue;
        foreach ($em as $e) {
            if (trim($e[1]) !== '') continue; // enum class members are namespaced in Lua
            if (($e[2] ?? '') === 'ConfigKey_t') continue; // config keys: Lua reads them as configKeys.X, not as globals
            $next = 0;
            foreach (explode(',', $e[3]) as $member) {
                $member = trim($member);
                if ($member === '') continue;
                if (!preg_match('/^([A-Za-z_]\w*)\s*(?:=\s*(.+))?$/s', $member, $mm)) { $next = null; continue; }
                $v = isset($mm[2]) ? qaEvalConst(trim($mm[2]), $vals) : $next;
                if ($v === null) { $next = null; continue; }
                $vals[$mm[1]] ??= $v;
                $next = $v + 1;
            }
        }
    }
    return array_filter($vals, fn($k) => preg_match('/^[A-Z][A-Z0-9_]+$/', $k), ARRAY_FILTER_USE_KEY);
}

if (!isset($opts['reuse'])) {
    $consts = qaEngineConstants("$SERVER/src");
    $lua = "return {\n";
    foreach ($consts as $k => $v) $lua .= "\t$k = $v,\n";
    file_put_contents("$OUT/lua/engine-constants.lua", $lua . "}\n");
    $list = [];
    foreach ([['corelib', 'data/scripts/lib', true], ['core', 'data/scripts', false], ['dplib', 'data-otservbr-global/scripts/lib', true],
        ['dp', 'data-otservbr-global/scripts', false], ['monster', 'data-otservbr-global/monster', false], ['npc', 'data-otservbr-global/npc', false]] as [$phase, $dir, $isLib]) {
        $files = [];
        walkLua("$SERVER/$dir", $isLib, $files, $phase);
        foreach ($files as [$ph, $p]) $list[] = $ph . "\t" . substr($p, strlen($SERVER) + 1);
    }
    file_put_contents("$OUT/lua/filelist.tsv", implode("\n", $list) . "\n");
    $luajit = "$ROOT/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
    if (!is_file($luajit)) fail("LuaJIT not found at $luajit");
    [$rc, $o, $e] = run('"' . win($luajit) . '" "' . win("$TOOL/harness.lua") . '" "' . win("$OUT/lua") . '" "' . win("$OUT/lua/filelist.tsv") . '" "' . win("$OUT/lua/engine-constants.lua") . '"', win($SERVER));
    file_put_contents("$OUT/lua/harness-output.txt", $o . $e);
    if ($rc !== 0) fail("the Lua harness failed:\n$o$e");
    say('lua: ' . trim($o));
}

// ---------------------------------------------------------------- 2. the maps (tools/mapaudit)
if (!isset($opts['reuse'])) {
    $mapaudit = "$ROOT/tools/mapaudit/mapaudit.exe";
    if (!is_file($mapaudit) || filemtime("$ROOT/tools/mapaudit/main.go") > filemtime($mapaudit)) {
        // build it from source with our own Go, never downloading anything (again when its source is newer)
        putenv('GOPROXY=off');
        putenv('GOTOOLCHAIN=local');
        [$rc, $o, $e] = run('"' . win("$ROOT/tools/go/bin/go.exe") . '" build -o mapaudit.exe .', win("$ROOT/tools/mapaudit"));
        if ($rc !== 0) fail("building tools/mapaudit failed: $e");
    }
    // the squares Actions are registered on (pitfall-position-action): mapaudit writes what stands on each
    $squares = [];
    $regs = file("$OUT/lua/registrations.tsv", FILE_IGNORE_NEW_LINES) ?: [];
    $head = array_flip(explode("\t", (string)array_shift($regs)));
    foreach ($regs as $l) {
        $c = explode("\t", $l);
        if (($c[$head['kind']] ?? '') !== 'action') continue;
        foreach (array_filter(explode(';', $c[$head['positions']] ?? '')) as $p) {
            if (preg_match('/^P?(\d+,\d+,\d+)$/', trim($p), $m)) $squares[$m[1]] = true;
        }
    }
    file_put_contents("$OUT/map/squares-in.txt", implode("\n", array_keys($squares)) . "\n");
    putenv('SQUARES=' . win("$OUT/map/squares-in.txt"));
    [$rc, $o, $e] = run('"' . win($mapaudit) . '" ' . implode(' ', array_map(fn($p) => '"' . win($p) . '"', [
        "$SERVER/data-otservbr-global/world", "$SERVER/data-otservbr-global", "$SERVER/data", "$ROOT/client/assets", "$OUT/map"])));
    putenv('SQUARES');
    file_put_contents("$OUT/map/mapaudit-output.txt", $o . $e);
    if ($rc !== 0) fail("mapaudit failed:\n$o$e");
    foreach (['all-map-ids.tsv', 'teleports.tsv', 'appearances.tsv', 'custom-maps.tsv', 'squares.tsv'] as $f) {
        if (!is_file("$OUT/map/$f")) fail("mapaudit wrote no $f: tools/mapaudit/mapaudit.exe is older than its source (delete it; it is rebuilt)");
    }
    say('maps: ' . trim(preg_replace('/\s+/', ' ', implode(' ', array_slice(explode("\n", $o), 1, 3)))));
}

require __DIR__ . '/checks.php';
exit(questAuditMain($ROOT, $TOOL, $SERVER, $OUT, $opts));
