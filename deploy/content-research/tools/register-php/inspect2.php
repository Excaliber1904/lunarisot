<?php
$R = 'C:/Users/svega/AppData/Local/Temp/claude/C--Users-svega-TibiaOT/e2fb42fe-7ca5-4649-8011-2b18921a59ab/scratchpad/research/H2-work/';
foreach (['mapcheck.json','extra.json','questlog.json','units.json','logscan.json'] as $f) {
  $j = json_decode(file_get_contents($R.$f), true);
  echo "== $f: ".(is_array($j)? implode(",", array_slice(array_keys($j),0,40)) : gettype($j))."\n";
  if (is_array($j)) foreach (array_slice($j,0,8,true) as $k=>$v) {
    echo "  $k => ".substr(json_encode($v, JSON_UNESCAPED_SLASHES|JSON_UNESCAPED_UNICODE),0,700)."\n";
  }
}
