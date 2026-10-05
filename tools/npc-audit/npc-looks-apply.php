<?php
// Writes NPC looks matched pixel by pixel against TibiaWiki's sprites (tools/npc-audit/look-match.js; owner rule
// 2026-10-04: every look we cannot verify is researched to the most accurate version) into the NPC files: the server/
// copy and its override together (refuses a pair that differs), the outfit block's colours and addons, and a comment
// with the old values above the block.
// Usage: tools\php\php.exe tools\npc-audit\npc-looks-apply.php <list> [--dry-run]
//   <list>: one NPC per line, "file|addons|head|body|legs|feet[|lookType[|note]]" (file = the NPC file's name without
//   .lua; lookType only when the outfit itself changes, empty to keep it; note = the comment's source instead of "NPC
//   looks audit"). Comments already above the outfit stay (2026-10-05, the follow-up: an owner's pick noted there must
//   not be lost); the new one goes right above the outfit.
//   Item looks (2026-10-05): "file|ex=<object id>[|note]" makes the outfit block that item (lookTypeEx); ex=0 makes the
//   NPC invisible (lookType = 0), as TibiaWiki shows NPCs whose picture is their name only.
$repo = 'C:/Users/svega/TibiaOT';
$list = $argv[1] ?? '';
$dry = in_array('--dry-run', $argv, true);
if (!is_file($list)) {
	fwrite(STDERR, "usage: php npc-looks-apply.php <list> [--dry-run]\n");
	exit(2);
}
$keys = ['lookAddons' => 1, 'lookHead' => 2, 'lookBody' => 3, 'lookLegs' => 4, 'lookFeet' => 5];
$done = $same = 0;
$problems = [];
foreach (file($list, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $line) {
	if (trim($line) === '' || trim($line)[0] === '#') {
		continue;
	}
	$p = explode('|', trim($line));
	$isItem = isset($p[1]) && str_starts_with($p[1], 'ex=');
	if (!$isItem && (count($p) < 6 || count($p) > 8) || $isItem && count($p) > 3) {
		$problems[] = "bad line: $line";
		continue;
	}
	$a = "$repo/server/data-otservbr-global/npc/{$p[0]}.lua";
	$b = "$repo/deploy/server-overrides/data-otservbr-global/npc/{$p[0]}.lua";
	if (!is_file($a) || !is_file($b)) {
		$problems[] = "{$p[0]}: a copy is missing";
		continue;
	}
	$src = file_get_contents($a);
	if ($src !== file_get_contents($b)) {
		$problems[] = "{$p[0]}: the two copies differ";
		continue;
	}
	if (str_contains($src, "\r\n") || !preg_match('/npcConfig\.outfit = \{\n(.*?)\n\}\n/s', $src, $m, PREG_OFFSET_CAPTURE)) {
		$problems[] = "{$p[0]}: no plain outfit block";
		continue;
	}
	$block = $m[1][0];
	if ($isItem) {
		$ex = (int)substr($p[1], 3);
		$note = isset($p[2]) && trim($p[2]) !== '' ? trim($p[2]) : 'NPC looks audit';
		$oldEx = preg_match('/\blookTypeEx\s*=\s*(\d+)/', $block, $v) ? (int)$v[1] : 0;
		$oldType = preg_match('/\blookType\s*=\s*(\d+)/', $block, $v) ? (int)$v[1] : 0;
		$newBlock = $ex > 0 ? "\tlookTypeEx = $ex," : "\tlookType = 0,";
		if (trim($block) === trim($newBlock)) {
			$same++;
			continue;
		}
		$was = $oldEx > 0 ? "item look $oldEx" : ($oldType > 0 ? "outfit $oldType" : 'invisible');
		$comment = "-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel ($note; was $was)\n";
		$out = substr($src, 0, $m[0][1]) . $comment . "npcConfig.outfit = {\n" . $newBlock . "\n}\n" . substr($src, $m[0][1] + strlen($m[0][0]));
		if (!$dry) {
			file_put_contents($a, $out);
			file_put_contents($b, $out);
		}
		$done++;
		continue;
	}
	$old = [];
	foreach ($keys as $key => $i) {
		$old[$key] = preg_match('/\b' . $key . '\s*=\s*(\d+)/', $block, $v) ? (int)$v[1] : 0;
	}
	$new = [];
	foreach ($keys as $key => $i) {
		$new[$key] = (int)$p[$i];
	}
	$oldType = preg_match('/\blookType\s*=\s*(\d+)/', $block, $v) ? (int)$v[1] : 0;
	$newType = isset($p[6]) && trim($p[6]) !== '' ? (int)$p[6] : $oldType;
	$note = isset($p[7]) && trim($p[7]) !== '' ? trim($p[7]) : 'NPC looks audit';
	if ($newType !== $oldType) {
		$block = preg_replace('/\b(lookType\s*=\s*)\d+/', '${1}' . $newType, $block, 1);
	}
	if ($old === $new && $newType === $oldType) {
		$same++;
		continue;
	}
	foreach ($keys as $key => $i) {
		if (preg_match('/\b' . $key . '\s*=\s*\d+/', $block)) {
			$block = preg_replace('/\b(' . $key . '\s*=\s*)\d+/', '${1}' . $new[$key], $block, 1);
		} elseif ($new[$key] !== 0) {
			$block .= "\n\t$key = {$new[$key]},";
		}
	}
	$was = ($newType !== $oldType ? "outfit $oldType, " : '') . sprintf('%d/%d/%d/%d, addons %d', $old['lookHead'], $old['lookBody'], $old['lookLegs'], $old['lookFeet'], $old['lookAddons']);
	$comment = "-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel ($note; was $was)\n";
	$out = substr($src, 0, $m[0][1]) . $comment . "npcConfig.outfit = {\n" . $block . "\n}\n" . substr($src, $m[0][1] + strlen($m[0][0]));
	if (!$dry) {
		file_put_contents($a, $out);
		file_put_contents($b, $out);
	}
	$done++;
}
echo ($dry ? '[dry run] ' : '') . "changed: $done, already right: $same, problems: " . count($problems) . "\n";
foreach ($problems as $x) {
	echo "  $x\n";
}
exit($problems ? 1 : 0);
