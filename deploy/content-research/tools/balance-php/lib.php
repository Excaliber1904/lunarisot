<?php
// F-balance research helpers (read-only over C:\Users\svega\TibiaOT). Outputs go to this folder only.
declare(strict_types=1);
ini_set('memory_limit', '2048M');

const REPO = 'C:/Users/svega/TibiaOT';
const DP = REPO . '/server/data-otservbr-global';
const WORK = __DIR__;

// ---------------- protobuf (same as tools/npc-shops.php) ----------------
function varint(string $b, int &$i): int { $r = 0; $s = 0; do { $c = ord($b[$i++]); $r |= ($c & 0x7f) << $s; $s += 7; } while ($c & 0x80); return $r; }
function msg(string $b): array {
	$i = 0; $n = strlen($b); $o = [];
	while ($i < $n) {
		$k = varint($b, $i); $f = $k >> 3; $w = $k & 7;
		if ($w == 0) $v = varint($b, $i);
		elseif ($w == 2) { $l = varint($b, $i); $v = substr($b, $i, $l); $i += $l; }
		elseif ($w == 5) { $v = unpack('V', substr($b, $i, 4))[1]; $i += 4; }
		elseif ($w == 1) { $i += 8; $v = 0; }
		else { break; }
		$o[$f][] = $v;
	}
	return $o;
}

// appearances.dat: per object id: npc buy (what an NPC pays, gold), npc sale (what an NPC sells for, gold),
// token sale (non-gold currency), market category, market min level, professions, upgrade classification, name
function loadAppearances(): array {
	$cache = WORK . '/cache-appearances.json';
	if (is_file($cache)) return json_decode(file_get_contents($cache), true);
	$out = [];
	$top = msg(file_get_contents(REPO . '/server/data/items/appearances.dat'));
	foreach ($top[1] ?? [] as $obj) {
		$o = msg($obj);
		if (!isset($o[3])) continue;
		$id = $o[1][0];
		$fl = msg($o[3][0]);
		$e = [];
		if (isset($o[4][0]) && is_string($o[4][0])) $e['name'] = $o[4][0];
		if (isset($fl[36])) {
			$mk = msg($fl[36][0]);
			$e['mcat'] = $mk[1][0] ?? 0;
			if (isset($mk[6])) $e['mlevel'] = $mk[6][0];
			if (isset($mk[5])) $e['mprof'] = $mk[5];
		}
		if (isset($fl[48])) { $u = msg($fl[48][0]); $e['tierclass'] = $u[1][0] ?? 0; }
		if (isset($fl[34])) { $cl = msg($fl[34][0]); if (isset($cl[1][0])) $e['clothes'] = $cl[1][0]; }
		foreach ($fl[40] ?? [] as $sd) {
			$d = msg($sd);
			$cur = $d[5][0] ?? 0;
			$sale = $d[3][0] ?? 0; $buy = $d[4][0] ?? 0;
			$npc = $d[1][0] ?? '';
			if ($cur == 0 || $cur == 3031) {
				if ($buy > ($e['npcbuy'] ?? 0)) { $e['npcbuy'] = $buy; $e['npcbuyfrom'] = $npc; }
				if ($sale > 0 && (!isset($e['npcsale']) || $sale < $e['npcsale'])) { $e['npcsale'] = $sale; $e['npcsalefrom'] = $npc; }
			} else {
				if ($sale > 0) $e['tokensale'][] = ['npc' => $npc, 'price' => $sale, 'cur' => $cur];
			}
		}
		if ($e) $out[$id] = $e;
	}
	file_put_contents($cache, json_encode($out));
	return $out;
}

// TibiaWiki item pages (snapshot 2026-10-01 from the loot audit): id => [npcvalue, market]
function loadWikiValues(): array {
	$cache = WORK . '/cache-wikivalues.json';
	if (is_file($cache)) return json_decode(file_get_contents($cache), true);
	$j = json_decode(file_get_contents(REPO . '/logs/loot-audit-20261001/wiki/items.json'), true);
	$out = [];
	foreach ($j as $name => $text) {
		if (!is_string($text)) continue;
		$f = function ($k) use ($text) { return preg_match('/^\|\s*' . $k . '\s*=[ \t]*(.*)$/mi', $text, $m) ? trim($m[1]) : null; };
		$ids = [];
		if (($v = $f('itemid')) !== null && preg_match_all('/\d+/', $v, $m)) $ids = array_map('intval', $m[0]);
		$npc = $f('npcvalue');
		$npcv = ($npc !== null && preg_match('/^[\d,\.]+/', $npc, $mm)) ? (int)str_replace([',', '.'], '', $mm[0]) : null;
		$val = $f('value');
		$mv = null;
		if ($val !== null) {
			if (preg_match('/Mainland\]\]\s*:(.*)$/i', $val, $mm)) $val = $mm[1];
			$probe = strtolower(preg_replace('/\[\[gp\]\]|\bgp\b|\d+(\.\d+)?\s*k{1,2}\b/i', '', $val));
			if (preg_match('/[a-z]/', $probe)) $val = null; // "Backpack of worms: ...", notes: not a per-item price
		}
		if ($val !== null) {
			if (preg_match_all('/(\d+(?:\.\d+)?)\s*(kk|k)?/', strtolower(str_replace(',', '', $val)), $mm, PREG_SET_ORDER)) {
				$nums = [];
				foreach ($mm as $x) { $n = (float)$x[1]; if (($x[2] ?? '') === 'k') $n *= 1000; if (($x[2] ?? '') === 'kk') $n *= 1000000; $nums[] = $n; }
				$nums = array_slice($nums, 0, 2);
				if ($nums) $mv = array_sum($nums) / count($nums);
			}
		}
		$rec = ['name' => $name, 'npcvalue' => $npcv, 'market' => $mv];
		foreach ($ids as $id) $out[$id] = $rec;
		$out['name:' . strtolower($name)] = $rec;
	}
	file_put_contents($cache, json_encode($out));
	return $out;
}

// items.xml: id => [name, attrs(flat lower keys), imbue(slots), imbueTypes, script(moveevent children), plural]
function loadItems(): array {
	$cache = WORK . '/cache-items.json';
	if (is_file($cache)) return json_decode(file_get_contents($cache), true);
	$xml = simplexml_load_file(REPO . '/server/data/items/items.xml');
	$byId = []; $byName = [];
	foreach ($xml->item as $it) {
		$name = (string)$it['name'];
		if ($name === '') continue;
		$rec = ['name' => $name, 'a' => [], 'imbue' => 0, 'imbueTypes' => [], 's' => [], 'augments' => []];
		foreach ($it->attribute as $at) {
			$k = strtolower((string)$at['key']); $v = (string)$at['value'];
			if ($k === 'imbuementslot') {
				$rec['imbue'] = (int)$v;
				foreach ($at->attribute as $c) $rec['imbueTypes'][] = strtolower((string)$c['key']);
			} elseif ($k === 'script') {
				$rec['scripttype'] = $v;
				foreach ($at->attribute as $c) $rec['s'][strtolower((string)$c['key'])] = (string)$c['value'];
			} elseif ($k === 'augments') {
				foreach ($at->attribute as $c) {
					$aug = ['spell' => (string)$c['key']];
					foreach ($c->attribute as $cc) $aug[strtolower((string)$cc['key'])] = (string)$cc['value'];
					$rec['augments'][] = $aug;
				}
			} else {
				$rec['a'][$k] = $v;
				// nested children of other attributes (rare): flatten
				foreach ($at->attribute as $c) $rec['a'][$k . '.' . strtolower((string)$c['key'])] = (string)$c['value'];
			}
		}
		$from = isset($it['id']) ? (int)$it['id'] : (int)$it['fromid'];
		$to = isset($it['id']) ? (int)$it['id'] : (int)$it['toid'];
		for ($id = $from; $id <= $to && $id > 0; $id++) {
			$byId[$id] = $rec;
			$byName[strtolower($name)][] = $id;
		}
	}
	$out = ['byId' => $byId, 'byName' => $byName];
	file_put_contents($cache, json_encode($out));
	return $out;
}

function coinValue(int $id): ?int {
	return [3031 => 1, 3035 => 100, 3043 => 10000][$id] ?? null;
}

// unit values: npc = what an NPC pays (appearances, else TibiaWiki npcvalue); market = TibiaWiki market estimate (max with npc)
function unitValue(int $id, array $app, array $wiki): array {
	if (($c = coinValue($id)) !== null) return ['npc' => $c, 'market' => $c, 'src' => 'coin'];
	$npc = $app[$id]['npcbuy'] ?? null; $src = $npc ? 'cip' : null;
	$w = $wiki[$id] ?? null;
	if (!$npc && $w && $w['npcvalue']) { $npc = $w['npcvalue']; $src = 'wiki'; }
	$mk = $w['market'] ?? null;
	$npc = $npc ?? 0;
	return ['npc' => $npc, 'market' => max($npc, (float)($mk ?? 0)), 'src' => $src ?? ($mk ? 'wiki-market' : 'none')];
}

function resolveItemId(string $name, array $items, array $app, array $wiki): ?int {
	$ids = $items['byName'][strtolower($name)] ?? [];
	if (!$ids) return null;
	foreach ($ids as $id) if (isset($app[$id]['npcbuy']) || isset($wiki[$id])) return $id;
	return $ids[0];
}

// ---------------- lua helpers ----------------
function stripComments(string $s): string {
	$s = preg_replace('/--\[\[.*?\]\]/s', '', $s);
	return preg_replace('/--[^\n]*/', '', $s);
}
function block(string $src, string $start): ?string {
	$p = strpos($src, $start);
	if ($p === false) return null;
	$b = strpos($src, '{', $p);
	if ($b === false) return null;
	$d = 0; $n = strlen($src); $inStr = false; $q = '';
	for ($i = $b; $i < $n; $i++) {
		$c = $src[$i];
		if ($inStr) { if ($c === '\\') { $i++; continue; } if ($c === $q) $inStr = false; continue; }
		if ($c === '"' || $c === "'") { $inStr = true; $q = $c; continue; }
		if ($c === '{') $d++;
		elseif ($c === '}') { $d--; if ($d === 0) return substr($src, $b + 1, $i - $b - 1); }
	}
	return null;
}
// top-level { ... } entries inside a block
function entries(string $blk): array {
	$out = []; $d = 0; $st = -1; $n = strlen($blk); $inStr = false; $q = '';
	for ($i = 0; $i < $n; $i++) {
		$c = $blk[$i];
		if ($inStr) { if ($c === '\\') { $i++; continue; } if ($c === $q) $inStr = false; continue; }
		if ($c === '"' || $c === "'") { $inStr = true; $q = $c; continue; }
		if ($c === '{') { if ($d === 0) $st = $i; $d++; }
		elseif ($c === '}') { $d--; if ($d === 0 && $st >= 0) { $out[] = substr($blk, $st + 1, $i - $st - 1); $st = -1; } }
	}
	return $out;
}
function fnum(string $s, string $key): ?float {
	return preg_match('/\b' . $key . '\s*=\s*(-?[\d\.]+)/', $s, $m) ? (float)$m[1] : null;
}
function fstr(string $s, string $key): ?string {
	return preg_match('/\b' . $key . '\s*=\s*"([^"]*)"/', $s, $m) ? $m[1] : null;
}
function fword(string $s, string $key): ?string {
	return preg_match('/\b' . $key . '\s*=\s*([A-Za-z_][A-Za-z_0-9\.]*)/', $s, $m) ? $m[1] : null;
}

function median(array $a): ?float { if (!$a) return null; sort($a); $n = count($a); return $n % 2 ? $a[intdiv($n, 2)] : ($a[$n / 2 - 1] + $a[$n / 2]) / 2; }
function pct(array $a, float $p): ?float { if (!$a) return null; sort($a); $n = count($a); $x = ($n - 1) * $p; $lo = (int)floor($x); $hi = (int)ceil($x); return $a[$lo] + ($a[$hi] - $a[$lo]) * ($x - $lo); }
function fmt($v, int $dec = 0): string { if ($v === null) return '-'; return number_format((float)$v, $dec, '.', ','); }
function kfmt($v): string {
	if ($v === null) return '-';
	$v = (float)$v;
	if (abs($v) >= 1e6) return number_format($v / 1e6, abs($v) >= 1e7 ? 0 : 1) . 'M';
	if (abs($v) >= 1e4) return number_format($v / 1e3, 0) . 'k';
	if (abs($v) >= 1e3) return number_format($v / 1e3, 1) . 'k';
	return number_format($v, $v < 10 && $v != floor($v) ? 2 : 0);
}
