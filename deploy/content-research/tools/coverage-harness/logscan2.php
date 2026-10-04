<?php
// Focused: Lua script errors grouped by script id + error description; loadLuaMap / unique / action warnings.
$dir = 'C:/Users/svega/TibiaOT/logs';
$files = glob("$dir/canary-*.log");
usort($files, fn($a, $b) => filemtime($a) <=> filemtime($b));
$lua = [];
$map = [];
foreach ($files as $f) {
    if (str_ends_with($f, '.err.log')) continue;
    $date = date('Y-m-d', filemtime($f));
    $lines = file($f, FILE_IGNORE_NEW_LINES);
    $n = count($lines);
    for ($i = 0; $i < $n; $i++) {
        $l = $lines[$i];
        if (str_contains($l, 'Lua Script Error Detected')) {
            $sid = ''; $desc = ''; $tb = [];
            for ($j = $i + 1; $j < $n && $j <= $i + 25; $j++) {
                $x = trim($lines[$j]);
                if (preg_match('/^\[\d{4}-/', $lines[$j]) && $j > $i + 1) break;
                if (preg_match('/Script ID: (.*)$/', $x, $m)) $sid = $m[1];
                elseif (preg_match('/Error Description: (.*)$/', $x, $m)) $desc = $m[1];
                elseif ($desc !== '' && $x !== '' && !str_starts_with($x, '---')) $tb[] = $x;
            }
            $sid = str_replace(['C:\\Users\\svega\\TibiaOT\\server\\', '\\'], ['', '/'], $sid);
            $key = $sid . ' :: ' . preg_replace('/0x[0-9a-f]+/i', '0x', $desc);
            if (!isset($lua[$key])) $lua[$key] = ['count' => 0, 'first' => $date, 'tb' => array_slice($tb, 0, 4)];
            $lua[$key]['count']++;
            $lua[$key]['last'] = $date;
        }
        if (preg_match('/loadLuaMap|Unique id|Action id|uniqueid|unique id|Duplicate.*(unique|action)|already (registered|defined)|duplicate/i', $l) && !str_contains($l, 'item name')) {
            $msg = preg_replace('/^\[[^\]]*\] /', '', $l);
            $key = $msg;
            if (!isset($map[$key])) $map[$key] = ['count' => 0, 'first' => $date];
            $map[$key]['count']++;
            $map[$key]['last'] = $date;
        }
    }
}
ksort($lua);
$o = fopen(__DIR__ . '/logscan2.txt', 'w');
fwrite($o, "=== Lua script errors (script :: error) ===\n");
foreach ($lua as $k => $v) fwrite($o, sprintf("[%s..%s x%d] %s\n      tb: %s\n", $v['first'], $v['last'], $v['count'], $k, implode(' | ', $v['tb'])));
fwrite($o, "\n=== map/unique/action/duplicate warnings ===\n");
foreach ($map as $k => $v) fwrite($o, sprintf("[%s..%s x%d] %s\n", $v['first'], $v['last'], $v['count'], $k));
fclose($o);
echo count($lua) . " lua groups, " . count($map) . " map groups\n";
