<?php
$R = 'C:/Users/svega/AppData/Local/Temp/claude/C--Users-svega-TibiaOT/e2fb42fe-7ca5-4649-8011-2b18921a59ab/scratchpad/research/';
$h1 = json_decode(file_get_contents($R.'H1-quests.json'), true);
$out = '';
foreach ($h1['quests'] as $i=>$q) {
  $out .= sprintf("%d|%s|%s|%s|%s/%s|%s|log=%s|%s|r%s|%s\n", $i, $q['title'], $q['type'], $q['implemented'], $q['level_required'], $q['level_recommended'], substr($q['location'],0,40), $q['has_quest_log'], $q['quest_log_entry'], $q['top40_rank'] ?? '', $q['aka']);
}
file_put_contents(__DIR__.'/h1-list.txt', $out);
$h2 = json_decode(file_get_contents($R.'H2-coverage.json'), true);
$out = '';
foreach ($h2['quests'] as $i=>$u) {
  $ql = [];
  foreach ($u['quest_log'] as $l) $ql[] = is_array($l) ? ($l['name'] ?? json_encode($l)) : $l;
  $out .= sprintf("U%d|%s|%s|%s|folders=%s|ql=%s|ns=%s|npcs=%s\n", $i, $u['label'], $u['name'], $u['guess'], implode(',', $u['folders']), implode(';', $ql), implode(',', $u['storage_namespaces']), implode(',', array_map(fn($n)=>$n['name'], $u['npcs'])));
}
foreach ($h2['small_storage_only_quests'] as $i=>$u) {
  $out .= sprintf("S%d|%s|%s|npcs=%s|refs=%s\n", $i, $u['label'], $u['guess'], implode(',', array_map(fn($n)=>$n['name'], $u['npcs'])), $u['storage_refs']);
}
file_put_contents(__DIR__.'/h2-list.txt', $out);
echo "ok\n";
// show quest_log structure sample
foreach ($h2['quests'] as $u) { if ($u['quest_log']) { echo json_encode($u['quest_log'][0], JSON_UNESCAPED_SLASHES)."\n"; break; } }
