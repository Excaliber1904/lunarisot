<?php
$rows = json_decode(file_get_contents(__DIR__ . '/parsed_raw.json'), true);
echo "== empty implemented\n";
foreach ($rows as $t => $r) if ($r['implemented'] === '') echo "$t | type={$r['type_raw']} | cats=" . implode(',', $r['categories']) . " | status={$r['status']} | hist=" . mb_substr($r['history'], 0, 80) . "\n";
echo "\n== event/task/quest/odd types\n";
foreach ($rows as $t => $r) if (in_array($r['type_raw'], ['event', 'task', 'quest']) || strpos($r['type_raw'], ',') !== false) echo "$t | {$r['type_raw']} | {$r['implemented']} | {$r['status']}\n";
echo "\n== status non-empty\n";
foreach ($rows as $t => $r) if ($r['status'] !== '') echo "$t | {$r['status']} | {$r['implemented']}\n";
echo "\n== >= 15.10\n";
foreach ($rows as $t => $r) if (preg_match('/^1[45]\./', $r['implemented'])) echo "$t | {$r['implemented']} | {$r['type_raw']}\n";
