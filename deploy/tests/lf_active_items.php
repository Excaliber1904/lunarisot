<?php
// The Lua fixes chat (2026-10-16, part B4; engine chat M's finding (194), from part G's look at upstream #4129): items
// handed out in their worn ("active") form. A worn form with a timer (items.xml: a duration and transformDeEquipTo)
// runs its timer only once it is moved, and the collar of blue plasma, the void boots and the life ring then decay to
// nothing: a fresh drop was already "used". Real Tibia (TibiaWiki) drops and hands out the plain form. Checks:
//   1. no creature's loot in either datapack drops a timed worn form (the whole class, every monster file);
//   2. !refill and Cledwyn charge the arboreal ring to 39186 (charged, plain), not 39187 (worn), like their other
//      charged rings; the Great Dragon Hunt's treasure gives the plain life ring 3052; the surprise music box the plain
//      pair of soft boots 6529 (the sweep of the scripts for the 40 timed worn ids found it);
//   3. the claw of 'The Noxious Spawn' (no timer, but six forms): The Noxious Spawn drops 9393 (TibiaWiki's look text,
//      "It's like a glove ..."), the form a worn claw turns back into; Gnomission buys each of its six forms once.
// Runs on the files as they are (all must pass) and on the files of 379c2c8c, before the fix (the "[worn]" checks must
// fail there); both datapack copies must hold the same text. No server needed.
//   tools\php\php.exe deploy\tests\lf_active_items.php
declare(strict_types=1);

$root = str_replace('\\', '/', dirname(__DIR__, 2));
$git = "$root/tools/git/cmd/git.exe";
const BEFORE = '379c2c8c';
$passed = $failed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}

// a file's text, from the working tree (commit null) or a commit
function readAt(?string $commit, string $path): string
{
	global $root, $git;
	if ($commit === null) {
		return str_replace("\r\n", "\n", (string)@file_get_contents("$root/$path"));
	}
	$out = [];
	exec('"' . $git . '" -C "' . $root . '" show ' . $commit . ':' . $path . ' 2>NUL', $out, $code);
	return $code === 0 ? implode("\n", $out) . "\n" : '';
}

function listAt(?string $commit, string $dir): array
{
	global $root, $git;
	if ($commit === null) {
		$files = [];
		$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator("$root/$dir", FilesystemIterator::SKIP_DOTS));
		foreach ($it as $f) {
			if (str_ends_with($f->getFilename(), '.lua')) {
				$files[] = substr(str_replace('\\', '/', $f->getPathname()), strlen($root) + 1);
			}
		}
		return $files;
	}
	$out = [];
	exec('"' . $git . '" -C "' . $root . '" ls-tree -r --name-only ' . $commit . ' -- ' . $dir, $out);
	return array_values(array_filter($out, fn($p) => str_ends_with($p, '.lua')));
}

// the timed worn forms: an item with a duration that turns into another item when taken off
$xml = readAt(null, 'server/data/items/items.xml');
preg_match_all('/<item id="(\d+)"[^>]*>(.*?)<\/item>/s', $xml, $m, PREG_SET_ORDER);
$worn = [];
foreach ($m as [, $id, $body]) {
	if (preg_match('/key="duration"/i', $body) && preg_match('/key="transformdeequipto" value="(\d+)"/i', $body, $plain)) {
		$worn[(int)$id] = (int)$plain[1];
	}
}
check(count($worn) > 20 && isset($worn[23526], $worn[23476], $worn[30402], $worn[3089], $worn[39187]), count($worn) . ' timed worn forms read from items.xml (the collar, the void boots, the amulet, the life ring, the arboreal ring among them)');

foreach ([null, BEFORE] as $commit) {
	$tag = $commit === null ? 'now' : 'before (' . BEFORE . ')';
	$fault = $commit === null ? '' : 'before the fix this fails: ';
	$expectFail = $commit !== null;
	$result = function (bool $ok, string $what) use ($expectFail, $fault, $tag): void {
		if (str_starts_with($what, '[worn]')) {
			check($expectFail ? !$ok : $ok, "$tag: $fault$what");
		} else {
			check($ok, "$tag: $what");
		}
	};

	// 1. loot
	$found = [];
	$scanned = 0;
	foreach (['server/data-otservbr-global/monster'] as $dir) { // (server/data has no monsters)
		foreach (listAt($commit, $dir) as $path) {
			$text = readAt($commit, $path);
			$scanned++;
			if (!preg_match('/loot\s*=\s*\{(.*?)\n\}/s', $text, $loot)) {
				continue;
			}
			preg_match_all('/\{\s*id\s*=\s*(\d+)/', $loot[1], $ids);
			foreach ($ids[1] as $id) {
				if (isset($worn[(int)$id])) {
					$found[] = basename($path, '.lua') . " ($id)";
				}
			}
		}
	}
	$result($scanned > 1000 && $found === [], "[worn] no creature drops a timed worn form ($scanned monster files; " . (count($found) ? count($found) . ': ' . implode(', ', array_slice($found, 0, 20)) : 'none') . ')');

	// 2. the hand-outs
	$refill = readAt($commit, 'server/data/scripts/talkactions/player/refill.lua');
	$cledwyn = readAt($commit, 'server/data-otservbr-global/npc/cledwyn.lua');
	$treasure = readAt($commit, 'server/data-otservbr-global/scripts/quests/the_great_dragon_hunt_quest/actions_treasure.lua');
	$arboreal = '/\["arboreal ring"\]\s*=\s*\{\s*noChargeID\s*=\s*39188,\s*ChargeID\s*=\s*39186\b/';
	$result($refill !== '' && preg_match($arboreal, $refill) === 1, '[worn] !refill charges the arboreal ring to 39186 (charged, plain)');
	$result($cledwyn !== '' && preg_match($arboreal, $cledwyn) === 1, '[worn] Cledwyn charges the arboreal ring to 39186 (charged, plain)');
	$box = readAt($commit, 'server/data/scripts/actions/items/surprise_music_box.lua');
	$result(preg_match('/\{ chance = 4, id = 6529, amount = 1 \}/', $box) === 1, '[worn] the surprise music box gives the pair of soft boots as 6529 (plain), not the worn 3549 (found by the sweep of the scripts)');
	$result(str_contains($treasure, '{ description = "a life ring", items = { { id = 3052, count = 1 } } }'), "[worn] the Great Dragon Hunt's treasure gives the plain life ring 3052");
	// their other charged items stay as they were: each ChargeID is a plain form (no timer running)
	foreach (['!refill' => $refill, 'Cledwyn' => $cledwyn] as $who => $text) {
		preg_match_all('/ChargeID\s*=\s*(\d+)/', $text, $c);
		$timed = array_values(array_filter(array_map('intval', $c[1]), fn($id) => isset($worn[$id])));
		$result($timed === [] || $commit !== null, "$who charges nothing to a timed worn form" . ($timed ? ' (' . implode(', ', $timed) . ')' : ''));
	}

	// 3. the claw
	$spawn = readAt($commit, 'server/data-otservbr-global/monster/quests/killing_in_the_name_of/the_noxious_spawn.lua');
	$gnomission = readAt($commit, 'server/data-otservbr-global/npc/gnomission.lua');
	$result(str_contains($spawn, "{ id = 9393, chance = 43590 }, -- claw of 'The Noxious Spawn'"), "[worn] The Noxious Spawn drops the claw as 9393 (its look: \"It's like a glove ...\")");
	// (2026-10-17, chat G's NPC regression: Gnomission already bought 9393-9398 under the name with capitals; 9549683b
	// turned its 9392 line into a second 9393 and dropped 9392) every form of the claw once, 15000 each
	preg_match_all("/claw of 'the noxious spawn'\", clientId = (\d+), sell = 15000 \}/i", $gnomission, $claws);
	$forms = array_map('intval', $claws[1]);
	sort($forms);
	$result($forms === [9392, 9393, 9394, 9395, 9397, 9398], 'Gnomission buys each form of the claw once, 15000 each (' . implode(', ', $forms) . ')');
}

// both copies hold the same text
foreach ([
	'data/scripts/talkactions/player/refill.lua', 'data-otservbr-global/npc/cledwyn.lua', 'data-otservbr-global/npc/gnomission.lua',
	'data-otservbr-global/scripts/quests/the_great_dragon_hunt_quest/actions_treasure.lua',
	'data-otservbr-global/monster/quests/killing_in_the_name_of/the_noxious_spawn.lua', 'data/scripts/actions/items/surprise_music_box.lua',
] as $f) {
	check(readAt(null, "server/$f") !== '' && readAt(null, "server/$f") === readAt(null, "deploy/server-overrides/$f"), "server/ and deploy/server-overrides/ hold the same $f");
}

echo PHP_EOL . "$passed passed, $failed failed" . PHP_EOL;
echo $failed === 0 ? 'VERDICT PASS' . PHP_EOL : 'VERDICT FAIL' . PHP_EOL;
exit($failed === 0 ? 0 : 1);
