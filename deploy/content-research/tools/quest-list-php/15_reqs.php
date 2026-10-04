<?php
require __DIR__ . '/lib.php';
// Print requirement-ish sentences (mentions of other quests) from overview + spoiler pages for chain detection.
$rows = json_decode(file_get_contents(WORK . '/parsed_raw.json'), true);
$titles = $argv[1] ? explode('|', $argv[1]) : array_keys($rows);
foreach ($titles as $t) {
    $txt = @file_get_contents(WORK . '/questpages/' . preg_replace('/[\\\\\/:*?"<>|]/', '_', $t) . '.txt') ?: '';
    $sp = @file_get_contents(WORK . '/subpages/' . preg_replace('/[\\\\\/:*?"<>|]/', '_', $t . '/Spoiler') . '.txt') ?: '';
    $all = $txt . "\n" . $sp;
    $hits = [];
    foreach (preg_split('/\n/', $all) as $line) {
        if (preg_match('/(requir|prerequisite|must have (completed|finished|done)|need to (have )?(complete|finish)|after (completing|finishing)|only (be )?(available|possible) (after|if|once))/i', $line)
            && preg_match('/\[\[[^\]]*(Quest|Change)[^\]]*\]\]/', $line)) $hits[] = mb_substr(plain($line), 0, 240);
    }
    echo "### $t\n";
    foreach (array_slice(array_unique($hits), 0, 6) as $h) echo "  - $h\n";
}
