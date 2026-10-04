<?php
$files = [
 'c417' => 'C:/Users/svega/TibiaOT/reference/crystalserver/crystalserver-4.1.7/crystalserver-4.1.7/data-global/lib/core/quests.lua',
 'cmain' => 'C:/Users/svega/TibiaOT/reference/crystalserver/crystalserver-main/crystalserver-main/data-global/lib/core/quests.lua',
];
$out = [];
foreach ($files as $k=>$f) {
  $t = file_get_contents($f);
  // quest headers: name = "X", then startStorageId within next 300 chars
  preg_match_all('/name\s*=\s*"([^"]+)"\s*,\s*\n\s*startStorageId/s', $t, $m);
  $names = $m[1];
  // count missions per quest roughly: split by startStorageId
  $parts = preg_split('/\n\t\[\d+\]\s*=\s*\{/', $t);
  $q = [];
  foreach ($parts as $p) {
    if (preg_match('/^\s*name\s*=\s*"([^"]+)"/', $p, $mm)) {
      $q[$mm[1]] = substr_count($p, 'missionId');
    }
  }
  $out[$k] = $q ?: array_fill_keys($names, null);
  echo "$k: ".count($names)." quest headers, ".count($q)." parsed blocks\n";
}
file_put_contents(__DIR__.'/crystal_ql.json', json_encode($out, JSON_PRETTY_PRINT|JSON_UNESCAPED_UNICODE));
foreach ($out['cmain'] as $n=>$c) echo "  ".$n." (".$c.")".(isset($out['c417'][$n])?'':' [main only]')."\n";
foreach ($out['c417'] as $n=>$c) if (!isset($out['cmain'][$n])) echo "  417 only: $n\n";
