<?php
$R = 'C:/Users/svega/AppData/Local/Temp/claude/C--Users-svega-TibiaOT/e2fb42fe-7ca5-4649-8011-2b18921a59ab/scratchpad/research/';
foreach (['H1-quests.json','H2-coverage.json'] as $f) {
  $j = json_decode(file_get_contents($R.$f), true);
  echo "== $f top keys: ".implode(",", array_keys($j))."\n";
  foreach ($j as $k=>$v) {
    if (is_array($v) && array_is_list($v) && count($v)>3) {
      echo "$k: ".count($v)." items\n";
      echo json_encode($v[0], JSON_PRETTY_PRINT|JSON_UNESCAPED_SLASHES|JSON_UNESCAPED_UNICODE)."\n";
      if (isset($v[1])) echo json_encode($v[1], JSON_PRETTY_PRINT|JSON_UNESCAPED_SLASHES|JSON_UNESCAPED_UNICODE)."\n";
    } else {
      echo "$k = ".substr(json_encode($v, JSON_UNESCAPED_SLASHES|JSON_UNESCAPED_UNICODE),0,1500)."\n";
    }
  }
}
