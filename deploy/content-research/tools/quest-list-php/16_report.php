<?php
// Render H1-quest-list.md from H1-quests.json
$J = json_decode(file_get_contents(dirname(__DIR__) . '/H1-quests.json'), true);
$cur = require __DIR__ . '/curation.php';
$Q = [];
foreach ($J['quests'] as $q) $Q[$q['title']] = $q;
$md = [];
$e = function ($s) { return str_replace(['|', "\n"], ['/', ' '], $s); };
$short = function ($s, $n) { $s = trim($s); return mb_strlen($s) > $n ? rtrim(mb_substr($s, 0, $n - 3)) . '...' : $s; };

$md[] = '# H1 - Canonical Tibia quest list up to client 15.11';
$md[] = '';
$md[] = 'Research only (no repo changes). Built 2026-10-04 from TibiaWiki (tibia.fandom.com) through its MediaWiki API. Raw responses are cached in `research/H1-work/cache/`; scripts are `H1-work/01..16_*.php`. Machine-readable list: `research/H1-quests.json`.';
$md[] = '';
$md[] = '## Scope and cutoff';
$md[] = '';
$md[] = '- **Client 15.11** = builds 15.11.c5bf24 (5 Aug 2025) to 15.11.9e5d3f (14 Oct 2025). The previous major was 15.10.46b862 (Summer Update 2025, 21 Jul 2025).';
$md[] = '- **First build after the cutoff:** 15.12.c7d92c "Newhaven Update" (21 Oct 2025). Everything whose wiki `implemented` value is 15.12 or later is listed below as post-15.11 and left out of the main list.';
$md[] = '- **Source set:** all 370 pages in Category:Quest Overview Pages, plus every non-subpage that embeds `Template:Infobox Quest` (764 pages, including /Spoiler pages and city pages that transclude quests), plus the non-subpage members of the 16 subcategories of Category:Quests. That gives 373 quest infoboxes, 25 quest-like pages with no infobox (city pages, umbrella pages), and 1 duplicate.';
$md[] = '- **Version to date mapping:** 700 `Updates/*` pages (Infobox Update `date` field).';
$md[] = '- **Premium:** the wiki value is kept but does not matter for LunarisOT.';
$md[] = '- **Level band:** uses the recommended level (first number), or the required level if that is higher. "Lvl" columns show required/recommended exactly as the wiki writes them.';
$md[] = '- **Heuristics:** the key NPCs are the NPC pages linked most often from the overview and /Spoiler pages. Tags such as access, mount, imbuement or boss come from the reward and danger text. About 80 high-impact quests also have a hand-written impact note.';
$md[] = '';
$c = $J['meta']['counts'];
$md[] = "**Totals:** {$c['in_scope']} quest pages in scope (<= 15.11; this includes 2 umbrella pages, Tibia Tales and Exchange Quests), {$c['post_15_11']} post-15.11, {$c['removed_deprecated']} removed or deprecated, 1 duplicate dropped.";
$md[] = '';

// totals by type
$types = ['main quest', 'access quest', 'outfit/addon quest', 'mini/side quest', 'achievement-only', 'Rookgaard/Dawnport (newbie island)', 'world quest / seasonal event', 'world change', 'mini world change'];
$eras = ['Unknown (classic, pre-7.0 likely)', 'Classic (<= 6.x, 1997-2002)', '7.x (2002-2006)', '8.x (2007-2010)', '9.x (2011-2013)', '10.x (2013-2016)', '11.x-12.x (2016-2022)', '13.x-14.x (2022-2025)', '15.x (2025)'];
$tab = []; $byT = []; $byE = []; $logc = 0;
foreach ($Q as $q) { $tab[$q['type']][$q['era']] = ($tab[$q['type']][$q['era']] ?? 0) + 1; $byT[$q['type']] = ($byT[$q['type']] ?? 0) + 1; $byE[$q['era']] = ($byE[$q['era']] ?? 0) + 1; if ($q['has_quest_log'] === 'yes') $logc++; }
$md[] = '## Totals by type and era';
$md[] = '';
$md[] = '| Type | Total | ' . implode(' | ', array_map(fn($x) => preg_replace('/ \(.*$/', '', $x), $eras)) . ' |';
$md[] = '|---|---:|' . str_repeat('---:|', count($eras));
foreach ($types as $t) {
    $row = "| $t | " . ($byT[$t] ?? 0) . ' |';
    foreach ($eras as $er) $row .= ' ' . ($tab[$t][$er] ?? '') . ' |';
    $md[] = $row;
}
$row = '| **All** | **' . count($Q) . '** |';
foreach ($eras as $er) $row .= ' **' . ($byE[$er] ?? 0) . '** |';
$md[] = $row;
$md[] = '';
$md[] = 'Era columns: Unknown = no `implemented` value on the wiki (almost all are old free-account chest quests); Classic = 6.x and older (1997-2002); 7.x = 2002-06; 8.x = 2007-10; 9.x = 2011-13; 10.x = 2013-16; 11.x-12.x = 2016-22; 13.x-14.x = 2022-25; 15.x = 15.00-15.11 (2025).';
$md[] = '';
$md[] = "Quest log: $logc of the " . count($Q) . ' quests in scope have an in-game quest log entry (the wiki `log` field, or a listing on the wiki "Quest Log" page). Grouped log entries: ' . (function($Q){ $g=[]; foreach($Q as $q) if($q['has_quest_log']==='yes' && $q['quest_log_entry']!==$q['title']) $g[$q['quest_log_entry']]=($g[$q['quest_log_entry']]??0)+1; arsort($g); $o=[]; foreach($g as $k=>$v) $o[]="$k ($v)"; return implode(', ', $o); })($Q) . '.';
$md[] = '';

// top 40
$md[] = '## Top 40 by player impact (levels 8-1000)';
$md[] = '';
$md[] = 'Ranked by how much content each one gates: imbuements, hunting areas, bosses, travel, NPC trade, endgame chains, and the outfits, addons and mounts players chase. Chains that belong together share one line.';
$md[] = '';
$md[] = '| # | Quest(s) | Ver | Lvl (req/rec) | Why |';
$md[] = '|---:|---|---|---|---|';
foreach ($cur['top'] as $i => [$titles, $why]) {
    $vers = []; $lv = [];
    foreach (array_slice($titles, 0, 4) as $t) { $vers[] = preg_replace('/^(\d+\.\d+).*/', '$1', $Q[$t]['implemented'] ?: '?'); $lr = trim(preg_replace('/\s*\(.*?\)|\*.*$/', '', $Q[$t]['level_required'])); $lv[] = ($lr !== '' ? $lr : '?') . '/' . ($Q[$t]['level_recommended'] !== '' ? $Q[$t]['level_recommended'] : '?'); }
    $names = count($titles) > 6 ? implode(', ', array_slice($titles, 0, 6)) . ' + ' . (count($titles) - 6) . ' more' : implode(' + ', $titles);
    $vstr = count($titles) > 6 ? '7.8-9.60' : implode(', ', array_unique($vers));
    $lstr = count($titles) > 6 ? 'varies' : implode(', ', array_unique($lv));
    $md[] = '| ' . ($i + 1) . ' | ' . $e($names) . ' | ' . $vstr . ' | ' . $e($lstr) . ' | ' . $e($why) . ' |';
}
$md[] = '';
$md[] = 'Honourable mentions: Cults of Tibia (cult bosses, 8+/150), Krailos (depot and trade), The Postman Missions (cheaper boats), The Hidden City of Beregar (Beregar Mines), The White Raven Monastery (Isle of the Kings), Dreamer\'s Challenge (teleports, Nightmare/Brotherhood outfits), The Hunt for the Sea Serpent, Elemental Spheres (vocation armours), Shadows of Yalahar, The Thieves Guild, What a Foolish Quest (Jester outfit), Pilgrimage of Ashes (blessing discount).';
$md[] = '';

// full list grouped by type and band
$bands = ['0-49', '50-99', '100-199', '200-299', '300-599', '600+', 'unknown'];
$md[] = '## Full list by type and level band';
$md[] = '';
$md[] = 'Columns: Ver = wiki `implemented` (major.minor), Lvl = required/recommended, Log = has a quest log entry (Y), Impact = the curated or heuristic note (shortened; full text is in the JSON). A rank in brackets marks a top-40 entry.';
foreach ($types as $t) {
    $md[] = '';
    $md[] = "### " . ucfirst($t) . " (" . ($byT[$t] ?? 0) . ")";
    foreach ($bands as $b) {
        $rows = array_filter($Q, fn($q) => $q['type'] === $t && $q['level_band'] === $b);
        if (!$rows) continue;
        uasort($rows, fn($a, $c2) => strcmp($a['title'], $c2['title']));
        $md[] = '';
        $md[] = "**Level band $b** (" . count($rows) . ")";
        $md[] = '';
        $md[] = '| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |';
        $md[] = '|---|---|---|---|---|---|---|';
        foreach ($rows as $q) {
            $ver = $q['implemented'] === '' ? '?' : preg_replace('/^(\d+\.\d+)\.[0-9a-f]+$/', '$1', $q['implemented']);
            $lvl = $short(preg_replace('/\s+/', ' ', ($q['level_required'] !== '' ? $q['level_required'] : '?') . '/' . ($q['level_recommended'] !== '' ? $q['level_recommended'] : '?')), 24);
            $name = $q['title'] . (isset($q['top40_rank']) ? " [{$q['top40_rank']}]" : '') . ($q['umbrella_page'] ? ' (umbrella page)' : '');
            $md[] = '| ' . $e($name) . ' | ' . $e($ver) . ' | ' . $e($lvl) . ' | ' . ($q['has_quest_log'] === 'yes' ? 'Y' : '') . ' | ' . $e($short($q['location'], 45)) . ' | ' . $e($short(preg_replace('/Image:\S+|File:\S+|Outfit \S+ (Male|Female) Addon \d/', '', $q['rewards']), 90)) . ' | ' . $e($short($q['player_impact'], 110)) . ' |';
        }
    }
}
$md[] = '';

// post 15.11
$md[] = '## Post-15.11 quests (excluded)';
$md[] = '';
$md[] = '| Quest | Implemented | Date | Lvl | Type | What it is |';
$md[] = '|---|---|---|---|---|---|';
foreach ($J['post_15_11'] as $q) $md[] = '| ' . $e($q['title']) . ' | ' . $q['implemented'] . ' | ' . $e($q['implemented_date'] ?: '2025-10-21 (Newhaven Update)') . ' | ' . $e($short(($q['level_required'] ?: '?') . '/' . ($q['level_recommended'] ?: '?'), 30)) . ' | ' . $e($q['type']) . ' | ' . $e($short(preg_replace('/Image:\S+|File:\S+/', '', $q['rewards']), 120)) . ' |';
$md[] = '';
$md[] = 'Post-15.11 changes to quests that **are** in scope (Tibia changed them after our client, so do not copy these when implementing):';
$md[] = '';
foreach ($Q as $q) foreach ($q['post_15_11_changes'] as $ch) $md[] = '- **' . $q['title'] . '** - ' . $e($short($ch, 230));
$md[] = '';
$md[] = '## Removed or deprecated (not in 15.11)';
$md[] = '';
foreach ($J['removed_or_deprecated'] as $q) $md[] = '- **' . $q['title'] . '** (' . ($q['implemented'] ?: '?') . ') - wiki status "deprecated": ' . $e($short($q['rewards'], 100));
$md[] = '- Dropped as a duplicate: **Illuminator Outfit Quest**, a second page for Illuminator Outfits Quest (15.10).';
$md[] = '';
$md[] = '## Ambiguities and notes';
$md[] = '';
$amb = [
    '**Versions missing on the wiki:** ' . count(array_filter($Q, fn($q) => $q['implemented'] === '')) . ' pages in scope have an empty `implemented` value. Almost all are old free-account chest quests, so they are counted as "Unknown/classic". Two needed a decision: **Ravenous Madness Quest** (the infobox misspells it "Ravnous"; the page was created 2024-09-15, it is in the Tibia Tales log and has a Monk reward line) is kept in scope. **Newhaven Quest** has an empty version but belongs to the 15.12 Newhaven Update, so it is listed as post-15.11.',
    '**Parent version vs later parts:** the `implemented` value is the first release of a quest. Several in-scope quests gained parts in later updates that are still at or before 15.11: Grimvale (The Curse Spreads 11.50, Paradise Lost 13.20), Krailos (Hungry New World 13.10), Adventures of Galthen (City of Gold 13.30), Threatened Dreams (Sweet Dreams 13.40), Roshamuul (Mend What\'s Broken), Killing in the Name of... (10.20 / 11.50 task additions). A quest that "exists" may still be missing a later part in our datapack.',
    '**World changes (15) and mini world changes (24)** use the quest infobox, but they are server events (random or player-triggered) rather than quests. They need event scripts more than quest scripts. They are listed in full and counted separately.',
    '**Seasonal or world events (14)** such as A Piece of Cake, Bewitched, Demon\'s Lullaby, Orcsoberfest, Winterlight Solstice, Spring into Life, The Lightbearer, Rise of Devovorga and Tibia Anniversary are date-bound or one-time world quests. They are in scope by version, but whether to run them is a scheduling decision. The wiki types **The First Dragon Quest** as an event, but it is a permanent questline, so it is counted as a main quest here.',
    '**Umbrella or no-infobox pages:** Tibia Tales and Exchange Quests have infoboxes but are collections (each sub-quest has its own page and is counted on its own). Adventurers Guild (Quest), Friends and Traders and The Ultimate Challenges are quest-log groups with no infobox; their members are counted on their own pages. City and area pages (Carlin, Thais, Kazordoon, Yalahar, Dawnport, Oramond, Rathleton, Gnomegate, Blue Valley, Podzilla, Fields of Glory and others) embed quest infoboxes but are not quests.',
    '**Quest-like pages outside the quest categories:** "Star-room Demon Quest" is a historic one-day GM event (now the Medusa Shield Quest area), so it is excluded. "Djinn Quest" is a disambiguation page for the two Djinn factions. "World Quests" is a list page.',
    '**Quests named in update changelogs without their own page:** Royal Rescue Quest (12.20.9030), Mysterious Ornate Chest Quest (12.61.10522), Scatterbrained Sorcerer / Pits of Inferno / Thieves Guild / First Dragon / Desert Dungeon (naming variants of existing pages). Paradise Lost Quest redirects to Grimvale Quest and Glooth Factory Quest redirects to Oramond Quest.',
    '**Quest log groupings that are not quest pages:** "Factions" (Dreamer\'s Challenge), "Outfit and Addon Quests" (Wizard addons and others), "The Inquisition Quest" log (also holds the Vampire Hunter Quest), "The New Frontier Quest" log (also holds Tomes of Knowledge) and "Roshamuul (Lower Roshamuul)".',
    '**Type field oddities:** No Rest for the Wicked has type "outfit quest, achievement, doomforging", so it is classified here as an access quest (Doomforge). The Way of the Monk and Targuna use the type "quest". The wiki "Access Quests" list includes Targuna (15.24, post-15.11).',
    '**Jack to the Future Quest** became available to all vocations only in 15.12 (monks included). In 15.11 it presumably excluded Monks, like the Berserk, Mastermind and Bullseye potions it rewards.',
    '**The Way of the Monk shrine moved after 15.11:** the current wiki spoiler puts shrine 6 (Guidance) on Targuna, a 15.24 island. The 2025-09-23 revision (15.11 era) puts it on the Thais Peninsula. Use the old revision (cached in H1-work/pages/WayOfTheMonk_Spoiler_2025-10-14.txt) for our version. The +2% melee damage reduction per shrine is also a 15.25 change.',
    '**Key NPCs** are heuristic (the most-linked NPC pages). Treat them as starting points for the datapack check, not as a full cast.',
    '**Deprecated content:** Magic Sword Quest, Torch Quest, The Beginning Quest (old Tutorial Island) and Sanctuary of the Lizard God Quest (old Dawnport) are marked deprecated on the wiki and should not be expected in 15.11.',
];
foreach ($amb as $a) $md[] = "- $a";
$md[] = '';
file_put_contents(dirname(__DIR__) . '/H1-quest-list.md', implode("\n", $md));
echo strlen(implode("\n", $md)) . " bytes\n";
