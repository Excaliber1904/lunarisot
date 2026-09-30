<?php
// Compare NPC trade offers in the 15.11 client's appearances.dat (CipSoft's "sold/bought by" data)
// with our NPC shop lists. php npctrade.php <repo root> <out dir>
function varint($b, &$i) { $r = 0; $s = 0; do { $c = ord($b[$i++]); $r |= ($c & 0x7f) << $s; $s += 7; } while ($c & 0x80); return $r; }
function msg($b) { $i = 0; $n = strlen($b); $o = [];
    while ($i < $n) { $k = varint($b, $i); $f = $k >> 3; $w = $k & 7;
        if ($w == 0) $v = varint($b, $i); elseif ($w == 2) { $l = varint($b, $i); $v = substr($b, $i, $l); $i += $l; }
        elseif ($w == 5) { $v = unpack('V', substr($b, $i, 4))[1]; $i += 4; } else { $i += 8; $v = 0; }
        $o[$f][] = $v; }
    return $o; }
function norm($n) { $n = strtolower(trim(preg_replace('/\s*\(.*\)$/', '', $n)));
    $alias = ['uzon back' => 'uzon', 'tonar oskayaat' => 'tonar', 'hawkhurst ingol' => 'hawkhurst', 'rashid of island' => 'rashid'];
    return $alias[$n] ?? $n; }
$root = rtrim($argv[1], '\\/'); $out = $argv[2];
$top = msg(file_get_contents("$root/server/data/items/appearances.dat"));
// client: npc => [clientId => [sell(to player), buy(from player), currency]]
$client = []; $names = [];
foreach ($top[1] as $obj) { $o = msg($obj); $id = $o[1][0]; if (!isset($o[3])) continue; $fl = msg($o[3][0]);
    foreach ($fl[40] ?? [] as $sd) { $d = msg($sd); $npc = $d[1][0] ?? '';
        $names[norm($npc)] = [$npc, $d[2][0] ?? ''];
        $client[norm($npc)][$id] = ['sale' => $d[3][0] ?? 0, 'buy' => $d[4][0] ?? 0, 'cur' => $d[5][0] ?? 0, 'loc' => $d[2][0] ?? '']; } }
// server: npc files -> shop entries (clientId, buy, sell)
$dp = "$root/server/data-otservbr-global"; $server = []; $files = [];
$rii = new RecursiveIteratorIterator(new RecursiveDirectoryIterator("$dp/npc"));
foreach ($rii as $f) { if (!$f->isFile() || substr($f, -4) != '.lua') continue; $s = file_get_contents($f);
    if (!preg_match('/internalNpcName\s*=\s*"([^"]+)"/', $s, $mm)) continue; $nm = norm($mm[1]); $files[$nm] = basename($f);
    if (preg_match_all('/\{[^{}]*clientId\s*=\s*(\d+)[^{}]*\}/i', $s, $ms)) foreach ($ms[0] as $k => $entry) {
        $cid = (int)$ms[1][$k];
        $buy = preg_match('/\bbuy\s*=\s*(\d+)/', $entry, $b) ? (int)$b[1] : 0;
        $sell = preg_match('/\bsell\s*=\s*(\d+)/', $entry, $b) ? (int)$b[1] : 0;
        if (!$buy && !$sell) continue;
        $e = &$server[$nm][$cid]; $e['buy'] = max($e['buy'] ?? 0, $buy); $e['sell'] = max($e['sell'] ?? 0, $sell); unset($e); } }
$st = ['npcs' => count($client), 'noFile' => [], 'noShop' => [], 'offers' => 0, 'ok' => 0, 'missing' => 0, 'price' => 0];
$rows = [];
foreach ($client as $npc => $items) {
    if (!isset($files[$npc])) { $st['noFile'][] = $names[$npc][0] . " [" . $names[$npc][1] . "]"; continue; }
    if (empty($server[$npc])) { $st['noShop'][] = $names[$npc][0] . " (" . count($items) . " offers)"; continue; }
    foreach ($items as $cid => $c) { $st['offers']++;
        if ($c['cur']) continue; // paid in another currency (tokens etc.): skip price check
        $s = $server[$npc][$cid] ?? null;
        if (!$s) { $st['missing']++; $rows[$npc]['missing'][] = $cid; continue; }
        $bad = ($c['sale'] && $s['buy'] != $c['sale']) || ($c['buy'] && $s['sell'] != $c['buy']) || (!$c['sale'] && $s['buy']) || (!$c['buy'] && $s['sell']);
        if ($bad) { $st['price']++; $rows[$npc]['price'][] = "$cid: real {$c['sale']}/{$c['buy']} ours {$s['buy']}/{$s['sell']}"; } else $st['ok']++; } }
ob_start();
echo "Client NPCs with trade data: {$st['npcs']}\n";
echo "  no NPC file on our server: " . count($st['noFile']) . "\n";
echo "  NPC file but no shop list: " . count($st['noShop']) . "\n";
echo "Offers checked (gold only): {$st['offers']}; matching: {$st['ok']}; missing from our shop: {$st['missing']}; different price: {$st['price']}\n\n";
echo "NPCs with the most gaps (missing / price):\n";
uasort($rows, fn($a, $b) => (count($b['missing'] ?? []) + count($b['price'] ?? [])) <=> (count($a['missing'] ?? []) + count($a['price'] ?? [])));
foreach (array_slice($rows, 0, 40, true) as $n => $r) echo "  " . $names[$n][0] . " [{$files[$n]}]: " . count($r['missing'] ?? []) . " missing, " . count($r['price'] ?? []) . " price\n";
echo "\nNo NPC file: " . implode('; ', $st['noFile']) . "\n";
echo "\nNo shop list: " . implode('; ', $st['noShop']) . "\n";
file_put_contents("$out/npc-trade.txt", ob_get_clean());
file_put_contents("$out/npc-trade.json", json_encode($rows, JSON_PRETTY_PRINT | JSON_INVALID_UTF8_SUBSTITUTE));
echo file_get_contents("$out/npc-trade.txt");
