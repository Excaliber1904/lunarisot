<?php
// Spawned NPCs whose file has no dialogue at all: no keyword, no callback reading the message, no own greeting.
$root = rtrim($argv[1], '\\/'); $out = $argv[2]; $dp = "$root/server/data-otservbr-global";
$spawned = [];
foreach (array_merge(glob("$dp/world/*npc*.xml"), glob("$dp/world/*/*npc*.xml"), glob("$dp/world/*/*/*npc*.xml")) as $xf) {
    foreach (simplexml_load_file($xf)->npc as $blk) foreach ($blk->npc as $n) {
        $spawned[strtolower((string)$n['name'])] = [(string)$n['name'], ($blk['centerx'] + $n['x']) . ',' . ($blk['centery'] + $n['y']) . ',' . $n['z']]; } }
$files = [];
$rii = new RecursiveIteratorIterator(new RecursiveDirectoryIterator("$dp/npc"));
foreach ($rii as $f) { if ($f->isFile() && substr($f, -4) == '.lua') { $s = file_get_contents($f);
    if (preg_match('/internalNpcName\s*=\s*"([^"]+)"/', $s, $m)) $files[strtolower($m[1])] = [basename($f), $s]; } }
$greetOnly = []; $greetText = []; $n = 0;
foreach ($spawned as $l => [$name, $pos]) {
    if (!isset($files[$l])) continue; $n++;
    [$file, $s] = $files[$l];
    // TibiaOT helpers count as dialogue (custom_modules.lua: royal greetings and guards, busy greetings, any-word and default
    // answers, town guards), and so does a
    // FocusModule without greeting words (an NPC that never answers in Tibia either, e.g. the Prisoner)
    $dialogue = preg_match('/addKeyword|MsgContains|MsgFind|sendMessages|message:lower|string\.find\(\s*message|clientId|travel|parseBank|learnSpell|addRoyal\w*Keyword|RoyalGuard\.listen|addBusyGreetKeyword|setAnyMessageAnswer|setDefaultAnswer|TownGuard\.listen|addModule\(FocusModule:new\(\),\s*[^,]+,\s*false|Parse\w+Say\(/', $s);
    if ($dialogue) continue;
    $hasGreet = preg_match('/setMessage\(\s*MESSAGE_GREET/', $s);
    $voices = preg_match('/npcConfig\.voices\s*=\s*\{[^}]*text/s', $s);
    $row = "$name [$pos] ($file" . ($voices ? ', voices' : '') . ")";
    if ($hasGreet) $greetText[] = $row; else $greetOnly[] = $row;
}
ob_start();
echo "Spawned NPCs with a file: $n\n";
echo "Only hi/bye, default greeting: " . count($greetOnly) . "\n";
echo "Only hi/bye with their own greeting line: " . count($greetText) . "\n\n";
echo "== default greeting only ==\n" . implode("\n", $greetOnly) . "\n\n== own greeting only ==\n" . implode("\n", $greetText) . "\n";
file_put_contents("$out/npc-empty.txt", ob_get_clean());
echo implode("\n", array_slice(explode("\n", file_get_contents("$out/npc-empty.txt")), 0, 4)) . "\n";
