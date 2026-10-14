<?php
// The list of monster types whose respawn waits while a player is near (playtest chat C, part C3, owner D106: "real
// Tibia's blocking"), made from TibiaWiki's spawn types (deploy/content-research/spawn-blocking/, read 2026-10-14) and
// our monster files, for the types the map's spawn files place:
//   - a boss (our file's Bosstiary or reward-boss mark, or TibiaWiki's): unchanged;
//   - real Tibia lets it respawn anyway (TibiaWiki's spawn type "Unblockable", update 10.70's list of 109, or a page
//     that says so in its text: Mamma Longlegs, Fernfang): unchanged;
//   - TibiaWiki's spawn type "Regular": waits;
//   - TibiaWiki has a spawn type, but no "Regular" (Triggered, Raid, Event, Unique only): unchanged;
//   - no TibiaWiki spawn type, placed by one of our own areas' spawn files (world/custom/lunaris-*: the Hall of Phases,
//     hunting grounds built as real spawns, whose creatures' files sit in a quest folder): waits;
//   - no TibiaWiki spawn type: waits when our file is in a creature folder (real Tibia's default for a spawn), unchanged
//     in a quest, trap, boss, raid, event, nostalgia or extra-dimensional folder;
//   - a file that already sets isBlockable = true: unchanged (it waits already);
//   - a creature the release holds (deploy/release/release-list.json, "held" -> "creatures"; D100: the Hall of Phases'
//     and the Almanac's): left out, so the release's own check finds no held content here; once the hold is lifted,
//     the list must be made again (--check fails until it is).
// It writes data-otservbr-global/scripts/globalevents/spawn/tibiaot_spawn_blocking.lua (both copies), which marks
// the "waits" types at start-up.
//   tools\php\php.exe tools\spawn-blocking\make.php [--check] [--out=<folder>]
//     --check: fails when a datapack copy differs from what it would write, and writes nothing
//     --out: writes only <folder>\tibiaot_spawn_blocking.lua (a scratch copy; the datapack is not touched)
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$check = in_array('--check', $argv, true);
$outDir = null;
foreach ($argv as $a) {
	if (str_starts_with($a, '--out=')) {
		$outDir = substr($a, 6);
	}
}
$research = "$R/deploy/content-research/spawn-blocking";
$monsterDir = "$R/server/data-otservbr-global/monster";
$worldDir = "$R/server/data-otservbr-global/world";
$targets = [
	"$R/server/data-otservbr-global/scripts/globalevents/spawn/tibiaot_spawn_blocking.lua",
	"$R/deploy/server-overrides/data-otservbr-global/scripts/globalevents/spawn/tibiaot_spawn_blocking.lua",
];
if ($outDir !== null) {
	$targets = [rtrim($outDir, '/\\') . '/tibiaot_spawn_blocking.lua'];
}
// folders whose monsters are not ordinary spawns (their spawn rules stay as OTServBR made them)
const SPECIAL_FOLDERS = ['quests', 'traps', 'bosses', 'raids', 'event_creatures', 'nostalgia', 'extra_dimensional'];
// TibiaWiki pages that say in their text that the creature cannot be blocked, without the infobox's spawn type
const UNBLOCKABLE_BY_TEXT = ['mamma longlegs', 'fernfang'];

// TibiaWiki
$wiki = [];
$f = fopen("$research/tibiawiki-spawn-types.csv", 'r');
$head = fgetcsv($f, null, ',', '"', '');
while (($row = fgetcsv($f, null, ',', '"', '')) !== false) {
	$r = array_combine($head, $row);
	$wiki[strtolower($r['title'])] = $r;
}
fclose($f);
$list1070 = [];
foreach (file("$research/tibiawiki-updates-10.70-non-blockable.txt", FILE_IGNORE_NEW_LINES) as $line) {
	if ($line !== '' && $line[0] !== '#') {
		$list1070[strtolower(trim($line))] = true;
	}
}
if (count($wiki) < 1000 || count($list1070) !== 109) {
	fwrite(STDERR, "the research files look wrong (" . count($wiki) . " TibiaWiki rows, " . count($list1070) . " on the 10.70 list)\n");
	exit(1);
}
// the creatures the release holds (lower case, as the release list writes them)
$release = json_decode((string)file_get_contents("$R/deploy/release/release-list.json"), true);
if (!is_array($release) || !isset($release['held']) || !is_array($release['held'])) {
	fwrite(STDERR, "deploy/release/release-list.json has no \"held\" list\n");
	exit(1);
}
$held = [];
foreach ($release['held'] as $entry) {
	foreach ($entry['creatures'] ?? [] as $creature) {
		$held[mb_strtolower(trim((string)$creature))] = $entry['decision'] ?? '';
	}
}

// the types the spawn files place (by the name they use, which is the registered name), and those our own areas place
$placed = [];
$ownArea = [];
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($worldDir, FilesystemIterator::SKIP_DOTS));
foreach ($it as $file) {
	$name = $file->getFilename();
	if (!str_ends_with($name, '-monster.xml') || str_starts_with($name, '#')) {
		continue;
	}
	preg_match_all('/<monster\s+name="([^"]+)"/', (string)file_get_contents($file->getPathname()), $m);
	foreach ($m[1] as $n) {
		$placed[strtolower($n)] = true;
		if (str_starts_with($name, 'lunaris-')) {
			$ownArea[strtolower($n)] = true;
		}
	}
}

// our monster types
$types = [];
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($monsterDir, FilesystemIterator::SKIP_DOTS));
foreach ($it as $file) {
	if (!str_ends_with($file->getFilename(), '.lua')) {
		continue;
	}
	$text = (string)file_get_contents($file->getPathname());
	if (!preg_match('/Game\.createMonsterType\("([^"]+)"/', $text, $m)) {
		continue;
	}
	$registered = $m[1];
	if (!isset($placed[strtolower($registered)])) {
		continue;
	}
	$rel = str_replace('\\', '/', substr($file->getPathname(), strlen($monsterDir) + 1));
	$types[strtolower($registered)] = [
		'registered' => $registered,
		'shown' => preg_match('/monster\.name\s*=\s*"([^"]+)"/', $text, $n) ? $n[1] : $registered,
		'folder' => explode('/', $rel)[0],
		'file' => $rel,
		'boss' => (bool)preg_match('/monster\.bosstiary\s*=|rewardBoss\s*=\s*true/', $text),
		'blockable' => (bool)preg_match('/isBlockable\s*=\s*true/', $text),
	];
}
ksort($types);

$waits = [];
$count = ['waits (TibiaWiki: Regular)' => 0, 'waits (no TibiaWiki spawn type, our own area\'s spawn)' => 0, 'waits (no TibiaWiki spawn type, a creature folder)' => 0, 'unchanged: held by the release' => 0, 'unchanged: a boss' => 0, 'unchanged: real Tibia lets it respawn anyway' => 0, 'unchanged: TibiaWiki has no Regular spawn' => 0, 'unchanged: a quest, trap, raid or event folder without TibiaWiki data' => 0, 'unchanged: waits already' => 0];
foreach ($types as $key => $t) {
	$row = $wiki[strtolower($t['shown'])] ?? $wiki[$key] ?? null;
	$spawn = $row['spawntype'] ?? '';
	$names = [strtolower($t['shown']), $key];
	if ($t['blockable']) {
		$count['unchanged: waits already']++;
	} elseif (array_intersect($names, array_keys($held))) {
		$count['unchanged: held by the release']++;
	} elseif ($t['boss'] || ($row['isboss'] ?? '') === 'yes') {
		$count['unchanged: a boss']++;
	} elseif (str_contains($spawn, 'Unblockable') || array_intersect($names, array_keys($list1070)) || array_intersect($names, UNBLOCKABLE_BY_TEXT)) {
		$count['unchanged: real Tibia lets it respawn anyway']++;
	} elseif (str_contains($spawn, 'Regular')) {
		$count['waits (TibiaWiki: Regular)']++;
		$waits[] = $t['registered'];
	} elseif ($spawn !== '') {
		$count['unchanged: TibiaWiki has no Regular spawn']++;
	} elseif (isset($ownArea[$key])) {
		$count['waits (no TibiaWiki spawn type, our own area\'s spawn)']++;
		$waits[] = $t['registered'];
	} elseif (in_array($t['folder'], SPECIAL_FOLDERS, true)) {
		$count['unchanged: a quest, trap, raid or event folder without TibiaWiki data']++;
	} else {
		$count['waits (no TibiaWiki spawn type, a creature folder)']++;
		$waits[] = $t['registered'];
	}
}
sort($waits, SORT_STRING | SORT_FLAG_CASE);

$lines = [];
foreach (array_chunk($waits, 6) as $chunk) {
	$lines[] = "\t" . implode(' ', array_map(fn($n) => '"' . addcslashes($n, "\"\\") . '",', $chunk));
}
$summary = [];
foreach ($count as $what => $n) {
	$summary[] = "--   $what: $n";
}
$lua = <<<LUA
-- LunarisOT (playtest chat C, part C3, owner D106, 2026-10-14): respawn as in real Tibia. A monster of these types waits
-- to respawn while a player is near its spawn on that floor (the engine's SpawnMonster::checkSpawnMonster for a
-- "blockable" type; the distance: engine l02); the other types respawn anyway, as real Tibia lets them (rats, orcs,
-- demons ...), and bosses, raids and event creatures keep their own rules. OTServBR marked 1,655 of its 1,671 types
-- "not blockable", so almost every monster came back beside the players who had just killed it.
-- MADE BY tools/spawn-blocking/make.php from deploy/content-research/spawn-blocking/ (TibiaWiki, read 2026-10-14):
-- edit the research or the generator, not this file. Of the types the map's spawn files place:
{$summary[0]}
LUA;
$lua .= "\n" . implode("\n", array_slice($summary, 1)) . "\n";
$lua .= <<<'LUA'
local WAITS = {
LUA;
$lua .= "\n" . implode("\n", $lines) . "\n}\n\n";
$lua .= <<<'LUA'
local spawnBlocking = GlobalEvent("TibiaotSpawnBlocking")

function spawnBlocking.onStartup()
	local marked, missing = 0, {}
	for _, name in ipairs(WAITS) do
		local monsterType = MonsterType(name)
		if monsterType then
			monsterType:isBlockable(true)
			marked = marked + 1
		else
			missing[#missing + 1] = name
		end
	end
	logger.info("[SpawnBlocking] {} monster types wait to respawn while a player is near (real Tibia)", marked)
	if #missing > 0 then
		logger.warn("[SpawnBlocking] not found: {}", table.concat(missing, ", "))
	end
	return true
end

spawnBlocking:register()

LUA;

$fails = 0;
foreach ($targets as $target) {
	$old = is_file($target) ? (string)file_get_contents($target) : null;
	if ($check) {
		if ($old !== $lua) {
			echo "DIFFERS: $target (run the generator)\n";
			$fails++;
		}
		continue;
	}
	if (!is_dir(dirname($target))) {
		mkdir(dirname($target), 0777, true);
	}
	file_put_contents($target, $lua);
	echo "written $target\n";
}
foreach ($count as $what => $n) {
	echo "$what: $n\n";
}
echo 'types that wait: ' . count($waits) . "\n";
exit($fails ? 1 : 0);
