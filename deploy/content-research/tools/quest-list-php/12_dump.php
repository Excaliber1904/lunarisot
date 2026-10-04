<?php
$rows = json_decode(file_get_contents(__DIR__ . '/parsed_raw.json'), true);
ksort($rows);
$out = '';
foreach ($rows as $t => $r) {
    $out .= "$t | {$r['implemented']} | L{$r['lvl']}/{$r['lvlrec']} | {$r['type_raw']} | log={$r['log']} | LOC: " . mb_substr($r['location'], 0, 90) . " | REW: " . mb_substr($r['reward'], 0, 330) . "\n";
}
file_put_contents(__DIR__ . '/dump_rewards.txt', $out);
echo strlen($out) . "\n";
