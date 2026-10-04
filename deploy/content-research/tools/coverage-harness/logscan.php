<?php
// Scan Canary logs for warnings/errors; group distinct messages (numbers normalised) with counts and last file.
$dir = 'C:/Users/svega/TibiaOT/logs';
$files = glob("$dir/canary-*.log");
usort($files, fn($a, $b) => filemtime($a) <=> filemtime($b));
$groups = [];
foreach ($files as $f) {
    if (str_ends_with($f, '.err.log')) continue;
    $lines = file($f, FILE_IGNORE_NEW_LINES);
    $n = count($lines);
    for ($i = 0; $i < $n; $i++) {
        $l = $lines[$i];
        if (!preg_match('/\] \[(warning|error|critical)\] (.*)$/', $l, $m)) continue;
        $msg = $m[2];
        // collect continuation lines (Lua tracebacks) that don't start with '['
        $ctx = [];
        for ($j = $i + 1; $j < $n && $j <= $i + 8; $j++) {
            if (preg_match('/^\[\d{4}-/', $lines[$j])) break;
            $ctx[] = trim($lines[$j]);
        }
        $full = $msg . ($ctx ? ' || ' . implode(' | ', $ctx) : '');
        // also include next line if it is a related warn (e.g. Action id / position line)
        $key = preg_replace('/\d+/', '#', $full);
        $key = substr($key, 0, 400);
        if (!isset($groups[$key])) $groups[$key] = ['level' => $m[1], 'count' => 0, 'files' => [], 'example' => substr($full, 0, 600)];
        $groups[$key]['count']++;
        $groups[$key]['files'][basename($f)] = true;
        $groups[$key]['last'] = basename($f);
    }
}
uasort($groups, fn($a, $b) => $b['count'] <=> $a['count']);
$out = [];
foreach ($groups as $k => $g) {
    $out[] = ['level' => $g['level'], 'count' => $g['count'], 'nfiles' => count($g['files']), 'last' => $g['last'], 'example' => $g['example']];
}
file_put_contents(__DIR__ . '/logscan.json', json_encode($out, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES));
echo count($files) . " files, " . count($out) . " distinct messages\n";
foreach ($out as $o) {
    printf("%s x%d (%d files, last %s): %s\n", $o['level'], $o['count'], $o['nfiles'], $o['last'], substr($o['example'], 0, 260));
}
