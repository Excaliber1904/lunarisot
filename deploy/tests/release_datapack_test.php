<?php
// deploy/release/release-datapack.php (the release build chat, 2026-10-07; the owner's D101): on a small datapack in a
// temp folder with one of each kind of held content, a build leaves every held file, line and item out (and keeps the
// rest byte for byte), refuses a list that no longer fits the files, and the check finds each kind of held content let
// in on purpose, alone, while guarded uses, comments and names starting with # pass.
// Usage: tools\php\php.exe deploy\tests\release_datapack_test.php [<the tool to test, default deploy\release\release-datapack.php>]
// (deploy\release\mutation-check.php runs it on broken copies of the tool.) Run by deploy/tests/release-suite.ps1.
// Exit code 1 on a failure.
declare(strict_types=1);
$root = dirname(__DIR__, 2);
$php = PHP_BINARY;
$tool = $argv[1] ?? ($root . '/deploy/release/release-datapack.php');
$failed = 0;
function ok(bool $cond, string $text): void {
	global $failed;
	echo ($cond ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$cond) { $failed++; }
}
function sh(array $cmd): array {
	$p = proc_open($cmd, [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes);
	$out = stream_get_contents($pipes[1]) . stream_get_contents($pipes[2]);
	fclose($pipes[1]);
	fclose($pipes[2]);
	return [proc_close($p), $out];
}
function put(string $path, string $text): void {
	if (!is_dir(dirname($path))) { mkdir(dirname($path), 0777, true); }
	file_put_contents($path, $text);
}
function tree(string $dir): array {
	$out = [];
	if (!is_dir($dir)) { return $out; }
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS)) as $f) {
		$out[str_replace('\\', '/', substr($f->getPathname(), strlen($dir) + 1))] = hash_file('sha256', $f->getPathname());
	}
	ksort($out);
	return $out;
}
function wipe(string $dir): void {
	if (!is_dir($dir)) { return; }
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST) as $f) {
		$f->isDir() ? rmdir($f->getPathname()) : unlink($f->getPathname());
	}
	rmdir($dir);
}
function copyDir(string $from, string $to): void {
	foreach (array_keys(tree($from)) as $rel) { put("$to/$rel", file_get_contents("$from/$rel")); }
}

$work = sys_get_temp_dir() . '/release-datapack-test-' . getmypid();
wipe($work);
mkdir($work, 0777, true);
register_shutdown_function(fn() => wipe($work));

// ---- the fixture: a datapack with one of each kind of held content ----
$src = "$work/src";
$heldLoad = 'dofile(CORE_DIRECTORY .. "/libs/systems/held_system.lua") -- the held system';
put("$src/data/libs/systems/load.lua", "dofile(CORE_DIRECTORY .. \"/libs/systems/a.lua\")\n$heldLoad\ndofile(CORE_DIRECTORY .. \"/libs/systems/b.lua\")\n");
put("$src/data/libs/systems/held_system.lua", "HeldSystem = {}\nfunction HeldSystem.roll() end\n");
put("$src/data/scripts/talkactions/god/held.lua", "local t = TalkAction(\"/held\")\nt:register()\n");
put("$src/data/scripts/lib/register_achievements.lua", "ACHIEVEMENTS = {\n\t[1] = { name = \"Real\" },\n\t[4001] = { name = \"Ours\" },\n\t-- the held one\n\t[4004] = { name = \"Held\" },\n}\n");
put("$src/data/items/items.xml", "<items>\n\t<item id=\"100\" name=\"void\"/>\n\t<!-- held begin -->\n\t<item id=\"64000\" name=\"held helm\">\n\t\t<attribute key=\"weight\" value=\"1\"/>\n\t</item>\n\t<item id=\"64001\" name=\"held plate\"/>\n\t<!-- held end -->\n\t<item fromid=\"200\" toid=\"210\" name=\"stone\"/>\n</items>\n");
put("$src/data/items/appearances.dat", "the full one, with the held objects");
put("$src/data-otservbr-global/monster/quests/x/held_beast.lua", "local mType = Game.createMonsterType(\"Held Beast\")\nlocal monster = {}\nmonster.raceId = 10001\nmType:register(monster)\n");
put("$src/data-otservbr-global/monster/real.lua", "local mType = Game.createMonsterType(\"Wolf\")\nlocal monster = {}\nmonster.raceId = 27\nmonster.outfit = { lookType = 27 }\nmType:register(monster)\n");
put("$src/data-otservbr-global/world/custom/ours.otbm", "map");
put("$src/data-otservbr-global/world/custom/ours-monster.xml", "<monsters>\n\t<monster centerx=\"1\" centery=\"1\" centerz=\"7\" radius=\"1\">\n\t\t<monster name=\"Wolf\" x=\"0\" y=\"0\" z=\"7\" spawntime=\"60\"/>\n\t</monster>\n</monsters>\n");
put("$src/data-otservbr-global/world/custom/#off.otbm", "OTServBR's own, off");
put("$src/data-otservbr-global/lib/core/quests/catalog/100_ours.lua", "return {}\n");
put("$src/data-otservbr-global/lib/core/quests/catalog/init.lua", "local modules = {\n\t\"052_real\",\n\t\"100_ours\",\n}\n");
$guide = "-- the held answer\nkeywordHandler:addKeyword({ \"held\" }, function(npc, creature)\n\tif HeldSystem then\n\t\tnpcHandler:say(HeldSystem.text(), npc, creature)\n\tend\n\treturn true\nend)";
put("$src/data-otservbr-global/npc/guide.lua", "local npcHandler = NpcHandler:new()\n$guide\n-- guarded uses stay: if HeldSystem then HeldSystem.x = 1 end\nif HeldSystem then\n\tHeldSystem.potionAt = 1\nend\n");
put("$src/data-otservbr-global/scripts/quest.lua", "-- a comment may say HeldSystem = anything\nlocal x = \"a held beast was here\"\n");
$list = [
	'about' => ['a test list'],
	'stage' => 'beta',
	'launch' => [['what' => 'our map, module and achievement', 'decision' => 'D-test', 'maps' => ['data-otservbr-global/world/custom/ours.otbm'], 'questLog' => [100], 'achievements' => [4001]]],
	'held' => [[
		'what' => 'the held system', 'decision' => 'D-held',
		'files' => ['data/libs/systems/held_system.lua', 'data/scripts/talkactions/god/held.lua', 'data-otservbr-global/monster/quests/x/*.lua'],
		'lines' => [
			['file' => 'data/libs/systems/load.lua', 'text' => [$heldLoad]],
			['file' => 'data/scripts/lib/register_achievements.lua', 'text' => ["\t-- the held one", "\t[4004] = { name = \"Held\" },"]],
			['file' => 'data-otservbr-global/npc/guide.lua', 'text' => explode("\n", $guide)],
			['file' => 'data/items/items.xml', 'text' => ["\t<!-- held begin -->"]],
			['file' => 'data/items/items.xml', 'text' => ["\t<!-- held end -->"]],
		],
		'items' => ['64000-64001'], 'creatures' => ['held beast', "keeper's echo"], 'globals' => ['HeldSystem'], 'talkactions' => ['/held'],
		'achievements' => [4004], 'objects' => ['race:10001'],
	]],
	'minimap' => [],
];
$listPath = "$work/list.json";
function writeList(string $path, array $l): void { file_put_contents($path, json_encode($l, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES)); }
writeList($listPath, $list);
$srvApp = "$work/release-appearances.dat";
file_put_contents($srvApp, "CipSoft's own");
$srcBefore = tree($src);

function build(string $out, string $source, ?string $list = null, ?string $heldOut = null): array {
	global $php, $tool, $listPath, $srvApp;
	$cmd = [$php, $tool, 'build', '--list', $list ?? $listPath, '--out', $out, '--server-appearances', $srvApp, '--source', "dir:$source"];
	if ($heldOut !== null) { array_push($cmd, '--held-out', $heldOut); }
	return sh($cmd);
}
function checkDir(string $dir, ?string $list = null): array {
	global $php, $tool, $listPath;
	return sh([$php, $tool, 'check', '--list', $list ?? $listPath, '--dir', $dir]);
}

// ---- 1. a build leaves the held content out and keeps the rest ----
$rel = "$work/release";
[$code, $out] = build($rel, $src, null, "$work/held.txt");
ok($code === 0, 'a build of the fixture succeeds' . ($code ? ": $out" : ''));
$t = tree($rel);
ok(!isset($t['data/libs/systems/held_system.lua']) && !isset($t['data/scripts/talkactions/god/held.lua']) && !isset($t['data-otservbr-global/monster/quests/x/held_beast.lua']), 'the held files are left out');
ok(isset($t['data-otservbr-global/monster/real.lua']) && $t['data-otservbr-global/monster/real.lua'] === $srcBefore['data-otservbr-global/monster/real.lua'], 'a file not held is there byte for byte');
ok(@file_get_contents("$rel/data/libs/systems/load.lua") === "dofile(CORE_DIRECTORY .. \"/libs/systems/a.lua\")\ndofile(CORE_DIRECTORY .. \"/libs/systems/b.lua\")\n", 'load.lua loses only the held line');
$ach = (string)@file_get_contents("$rel/data/scripts/lib/register_achievements.lua");
ok(str_contains($ach, '[4001]') && !str_contains($ach, '[4004]') && !str_contains($ach, 'the held one'), 'achievement 4004 and its comment are out, 4001 stays');
$xml = (string)@file_get_contents("$rel/data/items/items.xml");
ok($xml === "<items>\n\t<item id=\"100\" name=\"void\"/>\n\t<item fromid=\"200\" toid=\"210\" name=\"stone\"/>\n</items>\n", 'items.xml loses exactly the held items and their markers');
ok(!str_contains((string)@file_get_contents("$rel/data-otservbr-global/npc/guide.lua"), 'addKeyword({ "held" }'), 'the NPC\'s held answer is out');
ok(@file_get_contents("$rel/data/items/appearances.dat") === "CipSoft's own", 'appearances.dat is the release\'s server appearances');
ok(@file_get_contents("$work/held.txt") === "data-otservbr-global/monster/quests/x/held_beast.lua\ndata/libs/systems/held_system.lua\ndata/scripts/talkactions/god/held.lua\n", 'the held paths are listed for install.sh, sorted');
ok(tree($src) == $srcBefore, 'the source is left as it was');
[$code, $out] = checkDir($rel);
ok($code === 0, 'the release passes the check' . ($code ? ": $out" : ''));
[$code] = checkDir($src);
ok($code === 1, 'the source itself fails the check');

// ---- 2. a build refuses a list that no longer fits the files ----
$refusals = [
	'a held file that matches nothing' => function ($l) { $l['held'][0]['files'][] = 'data/gone.lua'; return $l; },
	'held lines that are not there' => function ($l) { $l['held'][0]['lines'][] = ['file' => 'data/libs/systems/load.lua', 'text' => ['dofile("nothing")']]; return $l; },
	'a held item that is not there' => function ($l) { $l['held'][0]['items'] = ['64000-64002']; return $l; },
	'a held item inside a fromid/toid range' => function ($l) { $l['held'][0]['items'][] = '205'; return $l; },
];
foreach ($refusals as $name => $edit) {
	$lp = "$work/list-refuse.json";
	writeList($lp, $edit($list));
	$o = "$work/refused";
	[$code] = build($o, $src, $lp);
	ok($code === 1 && !is_dir($o), "the build refuses $name, and writes nothing");
}
put("$work/twice/x.txt", 'x');
copyDir($src, "$work/twice");
put("$work/twice/data/libs/systems/load.lua", file_get_contents("$src/data/libs/systems/load.lua") . "$heldLoad\n");
[$code] = build("$work/refused2", "$work/twice");
ok($code === 1 && !is_dir("$work/refused2"), 'the build refuses held lines that are there twice');
[$code] = build($rel, $src);
ok($code === 1, 'the build refuses an --out that exists');
// held content the build does not take out by itself (a spawn of a held creature): the build's own check stops it
copyDir($src, "$work/spawned");
put("$work/spawned/data-otservbr-global/world/custom/ours-monster.xml", "<monsters>\n\t<monster name=\"Held Beast\" x=\"0\" y=\"0\" z=\"7\"/>\n</monsters>\n");
[$code, $out] = build("$work/refused3", "$work/spawned");
ok($code === 1 && str_contains($out, 'the held creature') && !is_dir("$work/refused3"), 'the build stops when its check finds a held creature still spawned, and writes nothing');
// items.xml written other ways (the adversarial review's L1: a held item closed on its own line, or followed by a
// comment, took the next items with it): the held items go, every other item stays
copyDir($src, "$work/oneline");
put("$work/oneline/data/items/items.xml", "<items>\n\t<item id=\"100\" name=\"void\"/>\n\t<!-- held begin -->\n\t<item id=\"64000\" name=\"held helm\"></item>\n\t<item id=\"200\" name=\"kept\"/>\n\t<item id=\"64001\" name=\"held plate\"/> <!-- a note -->\n\t<!-- held end -->\n\t<item id=\"201\" name=\"kept too\">\n\t\t<attribute key=\"weight\" value=\"1\"/>\n\t</item>\n</items>\n");
[$code, $out] = build("$work/oneline-out", "$work/oneline");
$xml = (string)@file_get_contents("$work/oneline-out/data/items/items.xml");
ok($code === 0 && $xml === "<items>\n\t<item id=\"100\" name=\"void\"/>\n\t<item id=\"200\" name=\"kept\"/>\n\t<item id=\"201\" name=\"kept too\">\n\t\t<attribute key=\"weight\" value=\"1\"/>\n\t</item>\n</items>\n",
	'items.xml: a held item closed on its own line or followed by a comment goes alone' . ($code ? ": $out" : ''));
// a held item with another item inside it: taking it out would take that one too, so the build refuses
copyDir($src, "$work/nested");
put("$work/nested/data/items/items.xml", "<items>\n\t<!-- held begin -->\n\t<item id=\"64000\" name=\"held helm\">\n\t<item id=\"300\" name=\"inside\"/>\n\t</item>\n\t<item id=\"64001\" name=\"held plate\"/>\n\t<!-- held end -->\n</items>\n");
[$code, $out] = build("$work/nested-out", "$work/nested");
ok($code === 1 && str_contains($out, 'item 300') && !is_dir("$work/nested-out"), 'items.xml: a held item that would take another item with it is refused' . ($code === 1 ? '' : ": $out"));
// a held file whose name install.sh refuses (the adversarial review's L4): found at the build, not on the VPS
copyDir($src, "$work/oddname");
put("$work/oddname/data-otservbr-global/monster/quests/x/held beast's lair.lua", "return {}\n");
[$code, $out] = build("$work/oddname-out", "$work/oddname");
ok($code === 1 && str_contains($out, 'install.sh') && !is_dir("$work/oddname-out"), 'a held file with a name install.sh refuses stops the build' . ($code === 1 ? '' : ": $out"));

// ---- the list's rules (the same as tools/boss-sprites' readReleaseList for the fields this tool reads) ----
$bad = [
	'an unknown key' => function ($l) { $l['extra'] = 1; return $l; },
	'a stage that is neither beta nor launch' => function ($l) { $l['stage'] = 'soon'; return $l; },
	'an entry without its decision' => function ($l) { unset($l['held'][0]['decision']); return $l; },
	'a held key in a launch entry' => function ($l) { $l['launch'][0]['files'] = ['x.lua']; return $l; },
	'a launch key in a held entry' => function ($l) { $l['held'][0]['maps'] = ['x.otbm']; return $l; },
	'a held path outside the datapack' => function ($l) { $l['held'][0]['files'][] = '../server/config.lua'; return $l; },
];
foreach ($bad as $name => $edit) {
	$lp = "$work/list-bad.json";
	writeList($lp, $edit($list));
	[$code] = checkDir($rel, $lp);
	ok($code === 1, "the list is refused with $name");
}

// ---- 3. the check finds each kind of held content let in on purpose, alone ----
$cases = [
	'a held file' => ['data/libs/systems/held_system.lua', "-- nothing else here\n", 'a held file'],
	'held lines' => ['data/libs/systems/load.lua', "$heldLoad\n", 'the held lines'],
	'a held item' => ['data/items/items.xml', "<items>\n\t<item id=\"64001\" name=\"held plate\"/>\n</items>\n", 'item 64001 is held'],
	'an item of ours not launched' => ['data/items/items.xml', "<items>\n\t<item id=\"64500\" name=\"another\"/>\n</items>\n", 'item 64500 is ours and not launched'],
	'a held creature in a spawn' => ['data-otservbr-global/world/custom/ours-monster.xml', "<monsters>\n\t<monster name=\"Held Beast\" x=\"0\" y=\"0\" z=\"7\"/>\n</monsters>\n", 'the held creature "held beast"'],
	'a held creature made in Lua' => ['data-otservbr-global/scripts/spawn.lua', "Game.createMonster('held beast', pos)\n", 'the held creature "held beast"'],
	'a held global defined' => ['data/libs/systems/other.lua', "local x = 1\nHeldSystem = {}\n", 'the held global HeldSystem is defined'],
	'a held global defined by function' => ['data/libs/systems/other.lua', "function HeldSystem.roll() end\n", 'the held global HeldSystem is defined'],
	'a held talkaction' => ['data/scripts/talkactions/god/other.lua', "local t = TalkAction(\"/HELD\")\n", 'the held talkaction /HELD'],
	'a held achievement' => ['data/scripts/lib/register_achievements.lua', "ACHIEVEMENTS = {\n\t[4004] = { name = \"Held\" },\n}\n", 'the held achievement 4004'],
	'an achievement of ours not launched' => ['data/scripts/lib/register_achievements.lua', "ACHIEVEMENTS = {\n\t[4002] = { name = \"Other\" },\n}\n", 'achievement 4002 is ours and not launched'],
	'a Quest Log module of ours not launched' => ['data-otservbr-global/lib/core/quests/catalog/101_other.lua', "return {}\n", 'Quest Log module 101 is ours'],
	'the catalog loading a module of ours not launched' => ['data-otservbr-global/lib/core/quests/catalog/init.lua', "local modules = {\n\t\"101_other\",\n}\n", 'the Quest Log catalog loads module 101'],
	'a custom map not launched' => ['data-otservbr-global/world/custom/another.otbm', 'map', 'a custom map the release list does not launch'],
	'a monster with a race of ours' => ['data-otservbr-global/monster/other.lua', "monster.raceId = 10500\n", 'race 10500 is ours and not launched'],
	'a monster with a look of ours' => ['data-otservbr-global/monster/other.lua', "monster.outfit = { lookType = 4100 }\n", 'outfit 4100 is ours and not launched'],
	// (the adversarial review's M4 and L2: ids of ours anywhere, and the shapes its 12 planted cases took)
	'a race of ours outside a monster file' => ['data-otservbr-global/lib/quests/fight.lua', "local boss = { name = \"Ghazbaran\", race = 10001 }\n", 'race 10001 is ours and not launched'],
	'a look of ours in an NPC' => ['data-otservbr-global/npc/other.lua', "npcConfig.outfit = { lookType = 4000 }\n", 'outfit 4000 is ours and not launched'],
	'an item look of ours' => ['data-otservbr-global/monster/other2.lua', "monster.outfit = { lookTypeEx = 64010 }\n", 'object 64010 is ours and not launched'],
	'an effect of ours' => ['data/scripts/fx.lua', "pos:sendMagicEffect(1000)\n", 'effect 1000 is ours and not launched'],
	'an outfit of ours in XML' => ['data/XML/outfits.xml', "<outfits>\n\t<outfit type=\"0\" looktype=\"4000\" name=\"Moon\"/>\n</outfits>\n", 'outfit 4000 is ours and not launched'],
	'a held global defined mid-line' => ['data/libs/systems/other.lua', "local x = 1; HeldSystem = {}\n", 'the held global HeldSystem is defined'],
	'a held global among several names' => ['data/libs/systems/other.lua', "HeldSystem, o = {}, 1\n", 'the held global HeldSystem is defined'],
	'a held global defined in a block' => ['data/libs/systems/other.lua', "do HeldSystem = {} end\n", 'the held global HeldSystem is defined'],
	'a held global after another name' => ['data/libs/systems/other.lua', "local a, HeldSystem = 1, {}\n", 'the held global HeldSystem is defined'],
	'a held creature in a long string' => ['data-otservbr-global/scripts/spawn.lua', "Game.createMonster([[Held Beast]], pos)\n", 'the held creature "held beast"'],
	'a held creature with an escaped quote' => ['data-otservbr-global/scripts/spawn.lua', "Game.createMonster('keeper\\'s echo', pos)\n", 'the held creature "keeper\'s echo"'],
	'a held creature with spaces around it' => ['data-otservbr-global/scripts/spawn.lua', "Game.createMonster(\" Held Beast \", pos)\n", 'the held creature "held beast"'],
	'a held talkaction among its words' => ['data/scripts/talkactions/god/other.lua', "local t = TalkAction(\"/fine\", \"/held\")\n", 'the held talkaction /held'],
	'an item range around ours' => ['data/items/items.xml', "<items>\n\t<item fromid=\"63000\" toid=\"65000\" name=\"wide\"/>\n</items>\n", 'items 63000-65000 take in'],
	'an achievement of ours outside the register' => ['data/scripts/ach.lua', "ACHIEVEMENTS[4005] = { name = \"X\" }\n", 'achievement 4005 is ours and not launched'],
	'a race, look and effect of CipSoft\'s' => ['data/scripts/real.lua', "local b = { race = 1234, lookType = 1300 }\npos:sendMagicEffect(250)\n", null],
	'a sentence naming the held creature in a long string' => ['data/scripts/other.lua', "local t = [[The held beast sleeps.]]\n", null],
	'a custom map named # (off)' => ['data-otservbr-global/world/custom/#another.otbm', 'map', null],
	'a guarded use of the held global' => ['data/scripts/other.lua', "if HeldSystem then\n\tHeldSystem.potionAt = 2\nend\nlocal y = HeldSystem and HeldSystem.text()\n", null],
	'a comment naming the held global and talkaction' => ['data/scripts/other.lua', "local z = 1 -- function HeldSystem.roll() and TalkAction(\"/held\") were here (D-held)\n", null],
	'a sentence naming the held creature' => ['data/scripts/other.lua', "local t = \"The held beast sleeps.\"\n", null],
];
foreach ($cases as $name => [$file, $text, $expect]) {
	$d = "$work/case";
	wipe($d);
	copyDir($rel, $d);
	put("$d/$file", $text);
	[$code, $out] = checkDir($d);
	$good = $expect === null ? $code === 0 : ($code === 1 && str_contains($out, $expect));
	ok($good, ($expect === null ? 'the check passes ' : 'the check stops ') . $name . ($expect === null ? '' : " (for its own reason: $expect)") . ($good ? '' : ": $out"));
}
$d = "$work/case";
wipe($d);
copyDir($rel, $d);
unlink("$d/data-otservbr-global/world/custom/ours.otbm");
[$code] = checkDir($d);
ok($code === 1, 'the check stops a release without a map the list launches');
// a held name written with spaces around it in the list still matches (the adversarial review's L2)
$sp = $list;
$sp['held'][0]['creatures'] = [' held beast '];
writeList("$work/list-spaces.json", $sp);
wipe($d);
copyDir($rel, $d);
put("$d/data-otservbr-global/world/custom/ours-monster.xml", "<monsters>\n\t<monster name=\"Held Beast\" x=\"0\" y=\"0\" z=\"7\"/>\n</monsters>\n");
[$code, $out] = checkDir($d, "$work/list-spaces.json");
ok($code === 1 && str_contains($out, 'the held creature "held beast"'), 'a held name with spaces around it in the list still matches' . ($code === 1 ? '' : ": $out"));

// ---- the minimap's hidden areas for the release (the owner's D101: the Hall's inner parts show from the launch) ----
$inner = "10\t10\t20\t20\t12\t12\t-\tthe inner hall (D-AL32)";
put("$work/hidden.tsv", "# a comment\nmap\tours.otbm\tshown\tour map\nmap\tanother.otbm\tshown\tnot launched\n0\t0\t1\t1\t0\t15\t-\tsquares\n$inner\n");
$ml = $list;
$ml['minimap'] = [['what' => 'the inner hall', 'decision' => 'D-test', 'hiddenUntil' => 'launch', 'rows' => [$inner]]];
$minimap = function (array $l) use ($php, $tool, $work): array {
	writeList("$work/list-minimap.json", $l);
	@unlink("$work/hidden-release.tsv");
	[$code, $out] = sh([$php, $tool, 'minimap', '--list', "$work/list-minimap.json", '--tsv', "$work/hidden.tsv", '--out', "$work/hidden-release.tsv"]);
	return [$code, (string)@file_get_contents("$work/hidden-release.tsv"), $out];
};
[$code, $text] = $minimap(array_merge($ml, ['stage' => 'beta']));
ok($code === 0 && str_contains($text, "\n$inner\n"), 'beta: the inner hall stays off the minimap');
ok(str_contains($text, "map\tours.otbm\tshown\t") && str_contains($text, "map\tanother.otbm\thidden\t"), 'a launched map stays shown, a map the list does not launch is hidden');
ok(str_contains($text, "0\t0\t1\t1\t0\t15\t-\tsquares\n") && str_starts_with($text, "# a comment\n"), 'every other line is kept');
[$code, $text] = $minimap(array_merge($ml, ['stage' => 'launch']));
ok($code === 0 && !str_contains($text, $inner) && str_contains($text, "0\t0\t1\t1\t0\t15"), 'launch: the inner hall comes off the hidden list, the rest stays');
$stale = $ml;
$stale['minimap'][0]['rows'] = ["10\t10\t20\t20\t12\t12\t-\tthe inner hall, renamed"];
[$code] = $minimap($stale);
ok($code === 1, 'a minimap row that is no longer in the file is refused');

echo $failed ? "FAILED: $failed\n" : "ALL PASSED\n";
exit($failed ? 1 : 0);
