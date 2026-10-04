<?php
$R = 'C:/Users/svega/AppData/Local/Temp/claude/C--Users-svega-TibiaOT/e2fb42fe-7ca5-4649-8011-2b18921a59ab/scratchpad/research/H2-work/';
$j = json_decode(file_get_contents($R.'questlog.json'), true);
foreach ($j as $q) {
  echo $q['module']." | ".$q['name']." | missions=".count($q['missions'])."\n";
  if (in_array($q['name'], ['Tibia Tales','Outfit and Addon Quests','Friends and Traders','Adventurers Guild','The Ultimate Challenges','The Inquisition','The New Frontier','The Ice Islands Quest','Factions','The Rookie Guard','Dawnport','Oramond','Grimvale Quest','Killing in the Name of...'])) {
    foreach ($q['missions'] as $m) echo "     - ".$m['name']." [".($m['storagePath']??'')."] ".(isset($m['statesMissingInRange']) && $m['statesMissingInRange'] ? 'MISSING '.json_encode($m['statesMissingInRange']) : '').(!empty($m['statesEmpty'])?' EMPTY'.$m['statesEmpty']:'')."\n";
  }
}
