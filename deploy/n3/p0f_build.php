<?php
// LunarisOT (P0-F, quest lane 2, 2026-10-08): the Kilmaresh Quest's NPC lines, copied by script from the saved sources
// in deploy/n3/src/kilmaresh/ (never typed by hand; BATCH-RULES "Texts"). Writes
// data-otservbr-global/lib/quests/kilmaresh_lines.lua into server/ and deploy/server-overrides/ (both copies the same).
//
//   tools\php\php.exe deploy\n3\p0f_build.php [--check]
//
// --check writes nothing and fails when the generated file differs from what is on disk (a hand edit, or a source
// changed without a rebuild). Each source file holds TibiaWiki BR pages saved byte for byte (SHA-256 checked against
// the page when saved; the hashes are in SOURCES.txt beside them). A line is picked by its source block and the
// player's keyword before it; every pick must match exactly once, or the build stops.

$ROOT = realpath(__DIR__ . '/../..');
$SRC = "$ROOT/deploy/n3/src/kilmaresh";
$check = in_array('--check', $argv, true);

// ---------------------------------------------------------------- the transcript parser
// A block is a {{transcrições|npc=X|texto=...}} template or an Infobox_NPC "falas" field. Its exchanges are
// [keyword, [npc lines]] in order: a player line ('' Jogador '' then '''word''') opens one, the NPC's lines
// ([[X]]: text, or '''X:''' text) fill it.
function blocks(string $file): array {
    $text = file_get_contents($file);
    $out = [];
    if (preg_match_all('/\{\{[Tt]ranscri[çc][õo]es\|npc=([^|]+)\|texto=(.*?)\}\}/su', $text, $m, PREG_SET_ORDER | PREG_OFFSET_CAPTURE)) {
        foreach ($m as $b) $out[] = ['npc' => trim($b[1][0]), 'body' => $b[2][0], 'at' => $b[0][1]];
    }
    if (preg_match_all('/\|\s*falas\s*=(.*?)\n\|\}\}/su', $text, $m, PREG_SET_ORDER | PREG_OFFSET_CAPTURE)) {
        foreach ($m as $b) {
            // the NPC is the last "| name =" of an infobox before the field
            preg_match_all('/\|\s*name\s*=\s*([^\n]+)/u', substr($text, 0, $b[0][1]), $all);
            $npc = trim(end($all[1]));
            $out[] = ['npc' => $npc, 'body' => $b[1][0], 'at' => $b[0][1], 'falas' => true];
        }
    }
    usort($out, fn($a, $b) => $a['at'] <=> $b['at']);
    foreach ($out as &$blk) $blk['ex'] = exchanges($blk['body'], $blk['npc']);
    return $out;
}

function clean(string $s): string {
    $s = preg_replace('#</?br\s*/?>#i', '', $s);
    $s = preg_replace('/\}\}\s*$/', '', $s);
    return trim($s);
}

function exchanges(string $body, string $npc): array {
    $ex = [];
    $cur = null;
    $q = preg_quote($npc, '/');
    foreach (preg_split('/\n/', $body) as $line) {
        $line = trim($line);
        if ($line === '') continue;
        if (preg_match("/^''\\s*Jogador\\s*:?\\s*''\\s*:?\\s*'''(.+?)'''/u", $line, $mm)) {
            if ($cur) $ex[] = $cur;
            $cur = [strtolower(trim($mm[1])), []];
        } elseif (preg_match("/^(?:\\[\\[$q\\]\\]|'''$q:'''|'''\\[\\[$q\\]\\]:''')\\s*:?\\s*(.*)$/u", $line, $mm)) {
            if (!$cur) $cur = ['', []];
            $cur[1][] = clean($mm[1]);
        }
    }
    if ($cur) $ex[] = $cur;
    return $ex;
}

// pick(<file>, <npc>, <nth block of that npc in the file, 1-based or 'falas'>, <keyword>) -> the NPC's lines
function pick(string $file, string $npc, $which, string $keyword): array {
    global $SRC;
    static $cache = [];
    $cache[$file] ??= blocks("$SRC/$file");
    $mine = array_values(array_filter($cache[$file], fn($b) => $b['npc'] === $npc && (($which === 'falas') === !empty($b['falas']))));
    $blk = $which === 'falas' ? ($mine[0] ?? null) : ($mine[$which - 1] ?? null);
    if (!$blk) throw new RuntimeException("$file: no block $which for $npc");
    $hits = array_values(array_filter($blk['ex'], fn($e) => $e[0] === strtolower($keyword)));
    if (count($hits) !== 1) throw new RuntimeException("$file: $npc block $which keyword '$keyword' found " . count($hits) . " times");
    if (!$hits[0][1]) throw new RuntimeException("$file: $npc block $which keyword '$keyword' has no NPC line");
    return $hits[0][1];
}

// ---------------------------------------------------------------- what each NPC says (source, block, keyword)
$S1 = 'br-saideh-kilmaresh-puzzle.txt';
$spec = [
    'saideh' => [
        // TibiaWiki BR "Quest:Kilmaresh Puzzle": the mission's start and its report (both start with her long greeting)
        'greet' => [$S1, 'Saideh', 1, 'hi'],
        'missionOffer' => [$S1, 'Saideh', 1, 'mission'],
        'missionAccepted' => [$S1, 'Saideh', 1, 'yes'],
        'missionReport' => [$S1, 'Saideh', 2, 'mission'],
        // TibiaWiki BR "Saideh" (falas): her short greeting and her topics
        'welcome' => [$S1, 'Saideh', 'falas', 'hi'],
        'job' => [$S1, 'Saideh', 'falas', 'job'],
        'ogres' => [$S1, 'Saideh', 'falas', 'ogres'],
        'hero' => [$S1, 'Saideh', 'falas', 'hero'],
        'dayyan' => [$S1, 'Saideh', 'falas', 'dayyan'],
        'help' => [$S1, 'Saideh', 'falas', 'help'],
        'grave' => [$S1, 'Saideh', 'falas', 'grave'],
    ],
];

// ---------------------------------------------------------------- the Lua file
function luaString(string $s): string {
    return '"' . str_replace(['\\', '"'], ['\\\\', '\\"'], $s) . '"';
}

$lua = "-- GENERATED by deploy/n3/p0f_build.php from deploy/n3/src/kilmaresh/ (the sources' hashes: SOURCES.txt there).\n"
    . "-- Do not edit by hand: change the build script or its sources and run it again (--check proves the file is current).\n"
    . "-- LunarisOT (P0-F): the Kilmaresh Quest's NPC lines as CipSoft wrote them (TibiaWiki BR transcripts).\n"
    . "KilmareshLines = {\n";
foreach ($spec as $npc => $entries) {
    $lua .= "\t$npc = {\n";
    foreach ($entries as $key => [$file, $name, $which, $kw]) {
        $lines = pick($file, $name, $which, $kw);
        $lua .= "\t\t$key = { " . implode(', ', array_map('luaString', $lines)) . " },\n";
    }
    $lua .= "\t},\n";
}
$lua .= "}\n";

$targets = ["$ROOT/server/data-otservbr-global/lib/quests/kilmaresh_lines.lua", "$ROOT/deploy/server-overrides/data-otservbr-global/lib/quests/kilmaresh_lines.lua"];
$rc = 0;
foreach ($targets as $t) {
    $old = is_file($t) ? file_get_contents($t) : null;
    if ($check) {
        if ($old !== $lua) { fwrite(STDERR, "differs: $t\n"); $rc = 1; } else { echo "current: $t\n"; }
    } elseif ($old === $lua) {
        echo "same: $t\n";
    } else {
        file_put_contents($t, $lua);
        echo "written: $t\n";
    }
}
exit($rc);
