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
    // (the field ends with the infobox: "|}}" on Saideh's page, "}}" on Ninev's, each right before the page's
    // <noinclude> or its end, so a template closing on its own line inside the field does not end it)
    if (preg_match_all('/\|\s*falas\s*=(.*?)\n\|?\}\}(?=\s*(?:<noinclude>|\z))/su', $text, $m, PREG_SET_ORDER | PREG_OFFSET_CAPTURE)) {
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
    // a word the NPC highlights (bold in the transcript) gets the braces our NPCs highlight with: {Fafnar cultists}
    $s = preg_replace("/'''(.+?)'''/u", '{$1}', $s);
    return trim($s);
}

// a page that writes the NPC's name otherwise in its lines (TibiaWiki BR's "Ninev" page says "Nivev")
const SPEAKER_ALIASES = ['Ninev' => ['Nivev']];

function exchanges(string $body, string $npc): array {
    $ex = [];
    $cur = null;
    $q = implode('|', array_map(fn($n) => preg_quote($n, '/'), array_merge([$npc], SPEAKER_ALIASES[$npc] ?? [])));
    $q = "(?:$q)";
    foreach (preg_split('/\n/', $body) as $line) {
        $line = trim($line);
        if ($line === '') continue;
        if (preg_match("/^''\\s*Jogador\\s*:?\\s*''\\s*:?\\s*'''(.+?)'''/u", $line, $mm)) {
            if ($cur) $ex[] = $cur;
            $cur = [strtolower(trim($mm[1])), []];
        } elseif (preg_match("/^(?:\\[\\[$q\\]\\]|'''$q:'''|'''$q'''|'''\\[\\[$q\\]\\]:''')\\s*:?\\s*(.*)$/u", $line, $mm)) {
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

// TibiaWiki's {{Sound|...}} (a creature's or an object's orange text): soundMessage(<file>, <nth in the file>, <start>)
function soundMessage(string $file, int $n, string $start): array {
    global $SRC;
    preg_match_all('/\{\{Sound\|(.*?)\}\}/u', file_get_contents("$SRC/$file"), $m);
    $text = $m[1][$n - 1] ?? null;
    if ($text === null || strpos($text, $start) !== 0) throw new RuntimeException("$file: sound $n does not start with '$start'");
    return [$text];
}

// TibiaWiki's {{Message|type=sound|...}} (an item page's orange texts, e.g. a taming item's): typedSound(<file>, <nth in
// the file>, <start>)
function typedSound(string $file, int $n, string $start): array {
    global $SRC;
    preg_match_all('/\{\{Message\|type=sound\|(.*?)\}\}/u', file_get_contents("$SRC/$file"), $m);
    $text = $m[1][$n - 1] ?? null;
    if ($text === null || strpos($text, $start) !== 0) throw new RuntimeException("$file: sound message $n does not start with '$start'");
    return [$text];
}

// TibiaWiki's {{Sound List|a|b|c}} (an NPC's or a creature's sounds): soundList(<file>) -> the lines (the file must hold
// exactly one list)
function soundList(string $file): array {
    global $SRC;
    if (!preg_match_all('/\{\{Sound List\|([^}]*)\}\}/u', file_get_contents("$SRC/$file"), $m) || count($m[1]) !== 1) throw new RuntimeException("$file: not one Sound List");
    $lines = array_values(array_filter(array_map('trim', explode('|', $m[1][0])), 'strlen'));
    if (!$lines) throw new RuntimeException("$file: an empty Sound List");
    return $lines;
}

// TibiaWiki BR's bold sentences ('''...''', a walkthrough's messages): boldText(<file>, <the words it starts with>) -> the
// sentence (exactly one in the file); its italic placeholder (''nome'': the statue's name) becomes %s
function boldText(string $file, string $start): array {
    global $SRC;
    preg_match_all("/'''(.+?)'''/u", file_get_contents("$SRC/$file"), $m);
    $hits = array_values(array_unique(array_filter($m[1], fn($t) => strpos($t, $start) === 0)));
    if (count($hits) !== 1) throw new RuntimeException("$file: bold text '$start' found " . count($hits) . " times");
    return [preg_replace("/''[^']+''/u", '%s', $hits[0])];
}

// TibiaWiki's {{Infobox_Transcript|...}} (the English spoiler): "Player: word" opens an exchange, "<Name>: text" lines
// answer it. enTranscript(<file>, <npc>, <nth transcript the NPC speaks in, 1-based>, <keyword>) -> the NPC's lines
function enTranscript(string $file, string $npc, int $n, string $keyword): array {
    global $SRC;
    preg_match_all('/\{\{Infobox_Transcript\|(.*?)\n\}\}/su', file_get_contents("$SRC/$file"), $m);
    $mine = [];
    foreach ($m[1] as $body) {
        $ex = [];
        $cur = null;
        $speaks = false;
        foreach (preg_split('/\r?\n/', $body) as $line) {
            $line = trim(preg_replace('#<br\s*/?>\s*$#i', '', trim($line)));
            if ($line === '') continue;
            if (preg_match('/^player:\s*(.*)$/i', $line, $mm)) {
                if ($cur) $ex[] = $cur;
                $cur = [strtolower(trim($mm[1])), []];
            } elseif (strpos($line, "$npc: ") === 0) {
                $speaks = true;
                if (!$cur) $cur = ['', []];
                $cur[1][] = clean(substr($line, strlen($npc) + 2));
            }
        }
        if ($cur) $ex[] = $cur;
        if ($speaks) $mine[] = $ex;
    }
    $blk = $mine[$n - 1] ?? null;
    if (!$blk) throw new RuntimeException("$file: no transcript $n for $npc");
    $hits = array_values(array_filter($blk, fn($e) => $e[0] === strtolower($keyword)));
    if (count($hits) !== 1 || !$hits[0][1]) throw new RuntimeException("$file: $npc transcript $n keyword '$keyword' found " . count($hits) . " times");
    return $hits[0][1];
}

// An NPC's plain topics from a CipSoft transcript: every exchange whose keywords hold none of <skip> (the ones its quest
// answers, the greeting, the farewell, what is not built), as [[keywords], [lines]] in the transcript's order. A time of
// day in a line ("It is exactly 11:22 pm.") becomes |TIME|, the game's time, as in the N3 NPCs.
function s2wardTopics(string $file, string $speaker, array $skip): array {
    global $SRC;
    $out = [];
    $cur = null;
    $keep = function ($cur) use ($skip, $file) {
        if (!$cur || array_intersect($cur[0], $skip)) return null;
        if (!$cur[1]) throw new RuntimeException("$file: topic '" . implode(' / ', $cur[0]) . "' has no line");
        return [$cur[0], array_map(fn($l) => preg_replace('/\b\d{1,2}:\d{2} ?[ap]m\b/', '|TIME|', $l), $cur[1])];
    };
    foreach (preg_split('/\r?\n/', file_get_contents("$SRC/$file")) as $line) {
        $line = rtrim($line);
        if (preg_match('/^Player:\s*(.*)$/', $line, $m)) {
            if ($t = $keep($cur)) $out[] = $t;
            $cur = [array_map(fn($k) => strtolower(trim($k)), explode('/', $m[1])), []];
        } elseif ($cur && strpos($line, "$speaker: ") === 0) {
            $cur[1][] = substr($line, strlen($speaker) + 2);
        }
    }
    if ($t = $keep($cur)) $out[] = $t;
    return $out;
}

// An NPC's plain topics from TibiaWiki BR's "falas" field: every exchange whose keywords hold none of <skip>, as
// [[keywords], [lines]] in the page's order. A keyword written as a link counts by its shown text, and by the linked page
// too when that is one word ("[[Sphinx|Sphinxes]]": sphinxes, sphinx; "[[Ambassador Of Rathleton|Ambassador]]": ambassador).
function falasTopics(string $file, string $npc, array $skip): array {
    global $SRC;
    $mine = array_values(array_filter(blocks("$SRC/$file"), fn($b) => $b['npc'] === $npc && !empty($b['falas'])));
    if (count($mine) !== 1) throw new RuntimeException("$file: " . count($mine) . " falas blocks for $npc");
    $out = [];
    foreach ($mine[0]['ex'] as [$kw, $lines]) {
        $words = [];
        if (preg_match('/^\[\[([^|\]]+)(?:\|([^\]]+))?\]\]$/u', $kw, $m)) {
            $words[] = trim($m[2] ?? '') !== '' ? trim($m[2]) : trim($m[1]);
            if (isset($m[2]) && trim($m[2]) !== '' && !preg_match('/\s/', trim($m[1]))) $words[] = trim($m[1]);
        } else {
            $words[] = $kw;
        }
        $words = array_map('strtolower', $words);
        // ("[[The Empress]]": the empress, empress)
        foreach ($words as $w) {
            if (strpos($w, 'the ') === 0) $words[] = substr($w, 4);
        }
        $words = array_values(array_unique($words));
        if (array_intersect($words, $skip)) continue;
        if (!$lines) throw new RuntimeException("$file: $npc topic '" . implode(' / ', $words) . "' has no line");
        $out[] = [$words, $lines];
    }
    return $out;
}

// pick(<file>, <npc>, <nth block of that npc in the file, 1-based or 'falas'>, <keyword>) -> the NPC's lines
// (an entry may also be ['s2ward', <file>, <speaker>, <keyword>], ['msg', <file>, <n>, <start>],
// ['sound', <file>, <n>, <start>], ['typedsound', <file>, <n>, <start>], ['soundlist', <file>, 0, ''], ['bold', <file>,
// 0, <start>], or [<file>, <npc>, 'en<n>', <keyword>] for the n-th English {{Infobox_Transcript}} the NPC speaks in)
function pick(string $file, string $npc, $which, string $keyword): array {
    global $SRC;
    static $cache = [];
    if ($file === 's2ward') return s2ward($npc, (string)$which, $keyword);
    if ($file === 'msg') return serverMessage($npc, (int)$which, $keyword);
    if ($file === 'sound') return soundMessage($npc, (int)$which, $keyword);
    if ($file === 'typedsound') return typedSound($npc, (int)$which, $keyword);
    if ($file === 'soundlist') return soundList($npc);
    if ($file === 'bold') return boldText($npc, $keyword);
    if (is_string($which) && preg_match('/^en(\d+)$/', $which, $en)) return enTranscript($file, $npc, (int)$en[1], $keyword);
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
$NET = 'en-net-catches.txt'; // TibiaWiki "Calamary (Item)", "Scorpion (Item)", "Bat (Item)": what a net catches
$NINEV = 'br-ninev.txt'; // TibiaWiki BR "Ninev": her plain topics (falas)
$TAYA = 'en-taya.txt'; // TibiaWiki "Taya": her sounds
$CI = 'en-citizen-of-issavi-outfits.txt'; // TibiaWiki "Citizen of Issavi Outfits Quest/Spoiler": the addons' messages
$RS = 'en-regalia-of-suon.txt'; // TibiaWiki "The Regalia of Suon": the gryphon's answers to the taming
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
        // Wanted (P0-F K11): BR's Eshaya blocks 7-9; his topics on it and his farewell from the spoiler (EN)
        'wantedOffer' => [$Q, 'Eshaya', 7, 'wanted'],
        'wantedAccepted' => [$Q, 'Eshaya', 7, 'yes'],
        'wantedInnocent' => [$Q, 'Eshaya', 8, 'wanted'],
        'wantedReward' => [$Q, 'Eshaya', 9, 'wanted'],
        'midnightFlame' => [$EN, 'Eshaya', 'en1', 'midnight flame'],
        'kallimae' => [$EN, 'Eshaya', 'en1', 'kallimae'],
        'farewell' => [$EN, 'Eshaya', 'en1', 'bye'],
        // the Regalia of Suon (P0-F K13): his greeting for a gryphon rider (the spoiler)
        'greetRider' => [$EN, 'Eshaya', 'en1', 'hi'],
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
        // The Boards that Mean the World (P0-F K4): where he hid Alyxo's lyre
        'lyre' => [$Q, 'Moe', 3, 'lyre'],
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
        // Wanted (P0-F K11): BR's Kallimae block 4, the ritual
        'wanted' => [$Q, 'Kallimae', 4, 'wanted'],
        // the Regalia of Suon (P0-F K13): her greeting for a gryphon rider (the spoiler)
        'greetRider' => [$EN, 'Kallimae', 'en1', 'hi'],
    ],
    'yonan' => [
        'greet' => [$Q, 'Yonan', 1, 'hi'],
        'mission' => [$Q, 'Yonan', 1, 'mission'],
        'ritual' => [$Q, 'Yonan', 2, 'ritual'],
        'thanks' => [$Q, 'Yonan', 2, 'yes'],
        // the Regalia of Suon (P0-F K13): the four parts joined (the spoiler's transcript)
        'regaliaOffer' => [$EN, 'Yonan', 'en1', 'the regalia of suon'],
        'regaliaJoined' => [$EN, 'Yonan', 'en1', 'yes'],
    ],
    'narsai' => [
        'greet' => [$Q, 'Narsai', 3, 'hi'],
        'mission' => [$Q, 'Narsai', 3, 'mission'],
        'ritual' => [$Q, 'Narsai', 4, 'ritual'],
        'thanks' => [$Q, 'Narsai', 4, 'yes'],
        // Aspiring Oracle (P0-F K6): BR's Narsai blocks 1-2, the spoiler's third answer and her farewell (EN)
        'oracleEye' => [$Q, 'Narsai', 1, 'oracle'],
        'oracleWine' => [$Q, 'Narsai', 2, 'oracle'],
        'oracleDone' => [$EN, 'Narsai', 'en3', 'oracle'],
        'farewell' => [$EN, 'Narsai', 'en1', 'bye'],
        // the Regalia of Suon (P0-F K13): her greeting for a gryphon rider (the spoiler)
        'greetRider' => [$EN, 'Narsai', 'en1', 'hi'],
    ],
    // Aspiring Oracle (P0-F K6): BR's Taya blocks 1-3 follow the mission's steps; her farewell from the spoiler (EN), her
    // sounds from her page
    'taya' => [
        'greet' => [$Q, 'Taya', 1, 'hi'],
        'offer' => [$Q, 'Taya', 1, 'oracle'],
        'accepted' => [$Q, 'Taya', 1, 'yes'],
        'blessed' => [$Q, 'Taya', 2, 'oracle'],
        'reward' => [$Q, 'Taya', 3, 'oracle'],
        'farewell' => [$EN, 'Taya', 'en2', 'bye'],
        'voices' => ['soundlist', $TAYA, 0, ''],
        // the Regalia of Suon (P0-F K13): her greeting for a gryphon rider (the spoiler)
        'greetRider' => [$EN, 'Taya', 'en1', 'hi'],
    ],
    // Aspiring Oracle (P0-F K6): the Eye restored and each statue's sacrifice (TibiaWiki's server messages, in the
    // spoiler's order); the wine used where no listed statue stands (TibiaWiki BR's walkthrough, in bold)
    'oracle' => [
        'gemJoined' => ['msg', $EN, 8, 'You put together the bright red gem'],
        'pouredKematef' => ['msg', $EN, 9, "You pour out the sacramental wine in front of Kematef's statue."],
        'pouredNesertis' => ['msg', $EN, 10, "You pour out the sacramental wine in front of Nesertis' statue."],
        'pouredZabaya' => ['msg', $EN, 11, "You pour out the sacramental wine in front of Zabaya's statue."],
        'pouredYaeta' => ['msg', $EN, 12, "You pour out the sacramental wine in front of Yaeta's statue."],
        'pouredNasramet' => ['msg', $EN, 13, "You pour out the sacramental wine in front of Nasramet's statue."],
        'pouredRimush' => ['msg', $EN, 14, "You pour out the sacramental wine in front of Rimush's statue."],
        'pouredAnunit' => ['msg', $EN, 15, "You pour out the sacramental wine in front of Anunit's statue."],
        'wineWrong' => ['bold', $Q, 0, 'Sacrificing the wine here'],
    ],
    // Wanted (P0-F K11): the ritual's server message (the spoiler); the addons' (TibiaWiki "Citizen of Issavi Outfits
    // Quest/Spoiler")
    'wanted' => [
        'ritual' => ['msg', $EN, 16, "A young woman's face appears in the mirror"],
        'veil' => ['msg', $CI, 1, 'You are now allowed to wear an eye-embroidered veil'],
        'scabbard' => ['msg', $CI, 2, 'You are now allowed to wear a tagralt blade veil'],
    ],
    // the Regalia of Suon (P0-F K13): the gryphon's answers to the taming (TibiaWiki "The Regalia of Suon", in its order)
    'gryphon' => [
        'flewOff' => ['typedsound', $RS, 1, 'The gryphon flew off.'],
        'rejects' => ['typedsound', $RS, 2, 'The gryphon rejects your gift.'],
        'tamed' => ['typedsound', $RS, 3, 'The gryphon will now accompany you'],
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
    // The Boards that Mean the World (P0-F K4): BR's Alyxo blocks 1-6 follow the mission's steps (the demons, their
    // report, the three favours one by one, the last report); her greeting, farewell, her answer before Fafnar's Wrath
    // and her plain topics are CipSoft's transcript
    'alyxo' => [
        'greet' => [$Q, 'Alyxo', 1, 'hi'],
        'offer' => [$Q, 'Alyxo', 1, 'mission'],
        'accepted' => [$Q, 'Alyxo', 1, 'yes'],
        'demonsAsk' => [$Q, 'Alyxo', 2, 'mission'],
        // (two of its highlighted words have no recorded answer: plain words, so a click brings no silence)
        'demonsDone' => [$Q, 'Alyxo', 2, 'yes', ['a precious and important object', 'special present']],
        'cultists' => [$Q, 'Alyxo', 3, 'fafnar cultists'],
        'lyre' => [$Q, 'Alyxo', 4, 'lyre'],
        'tortoise' => [$Q, 'Alyxo', 5, 'small tortoise'],
        'tasksAsk' => [$Q, 'Alyxo', 6, 'mission'],
        'reward' => [$Q, 'Alyxo', 6, 'yes'],
        'notYet' => ['s2ward', 's2ward-alyxo.txt', 'Alyxo', 'mission'],
        'farewell' => ['s2ward', 's2ward-alyxo.txt', 'Alyxo', 'bye'],
        // every other exchange of the transcript but the quest's words, the greeting, the farewell and the Royal Costume
        // donation (the outfit's own batch, P1-E)
        'topics' => ['s2ward-topics', 's2ward-alyxo.txt', 'Alyxo', ['hi', 'bye', 'mission', 'outfit', 'yes', 'shield', 'crown', 'armor']],
    ],
    // A Shark in Need (P0-F K5): BR's Ninev blocks 1-2 (the shark; the report); her page's falas (TibiaWiki BR "Ninev")
    // for "no" after the report's question, her farewell and her plain topics
    'ninev' => [
        'greet' => [$Q, 'Ninev', 1, 'hi'],
        'shark' => [$Q, 'Ninev', 1, 'shark'],
        'accepted' => [$Q, 'Ninev', 1, 'yes'],
        'cureAsk' => [$Q, 'Ninev', 2, 'mission'],
        'reward' => [$Q, 'Ninev', 2, 'yes'],
        'hurry' => [$NINEV, 'Ninev', 'falas', 'no'],
        'farewell' => [$NINEV, 'Ninev', 'falas', 'bye'],
        // every other exchange of her page but the mission's words and the greeting
        'topics' => ['falas-topics', $NINEV, 'Ninev', ['hi', 'bye', 'shark', 'yes', 'help', 'no']],
    ],
    // the Net (Fishing): TibiaWiki's item pages, the server messages and sounds of a catch
    'net' => [
        'calamary' => ['msg', $NET, 1, 'You catch a calamary'],
        'tortoise' => ['msg', $NET, 2, 'You catch an almost drowned tortoise'],
        'nothing' => ['msg', $NET, 3, 'You catch nothing'],
        'scorpion' => ['sound', $NET, 1, 'You have catched a scorpion'],
        'scorpionEscapes' => ['sound', $NET, 2, 'The scorpion scuttles'],
        'bat' => ['sound', $NET, 3, 'You have catched a bat'],
        'batEscapes' => ['sound', $NET, 4, 'The bat flutters'],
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

// CipSoft's highlights where TibiaWiki records the line with them (owner D108; playtest chat A, part A2:
// tools/npc-audit/n3-marks-lib.php and its pages in deploy/n3/src/tibiawiki), before an entry's plain words below
require_once "$ROOT/tools/npc-audit/n3-marks-lib.php";
$marked = n3m_marked_index(n3m_load($ROOT));
$lua = "-- GENERATED by deploy/n3/p0f_build.php from deploy/n3/src/kilmaresh/ (the sources' hashes: SOURCES.txt there).\n"
    . "-- Do not edit by hand: change the build script or its sources and run it again (--check proves the file is current).\n"
    . "-- LunarisOT (P0-F): the Kilmaresh Quest's NPC lines as CipSoft wrote them (TibiaWiki BR transcripts).\n"
    . "KilmareshLines = {\n";
foreach ($spec as $npc => $entries) {
    $lua .= "\t$npc = {\n";
    foreach ($entries as $key => $entry) {
        [$file, $name, $which, $kw] = $entry;
        if ($file === 's2ward-topics' || $file === 'falas-topics') {
            // { { words = { keywords }, lines = { lines } }, ... }
            $lua .= "\t\t$key = {\n";
            $topics = $file === 's2ward-topics' ? s2wardTopics($name, $which, $kw) : falasTopics($name, $which, $kw);
            foreach ($topics as [$words, $lines]) {
                $lines = array_map(fn($l) => n3m_mark_by_index($l, $marked), $lines);
                $lua .= "\t\t\t{ words = { " . implode(', ', array_map('luaString', $words)) . " }, lines = { " . implode(', ', array_map('luaString', $lines)) . " } },\n";
            }
            $lua .= "\t\t},\n";
            continue;
        }
        $lines = array_map(fn($l) => n3m_mark_by_index($l, $marked), pick($file, $name, $which, $kw));
        // an entry's fifth element: highlighted words left plain (each must be found highlighted, or the build stops)
        foreach ($entry[4] ?? [] as $plain) {
            $found = 0;
            $lines = array_map(function ($l) use ($plain, &$found) {
                $n = 0;
                $l = str_replace('{' . $plain . '}', $plain, $l, $n);
                $found += $n;
                return $l;
            }, $lines);
            if ($found !== 1) throw new RuntimeException("$npc.$key: highlighted '$plain' found $found times");
        }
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
