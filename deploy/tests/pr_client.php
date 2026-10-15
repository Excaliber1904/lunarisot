<?php
// The Phase Regalia's scripted test clients (C4b, 2026-10-07; tests pr9_trade and pr12_bow_shot): real game clients
// (setup/tibia-protocol.php) that send the packets a player's client sends, on cue from a server test. The server test
// writes one request at a time into logs/pr-client-<server>/<character>.req ({"n": 3, "op": "trade", ...}); this script sends
// it and answers in logs/pr-client-<server>/<character>.ack ({"n": 3, "texts": [...]}) with the server's text messages of the
// next second. So a Lua test can drive trades, the Market, the Supply Stash, the forge and attacks through the engine's
// own packet handlers, and check what they did on the server side.
//
//   php deploy/tests/pr_client.php <server 1|2> <seconds> "@bot1:Bot Tester 1" ["@bot2:Bot Tester 2" ...]
//
// The accounts are the bot accounts (setup/bot-accounts.local.sql: one password, read here and never printed). Server 2
// takes its sessions from its own login server: the caller sets TIBIAOT_LOGIN_URL (deploy/tests/run.ps1 does).
// Ops: use (x, y, z, id, stack, index), move (from x/y/z/id/stack, to x/y/z, count), equip (id[, tier]: the equip
// hotkey; deploy/tests/eq_moves.lua), npcbuy (id, count, amount[, ignorecap, bags]: a purchase from the NPC shop window
// the test opened; deploy/tests/em02_change.lua), lootlist (filter[, item]: the quick loot list;
// deploy/tests/em04_inner_bags.lua), browse (x, y, z: a square's browse field; deploy/tests/em07_moved_event.lua), walk
// (dir 0 north, 1 east, 2 south, 3 west; times; every, in ms: a held arrow key; answered a second after its last step;
// deploy/tests/em14_send_back.lua), vipgroup (group, name: a VIP group renamed; deploy/tests/u4149_vip_rename.lua), trade
// (x, y, z, id, stack,
// partner), accept, closetrade, sell / buy (id, tier, amount, price), acceptoffer (timestamp, counter, amount),
// canceloffer (timestamp, counter), leavemarket, stow (x, y, z, id, stack, count), withdraw (id, count, stack), fuse
// (first, tier, second, core, reduce), attack (creature), modes (fight, chase, secure), close (cid), noop, say (text),
// quit (closes containers 12 and 13 first: the numbers the tests open their own containers as). An inventory square is x 65535, y the slot
// (or 64 + the open container's number), z the index.
declare(strict_types=1);
require __DIR__ . '/../../setup/tibia-protocol.php';

$repo = dirname(__DIR__, 2);
[, $server, $seconds] = array_pad($argv, 3, null);
$pairs = array_slice($argv, 3);
if (!in_array($server, ['1', '2'], true) || !is_numeric($seconds) || !$pairs) {
	fwrite(STDERR, "usage: php pr_client.php <server 1|2> <seconds> \"@bot1:Bot Tester 1\" [...]\n");
	exit(2);
}
if (!preg_match('/password: (\S+)/', (string)file_get_contents("$repo/setup/bot-accounts.local.sql"), $m)) {
	fwrite(STDERR, "no bot password in setup/bot-accounts.local.sql\n");
	exit(2);
}
$password = $m[1];
$port = $server === '2' ? 7272 : 7172;
$dir = "$repo/logs/pr-client-$server"; // one folder per server (pr_lib.lua PRT.CLIENT_DIR)
if (!is_dir($dir)) {
	mkdir($dir, 0777, true);
}

function slug(string $name): string { return strtolower(preg_replace('/[^A-Za-z0-9]+/', '-', $name)); }
function u8(int $v): string { return chr($v & 0xFF); }
function u16(int $v): string { return pack('v', $v); }
function u32(int $v): string { return pack('V', $v); }
function u64(int $v): string { return pack('P', $v); }
function place(array $r, string $p = ''): string { return u16((int)$r[$p . 'x']) . u16((int)$r[$p . 'y']) . u8((int)$r[$p . 'z']); }

/** The server's text messages in a frame (0xB4: type, u16 length, text), as setup/bot.php reads them. */
function texts(string $m): array
{
	$found = [];
	$offset = 0;
	while (($at = strpos($m, "\xB4", $offset)) !== false) {
		$offset = $at + 1;
		if ($at + 4 > strlen($m)) {
			break;
		}
		$len = unpack('v', substr($m, $at + 2, 2))[1];
		$text = substr($m, $at + 4, $len);
		if ($len >= 4 && strlen($text) === $len && preg_match('/^[\x20-\x7E]+$/', $text)) {
			$found[] = $text;
			$offset = $at + 4 + $len;
		}
	}
	return $found;
}

/** The packet for one request (or null for an unknown op). */
function packet(array $r): ?string
{
	switch ($r['op'] ?? '') {
		case 'use': return "\x82" . place($r) . u16((int)$r['id']) . u8((int)$r['stack']) . u8((int)($r['index'] ?? 0));
		case 'move': return "\x78" . place($r, 'from') . u16((int)$r['id']) . u8((int)$r['stack']) . place($r, 'to') . u8((int)($r['count'] ?? 1));
		// (playtest chat C, 2026-10-14) the equip hotkey; the tier byte only for an item with a forge classification
		// (protocolgame.cpp parseHotkeyEquip)
		case 'equip': return "\x77" . u16((int)$r['id']) . (isset($r['tier']) ? u8((int)$r['tier']) : '');
		// (engine chat M, 2026-10-14) an NPC purchase from the open shop window: id, count (the item's count or subtype),
		// amount, ignorecap, bags (protocolgame.cpp parsePlayerBuyOnShop; deploy/tests/em02_change.lua)
		case 'npcbuy': return "\x7A" . u16((int)$r['id']) . u8((int)($r['count'] ?? 1)) . u16((int)$r['amount']) . u8((int)($r['ignorecap'] ?? 0)) . u8((int)($r['bags'] ?? 0));
		// (engine chat M, 2026-10-15) a sale to the open shop window: id, count (the item's count or subtype), amount,
		// ignoreequipped (protocolgame.cpp parsePlayerSellOnShop; deploy/tests/em23_shop_storage.lua)
		case 'npcsell': return "\x7B" . u16((int)$r['id']) . u8((int)($r['count'] ?? 1)) . u16((int)$r['amount']) . u8((int)($r['ignoreequipped'] ?? 0));
		// (engine chat M, 2026-10-14) the quick loot list a client sends at login and after each change: filter (0 skipped
		// loot, 1 accepted loot) and one item, or none (protocolgame.cpp parseQuickLootBlackWhitelist; deploy/tests/em04_inner_bags.lua)
		case 'lootlist': return "\x91" . u8((int)$r['filter']) . (empty($r['item']) ? u16(0) : u16(1) . u16((int)$r['item']));
		// (engine chat M, 2026-10-14) a square's browse field: Canary opens it as container 15 - ((x % 3) * 3 + y % 3), and
		// while it is open the square's items lie in it (protocolgame.cpp parseBrowseField; deploy/tests/em07_moved_event.lua)
		case 'browse': return "\xCB" . place($r);
		// (engine chat M, 2026-10-15) a VIP group renamed: group (its id), name (protocolgame.cpp parseVipGroupActions,
		// action 2; deploy/tests/u4149_vip_rename.lua)
		case 'vipgroup': return "\xDF\x02" . u8((int)$r['group']) . u16(strlen((string)($r['name'] ?? 'x'))) . (string)($r['name'] ?? 'x');
		// (engine chat M, 2026-10-15) the Market's browse of one item (browse type 3); the tier byte only for an item with a
		// forge classification (protocolgame.cpp parseMarketBrowse; deploy/tests/em17_market_refusal.lua)
		case 'marketbrowse': return "\xF5" . u8(3) . u16((int)$r['item']) . (isset($r['tier']) ? u8((int)$r['tier']) : '');
		// (engine chat M, 2026-10-15) the Cyclopedia's character info of the player itself (id 0) of one type; recent
		// deaths and kills also send entries per page and the page (protocolgame.cpp parseCyclopediaCharacterInfo;
		// deploy/tests/em18_no_weapon_stats.lua)
		case 'cyclopedia': return "\xE5" . u32(0) . u8((int)$r['type']) . (isset($r['page']) ? u16((int)($r['perpage'] ?? 5)) . u16((int)$r['page']) : '');
		case 'trade': return "\x7D" . place($r) . u16((int)$r['id']) . u8((int)$r['stack']) . u32((int)$r['partner']);
		case 'accept': return "\x7F";
		case 'closetrade': return "\x80";
		case 'sell':
		case 'buy':
			// the tier byte is sent for items with a forge classification (protocolgame.cpp parseMarketCreateOffer)
			return "\xF6" . u8($r['op'] === 'sell' ? 1 : 0) . u16((int)$r['id']) . (isset($r['tier']) ? u8((int)$r['tier']) : '') . u16((int)$r['amount']) . u64((int)$r['price']) . u8(0);
		case 'acceptoffer': return "\xF8" . u32((int)$r['timestamp']) . u16((int)$r['counter']) . u16((int)$r['amount']);
		case 'canceloffer': return "\xF7" . u32((int)$r['timestamp']) . u16((int)$r['counter']);
		case 'leavemarket': return "\xF4";
		case 'stow': return "\x28" . u8(0) . place($r) . u16((int)$r['id']) . u8((int)$r['stack']) . u8((int)($r['count'] ?? 1));
		case 'withdraw': return "\x28" . u8(3) . u16((int)$r['id']) . u32((int)$r['count']) . u8((int)($r['stack'] ?? 0));
		case 'fuse': return "\xBF" . u8(0) . u8(0) . u16((int)$r['first']) . u8((int)$r['tier']) . u16((int)$r['second']) . u8((int)($r['core'] ?? 0)) . u8((int)($r['reduce'] ?? 0));
		case 'attack': return "\xA1" . u32((int)$r['creature']) . u32((int)$r['creature']);
		case 'modes': return "\xA0" . u8((int)$r['fight']) . u8((int)$r['chase']) . u8((int)$r['secure']); // chase 0: stand still

		case 'close': return "\x87" . u8((int)$r['cid']);
		case 'noop': return '';
		case 'say': return "\x96\x01" . u16(strlen((string)$r['text'])) . (string)$r['text'];
		default: return null;
	}
}

$clients = [];
foreach ($pairs as $pair) {
	[$email, $name] = array_pad(explode(':', $pair, 2), 2, '');
	$client = new TibiaGameClient('127.0.0.1', $port, TibiaGameClient::keyPath($server === '2' ? "$repo/server2" : "$repo/server"));
	if (!$client->login($email, $password, $name)) {
		fwrite(STDERR, "$name: login failed\n");
		exit(1);
	}
	$slug = slug($name);
	@unlink("$dir/$slug.ack");
	$clients[$slug] = ['name' => $name, 'client' => $client, 'last' => 0, 'pending' => null, 'texts' => [], 'walk' => null];
	// (engine chat M, 2026-10-15) a login counts when the player's own appear came (0x17, its id, the beat 50): world data
	// alone also came when the server sent a tile update in its place, and the real client then hung on "connecting"
	// (00-upstream-4150, deploy/tests/u4150_crowded_check.lua)
	if (!preg_match('/\x17.{4}\x32\x00/s', implode('', $client->loginMessages))) {
		echo "$name: in the world without its own appear (no 0x17)\n";
	} else {
		echo "$name: logged in\n";
	}
}
usleep(2000000);

$end = microtime(true) + (float)$seconds;
$nextPing = microtime(true) + 5;
try {
	while (microtime(true) < $end && $clients) {
		foreach ($clients as $slug => &$c) {
			try {
				$frames = $c['client']->drain();
			} catch (RuntimeException $e) {
				// a client that asked to quit: the server closing the connection is its logout, not a failure
				if ($c['pending'] !== null && $c['pending']['op'] === 'quit') {
					file_put_contents("$dir/$slug.ack.tmp", json_encode(['n' => $c['pending']['n'], 'op' => 'quit', 'texts' => $c['texts']]));
					rename("$dir/$slug.ack.tmp", "$dir/$slug.ack");
					echo "{$c['name']}: logged out
";
					unset($clients[$slug]);
					continue;
				}
				throw $e;
			}
			foreach ($frames as $m) {
				if ($m === "\x1D") {
					$c['client']->pingBack();
				}
				foreach (texts($m) as $text) {
					$c['texts'][] = $text;
				}
			}
			// (engine chat M, 2026-10-15) a walk under way: its next step packet when its time has come
			if ($c['walk'] !== null && microtime(true) >= $c['walk']['next']) {
				$c['client']->send($c['walk']['packet']);
				$c['walk']['next'] += $c['walk']['every'];
				if (--$c['walk']['left'] <= 0) {
					$c['walk'] = null;
				}
			}
			// a request answered one second after it was sent: the texts the server sent meanwhile
			if ($c['pending'] !== null && microtime(true) >= $c['pending']['at'] + 1.0) {
				$ack = json_encode(['n' => $c['pending']['n'], 'op' => $c['pending']['op'], 'texts' => $c['texts']]);
				file_put_contents("$dir/$slug.ack.tmp", $ack);
				rename("$dir/$slug.ack.tmp", "$dir/$slug.ack");
				echo "{$c['name']}: {$c['pending']['op']} #{$c['pending']['n']}" . ($c['texts'] ? ' -> ' . implode(' | ', $c['texts']) : '') . "\n";
				$quit = $c['pending']['op'] === 'quit';
				$c['pending'] = null;
				$c['texts'] = [];
				if ($quit) {
					$c['client']->close();
					unset($clients[$slug]);
					continue;
				}
			}
			if ($c['pending'] === null && is_file("$dir/$slug.req")) {
				$r = json_decode((string)@file_get_contents("$dir/$slug.req"), true);
				if (is_array($r) && isset($r['n']) && (int)$r['n'] > $c['last']) {
					$c['last'] = (int)$r['n'];
					$c['texts'] = [];
					$at = microtime(true);
					if ($r['op'] === 'quit') {
						// the test's own containers (12 and 13) closed first: Canary saves an open container as open, and the
						// next login opens it again
						$c['client']->send("\x87" . u8(12));
						$c['client']->send("\x87" . u8(13));
						$c['client']->logout();
					} elseif ($r['op'] === 'walk') {
						// (engine chat M, 2026-10-15) what a client sends while an arrow key is held: one step packet after
						// another (protocolgame.cpp parsePacket 0x65-0x68, Game::playerMove); the server walks them at the
						// player's own speed. The answer comes a second after the last step.
						$times = max(1, (int)($r['times'] ?? 1));
						$every = max(50, (int)($r['every'] ?? 50)) / 1000;
						$c['walk'] = ['packet' => u8(0x65 + ((int)($r['dir'] ?? 0) & 3)), 'left' => $times, 'every' => $every, 'next' => $at];
						$at += $times * $every;
					} else {
						$p = packet($r);
						if ($p === null) {
							$c['texts'][] = "unknown op {$r['op']}";
						} elseif ($p !== '') {
							$c['client']->send($p);
						}
					}
					$c['pending'] = ['n' => (int)$r['n'], 'op' => (string)$r['op'], 'at' => $at];
				}
			}
		}
		unset($c);
		if (microtime(true) >= $nextPing) {
			foreach ($clients as $c) {
				$c['client']->pingBack();
				$c['client']->ping();
			}
			$nextPing = microtime(true) + 5;
		}
		usleep(50000);
	}
	foreach ($clients as $c) {
		$c['client']->logout();
		usleep(300000);
		$c['client']->close();
		echo "{$c['name']}: logged out\n";
	}
	exit(0);
} catch (RuntimeException $e) {
	echo 'FAIL: ' . $e->getMessage() . "\n";
	exit(1);
}
