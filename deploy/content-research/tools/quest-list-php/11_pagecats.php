<?php
require __DIR__ . '/lib.php';
$rows = json_decode(file_get_contents(WORK . '/parsed_raw.json'), true);
$titles = array_keys($rows);
// add quest log link targets to resolve redirects
$ql = file_get_contents(WORK . '/pages/Quest Log.txt');
$qlpart = substr($ql, 0, strpos($ql, '"Completed" Status'));
$qlLinks = links_in($qlpart);
$out = [];
foreach (array_chunk($titles, 50) as $chunk) {
    $cont = null;
    do {
        $p = ['action' => 'query', 'prop' => 'categories', 'cllimit' => 500, 'titles' => implode('|', $chunk), 'formatversion' => 2];
        if ($cont) $p['clcontinue'] = $cont;
        $j = api_get($p);
        foreach ($j['query']['pages'] as $pg) foreach ($pg['categories'] ?? [] as $c) $out[$pg['title']][] = str_replace('Category:', '', $c['title']);
        $cont = $j['continue']['clcontinue'] ?? null;
    } while ($cont);
}
foreach ($out as $k => $v) $out[$k] = array_values(array_unique($v));
file_put_contents(WORK . '/pagecats.json', json_encode($out, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));
// resolve quest log links
$j = page_texts([], $r0, $m0); // noop
$res = [];
foreach (array_chunk($qlLinks, 50) as $chunk) {
    $j = api_get(['action' => 'query', 'redirects' => 1, 'titles' => implode('|', $chunk), 'formatversion' => 2]);
    $red = [];
    foreach ($j['query']['redirects'] ?? [] as $r) $red[$r['from']] = $r['to'];
    foreach ($j['query']['normalized'] ?? [] as $r) $red[$r['from']] = $r['to'];
    foreach ($chunk as $l) { $t = $red[$l] ?? $l; $t = $red[$t] ?? $t; $res[$l] = $t; }
}
file_put_contents(WORK . '/questlog_links.json', json_encode($res, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));
$catc = [];
foreach ($out as $k => $v) foreach ($v as $c) $catc[$c] = ($catc[$c] ?? 0) + 1;
arsort($catc);
foreach ($catc as $c => $n) if ($n >= 2 && !preg_match('/^Version /', $c)) echo "$c: $n\n";
echo "\nDeprecated: ";
foreach ($out as $k => $v) if (in_array('Deprecated', $v)) echo "$k | ";
echo "\nQuest log links not in rows: ";
foreach ($res as $l => $t) if (!isset($rows[$t])) echo "$l->$t | ";
echo "\n";
