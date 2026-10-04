<?php
// Extract Storage.Quest.Uxx_yy.<Name> second-level namespaces and approximate entry counts (number of '=' digit lines)
$files = [
 'ours' => 'C:/Users/svega/TibiaOT/server/data-otservbr-global/lib/core/storages.lua',
 'c417' => 'C:/Users/svega/TibiaOT/reference/crystalserver/crystalserver-4.1.7/crystalserver-4.1.7/data-global/lib/core/storages.lua',
 'cmain' => 'C:/Users/svega/TibiaOT/reference/crystalserver/crystalserver-main/crystalserver-main/data-global/lib/core/storages.lua',
];
$res = [];
foreach ($files as $k=>$f) {
  $lines = file($f);
  $stack = []; $cur = null; $inQuest = false;
  $depth = 0; $ver = null; $name = null; $count = [];
  foreach ($lines as $ln) {
    $t = trim($ln);
    // detect "Quest = {" at depth 1 of Storage
    if (preg_match('/^(\w+)\s*=\s*\{\s*(\}?)\s*,?\s*(--.*)?$/', $t, $m)) {
      $depth++;
      $stack[] = $m[1];
      if ($m[2]==='}') { // empty table on one line
        $path = implode('.', $stack);
        $res[$k][$path] = 0;
        array_pop($stack); $depth--;
      }
      continue;
    }
    if (preg_match('/^\},?\s*(--.*)?$/', $t)) { array_pop($stack); $depth--; continue; }
    if (preg_match('/^(\w+)\s*=\s*-?\d+/', $t)) {
      // count under the first 4 levels path Storage.Quest.Uxx.Name
      $p = array_slice($stack, 0, 4);
      if (count($p) >= 4 && $p[1]==='Quest') { $key = implode('.', $p); $res[$k][$key] = ($res[$k][$key] ?? 0) + 1; }
    }
  }
}
// keep only Storage.Quest.U*.Name paths
$final = [];
foreach ($res as $k=>$arr) foreach ($arr as $p=>$c) {
  $parts = explode('.', $p);
  if (count($parts) >= 4 && $parts[1]==='Quest') { $key = implode('.', array_slice($parts,0,4)); $final[$k][$key] = ($final[$k][$key] ?? 0) + $c; }
}
file_put_contents(__DIR__.'/storages.json', json_encode($final, JSON_PRETTY_PRINT));
$all = array_unique(array_merge(array_keys($final['ours']??[]), array_keys($final['c417']??[]), array_keys($final['cmain']??[])));
sort($all);
$out='';
foreach ($all as $p) $out .= sprintf("%-60s %5s %5s %5s\n", $p, $final['ours'][$p] ?? '-', $final['c417'][$p] ?? '-', $final['cmain'][$p] ?? '-');
file_put_contents(__DIR__.'/storages.txt', $out);
echo count($final['ours']??[])." ours, ".count($final['c417']??[])." c417, ".count($final['cmain']??[])." cmain\n";
