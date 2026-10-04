<?php
require __DIR__ . '/lib.php';
$subs = json_decode(file_get_contents(WORK . '/updates_subpages.json'), true);
$t = page_texts($subs, $red, $miss);
$rows = json_decode(file_get_contents(WORK . '/parsed_raw.json'), true);
$res = [];
foreach ($t as $title => $c) {
    $ver = substr($title, 8);
    if (!preg_match('/^(\d+)\.(\d+)/', $ver, $m)) continue;
    $vn = (float)($m[1] . '.' . str_pad($m[2], 2, '0'));
    if ($vn <= 15.11) continue;
    $p = parse_template($c, 'Infobox[ _]Update');
    $cl = $p['changelist'] ?? $c;
    foreach (preg_split('/\n/', $cl) as $line) {
        if (!preg_match_all('/\[\[([^\]|#\/]*)/', $line, $mm)) continue;
        foreach ($mm[1] as $l) {
            $l = str_replace('_', ' ', trim($l));
            if (isset($rows[$l])) $res[] = "$ver ({$p['date']}) | $l | " . mb_substr(plain($line), 0, 260);
        }
    }
}
$res = array_values(array_unique($res));
sort($res);
file_put_contents(WORK . '/post_15_11_changes.txt', implode("\n", $res));
echo implode("\n", $res), "\n";
