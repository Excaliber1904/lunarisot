<?php
$R = 'C:/Users/svega/AppData/Local/Temp/claude/C--Users-svega-TibiaOT/e2fb42fe-7ca5-4649-8011-2b18921a59ab/scratchpad/research/';
$h1 = json_decode(file_get_contents($R.'H1-quests.json'), true);
// npc index ours: files + spawned names
$npcDir = 'C:/Users/svega/TibiaOT/server/data-otservbr-global/npc';
$files = [];
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($npcDir, FilesystemIterator::SKIP_DOTS));
foreach ($it as $f) if ($f->isFile() && str_ends_with($f->getFilename(), '.lua')) {
  $t = file_get_contents($f->getPathname(), false, null, 0, 800);
  if (preg_match('/local internalNpcName\s*=\s*"([^"]+)"/', $t, $m)) $files[strtolower($m[1])] = 1;
  $files[strtolower(basename($f->getFilename(), '.lua'))] = 1;
}
$spawn = [];
foreach (glob('C:/Users/svega/TibiaOT/server/data-otservbr-global/world/*npc*.xml') as $x) {
  preg_match_all('/name="([^"]+)"/', file_get_contents($x), $m);
  foreach ($m[1] as $n) $spawn[strtolower($n)] = 1;
}
$out = '';
foreach ($h1['quests'] as $i=>$q) {
  $np = [];
  foreach ($q['key_npcs'] as $n) {
    $k = strtolower($n); $fk = strtolower(str_replace([' ', "'"], ['_', ''], $n));
    $hasF = isset($files[$k]) || isset($files[$fk]);
    $hasS = isset($spawn[$k]);
    $np[] = $n.($hasF ? ($hasS ? '' : '[nospawn]') : '[NOFILE]');
  }
  $rw = preg_replace('/Image:\S+\.gif/', '', $q['rewards']);
  $rw = preg_replace('/\s+/', ' ', $rw);
  $out .= "$i|{$q['title']}|npcs: ".implode(', ', $np)."|access: {$q['access_grants']}|rw: ".substr($rw,0,200)."|impact: ".substr($q['player_impact'],0,150)."\n";
}
file_put_contents(__DIR__.'/h1-npcs.txt', $out);
echo strlen($out)."\n";
