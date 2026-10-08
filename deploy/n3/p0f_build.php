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

// A CipSoft transcript (github.com/s2ward/tibia): "Player: a / b" opens an exchange, "<Name>: text" lines answer it.
// s2ward(<file>, <speaker>, <keyword>) -> the answer lines of the one exchange whose keywords hold <keyword>.
function s2ward(string $file, string $speaker, string $keyword): array {
    global $SRC;
    $hits = [];
    $cur = null;
    foreach (preg_split('/\r?\n/', file_get_contents("$SRC/$file")) as $line) {
        $line = rtrim($line);
        if (preg_match('/^Player:\s*(.*)$/', $line, $m)) {
            if ($cur && in_array(strtolower($keyword), $cur[0], true)) $hits[] = $cur[1];
            $cur = [array_map(fn($k) => strtolower(trim($k)), explode('/', $m[1])), []];
        } elseif ($cur && strpos($line, "$speaker: ") === 0) {
            $cur[1][] = substr($line, strlen($speaker) + 2);
        }
    }
    if ($cur && in_array(strtolower($keyword), $cur[0], true)) $hits[] = $cur[1];
    if (count($hits) !== 1 || !$hits[0]) throw new RuntimeException("$file: $speaker keyword '$keyword' found " . count($hits) . " times");
    return $hits[0];
}

// TibiaWiki's {{Server Message|...}}: serverMessage(<file>, <nth in the file, 1-based>, <the words it must start with>)
// -> the message (the start is only a guard against a changed page: the text itself is copied).
function serverMessage(string $file, int $n, string $start): array {
    global $SRC;
    preg_match_all('/\{\{Server Message\|(.*?)\}\}/u', file_get_contents("$SRC/$file"), $m);
    $text = $m[1][$n - 1] ?? null;
    if ($text === null || strpos($text, $start) !== 0) throw new RuntimeException("$file: server message $n does not start with '$start'");
    return [$text];
}

// pick(<file>, <npc>, <nth block of that npc in the file, 1-based or 'falas'>, <keyword>) -> the NPC's lines
// (an entry may also be ['s2ward', <file>, <speaker>, <keyword>] or ['msg', <file>, <n>, <start>])
function pick(string $file, string $npc, $which, string $keyword): array {
    global $SRC;
    static $cache = [];
    if ($file === 's2ward') return s2ward($npc, (string)$which, $keyword);
    if ($file === 'msg') return serverMessage($npc, (int)$which, $keyword);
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
$Q = 'br-kilmaresh-quest.txt'; // TibiaWiki BR "Kilmaresh Quest": the transcripts of every mission but Saideh's
$EN = 'en-kilmaresh-quest-spoiler.txt'; // TibiaWiki "Kilmaresh Quest/Spoiler": the server messages
$spec = [
    // Fafnar's Wrath (P0-F K2): BR's Eshaya blocks 1-6 follow the mission's steps
    'eshaya' => [
        'greet' => [$Q, 'Eshaya', 1, 'hi'],
        'missionOffer' => [$Q, 'Eshaya', 1, 'mission'],
        'missionAccepted' => [$Q, 'Eshaya', 1, 'yes'],
        'noEvidence' => [$Q, 'Eshaya', 2, 'mission'],
        'ringFound' => [$Q, 'Eshaya', 3, 'mission'],
        'ringGiven' => [$Q, 'Eshaya', 4, 'mission'],
        'ringBack' => [$Q, 'Eshaya', 4, 'ring of secret thoughts back'],
        'theft' => [$Q, 'Eshaya', 4, 'theft'],
        'ringReturned' => [$Q, 'Eshaya', 5, 'ring'],
        'proof' => [$Q, 'Eshaya', 6, 'mission'],
    ],
    'ambassador' => [
        'greet' => [$Q, 'Ambassador Of Rathleton', 1, 'hi'],
        'present' => [$Q, 'Ambassador Of Rathleton', 1, 'present'],
        // CipSoft's transcript, recorded after the present
        'thanks' => ['s2ward', 's2ward-ambassador-of-rathleton.txt', 'Ambassador of Rathleton', 'present'],
    ],
    'moe' => [
        'greet' => [$Q, 'Moe', 2, 'hi'],
        'offer' => [$Q, 'Moe', 1, 'ring'],
        'feathers' => [$Q, 'Moe', 1, 'feathers'],
        'ringStolen' => [$Q, 'Moe', 2, 'ring'],
        // CipSoft's transcript: "thief" from anyone not on that step
        'busy' => ['s2ward', 's2ward-moe.txt', 'Moe', 'thief'],
    ],
    'librarian' => [
        'greet' => [$Q, 'The Librarian', 1, 'hi'],
        'ring' => [$Q, 'The Librarian', 1, 'ring'],
        // CipSoft's transcript: his answer when the ring is not his business yet
        'artefact' => ['s2ward', 's2ward-the-librarian.txt', 'The Librarian', 'ring'],
    ],
    'faloriel' => [
        'greet' => [$Q, 'Faloriel', 1, 'hi'],
        'offer' => [$Q, 'Faloriel', 1, 'ring'],
        'sold' => [$Q, 'Faloriel', 1, 'yes'],
    ],
    'empress' => [
        'audience' => [$Q, 'The Empress', 1, 'hi'],
        'medal' => [$Q, 'The Empress', 2, 'hi'],
    ],
    'messages' => [
        // the Ambassador's house (TibiaWiki's server messages, in the spoiler's order)
        'ambassadorScrolls' => ['msg', $EN, 1, 'You examine the scrolls'],
        'ambassadorBurntScroll' => ['msg', $EN, 2, 'Documents were burnt'],
        'ambassadorTornPaper' => ['msg', $EN, 3, 'Paper scraps lie'],
        'ambassadorRoof' => ['msg', $EN, 4, "You find nothing in the Ambassador's house"],
        // the Midnight Pilgrimage's omens (P0-F K3)
        'owl' => ['msg', $EN, 5, 'You discover an owl'],
        'basin' => ['msg', $EN, 6, 'You find a golden symbol'],
        'tree' => ['msg', $EN, 7, 'You discover an arrow'],
    ],
    // Midnight Rituals (P0-F K3): BR's Kallimae blocks 1-3, each member's two blocks (Narsai's 1-2 are the Aspiring Oracle's)
    'kallimae' => [
        'greet' => [$Q, 'Kallimae', 1, 'hi'],
        'offer' => [$Q, 'Kallimae', 1, 'mission'],
        'accepted' => [$Q, 'Kallimae', 1, 'yes'],
        'helpedAsk' => [$Q, 'Kallimae', 2, 'mission'],
        'pilgrimage' => [$Q, 'Kallimae', 2, 'yes'],
        'omensAsk' => [$Q, 'Kallimae', 3, 'mission'],
        'reward' => [$Q, 'Kallimae', 3, 'yes'],
    ],
    'yonan' => [
        'greet' => [$Q, 'Yonan', 1, 'hi'],
        'mission' => [$Q, 'Yonan', 1, 'mission'],
        'ritual' => [$Q, 'Yonan', 2, 'ritual'],
        'thanks' => [$Q, 'Yonan', 2, 'yes'],
    ],
    'narsai' => [
        'greet' => [$Q, 'Narsai', 3, 'hi'],
        'mission' => [$Q, 'Narsai', 3, 'mission'],
        'ritual' => [$Q, 'Narsai', 4, 'ritual'],
        'thanks' => [$Q, 'Narsai', 4, 'yes'],
    ],
    'shimun' => [
        'greet' => [$Q, 'Shimun', 1, 'hi'],
        'mission' => [$Q, 'Shimun', 1, 'mission'],
        'ritual' => [$Q, 'Shimun', 2, 'ritual'],
        'thanks' => [$Q, 'Shimun', 2, 'yes'],
    ],
    'tefrit' => [
        'greet' => [$Q, 'Tefrit', 1, 'hi'],
        'mission' => [$Q, 'Tefrit', 1, 'mission'],
        'ritual' => [$Q, 'Tefrit', 2, 'ritual'],
        'thanks' => [$Q, 'Tefrit', 2, 'yes'],
    ],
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
