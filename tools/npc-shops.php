<?php
// NPC shops against CipSoft's own trade data in the 15.11 client (appearances.dat, object flag 40: NPC name,
// location, price the NPC sells for = our shop `buy`, price it pays = our `sell`, currency).
//
//   php tools/npc-shops.php <repo> [--report <file>]  what differs (exit 1 while anything fixable is left)
//   php tools/npc-shops.php <repo> --write            fix it in server/ and deploy/server-overrides/ (same file)
//   php tools/npc-shops.php <repo> --received <file>  compare the trade windows a bot received (JSON lines written
//                                                     by setup/bot.php with TIBIAOT_BOT_SHOPS) with CipSoft's data
//
// Compared: gold offers (and offers in an NPC's own `npcConfig.currency`) of every NPC we have a shop for.
// Fixed: prices, offers our NPC lacks, offers the real NPC does not have (only items CipSoft's data knows).
// Only reported: liquid containers listed per drink (one client price per container), items our items.xml
// does not have, items no NPC trades in CipSoft's data (e.g. furniture sold as the item instead of a kit),
// NPCs without a shop table, and the exceptions in $keep.
declare(strict_types=1);

$root = rtrim($argv[1] ?? '', '\\/');
$write = in_array('--write', $argv, true);
$opt = function (string $name) use ($argv): ?string { $i = array_search($name, $argv, true); return $i === false ? null : ($argv[$i + 1] ?? ''); };
$receivedFile = $opt('--received');
$reportFile = $opt('--report');
if ($root === '' || !is_dir("$root/server")) {
	fwrite(STDERR, "usage: php tools/npc-shops.php <repo> [--report <file> | --write | --received <file>]\n");
	exit(2);
}
$dp = "$root/server/data-otservbr-global";
$ov = "$root/deploy/server-overrides/data-otservbr-global";

// ---- protobuf ------------------------------------------------------------------------------------------------
function varint(string $b, int &$i): int { $r = 0; $s = 0; do { $c = ord($b[$i++]); $r |= ($c & 0x7f) << $s; $s += 7; } while ($c & 0x80); return $r; }
function msg(string $b): array {
	$i = 0; $n = strlen($b); $o = [];
	while ($i < $n) {
		$k = varint($b, $i); $f = $k >> 3; $w = $k & 7;
		if ($w == 0) $v = varint($b, $i);
		elseif ($w == 2) { $l = varint($b, $i); $v = substr($b, $i, $l); $i += $l; }
		elseif ($w == 5) { $v = unpack('V', substr($b, $i, 4))[1]; $i += 4; }
		else { $i += 8; $v = 0; }
		$o[$f][] = $v;
	}
	return $o;
}
// our internal names carry place suffixes ("Buddel (Helheim)", "Tonar Oskayaat"); CipSoft's do not
function norm(string $n): string {
	$n = strtolower(trim(preg_replace('/\s*\(.*\)$/', '', $n)));
	$alias = ['uzon back' => 'uzon', 'tonar oskayaat' => 'tonar', 'hawkhurst ingol' => 'hawkhurst', 'rashid of island' => 'rashid'];
	return $alias[$n] ?? $n;
}

function productName(string $n): string { return preg_replace('/^(lit|empty) /', '', strtolower($n)); }

// ---- CipSoft's data --------------------------------------------------------------------------------------------
$names = []; // item id => items.xml name
foreach (simplexml_load_file("$root/server/data/items/items.xml")->item as $it) {
	if (isset($it['id'])) $names[(int)$it['id']] = (string)$it['name'];
	elseif (isset($it['fromid'])) for ($i = (int)$it['fromid']; $i <= (int)$it['toid']; $i++) $names[$i] = (string)$it['name'];
}
$liquid = []; $market = []; $client = []; $clientNpc = []; $tradedAnywhere = [];
foreach (msg(file_get_contents("$root/server/data/items/appearances.dat"))[1] as $obj) {
	$o = msg($obj);
	if (!isset($o[3])) continue;
	$id = $o[1][0]; $fl = msg($o[3][0]);
	if (isset($fl[19])) $liquid[$id] = true; // liquidcontainer
	if (isset($fl[36])) $market[$id] = msg($fl[36][0])[1][0] ?? 0; // market category
	foreach ($fl[40] ?? [] as $sd) {
		$d = msg($sd); $npc = norm($d[1][0] ?? '');
		$clientNpc[$npc] = $d[1][0];
		$offer = ['buy' => $d[3][0] ?? 0, 'sell' => $d[4][0] ?? 0, 'cur' => $d[5][0] ?? 0];
		// CipSoft often lists one offer twice ("sells 400" and "sells 400, buys 100"): merge; the same price field at
		// two values (a post officer's parcel at 15 and 10, a bar's mug per drink) is not ours to pick
		if (isset($client[$npc][$id])) {
			$old = $client[$npc][$id];
			foreach (['buy', 'sell', 'cur'] as $k) {
				if ($old[$k] && $offer[$k] && $old[$k] !== $offer[$k]) $conflict[$npc][$id] = true;
				$offer[$k] = $offer[$k] ?: $old[$k];
			}
		}
		$client[$npc][$id] = $offer;
		$tradedAnywhere[$id] = true;
	}
}
foreach ($conflict ?? [] as $npc => $ids) foreach ($ids as $id => $_) unset($client[$npc][$id]);

// NPCs whose file has no shop at all but trade in the real game through a trade window (checked by hand: no quest
// or token dialogue that a window would bypass); their shop is created from CipSoft's offers
$createShops = ['raffael.lua', 'tefrit.lua', 'azalea.lua', 'inigo.lua', 'humgolf.lua', 'bruno.lua', 'the_bone_master.lua',
	'the_dream_master.lua', 'lucius.lua', 'partos.lua', 'ashtamor.lua', 'cillia.lua', 'iyad.lua'];

// Deliberate differences: normalized NPC name => [item id => why]
$keep = [];

// ---- our NPC files ---------------------------------------------------------------------------------------------
const ENTRY = '/^(\s*)\{([^{}\n]*\bclientId\s*=\s*(\d+)[^{}\n]*)\}(\s*,?)(.*)$/i';
function parseEntry(string $l): ?array {
	if (!preg_match(ENTRY, $l, $m) || !preg_match('/\b(buy|sell)\s*=/', $m[2])) return null;
	$f = [];
	foreach (explode(',', $m[2]) as $part) {
		if (preg_match('/^\s*(\w+)\s*=\s*(.+?)\s*$/', $part, $kv)) $f[$kv[1]] = $kv[2];
	}
	return ['id' => (int)$m[3], 'buy' => (int)($f['buy'] ?? 0), 'sell' => (int)($f['sell'] ?? 0), 'fields' => $f, 'indent' => $m[1],
		'comma' => $m[4], 'rest' => $m[5], 'name' => trim($f['itemName'] ?? '', '"')];
}
function formatEntry(array $e, int $buy, int $sell): string {
	$f = $e['fields'];
	unset($f['buy'], $f['sell']);
	$out = [];
	foreach (['itemName', 'clientId'] as $k) if (isset($f[$k])) { $out[] = "$k = {$f[$k]}"; unset($f[$k]); }
	if ($buy) $out[] = "buy = $buy";
	if ($sell) $out[] = "sell = $sell";
	foreach ($f as $k => $v) $out[] = "$k = $v";
	return $e['indent'] . '{ ' . implode(', ', $out) . ' }' . ($e['comma'] === '' ? ',' : $e['comma']) . $e['rest'];
}
// the shop's sections: a literal npcConfig.shop list, or the category tables it is built from
function sections(array $lines): array {
	$out = []; $cur = null;
	foreach ($lines as $n => $l) {
		if ($cur === null) {
			if (preg_match('/npcConfig\.shop\s*=\s*\{\s*(--.*)?$/', $l)) $cur = ['name' => '', 'start' => $n];
			elseif (preg_match('/^\s*\["([^"]+)"\]\s*=\s*\{\s*(--.*)?$/', $l, $m)) $cur = ['name' => $m[1], 'start' => $n];
			continue;
		}
		if (preg_match('/^\s*\}\s*,?\s*$/', $l)) { $cur['end'] = $n; $out[] = $cur; $cur = null; }
	}
	return $out;
}
$files = []; // normalized name => [path => info]
foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator("$dp/npc")) as $f) {
	if (!$f->isFile() || substr((string)$f, -4) !== '.lua') continue;
	$s = file_get_contents((string)$f);
	if (!preg_match('/internalNpcName\s*=\s*"([^"]+)"/', $s, $m)) continue;
	$lines = explode("\n", $s);
	$entries = [];
	foreach ($lines as $n => $l) if ($e = parseEntry($l)) { $e['line'] = $n; $entries[] = $e; }
	$files[norm($m[1])][str_replace('\\', '/', (string)$f)] = ['lines' => $lines, 'entries' => $entries, 'sections' => sections($lines),
		'shop' => $entries || strpos($s, 'npcConfig.shop') !== false, 'currency' => preg_match('/npcConfig\.currency\s*=\s*(\d+)/', $s, $c) ? (int)$c[1] : 0,
		'handlers' => strpos($s, 'onBuyItem') !== false];
}

// ---- compare ---------------------------------------------------------------------------------------------------
$plan = []; $detail = [];
$report = array_fill_keys(['fix', 'add', 'remove'], 0) + array_fill_keys(['liquid', 'duplicate', 'unknownItem', 'otherCurrency', 'noShop', 'noFile', 'extraUnknown', 'manualAdd'], []);
foreach ($client as $npc => $offers) {
	if (!isset($files[$npc])) { $report['noFile'][] = $clientNpc[$npc]; continue; }
	foreach ($files[$npc] as $path => $info) {
		$base = basename($path);
		if (!$info['shop'] && in_array($base, $createShops, true) && !$info['handlers']) {
			$new = [];
			foreach ($offers as $id => $c) if ($c['cur'] === 0 && isset($names[$id])) $new[$id] = $c;
			uksort($new, fn($a, $b) => strcasecmp($names[$a], $names[$b]));
			$plan[$path][] = ['create', $new];
			$report['add'] += count($new);
			foreach ($new as $id => $c) $detail[$base][] = sprintf("  + %s (%d): buy %d sell %d (new shop)", $names[$id], $id, $c['buy'], $c['sell']);
			continue;
		}
		if (!$info['shop']) { $report['noShop'][] = "$base (" . count($offers) . " offers)"; continue; }
		$byId = [];
		foreach ($info['entries'] as $e) $byId[$e['id']][] = $e;
		foreach ($offers as $id => $c) {
			$label = "$base:$id " . ($names[$id] ?? '?');
			if ($c['cur'] !== 0 && $c['cur'] !== $info['currency']) { $report['otherCurrency'][] = "$label (currency {$c['cur']})"; continue; }
			if (isset($keep[$npc][$id])) continue;
			if (!isset($names[$id])) { $report['unknownItem'][] = $label; continue; }
			$have = $byId[$id] ?? [];
			// a container we list per drink (vial of water, vial of oil) has one client price: by hand. One we do not list
			// at all is sold or bought empty (a general store's cup or jug) and is added like any item
			$perDrink = isset($liquid[$id]) && (count($have) > 1 || ($have && (isset($have[0]['fields']['count']) || isset($have[0]['fields']['subType']))));
			if ($perDrink) { $report['liquid'][] = "$label (client {$c['buy']}/{$c['sell']})"; continue; }
			if (count($have) > 1) { $report['duplicate'][] = $label; continue; }
			if (!$have) {
				$plan[$path][] = ['add', $id, $c];
				$report['add']++;
				$detail[$base][] = sprintf("  + %s (%d): buy %d sell %d", $names[$id], $id, $c['buy'], $c['sell']);
				continue;
			}
			$e = $have[0];
			if ($e['buy'] !== $c['buy'] || $e['sell'] !== $c['sell']) {
				$plan[$path][] = ['fix', $e, $c];
				$report['fix']++;
				$detail[$base][] = sprintf("  ~ %s (%d): buy %d sell %d -> buy %d sell %d", $names[$id], $id, $e['buy'], $e['sell'], $c['buy'], $c['sell']);
			}
		}
		// names the shop will have from CipSoft's data: an extra item with one of them is the same item under a wrong id
		// (our "chimney" 7860 where the real NPC sells 7861), so it goes even if no NPC trades that id
		// ("lit table lamp" / "table lamp" is one product, lit or not)
		$realNames = [];
		foreach ($offers as $id => $c) {
			$drinks = $byId[$id] ?? [];
			$perDrink = isset($liquid[$id]) && (count($drinks) > 1 || ($drinks && (isset($drinks[0]['fields']['count']) || isset($drinks[0]['fields']['subType']))));
			if (isset($names[$id]) && ($c['cur'] === 0 || $c['cur'] === $info['currency']) && !$perDrink) $realNames[productName($names[$id])] = true;
		}
		foreach ($byId as $id => $es) {
			if (isset($offers[$id]) || isset($conflict[$npc][$id]) || isset($liquid[$id]) || isset($keep[$npc][$id])) continue;
			if (!isset($tradedAnywhere[$id]) && !isset($realNames[productName($names[$id] ?? '')])) { $report['extraUnknown'][] = "$base:$id " . ($names[$id] ?? '?'); continue; }
			foreach ($es as $e) {
				$plan[$path][] = ['remove', $e];
				$report['remove']++;
				$detail[$base][] = sprintf("  - %s (%d): buy %d sell %d", $names[$id] ?? '?', $id, $e['buy'], $e['sell']);
			}
		}
	}
}

// ---- write -------------------------------------------------------------------------------------------------------
// the section a new item goes into: the literal list, or the category whose items share its market category
// categories picked by hand where no category holds items of the same market category
const PLACE_IN = [
	'alexander.lua' => [3052 => 'others'], 'khanna.lua' => [3052 => 'others'],
	'hamish.lua' => [21351 => 'runes', 21352 => 'runes'],
	'rock_in_a_hard_place.lua' => [50181 => 'weapons', 50182 => 'weapons', 50183 => 'weapons'],
];
function targetSection(array $info, int $id, array $market, string $base): ?array {
	$secs = $info['sections'];
	if (!$secs) return null;
	if (isset(PLACE_IN[$base][$id])) {
		foreach ($secs as $s) if ($s['name'] === PLACE_IN[$base][$id]) return $s;
	}
	$literal = array_values(array_filter($secs, fn($s) => $s['name'] === ''));
	if ($literal) return $literal[0];
	$want = $market[$id] ?? -1; $best = null; $bestCount = 0;
	foreach ($secs as $s) {
		$n = 0;
		foreach ($info['entries'] as $e) if ($e['line'] > $s['start'] && $e['line'] < $s['end'] && ($market[$e['id']] ?? -2) === $want) $n++;
		if ($n > $bestCount) { $best = $s; $bestCount = $n; }
	}
	return $best;
}
if ($write) {
	$changed = 0;
	foreach ($plan as $path => $actions) {
		$info = null;
		foreach ($files as $group) if (isset($group[$path])) { $info = $group[$path]; break; }
		$lines = $info['lines'];
		$override = $ov . substr($path, strlen($dp));
		if (is_file($override) && file_get_contents($override) !== file_get_contents($path)) {
			fwrite(STDERR, "SKIP $path: the override copy differs from server/\n");
			continue;
		}
		$drop = []; $inserts = [];
		foreach ($actions as $a) {
			if ($a[0] === 'create') {
				$register = null;
				foreach ($lines as $n => $l) if (preg_match('/^npcType:register\(npcConfig\)/', $l)) $register = $n;
				if ($register === null) { $report['manualAdd'][] = basename($path) . ': no npcType:register line'; continue 2; }
				// above the "-- npcType registering the npcConfig table" comment that goes with the register line
				if ($register > 0 && preg_match('/^--.*register/i', $lines[$register - 1])) $register--;
				$block = ['-- Trade window: the real NPC\'s offers (CipSoft\'s data in the 15.11 client, tools/npc-shops.php)', 'npcConfig.shop = {'];
				foreach ($a[1] as $id => $c) {
					$block[] = formatEntry(['fields' => ['itemName' => '"' . $names[$id] . '"', 'clientId' => (string)$id], 'indent' => "\t", 'comma' => ',', 'rest' => ''], $c['buy'], $c['sell']);
				}
				array_push($block, '}', '-- On buy npc shop message', 'npcType.onBuyItem = function(npc, player, itemId, subType, amount, ignore, inBackpacks, totalCost)',
					"\tnpc:sellItem(player, itemId, amount, subType, 0, ignore, inBackpacks)", 'end', '-- On sell npc shop message',
					'npcType.onSellItem = function(npc, player, itemId, subtype, amount, ignore, name, totalCost)',
					"\tplayer:sendTextMessage(MESSAGE_TRADE, string.format(\"Sold %ix %s for %i gold.\", amount, name, totalCost))", 'end',
					'-- On check npc shop message (look item)', 'npcType.onCheckItem = function(npc, player, clientId, subType) end', '');
				$inserts[$register - 1] = array_merge($inserts[$register - 1] ?? [], $block);
			} elseif ($a[0] === 'fix') $lines[$a[1]['line']] = formatEntry($a[1], $a[2]['buy'], $a[2]['sell']);
			elseif ($a[0] === 'remove') $drop[$a[1]['line']] = true;
			else {
				[, $id, $c] = $a;
				$sec = targetSection($info, $id, $market, basename($path));
				if ($sec === null) { $report['manualAdd'][] = basename($path) . ":$id " . $names[$id]; continue; }
				// alphabetical place among the section's entries (after the last entry that sorts before it)
				$after = $sec['start']; $indent = "\t";
				foreach ($info['entries'] as $e) {
					if ($e['line'] <= $sec['start'] || $e['line'] >= $sec['end']) continue;
					$indent = $e['indent'];
					if (strcasecmp($e['name'], $names[$id]) <= 0) $after = $e['line'];
				}
				$new = ['fields' => ['itemName' => '"' . $names[$id] . '"', 'clientId' => (string)$id], 'indent' => $indent, 'comma' => ',', 'rest' => ''];
				$inserts[$after][] = formatEntry($new, $c['buy'], $c['sell']);
			}
		}
		$out = [];
		foreach ($lines as $n => $l) {
			if (!isset($drop[$n])) {
				// an entry line followed by inserted lines needs its comma
				if (isset($inserts[$n]) && ($e = parseEntry($l)) && $e['comma'] === '') $l = formatEntry($e, $e['buy'], $e['sell']);
				$out[] = $l;
			}
			foreach ($inserts[$n] ?? [] as $ins) $out[] = $ins;
		}
		$text = implode("\n", $out);
		file_put_contents($path, $text);
		if (!is_dir(dirname($override))) mkdir(dirname($override), 0777, true);
		file_put_contents($override, $text);
		$changed++;
	}
	printf("Written: %d NPC files (server/ and deploy/server-overrides/)\n", $changed);
}

// ---- endless gold: an item one NPC sells for less than another pays (after the changes above) ----------------
function goldLoops(array $files, array $plan, array $names): array {
	$low = []; $high = [];
	foreach ($files as $group) foreach ($group as $path => $info) {
		if ($info['currency'] !== 0) continue;
		$drop = []; $fixed = []; $added = [];
		foreach ($plan[$path] ?? [] as $a) {
			if ($a[0] === 'remove') $drop[$a[1]['line']] = true;
			elseif ($a[0] === 'fix') $fixed[$a[1]['line']] = $a[2];
			elseif ($a[0] === 'create') foreach ($a[1] as $id => $c) $added[] = [$id, $c['buy'], $c['sell']];
			else $added[] = [$a[1], $a[2]['buy'], $a[2]['sell']];
		}
		$rows = $added;
		foreach ($info['entries'] as $e) {
			if (isset($drop[$e['line']]) || isset($e['fields']['storageKey'])) continue;
			$c = $fixed[$e['line']] ?? $e;
			$rows[] = [$e['id'], $c['buy'], $c['sell']];
		}
		foreach ($rows as [$id, $buy, $sell]) {
			$who = basename($path, '.lua');
			if ($buy > 0 && (!isset($low[$id]) || $buy < $low[$id][0])) $low[$id] = [$buy, $who];
			if ($sell > 0 && (!isset($high[$id]) || $sell > $high[$id][0])) $high[$id] = [$sell, $who];
		}
	}
	$out = [];
	foreach ($high as $id => [$sell, $buyer]) {
		if (isset($low[$id]) && $sell > $low[$id][0]) $out[] = sprintf("%s (%d): %s sells for %d, %s pays %d", $names[$id] ?? '?', $id, $low[$id][1], $low[$id][0], $buyer, $sell);
	}
	return $out;
}

// ---- the NPCs a live test opens (their names as our files spell them) -------------------------------------------
if (($listFile = $opt('--npc-list')) !== null) {
	$list = [];
	foreach ($client as $npc => $_) foreach ($files[$npc] ?? [] as $path => $info) {
		if ($info['shop'] && preg_match('/internalNpcName\s*=\s*"([^"]+)"/', implode("\n", array_slice($info['lines'], 0, 5)), $m)) $list[] = $m[1];
	}
	sort($list);
	file_put_contents($listFile, "-- generated by tools/npc-shops.php --npc-list: NPCs we have a shop for that trade in CipSoft's data\nreturn {\n" .
		implode('', array_map(fn($n) => "\t\"" . addslashes($n) . "\",\n", $list)) . "}\n");
	printf("%d NPC names written to %s\n", count($list), $listFile);
	exit(0);
}

// ---- compare the trade windows a bot received ------------------------------------------------------------------
if ($receivedFile !== null) {
	// entries behind a quest storage are sent to a player without it as hidden items (id 0): not comparable
	$gated = [];
	foreach ($files as $npc => $group) foreach ($group as $info) foreach ($info['entries'] as $e) {
		if (isset($e['fields']['storageKey'])) $gated[$npc][$e['id']] = true;
	}
	$seen = []; $diff = []; $checked = 0;
	foreach (file($receivedFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $line) {
		$r = json_decode($line, true);
		$npc = norm($r['npc']);
		if (isset($seen[$npc]) || !isset($client[$npc])) continue;
		$seen[$npc] = true;
		$got = [];
		foreach ($r['items'] as $it) if ($it['id'] !== 0) $got[$it['id']][] = $it;
		foreach ($client[$npc] as $id => $c) {
			if (($c['cur'] !== 0 && $c['cur'] !== $r['currency']) || isset($keep[$npc][$id]) || !isset($names[$id]) || isset($gated[$npc][$id])) continue;
			$have = $got[$id] ?? [];
			if (isset($liquid[$id]) && (count($have) > 1 || ($have && $have[0]['subType'] !== 0))) continue; // per drink
			$checked++;
			if (count($have) !== 1) { $diff[] = sprintf("%s: %s (%d) %s", $r['npc'], $names[$id], $id, $have ? 'listed ' . count($have) . ' times' : 'missing'); continue; }
			if ($have[0]['buy'] !== $c['buy'] || $have[0]['sell'] !== $c['sell']) {
				$diff[] = sprintf("%s: %s (%d) buy %d sell %d, real %d/%d", $r['npc'], $names[$id], $id, $have[0]['buy'], $have[0]['sell'], $c['buy'], $c['sell']);
			}
		}
		foreach ($got as $id => $its) {
			if (isset($client[$npc][$id]) || isset($conflict[$npc][$id]) || isset($liquid[$id]) || isset($keep[$npc][$id])) continue;
			if (!isset($tradedAnywhere[$id])) continue; // items CipSoft's data does not know (reported by the static check)
			$diff[] = sprintf("%s: %s (%d) offered, the real NPC does not", $r['npc'], $names[$id] ?? '?', $id);
		}
	}
	$expected = 0;
	foreach ($client as $npc => $_) foreach ($files[$npc] ?? [] as $info) if ($info['shop']) { $expected++; break; }
	printf("Trade windows received: %d of %d NPCs we have a shop for; offers checked: %d; differences: %d\n", count($seen), $expected, $checked, count($diff));
	foreach ($diff as $d) echo "  $d\n";
	exit($diff ? 1 : 0);
}

// ---- report ------------------------------------------------------------------------------------------------------
if ($receivedFile === null) {
	$report['goldLoops'] = goldLoops($files, $plan, $names); // the shops as they are after $plan
	$report['goldLoopsNow'] = goldLoops($files, [], $names);
	$report['conflict'] = [];
	foreach ($conflict ?? [] as $npc => $ids) foreach ($ids as $id => $_) $report['conflict'][] = ($clientNpc[$npc] ?? $npc) . ":$id " . ($names[$id] ?? '?');
	ob_start();
	printf("Trading NPCs in CipSoft's data: %d; our files with differences: %d\n", count($client), count($plan));
	printf("Price fixes: %d, offers to add: %d, offers the real NPC does not have: %d\n", $report['fix'], $report['add'], $report['remove']);
	foreach (['goldLoops', 'goldLoopsNow', 'conflict', 'manualAdd', 'liquid', 'duplicate', 'unknownItem', 'otherCurrency', 'noShop', 'noFile', 'extraUnknown'] as $k) {
		printf("%s (%d): %s\n", $k, count($report[$k]), implode(', ', $report[$k]));
	}
	echo "\nPer NPC:\n";
	ksort($detail);
	foreach ($detail as $base => $rows) echo "$base\n" . implode("\n", $rows) . "\n";
	$text = ob_get_clean();
	if ($reportFile) file_put_contents($reportFile, $text);
	echo implode("\n", array_slice(explode("\n", $text), 0, 2)) . "\n";
	exit($report['fix'] + $report['add'] + $report['remove'] > 0 && !$write ? 1 : 0);
}
