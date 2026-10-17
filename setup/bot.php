<?php
// Load / soak test bot: logs a character in and plays for a while - walks around, turns, talks,
// answers pings and optionally runs chat commands - then logs out. Reports any disconnect or error.
//
// Usage: php setup/bot.php <email> <password> "<character>" <seconds> [command;command;...] [host] [port]
// A command is said in chat, or is "@use x,y,z,itemId,stackpos" / "@rotate x,y,z,itemId,stackpos" (a map square),
// or "@wait <seconds>" (a pause).
// Exit code 0 = stayed connected the whole time and logged out cleanly.
// TIBIAOT_BOT_STILL=1: stand still and stay quiet (for scripted tests that place the character).
// TIBIAOT_BOT_SECURE=0: turn secure mode off after login (for PvP tests; the client default is on).
// TIBIAOT_BOT_OTCR=1: log in as the Lunaris Client's kind of client (OTClient Redemption, operating system 10), so the
// server builds this character's packets in that layout (a livestream whose viewer is the Lunaris Client).
// TIBIAOT_BOT_WATCH="Name;Other Name": print every time the server sends this client the full description of
// a creature with one of these names (what the client shows above it), e.g. to check a boss's form change.
// TIBIAOT_BOT_SHOPS=<file>: write every NPC trade window received to <file> (JSON lines; see $shopSeen).
// TIBIAOT_BOT_RESTING=<file>: write every Resting Area status received to <file> (JSON lines; see $restingSeen).
// TIBIAOT_BOT_TALK=<file>: write every line said to this client and every server text message to <file>, with the time
// it arrived (JSON lines; see $talkSeen).

declare(strict_types=1);
require __DIR__ . '/tibia-protocol.php';

[$script, $email, $password, $character, $seconds] = array_pad($argv, 5, null);
$commands = array_values(array_filter(array_map('trim', explode(';', $argv[5] ?? ''))));
$host = $argv[6] ?? '127.0.0.1';
$port = (int)($argv[7] ?? 7172);
if ($email === null || $password === null || $character === null || $seconds === null) {
	fwrite(STDERR, "Usage: php {$script} <email> <password> \"<character>\" <seconds> [commands] [host] [port]\n");
	exit(2);
}

$tag = str_pad($character, 16);
$client = new TibiaGameClient($host, $port, TibiaGameClient::keyPath(__DIR__ . '/../server'));
$stats = ['moves' => 0, 'says' => 0, 'pings' => 0, 'messages' => 0, 'bytes' => 0];
$start = microtime(true);

$watch = array_values(array_filter(array_map('trim', explode(';', (string)getenv('TIBIAOT_BOT_WATCH')))));
$watchCreatures = function (string $m) use ($watch, $tag, $start): void {
	foreach ($watch as $name) {
		$needle = pack('v', strlen($name)) . $name;
		$offset = 0;
		while (($pos = strpos($m, $needle, $offset)) !== false) {
			$offset = $pos + 1;
			// a full creature description: u16 0x61, u32 removed id, u32 creature id, u8 type, then the name
			if ($pos >= 11 && substr($m, $pos - 11, 2) === "\x61\x00") {
				$id = unpack('V', substr($m, $pos - 5, 4))[1];
				printf("%s [%6.1fs] creature shown as \"%s\" (id %d)\n", $tag, microtime(true) - $start, $name, $id);
			}
		}
	}
};

// TIBIAOT_BOT_PREMIUM=1: print the premium time the game server sends the client (basic data 0x9F: premium byte, u32
// "premium until"), the value the client shows on the character list after logout
$watchPremium = getenv('TIBIAOT_BOT_PREMIUM') === '1';
$premiumSeen = function (string $m) use ($watchPremium, $tag, $start): void {
	if (!$watchPremium) {
		return;
	}
	$now = time();
	$offset = 0;
	while (($pos = strpos($m, "\x9F", $offset)) !== false) {
		$offset = $pos + 1;
		if ($pos + 6 > strlen($m)) {
			break;
		}
		$premium = ord($m[$pos + 1]);
		$until = unpack('V', substr($m, $pos + 2, 4))[1];
		if (($premium === 1 && $until >= $now && $until <= $now + 400 * 86400) || ($premium === 0 && $until === 0)) {
			printf("%s [%6.1fs] premium %s until %d (%.1f days)\n", $tag, microtime(true) - $start, $premium ? 'yes' : 'no', $until, $until ? ($until - $now) / 86400 : 0);
		}
	}
};

// TIBIAOT_BOT_SHOPS=<file>: append every NPC trade window the server sends (0x7A: NPC name, currency, and per item
// id, subtype, name, weight, buy and sell price) to <file> as one JSON line, as the client receives it
$shopFile = (string)getenv('TIBIAOT_BOT_SHOPS');
$shopSeen = function (string $m) use ($shopFile): void {
	if ($shopFile === '') {
		return;
	}
	$offset = 0;
	while (($pos = strpos($m, "\x7A", $offset)) !== false) {
		$offset = $pos + 1;
		$i = $pos + 1;
		$str = function () use ($m, &$i): ?string {
			if ($i + 2 > strlen($m)) return null;
			$len = unpack('v', substr($m, $i, 2))[1];
			if ($i + 2 + $len > strlen($m)) return null;
			$s = substr($m, $i + 2, $len);
			$i += 2 + $len;
			return $s;
		};
		$npc = $str();
		if ($npc === null || $npc === '' || !preg_match('/^[\x20-\x7E]+$/', $npc) || $i + 2 > strlen($m)) continue;
		$currency = unpack('v', substr($m, $i, 2))[1]; $i += 2;
		if ($str() === null || $i + 2 > strlen($m)) continue;
		$count = unpack('v', substr($m, $i, 2))[1]; $i += 2;
		$items = []; $ok = true;
		for ($k = 0; $k < $count; $k++) {
			if ($i + 3 > strlen($m)) { $ok = false; break; }
			$id = unpack('v', substr($m, $i, 2))[1]; $sub = ord($m[$i + 2]); $i += 3;
			$name = $str();
			if ($name === null || ($name !== '' && !preg_match('/^[\x20-\x7E]+$/', $name)) || $i + 12 > strlen($m)) { $ok = false; break; }
			[, $weight, $buy, $sell] = unpack('V3', substr($m, $i, 12)); $i += 12;
			$items[] = ['id' => $id, 'subType' => $sub, 'name' => $name, 'buy' => $buy, 'sell' => $sell];
		}
		if (!$ok) continue;
		file_put_contents($shopFile, json_encode(['npc' => $npc, 'currency' => $currency, 'items' => $items]) . "\n", FILE_APPEND);
		$offset = $i;
	}
};

// TIBIAOT_BOT_RESTING=<file>: append every Resting Area status the server sends (0xA9: u8 on a resting area, u8 a bonus
// active, the icon's tooltip; what the client shows as "Within (Active) Resting Area") to <file> as one JSON line, with
// the character and the time it arrived (Unix seconds)
$restingFile = (string)getenv('TIBIAOT_BOT_RESTING');
$restingSeen = function (string $m) use ($restingFile, $character): void {
	if ($restingFile === '') {
		return;
	}
	$offset = 0;
	while (($pos = strpos($m, "\xA9", $offset)) !== false) {
		$offset = $pos + 1;
		if ($pos + 5 > strlen($m)) {
			break;
		}
		$resting = ord($m[$pos + 1]);
		$active = ord($m[$pos + 2]);
		$len = unpack('v', substr($m, $pos + 3, 2))[1];
		$text = substr($m, $pos + 5, $len);
		// only the server's two tooltips ("Resting Area (no active bonus)", "Active Resting Area Bonuses: ...") count
		if ($resting > 1 || $active > 1 || strlen($text) !== $len || !preg_match('/^(Resting Area \(no active bonus\)|Active Resting Area Bonuses: [\x20-\x7E\n]+)$/D', $text)) {
			continue;
		}
		file_put_contents($restingFile, json_encode(['character' => $character, 'time' => round(microtime(true), 3), 'resting' => $resting, 'active' => $active, 'text' => $text]) . "\n", FILE_APPEND);
		$offset = $pos + 5 + $len;
	}
};

// TIBIAOT_BOT_TALK=<file>: append what this client is told, as it arrives (playtest chat A, 2026-10-14: when each part of
// an NPC's answer comes, its {keyword} braces, and whether "Your questlog has been updated." comes after the NPC's line):
//   a creature's speech (0xAA: u32 statement, the speaker's name, u8 traded, u16 level, u8 type, a position for the say
//   types 1-3 and an NPC's line to the player 10, none for 11, CipSoft's NPC_FROM, an NPC answer's further parts since
//   chat G's D113, the text): {"kind": "speech", "name", "type", "text"};
//   a server text message of the plain kind (0xB4: u8 type, the text): {"kind": "message", "type", "text"};
// each with the character and the time it arrived (Unix seconds, ms). A frame can hold several packets, so both are
// looked for anywhere in it; the speaker's name, the type and the lengths must fit, the texts hold no control bytes.
$talkFile = (string)getenv('TIBIAOT_BOT_TALK');
$talkSeen = function (string $m) use ($talkFile, $character): void {
	if ($talkFile === '') {
		return;
	}
	$now = round(microtime(true), 3);
	$size = strlen($m);
	$lines = [];
	$offset = 0;
	while (($pos = strpos($m, "\xAA", $offset)) !== false) {
		$offset = $pos + 1;
		$i = $pos + 5;
		if ($i + 2 > $size) {
			break;
		}
		$nameLen = unpack('v', substr($m, $i, 2))[1];
		$i += 2;
		if ($nameLen < 1 || $nameLen > 40 || $i + $nameLen + 4 > $size) {
			continue;
		}
		$name = substr($m, $i, $nameLen);
		$i += $nameLen + 3; // the name, the traded byte, the level
		$type = ord($m[$i]);
		$i += $type === 11 ? 1 : 6; // the type, and the position (x, y: u16; z: u8) but for 11
		if (!preg_match('/^[\x20-\x7E]+$/', $name) || !in_array($type, [1, 2, 3, 10, 11], true) || $i + 2 > $size) {
			continue;
		}
		$textLen = unpack('v', substr($m, $i, 2))[1];
		$i += 2;
		$text = substr($m, $i, $textLen);
		if ($textLen < 1 || strlen($text) !== $textLen || preg_match('/[\x00-\x1F\x7F]/', $text)) {
			continue;
		}
		$lines[] = ['character' => $character, 'time' => $now, 'kind' => 'speech', 'name' => $name, 'type' => $type, 'text' => $text];
		$offset = $i + $textLen;
	}
	$offset = 0;
	while (($pos = strpos($m, "\xB4", $offset)) !== false) {
		$offset = $pos + 1;
		if ($pos + 4 > $size) {
			break;
		}
		$len = unpack('v', substr($m, $pos + 2, 2))[1];
		$text = substr($m, $pos + 4, $len);
		if ($len >= 4 && strlen($text) === $len && preg_match('/^[\x20-\x7E]+$/', $text)) {
			$lines[] = ['character' => $character, 'time' => $now, 'kind' => 'message', 'type' => ord($m[$pos + 1]), 'text' => $text];
			$offset = $pos + 4 + $len;
		}
	}
	// one write a frame, locked: run.ps1's bots (GOD's too) append to one file at once, and unlocked appends from two
	// processes interleaved and broke lines
	$out = '';
	foreach ($lines as $line) {
		$out .= json_encode($line, JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE) . "\n";
	}
	if ($out !== '') {
		file_put_contents($talkFile, $out, FILE_APPEND | LOCK_EX);
	}
};

try {
	if (!$client->login($email, $password, $character)) {
		echo "{$tag} REFUSED: {$client->refusal}\n";
		exit(1);
	}
	array_map($premiumSeen, $client->loginMessages);
	array_map($restingSeen, $client->loginMessages);
		array_map($talkSeen, $client->loginMessages);
	$end = $start + (float)$seconds;
	$nextMove = $nextPing = $nextSay = microtime(true);
	if (getenv('TIBIAOT_BOT_STILL') === '1') {
		$nextMove = $nextSay = INF;
	}
	$lines = ['hi', 'hello', 'trade', 'anyone hunting?', 'selling rope', 'bye'];

	// Canary drops chat that arrives while it is still finishing the login (a real client takes seconds
	// to load), so settle first, then send each command and wait for the server to answer.
	usleep(2000000);
	foreach ($client->drain() as $m) { $watchCreatures($m); $premiumSeen($m); $shopSeen($m); $restingSeen($m); $talkSeen($m); }
	if (getenv('TIBIAOT_BOT_SECURE') === '0') {
		$client->setFightModes(2, false, false);
	}
	foreach ($commands as $cmd) {
		// "@wait <seconds>": say nothing for a while (lines a bot's commands up with a test's timeline)
		if (preg_match('/^@wait (\d+(?:\.\d+)?)$/', $cmd, $a)) {
			usleep((int)((float)$a[1] * 1000000));
			foreach ($client->drain() as $m) { $watchCreatures($m); $premiumSeen($m); $shopSeen($m); $restingSeen($m); $talkSeen($m); }
			continue;
		}
		// "@use x,y,z,itemId,stackpos" / "@rotate x,y,z,itemId,stackpos": client actions on a map square (for tests)
		if (preg_match('/^@(use|rotate) (\d+),(\d+),(\d+),(\d+),(\d+)$/', $cmd, $a)) {
			[, $what, $x, $y, $z, $id, $stack] = $a;
			$what === 'use' ? $client->useItem((int)$x, (int)$y, (int)$z, (int)$id, (int)$stack) : $client->rotateItem((int)$x, (int)$y, (int)$z, (int)$id, (int)$stack);
			usleep(1000000);
			foreach ($client->drain() as $m) { $watchCreatures($m); $premiumSeen($m); $shopSeen($m); $restingSeen($m); $talkSeen($m); }
			continue;
		}
		$client->say($cmd);
		$stats['says']++;
		usleep(1000000);
		foreach ($client->drain() as $m) {
			$watchCreatures($m);
			$premiumSeen($m);
			$shopSeen($m);
			$restingSeen($m);
			$talkSeen($m);
			// server text messages (0xB4: type byte, u16 length, text); a frame can hold several messages,
			// e.g. creature updates first, so look for them anywhere in it
			$offset = 0;
			while (($pos = strpos($m, "\xB4", $offset)) !== false) {
				$offset = $pos + 1;
				if ($pos + 4 > strlen($m)) {
					break;
				}
				$len = unpack('v', substr($m, $pos + 2, 2))[1];
				$text = substr($m, $pos + 4, $len);
				if ($len >= 4 && strlen($text) === $len && preg_match('/^[\x20-\x7E]+$/', $text)) {
					printf("%s cmd %-28s -> %s\n", $tag, $cmd, $text);
					$offset = $pos + 4 + $len;
				}
			}
		}
	}

	while (microtime(true) < $end) {
		foreach ($client->drain() as $m) {
			$watchCreatures($m);
			$premiumSeen($m);
			$shopSeen($m);
			$restingSeen($m);
			$talkSeen($m);
			$stats['messages']++;
			$stats['bytes'] += strlen($m);
			if ($m === "\x1D") { // server ping -> answer
				$client->pingBack();
			}
		}
		$now = microtime(true);
		if ($now >= $nextMove) {
			// Wander: mostly walk, sometimes turn. Walking into walls is fine; the server just refuses.
			random_int(0, 4) === 0 ? $client->turn(random_int(0, 3)) : $client->walk(random_int(0, 3));
			$stats['moves']++;
			$nextMove = $now + random_int(300, 900) / 1000;
		}
		if ($now >= $nextPing) {
			$client->pingBack();
			$client->ping();
			$stats['pings']++;
			$nextPing = $now + 5;
		}
		if ($now >= $nextSay) {
			$client->say($lines[array_rand($lines)]);
			$stats['says']++;
			$nextSay = $now + random_int(20, 40);
		}
		usleep(50000);
	}

	$client->logout();
	usleep(500000);
	$client->drain();
	printf("%s OK   %4ds online, %d moves, %d says, %d pings, %d server messages (%s KB)\n",
		$tag, (int)(microtime(true) - $start), $stats['moves'], $stats['says'], $stats['pings'], $stats['messages'], number_format($stats['bytes'] / 1024));
	exit(0);
} catch (RuntimeException $e) {
	if (str_contains($e->getMessage(), 'connection closed') && microtime(true) >= $start + (float)$seconds) {
		printf("%s OK   logged out after %ds\n", $tag, (int)(microtime(true) - $start));
		exit(0);
	}
	printf("%s FAIL after %ds: %s\n", $tag, (int)(microtime(true) - $start), $e->getMessage());
	exit(1);
} finally {
	$client->close();
}
