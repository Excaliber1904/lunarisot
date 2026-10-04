<?php
// Count files/lines per quest folder for ours, Crystal 4.1.7, Crystal main
$roots = [
  'ours' => 'C:/Users/svega/TibiaOT/server/data-otservbr-global/scripts/quests',
  'c417' => 'C:/Users/svega/TibiaOT/reference/crystalserver/crystalserver-4.1.7/crystalserver-4.1.7/data-global/scripts/quests',
  'cmain' => 'C:/Users/svega/TibiaOT/reference/crystalserver/crystalserver-main/crystalserver-main/data-global/scripts/quests',
];
$res = [];
foreach ($roots as $k=>$root) {
  foreach (scandir($root) as $d) {
    if ($d==='.'||$d==='..') continue;
    $p = "$root/$d";
    if (!is_dir($p)) { $res[$k]['__files__'][] = $d; continue; }
    $files=0; $lines=0;
    $it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($p, FilesystemIterator::SKIP_DOTS));
    foreach ($it as $f) { if ($f->isFile()) { $files++; $lines += substr_count(file_get_contents($f->getPathname()), "\n"); } }
    $res[$k][$d] = ['files'=>$files,'lines'=>$lines];
  }
}
file_put_contents(__DIR__.'/folders.json', json_encode($res, JSON_PRETTY_PRINT));
$all = array_unique(array_merge(array_keys($res['ours']), array_keys($res['c417']), array_keys($res['cmain'])));
sort($all);
$out = sprintf("%-45s %12s %12s %12s\n", 'folder', 'ours f/l', 'c417 f/l', 'cmain f/l');
foreach ($all as $d) {
  if ($d==='__files__') continue;
  $f = function($k) use ($res,$d) { return isset($res[$k][$d]) ? $res[$k][$d]['files'].'/'.$res[$k][$d]['lines'] : '-'; };
  $out .= sprintf("%-45s %12s %12s %12s\n", $d, $f('ours'), $f('c417'), $f('cmain'));
}
file_put_contents(__DIR__.'/folders.txt', $out);
echo $out;
foreach ($res as $k=>$v) if (isset($v['__files__'])) echo "$k loose files: ".implode(',', $v['__files__'])."\n";
