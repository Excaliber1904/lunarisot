<?php
// The respawn list (playtest chat C, part C3, owner D106; tools/spawn-blocking/make.php): which monster types wait to
// respawn while a player is near, as real Tibia. No server: the generator runs into a scratch folder, and the list is
// checked against TibiaWiki's own examples (its "Spawn" and "Respawn" pages, its creature pages' spawn types and update
// 10.70's list of 109 that respawn anyway), the bosses, a quest monster, and LuaJIT; the datapack's two copies must be
// what the generator makes (make.php --check), once they exist.
//   tools\php\php.exe deploy\tests\rsp_spawn_list.php        (in deploy\tests\tools-suite.ps1)
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$failed = 0;
function check(bool $ok, string $what): void
{
	global $failed;
	if (!$ok) {
		$failed++;
	}
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
}

$tmp = sys_get_temp_dir() . '/rsp-spawn-list-' . getmypid();
@mkdir($tmp);
$out = [];
exec(escapeshellarg(PHP_BINARY) . ' ' . escapeshellarg("$R/tools/spawn-blocking/make.php") . ' ' . escapeshellarg("--out=$tmp"), $out, $code);
check($code === 0, 'the generator runs (' . implode('; ', array_slice($out, 1)) . ')');
$file = "$tmp/tibiaot_spawn_blocking.lua";
$lua = is_file($file) ? (string)file_get_contents($file) : '';
check($lua !== '', 'it writes the list');

// the names in the WAITS table only (the header quotes words too)
$waits = [];
if (preg_match('/local WAITS = \{(.*?)\n\}/s', $lua, $m)) {
	preg_match_all('/"([^"]+)",/', $m[1], $n);
	$waits = array_flip($n[1]);
}
check(count($waits) >= 400 && count($waits) <= 800, 'between 400 and 800 types wait (' . count($waits) . ')');

// TibiaWiki "Respawn": creatures a player's presence blocks; its creature pages mark them "Regular"
foreach (['Troll', 'Dragon', 'Dragon Lord', 'Hydra', 'Cyclops', 'Hero', 'Frost Dragon', 'Medusa', 'Chicken'] as $name) {
	check(isset($waits[$name]), "$name waits while a player is near (TibiaWiki: a regular spawn)");
}
// update 10.70 and the creature pages' "Unblockable": these respawn anyway
foreach (['Rat', 'Rotworm', 'Wolf', 'Orc', 'Minotaur', 'Demon', 'Mummy', 'Behemoth', 'Giant Spider', 'Grim Reaper', 'Juggernaut', 'Mountain Troll', 'Sheep', 'Deer', 'Rabbit'] as $name) {
	check(!isset($waits[$name]), "$name respawns anyway (TibiaWiki: cannot be blocked)");
}
// bosses keep their own rules (Black Knight is a boss and cannot be blocked either)
foreach (['Black Knight', 'Demodras', 'Ferumbras'] as $name) {
	check(!isset($waits[$name]), "$name, a boss, is unchanged");
}
// a quest monster without TibiaWiki data keeps OTServBR's rule (the Explorer Society's butterflies, quests/)
check(!isset($waits['Blue Butterfly']) && !isset($waits['Pink Butterfly']), 'a quest monster without TibiaWiki data is unchanged');
// our own hunting area, the Hall of Phases (world/custom/lunaris-hall-of-phases-monster.xml): its creatures (their files
// in monster/quests/almanac/, no TibiaWiki data) wait as a real spawn's do, unless the release holds them (D100: then
// they are left out, so the release's check finds no held content in the list)
$release = json_decode((string)file_get_contents("$R/deploy/release/release-list.json"), true);
$held = [];
foreach ($release['held'] ?? [] as $entry) {
	foreach ($entry['creatures'] ?? [] as $creature) {
		$held[mb_strtolower(trim((string)$creature))] = true;
	}
}
check(count($held) > 0, 'the release list names held creatures (' . count($held) . ')');
foreach (['Moonbound Werehyaena', 'Moonbound Shaman', 'Phase Keeper', 'Moonwailer'] as $name) {
	$isHeld = isset($held[mb_strtolower($name)]);
	check(isset($waits[$name]) !== $isHeld, $isHeld ? "$name (the Hall of Phases) is left out while the release holds it" : "$name waits while a player is near (the Hall of Phases, our own area)");
}
$heldInList = array_filter(array_keys($waits), fn($name) => isset($held[mb_strtolower($name)]));
check(!$heldInList, 'no creature the release holds is in the list' . ($heldInList ? ' (' . implode(', ', $heldInList) . ')' : ''));

// the file is valid Lua for Canary's LuaJIT
$luajit = "$R/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
exec(escapeshellarg($luajit) . ' -bl ' . escapeshellarg($file) . ' 2>&1', $lj, $ljCode);
check($ljCode === 0, 'LuaJIT compiles it');

// the datapack's copies are the generator's output (when they exist: part C3's commit adds them)
$copies = ["$R/server/data-otservbr-global/scripts/globalevents/spawn/tibiaot_spawn_blocking.lua", "$R/deploy/server-overrides/data-otservbr-global/scripts/globalevents/spawn/tibiaot_spawn_blocking.lua"];
if (is_file($copies[0]) || is_file($copies[1])) {
	foreach ($copies as $copy) {
		check(is_file($copy) && (string)file_get_contents($copy) === $lua, 'the datapack copy is the generator\'s output: ' . str_replace($R . '/', '', $copy));
	}
}

@unlink($file);
@rmdir($tmp);
echo $failed ? "rsp_spawn_list: $failed failed\n" : "rsp_spawn_list: all passed\n";
exit($failed ? 1 : 0);
