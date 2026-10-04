<?php
// Build H2-coverage.json and the per-quest markdown table from units.json + annotations + extra checks.
ini_set('memory_limit', '2G');
$W = __DIR__;
$R = dirname($W); // research dir
$units = json_decode(file_get_contents("$W/units.json"), true);
$ann = require "$W/annotations.php";
$extra = json_decode(file_get_contents("$W/extra.json"), true);
$mapcheck = json_decode(file_get_contents("$W/mapcheck.json"), true);
$qlog = json_decode(file_get_contents("$W/questlog.json"), true);
$upstream = file_exists("$W/upstream-summary.json") ? json_decode(file_get_contents("$W/upstream-summary.json"), true) : null;

$merge = ['thieves_guild' => 'The Thieves Guild', 'the_spike_tasks' => 'Spike Task', 'the_primal_ordeal' => 'primal_ordeal_quest'];
$byLabel = [];
foreach ($units as $u) $byLabel[$u['label']] = $u;
foreach ($merge as $from => $to) {
    if (!isset($byLabel[$from], $byLabel[$to])) continue;
    $a = &$byLabel[$to]; $b = $byLabel[$from];
    $a['folders'] = array_merge($a['folders'], $b['folders']);
    foreach (['folder_files', 'outside_script_files', 'storage_refs', 'registrations', 'tibiaot_markers', 'lines'] as $k) $a[$k] += $b[$k];
    foreach (['dead_hooks', 'positions_off_map', 'lua_pos_missing', 'load_errors', 'npcs'] as $k) $a[$k] = array_merge($a[$k], $b[$k]);
    $a['bosses'] = array_merge($a['bosses'], $b['bosses']);
    foreach ($b['hooks'] as $k => $v) $a['hooks'][$k] += $v;
    unset($a);
    unset($byLabel[$from]);
}
$main = []; $small = [];
foreach ($byLabel as $label => $u) {
    $a = $ann[$label] ?? null;
    $near = [];
    foreach ($u['folders'] as $f) foreach ($extra['unhandled_near_quest'][$f] ?? [] as $l) $near[] = $l;
    if ($label === 'soul_war') $near = array_merge($near, $extra['unhandled_near_quest']['lib:soul_war'] ?? []);
    $missingBosses = array_keys(array_filter($u['bosses'], fn($v) => $v === 'MISSING'));
    $unplaced = array_values(array_map(fn($n) => $n['name'], array_filter($u['npcs'], fn($n) => $n['placed'] === 'NOT PLACED')));
    $rec = [
        'label' => $label,
        'name' => $a[0] ?? $label,
        'guess' => $a[1] ?? null,
        'folders' => $u['folders'],
        'quest_log' => $u['quest_log'],
        'quest_log_present' => (bool)$u['quest_log'],
        'missions' => array_sum(array_map(fn($q) => $q['missions'], $u['quest_log'])),
        'storage_namespaces' => $u['namespaces'],
        'storages_defined' => $u['storages_defined'],
        'script_files_in_folder' => $u['folder_files'],
        'script_files_outside' => $u['outside_script_files'],
        'outside_scripts' => $u['outside_scripts'],
        'lib_files' => $u['lib_files'],
        'storage_refs' => $u['storage_refs'],
        'registrations' => $u['registrations'],
        'hooks' => $u['hooks'],
        'npcs' => $u['npcs'],
        'npcs_with_quest_keywords' => count(array_filter($u['npcs'], fn($n) => $n['dialogue'] !== 'storage only')),
        'npcs_unplaced' => $unplaced,
        'bosses' => $u['bosses'],
        'bosses_missing' => $missingBosses,
        'dead_hooks' => $u['dead_hooks'],
        'registered_positions_off_main_map' => $u['positions_off_map'],
        'lua_positions_on_no_tile' => $u['lua_pos_missing'],
        'unhandled_map_ids_nearby' => $near,
        'harness_load_errors' => $u['load_errors'],
        'tibiaot_markers_in_scripts' => $u['tibiaot_markers'],
        'known_issues' => $a[2] ?? null,
        'our_fixes_and_tests' => $a[3] ?? null,
    ];
    if ($u['folders'] || $u['quest_log']) $main[] = $rec; else $small[] = $rec;
}
usort($main, fn($a, $b) => strcasecmp(preg_replace('/^(The|A|An) /', '', $a['name']), preg_replace('/^(The|A|An) /', '', $b['name'])));
usort($small, fn($a, $b) => strcasecmp($a['label'], $b['label']));

// guess counts
$gc = [];
foreach ($main as $m) $gc[$m['guess'] ?? 'unannotated'] = ($gc[$m['guess'] ?? 'unannotated'] ?? 0) + 1;

$summary = [
    'quest_log_entries' => count($qlog), 'quest_log_missions' => array_sum(array_map(fn($q) => count($q['missions'] ?? []), $qlog)),
    'quest_script_folders' => array_sum(array_map(fn($m) => count($m['folders']), $main)),
    'main_units' => count($main), 'small_storage_only_units' => count($small),
    'units_with_folder_but_no_quest_log' => count(array_filter($main, fn($m) => $m['folders'] && !$m['quest_log'])),
    'guess_counts' => $gc,
    'map' => $mapcheck['stats'],
    'zero_destination_teleports' => $extra['zero_teleports'],
    'npc_files_unplaced' => count($extra['npc_unplaced']),
];
$json = [
    'generated' => '2026-10-04', 'scope' => 'LunarisOT datapack (server/data-otservbr-global + server/data), working tree incl. uncommitted Ravenous Madness work',
    'legend' => [
        'guess' => ['complete*' => 'no static red flag and no open documented issue; NOT playtested', 'partial' => 'parts missing or open non-blocking issues', 'broken' => 'an open progression blocker is documented or strongly evidenced', 'stub' => 'only fragments (e.g. boss levers) of a larger real quest', 'ours' => 'built/rebuilt by LunarisOT and tested', 'in-progress' => 'being built by a parallel chat now', 'legacy' => 'removed from real Tibia'],
        'S' => 'this run\'s static checks', 'AR' => 'deploy/AUDIT-REPORT.md finding', 'LP' => 'deploy/LAUNCH-PLAN.md', 'P' => 'deploy/PATCHES.md',
    ],
    'summary' => $summary,
    'quests' => $main,
    'small_storage_only_quests' => $small,
    'map_unhandled_not_near_quest' => $extra['unhandled_not_near_quest'],
    'zero_destination_teleports_unhandled_by_item' => $extra['zero_unhandled_by_item'],
    'npc_files_unplaced' => $extra['npc_unplaced'],
    'dead_registrations' => ['aid' => $mapcheck['dead_aid'], 'uid' => $mapcheck['dead_uid']],
    'upstream_quest_changes' => $upstream,
];
file_put_contents("$R/H2-coverage.json", json_encode($json, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE));

// markdown table
function cell($s) { return str_replace(["|", "\n"], ['/', ' '], (string)$s); }
$md = "| Quest | Guess | Quest Log | Scripts (folder+outside) / hooks | NPCs (quest kw / unplaced) | Bosses | Map/static flags | Known issues (sources) | Our fixes / tests |\n|---|---|---|---|---|---|---|---|---|\n";
foreach ($main as $m) {
    $ql = $m['quest_log'] ? implode('; ', array_map(fn($q) => $q['name'] . ' (' . $q['missions'] . ')', $m['quest_log'])) : '**none**';
    $hooks = sprintf('%d+%d / %d reg (aid %d, uid %d, pos %d)', $m['script_files_in_folder'], $m['script_files_outside'], $m['registrations'], $m['hooks']['aid'], $m['hooks']['uid'], $m['hooks']['pos']);
    $npc = count($m['npcs']) ? sprintf('%d (%d / %s)', count($m['npcs']), $m['npcs_with_quest_keywords'], $m['npcs_unplaced'] ? implode(',', $m['npcs_unplaced']) : '0') : '0';
    $bosses = count($m['bosses']) ? (count($m['bosses']) . ($m['bosses_missing'] ? ' **missing: ' . implode(', ', $m['bosses_missing']) . '**' : ' ok')) : '-';
    $flags = [];
    if ($m['dead_hooks']) $flags[] = count($m['dead_hooks']) . ' dead hook(s)';
    if ($m['unhandled_map_ids_nearby']) $flags[] = count($m['unhandled_map_ids_nearby']) . ' unhandled map id(s) nearby';
    if ($m['lua_positions_on_no_tile']) $flags[] = count($m['lua_positions_on_no_tile']) . ' Lua pos on no tile';
    $md .= '| ' . cell($m['name']) . ' | ' . cell($m['guess']) . ' | ' . cell($ql) . ' | ' . cell($hooks) . ' | ' . cell($npc) . ' | ' . cell($bosses) . ' | ' . cell(implode('; ', $flags) ?: '-') . ' | ' . cell($m['known_issues']) . ' | ' . cell($m['our_fixes_and_tests']) . " |\n";
}
file_put_contents("$W/table.md", $md);
$smd = "| Storage namespace | Refs | Where used |\n|---|---|---|\n";
foreach ($small as $s) {
    $where = [];
    if ($s['script_files_outside']) $where[] = $s['script_files_outside'] . ' script(s)';
    if ($s['npcs']) $where[] = count($s['npcs']) . ' NPC(s): ' . implode(', ', array_map(fn($n) => $n['name'], array_slice($s['npcs'], 0, 4)));
    if ($s['lib_files']) $where[] = 'lib/startup: ' . implode(', ', array_map('basename', $s['lib_files']));
    $smd .= '| ' . cell(str_replace('Storage.Quest.', '', $s['label'])) . ' | ' . $s['storage_refs'] . ' | ' . cell(implode('; ', $where) ?: 'defined only') . " |\n";
}
file_put_contents("$W/table-small.md", $smd);
echo json_encode($summary, JSON_PRETTY_PRINT) . "\n";
