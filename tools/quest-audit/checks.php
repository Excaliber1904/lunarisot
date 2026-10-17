<?php
// The quest audit's checks (LunarisOT, Q0 quest foundation chat, 2026-10-05). Included by quest-audit.php once the
// map dumps (<out>/map, from tools/mapaudit) and the Lua dumps (<out>/lua, from harness.lua) exist. Runs every check,
// writes <out>/problems.tsv and <out>/report.md and compares the problems with baseline.tsv. README.md lists the
// checks and how to keep the baseline.

// ---------------------------------------------------------------- small helpers

function qaTsv(string $file): array {
    $rows = [];
    $h = null;
    if (!is_file($file)) return $rows;
    foreach (file($file, FILE_IGNORE_NEW_LINES) as $l) {
        if ($l === '') continue;
        $c = explode("\t", $l);
        if ($h === null) { $h = $c; continue; }
        $rows[] = array_combine($h, array_pad(array_slice($c, 0, count($h)), count($h), ''));
    }
    return $rows;
}

function qaPos(string $s): ?array {
    if (!preg_match('/^P?(\d+),(\d+),(\d+)$/', trim($s), $m)) return null;
    return [(int)$m[1], (int)$m[2], (int)$m[3]];
}

function qaPosStr(array $p): string { return "$p[0],$p[1],$p[2]"; }

// Lua without comments (strings kept; newlines kept so offsets give line numbers)
function qaStripLua(string $src): string {
    $src = preg_replace_callback('/--\[(=*)\[.*?\]\1\]/s', fn($m) => str_repeat("\n", substr_count($m[0], "\n")), $src);
    return preg_replace('/--[^\n]*/', '', $src);
}

function qaLine(string $text, int $offset): int { return substr_count($text, "\n", 0, $offset) + 1; }

function qaShort(string $s, int $n = 160): string {
    $s = preg_replace('/\s+/', ' ', trim($s));
    return mb_strlen($s) > $n ? mb_substr($s, 0, $n - 3) . '...' : $s;
}

// ---------------------------------------------------------------- data

function qaLoad(string $ROOT, string $SERVER, string $OUT): array {
    $D = ['root' => $ROOT, 'server' => $SERVER, 'out' => $OUT];

    // the maps (tools/mapaudit)
    $D['ids'] = qaTsv("$OUT/map/all-map-ids.tsv");
    $D['teleports'] = qaTsv("$OUT/map/teleports.tsv");
    $D['custom'] = qaTsv("$OUT/map/custom-maps.tsv");
    $D['app'] = [];
    $D['appMultiuse'] = false; // whether the dump has the multiuse column (older dumps reused with --reuse do not)
    foreach (qaTsv("$OUT/map/appearances.tsv") as $r) {
        $D['app'][(int)$r['id']] = ['top' => (int)$r['top'], 'container' => $r['container'] === 'true', 'market' => (int)$r['market'], 'unpass' => ($r['unpass'] ?? '') === 'true', 'multiuse' => ($r['multiuse'] ?? '') === 'true'];
        if (isset($r['multiuse'])) $D['appMultiuse'] = true;
    }
    // the squares scripts register Actions on, as the server has them: status and items, bottom first (null: no
    // squares.tsv, older dumps reused with --reuse)
    $D['squares'] = null;
    if (is_file("$OUT/map/squares.tsv")) {
        $D['squares'] = [];
        foreach (qaTsv("$OUT/map/squares.tsv") as $r) {
            $D['squares'][$r['pos']] = ['status' => $r['status'], 'items' => array_map('intval', array_filter(explode(',', $r['items']), 'strlen'))];
        }
    }

    // the Lua side (harness.lua)
    $D['regs'] = qaTsv("$OUT/lua/registrations.tsv");
    // StartupTeleports (P0-G): squares whose teleport destination a quest's startup script sets; StartupItems (P0-F): items
    // a quest's startup script puts on the map. No ids, so both are kept apart from the id tables: the first only marks
    // those teleports as handled (qaCheckTeleports), the second squares its items block (qaCheckPositionActions)
    $D['startup'] = $D['startupTeleports'] = $D['startupItems'] = [];
    foreach (qaTsv("$OUT/lua/startup-tables.tsv") as $r) {
        if ($r['table'] === 'StartupTeleports') $D['startupTeleports'][] = $r;
        elseif ($r['table'] === 'StartupItems') $D['startupItems'][] = $r;
        else $D['startup'][] = $r;
    }
    $D['storages'] = [];
    $D['storageByNum'] = [];
    foreach (qaTsv("$OUT/lua/storages.tsv") as $r) {
        $D['storages'][$r['path']] = (int)$r['value'];
        $D['storageByNum'][(int)$r['value']][] = $r['path'];
    }
    $D['questlog'] = json_decode(file_get_contents("$OUT/lua/questlog.json"), true) ?: [];
    $D['monsters'] = qaTsv("$OUT/lua/monsters.tsv");
    $D['npcs'] = qaTsv("$OUT/lua/npcs.tsv");
    // NPC farewells and walk-away lines set as tables (null: no npc-table-ends.tsv, older dumps reused with --reuse)
    $D['tableEnds'] = is_file("$OUT/lua/npc-table-ends.tsv") ? qaTsv("$OUT/lua/npc-table-ends.tsv") : null;
    $D['createdAtLoad'] = qaTsv("$OUT/lua/created-at-load.tsv");
    $D['status'] = qaTsv("$OUT/lua/harness-status.tsv");
    $loaded = array_map(fn($r) => $r['file'], qaTsv("$OUT/lua/loaded-files.tsv"));
    $D['loaded'] = array_values(array_unique(array_filter($loaded, fn($p) => str_ends_with($p, '.lua') && is_file("$SERVER/$p"))));

    // Lua sources of every loaded file (comments stripped)
    $D['src'] = [];
    foreach ($D['loaded'] as $p) $D['src'][$p] = qaStripLua(file_get_contents("$SERVER/$p"));

    // items.xml: names, the "type" attribute and floor changes (stairs, holes: whoever steps there is moved on)
    $D['itemName'] = [];
    $D['itemType'] = [];
    $D['itemFloorChange'] = [];
    $xml = file_get_contents("$SERVER/data/items/items.xml");
    if (preg_match_all('/<item\s+([^>]*?)(\/>|>(.*?)<\/item>)/s', $xml, $mm, PREG_SET_ORDER)) {
        foreach ($mm as $m) {
            $attrs = $m[1];
            $ids = [];
            if (preg_match('/\bid="(\d+)"/', $attrs, $a)) $ids = [(int)$a[1]];
            elseif (preg_match('/\bfromid="(\d+)"/', $attrs, $a) && preg_match('/\btoid="(\d+)"/', $attrs, $b) && (int)$b[1] >= (int)$a[1]) $ids = range((int)$a[1], (int)$b[1]);
            $name = preg_match('/\bname="([^"]*)"/', $attrs, $n) ? html_entity_decode($n[1], ENT_QUOTES) : '';
            $type = (isset($m[3]) && preg_match('/<attribute\s+key="type"\s+value="([^"]*)"/i', $m[3], $t)) ? strtolower($t[1]) : null;
            $floorChange = isset($m[3]) && preg_match('/<attribute\s+key="floorchange"/i', $m[3]);
            foreach ($ids as $id) {
                $D['itemName'][$id] = $name;
                if ($type !== null) $D['itemType'][$id] = $type;
                if ($floorChange) $D['itemFloorChange'][$id] = true;
            }
        }
    }

    // spawn files: the main map's, active custom maps' (named in their header), the rest (runtime maps, disabled)
    $world = "$SERVER/data-otservbr-global/world";
    $live = ["$world/otservbr-monster.xml" => 'monster', "$world/otservbr-npc.xml" => 'npc'];
    foreach ($D['custom'] as $c) {
        if ($c['state'] !== 'active') continue;
        if ($c['monster_file'] !== '') $live["$world/custom/" . $c['monster_file']] = 'monster';
        if ($c['npc_file'] !== '') $live["$world/custom/" . $c['npc_file']] = 'npc';
    }
    $D['spawns'] = []; // [kind, name, file, pos, live]
    $it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($world, FilesystemIterator::SKIP_DOTS));
    foreach ($it as $f) {
        $path = str_replace('\\', '/', $f->getPathname());
        if (!preg_match('/-(monster|npc)\.xml$/', $path, $km)) continue;
        $isLive = isset($live[$path]);
        $cx = $cy = $cz = 0;
        foreach (preg_split('/\R/', file_get_contents($path)) as $line) {
            if (preg_match('/centerx="(-?\d+)"\s+centery="(-?\d+)"\s+centerz="(-?\d+)"/', $line, $c)) { [$cx, $cy, $cz] = [(int)$c[1], (int)$c[2], (int)$c[3]]; continue; }
            if (preg_match('/<(monster|npc)\s+name="([^"]+)"[^>]*\bx="(-?\d+)"[^>]*\by="(-?\d+)"/', $line, $s)) {
                $D['spawns'][] = [$km[1], html_entity_decode($s[2], ENT_QUOTES), substr($path, strlen($SERVER) + 1), qaPosStr([$cx + (int)$s[3], $cy + (int)$s[4], $cz]), $isLive];
            }
        }
    }

    // the register (live) and the research's join tables (which folder belongs to which register row)
    $D['register'] = qaRegister("$ROOT/deploy/quests/QUEST-REGISTER.md");
    $D['h3'] = [];
    $h3 = json_decode(@file_get_contents("$ROOT/deploy/content-research/H3-register.json"), true);
    foreach ($h3['quests'] ?? [] as $q) $D['h3'][$q['title']] = $q;
    $D['folderRows'] = [];
    $h2 = json_decode(@file_get_contents("$ROOT/deploy/content-research/H2-coverage.json"), true);
    $labelFolders = [];
    foreach (array_merge($h2['quests'] ?? [], $h2['small_storage_only_quests'] ?? []) as $u) $labelFolders[$u['label']] = $u['folders'] ?? [];
    $D['labelRows'] = [];
    foreach ($D['h3'] as $title => $q) {
        foreach ((array)($q['our_units_matched_h2'] ?? []) as $label) {
            foreach ($labelFolders[$label] ?? [] as $folder) $D['folderRows'][$folder][$title] = $q['batch'] ?? '';
            // the research's unit labels: quest folders, Quest Log names, storage namespaces (Storage.Quest.U8_5.X)
            foreach ([$label, preg_replace('/^.*\./', '', $label)] as $l) $D['labelRows'][qaKey($l)][$title] = $q['batch'] ?? '';
        }
    }
    unset($D['labelRows']['']);
    // the quest folders' Lua positions, to attribute a map object to the nearest quest
    $D['questPos'] = [];
    foreach ($D['src'] as $p => $src) {
        $folder = qaQuestFolder($p);
        if ($folder === null) continue;
        if (preg_match_all('/(?:Position\s*\(\s*(\d{4,5})\s*,\s*(\d{4,5})\s*,\s*(\d{1,2})\s*\)|\bx\s*=\s*(\d{4,5})\s*,\s*y\s*=\s*(\d{4,5})\s*,\s*z\s*=\s*(\d{1,2}))/', $src, $pm, PREG_SET_ORDER)) {
            foreach ($pm as $e) {
                $z = (int)($e[3] !== '' ? $e[3] : $e[6]);
                $D['questPos'][$z][] = [(int)($e[1] !== '' ? $e[1] : $e[4]), (int)($e[2] !== '' ? $e[2] : $e[5]), $folder];
            }
        }
    }
    return $D;
}

// the register's quest rows: title => [status, ourLog, batch]
function qaRegister(string $file): array {
    $rows = [];
    $inQuestTable = false;
    foreach (file($file, FILE_IGNORE_NEW_LINES) as $l) {
        if (str_starts_with($l, '| Quest | Type |')) { $inQuestTable = true; continue; }
        if (!str_starts_with($l, '|')) { $inQuestTable = false; continue; }
        if (!$inQuestTable || str_starts_with($l, '|---')) continue;
        $c = array_map('trim', explode('|', trim($l, '|')));
        if (count($c) < 10) continue;
        $title = trim(preg_replace('/\s*\(top-40 #\d+\)\s*$/', '', $c[0]));
        $rows[$title] = ['status' => $c[4], 'ourLog' => $c[5], 'batch' => $c[8]];
    }
    return $rows;
}

// the quest "folder" a file belongs to: scripts/quests/<x>/, lib/quests/<x>.lua, monster/quests/<x>/
function qaQuestFolder(string $p): ?string {
    if (preg_match('#^data-otservbr-global/scripts/quests/([^/]+)/#', $p, $m)) return $m[1];
    if (preg_match('#^data-otservbr-global/lib/quests/([^/.]+)#', $p, $m)) return $m[1];
    if (preg_match('#^data-otservbr-global/monster/quests/([^/]+)/#', $p, $m)) return $m[1];
    return null;
}

// ---------------------------------------------------------------- pointers

const QA_FINDING = [
    'ql' => 'LAUNCH-PLAN Quests finding (3)', // Quest Log gaps and "nil" states -> P0-E and the batches
    'ids' => 'LAUNCH-PLAN Quests finding (4)', // dead ids, unhandled map objects
    'creature' => 'LAUNCH-PLAN Quests finding (2)', // creature types used by quests that don't exist -> P0-E
    'npc' => 'LAUNCH-PLAN Quests finding (11)', // NPCs without a spawn -> M1 and the batches
    'q0' => 'LAUNCH-PLAN Quests finding (18)', // the quest audit's other checks (Q0)
    'sign' => 'LAUNCH-PLAN "Findings (onHealthChange chat)" (1)', // damage read as positive in onHealthChange (L32)
    'posaction' => 'LAUNCH-PLAN Quests finding (113)', // Actions by square on squares players can stand on (L63)
    'usetarget' => 'LAUNCH-PLAN Quests finding (117)', // use handlers that wait for a target their items never get (L66)
    // the owner's playtest of 2026-10-14 (playtest chat A, part A6): highlights, hand-ins, Quest Log messages (L80)
    'marks' => 'LAUNCH-PLAN "Findings (A: NPC talk, Quest Log, Curse Spreads)"',
    'handin' => 'LAUNCH-PLAN "Findings (A: NPC talk, Quest Log, Curse Spreads)"',
    'qlmsg' => 'LAUNCH-PLAN "Findings (A: NPC talk, Quest Log, Curse Spreads)"',
    'talk' => 'LAUNCH-PLAN "Findings (A: NPC talk, Quest Log, Curse Spreads)" (1)', // A5's reviews: own code without a talk check
    'alias' => 'LAUNCH-PLAN "Findings (A: NPC talk, Quest Log, Curse Spreads)" (4)', // aliases made before their answers
    'login' => 'LAUNCH-PLAN "Findings (P0-G2 Upper Roshamuul ...)" (121), "Findings (the quality backlog chat, 2026-10-15)" (7)', // a login or logout event that calls its library straight (L70)
    'joined' => 'deploy/playtest-fixes/G-NPC-TALK-AT-ONCE.md G2 (D113)', // an NPC line that joins CipSoft's messages
];

function qaRowsPointer(array $rows): string {
    $parts = [];
    foreach (array_slice($rows, 0, 3, true) as $title => $batch) $parts[] = $title . ($batch !== '' ? " ($batch)" : '');
    return 'register: ' . implode('; ', $parts) . (count($rows) > 3 ? '; ...' : '');
}

function qaFolderPointer(array $D, ?string $folder): ?string {
    if ($folder === null || empty($D['folderRows'][$folder])) return null;
    return qaRowsPointer($D['folderRows'][$folder]);
}

// a name in a comparable form: CamelCase split, lower case, without "the", "quest", "a", "an" and punctuation
function qaKey(string $s): string {
    $s = preg_replace('/([a-z0-9])([A-Z])/', '$1 $2', $s);
    $words = preg_split('/[^a-z0-9]+/', strtolower($s), -1, PREG_SPLIT_NO_EMPTY);
    return implode('', array_diff($words, ['the', 'quest', 'a', 'an']));
}

// the register rows of the first candidate name that matches a research unit label
const QA_GENERIC = ['others', 'other', 'actions', 'action', 'movements', 'creaturescripts', 'globalevents', 'talkactions', 'scripts',
    'lib', 'libs', 'npc', 'monster', 'monsters', 'spells', 'system', 'systems', 'items', 'quests', 'tools', 'world', 'data', 'events',
    'eventcallbacks', 'raids', 'bosses', 'misc', 'custom', 'core', 'functions', 'tables', 'startup', 'thais', 'storage', 'globalstorage'];

function qaLabelPointer(array $D, array $names): ?string {
    foreach ($names as $n) {
        if ($n === null || $n === '') continue;
        $k = qaKey($n);
        if (strlen($k) >= 4 && !in_array($k, QA_GENERIC, true) && !empty($D['labelRows'][$k])) return qaRowsPointer($D['labelRows'][$k]);
    }
    return null;
}

// a script file: its quest folder, else any folder in its path or its own name that names a quest unit
function qaFilePointer(array $D, ?string $file): ?string {
    if ($file === null) return null;
    $file = preg_replace('/[: ].*$/', '', $file);
    if ($p = qaFolderPointer($D, qaQuestFolder($file))) return $p;
    $parts = explode('/', preg_replace('/\.lua$/', '', $file));
    return qaLabelPointer($D, array_reverse(array_slice($parts, 2)));
}

// a storage path: the namespace below Storage.Quest.Uxx_x (Storage.Quest.U8_5.KillingInTheNameOf.X -> its rows)
function qaStoragePointer(array $D, string $path): ?string {
    $parts = explode('.', $path);
    $cands = [];
    for ($i = count($parts); $i >= 2; $i--) $cands[] = implode('.', array_slice($parts, 0, $i));
    foreach (array_slice($parts, 1) as $seg) if (!preg_match('/^U\d+_\d+$|^Quest$/', $seg)) $cands[] = $seg;
    return qaLabelPointer($D, $cands);
}

function qaNearestFolder(array $D, ?string $pos): ?string {
    $p = $pos ? qaPos($pos) : null;
    if (!$p) return null;
    $best = null;
    $bd = 26;
    foreach ($D['questPos'][$p[2]] ?? [] as $q) {
        $d = max(abs($q[0] - $p[0]), abs($q[1] - $p[1]));
        if ($d < $bd) { $bd = $d; $best = $q[2]; }
    }
    return $best;
}

// the register rows whose "Our log" column names this Quest Log quest
function qaQuestLogPointer(array $D, string $questName): ?string {
    $titles = [];
    foreach ($D['register'] as $title => $r) {
        if (preg_match_all('/(?:yes: |; )([^;(]+?) \(\d+ missions?\)/', $r['ourLog'], $mm)) {
            foreach ($mm[1] as $n) if (strcasecmp(trim($n), $questName) === 0) $titles[] = $title . ($r['batch'] !== '' ? " ({$r['batch']})" : '');
        }
    }
    if (!$titles) return null;
    return 'register: ' . implode('; ', array_slice(array_unique($titles), 0, 3)) . (count(array_unique($titles)) > 3 ? '; ...' : '');
}

// ---------------------------------------------------------------- the checks

function qaAdd(array &$P, string $check, string $key, string $detail, string $pointer): void {
    $P[$check . "\t" . $key] = ['check' => $check, 'key' => $key, 'detail' => $detail, 'pointer' => $pointer];
}

// storage writes and reads, from the Lua text: [path => [reads, writes, others]], literal values written per path
function qaStorageUse(array &$D): void {
    $use = [];
    $values = [];
    $numValues = [];
    $catalog = 'data-otservbr-global/lib/core/quests/catalog/';
    foreach ($D['src'] as $p => $src) {
        if (str_ends_with($p, 'lib/core/storages.lua') || str_ends_with($p, 'libs/core/global_storage.lua')) continue;
        $inCatalog = str_starts_with($p, $catalog);
        if (!preg_match_all('/(?<![\w.])((?:Global)?Storage(?:\.[A-Za-z_]\w*)+)(\s*\[)?/', $src, $mm, PREG_SET_ORDER | PREG_OFFSET_CAPTURE)) continue;
        foreach ($mm as $m) {
            $path = $m[1][0];
            $off = $m[1][1];
            $before = substr($src, max(0, $off - 40), min(40, $off));
            $after = substr($src, $off + strlen($path), 30);
            if (!empty($m[2][0])) { $use[$path][2] = ($use[$path][2] ?? 0) + 1; continue; } // indexed: Storage.X[i]
            if ($inCatalog) { $use[$path][0] = ($use[$path][0] ?? 0) + 1; continue; } // the Quest Log reads it
            if (preg_match('/setStorageValue\(\s*$/', $before)) {
                $use[$path][1] = ($use[$path][1] ?? 0) + 1;
                if (preg_match('/^\s*,\s*(-?\d+)\s*\)/', $after, $v)) $values[$path][(int)$v[1]] = true;
            } elseif (preg_match('/getStorageValue\(\s*$/', $before) && preg_match('/^\s*\)/', $after)) {
                $use[$path][0] = ($use[$path][0] ?? 0) + 1;
            } else {
                $use[$path][2] = ($use[$path][2] ?? 0) + 1; // aliased, passed on, in a table: can't tell
            }
        }
        // literal numbers written: setStorageValue(12345, 2)
        if (preg_match_all('/setStorageValue\(\s*(\d{3,})\s*,\s*(-?\d+)\s*\)/', $src, $nm, PREG_SET_ORDER)) {
            foreach ($nm as $n) $numValues[(int)$n[1]][(int)$n[2]] = true;
        }
        if (preg_match_all('/(?:get|set)StorageValue\(\s*(\d{3,})\s*[,)]/', $src, $nm)) {
            foreach ($nm[1] as $n) $D['storageNumUsed'][(int)$n] = true;
        }
        // any number outside the Quest Log: kill-task tables and the like keep storage keys as plain numbers
        if (!$inCatalog && preg_match_all('/(?<![\w.])(\d{4,9})(?![\w.])/', $src, $nm)) {
            foreach ($nm[1] as $n) $D['numMentioned'][(int)$n] = true;
        }
        // computed keys: setStorageValue(KILLSSTORAGE_BASE + id, ...), setStorageValue(Storage.X.Base + i, ...)
        if (preg_match_all('/^\s*(?:local\s+)?([A-Z][A-Z0-9_]+)\s*=\s*(\d{3,})\s*$/m', $src, $cm, PREG_SET_ORDER)) {
            foreach ($cm as $c) $D['luaConst'][$c[1]] = (int)$c[2];
        }
        if (preg_match_all('/(?:set|get)StorageValue\(\s*([A-Za-z_][\w.]*)\s*\+/', $src, $bm)) {
            foreach ($bm[1] as $b) $D['storageBases'][$b] = true;
        }
    }
    $D['storageUse'] = $use;
    $D['storageValues'] = $values;
    $D['storageNumValues'] = $numValues;
    // a base + offset key may be any of the next 2,000 numbers
    $D['computedRanges'] = [];
    foreach (array_keys($D['storageBases'] ?? []) as $b) {
        $v = $D['luaConst'][$b] ?? $D['storages'][$b] ?? null;
        if ($v !== null) $D['computedRanges'][] = [$v, $v + 2000];
    }
}

function qaStorageComputed(array $D, int $num): bool {
    foreach ($D['computedRanges'] as [$a, $b]) if ($num >= $a && $num <= $b) return true;
    return false;
}

// is this storage path (or a table above it) used somewhere we can't follow (aliased, indexed, passed on)?
function qaStorageAliased(array $D, string $path): bool {
    $parts = explode('.', $path);
    for ($i = count($parts) - 1; $i >= 2; $i--) {
        $prefix = implode('.', array_slice($parts, 0, $i));
        if (!empty($D['storageUse'][$prefix][2]) || !empty($D['storageUse'][$prefix][1]) || !empty($D['storageUse'][$prefix][0])) return true;
    }
    return false;
}

function qaCheckQuestLog(array $D, array &$P): void {
    $placeholder = '/^\s*$|^\s*(\.\.\.|-|\?|x+|asd\w*|test\w*|todo\w*|tbd|fixme\w*|placeholder\w*)\s*$|\b(asd|todo|fixme|placeholder|lorem ipsum|internal message)\b/i';
    $entity = '/&(quot|amp|lt|gt|apos|#\d+);/'; // XML entities left from OTServBR's old quests.xml: the client shows them as typed (P0-E)
    foreach ($D['questlog'] as $q) {
        $qn = $q['name'] ?? ('#' . ($q['index'] ?? '?'));
        $ptr = qaQuestLogPointer($D, $qn) ?? qaLabelPointer($D, [$qn]) ?? qaStoragePointer($D, explode(' | ', (string)($q['startStoragePath'] ?? ''))[0]) ?? QA_FINDING['ql'];
        if (!empty($q['error'])) { qaAdd($P, 'ql-error', $qn, $q['error'], $ptr); continue; }
        if (!empty($q['startStorageNil'])) qaAdd($P, 'ql-nil-storage', "$qn | start", 'the quest\'s startStorageId is nil (storage key 0)', $ptr);
        elseif (($q['startStorageType'] ?? 'number') !== 'number') qaAdd($P, 'ql-nil-storage', "$qn | start", "the quest's startStorageId is a {$q['startStorageType']}, not a storage key (a namespace instead of its key?)", $ptr);
        $written = function (?string $path, $num) use ($D): bool {
            foreach ($path === null ? [] : explode(' | ', $path) as $p1) {
                $u = $D['storageUse'][$p1] ?? [0, 0, 0];
                if (!empty($u[1]) || !empty($u[2]) || qaStorageAliased($D, $p1)) return true;
            }
            return $num !== null && (isset($D['storageNumUsed'][(int)$num]) || isset($D['numMentioned'][(int)$num]) || qaStorageComputed($D, (int)$num));
        };
        if (empty($q['startStorageNil']) && !$written($q['startStoragePath'] ?? null, $q['startStorageId'] ?? null)) {
            qaAdd($P, 'ql-never-written', "$qn | start", 'start storage ' . ($q['startStoragePath'] ?? $q['startStorageId'] ?? '?') . ': no script writes it (the quest never shows)', $ptr);
        }
        foreach ($q['missions'] ?? [] as $m) {
            $mn = $m['name'] ?? ('#' . $m['index']);
            $k = "$qn | $mn";
            if (preg_match($entity, $mn)) qaAdd($P, 'ql-entity', "$k | name", 'mission name "' . qaShort($mn, 60) . '": the client shows the entity as typed', $ptr);
            if (!empty($m['storageNil'])) { qaAdd($P, 'ql-nil-storage', $k, 'the mission\'s storageId is nil (storage key 0)', $ptr); continue; }
            if (($m['storageType'] ?? 'number') !== 'number') { qaAdd($P, 'ql-nil-storage', $k, "the mission's storageId is a {$m['storageType']}, not a storage key (a namespace instead of its key?): the mission never shows", $ptr); continue; }
            if (!empty($m['ignoreEndValueCamel']) && empty($m['ignoreendvalue'])) {
                qaAdd($P, 'ql-camel-ignore', $k, 'ignoreEndValue (camelCase) is set but quests.lua reads ignoreendvalue: the mission hides above endValue', $ptr);
            }
            if (!$written($m['storagePath'] ?? null, $m['storageId'] ?? null)) {
                qaAdd($P, 'ql-never-written', $k, 'storage ' . ($m['storagePath'] ?? $m['storageId'] ?? '?') . ': no script writes it (the mission never shows)', $ptr);
            }
            $desc = $m['descriptionType'] ?? null;
            if ($desc === 'string' && preg_match($placeholder, $m['description'] ?? '')) {
                qaAdd($P, 'ql-placeholder', "$k | description", 'description "' . qaShort($m['description'] ?? '', 60) . '"', $ptr);
            }
            if ($desc === 'string' && preg_match($entity, $m['description'] ?? '')) {
                qaAdd($P, 'ql-entity', "$k | description", 'description "' . qaShort($m['description'] ?? '', 60) . '": the client shows the entity as typed', $ptr);
            }
            $states = [];
            foreach ($m['states'] ?? [] as $s) {
                if (isset($s['text'])) {
                    $states[(string)$s['value']] = $s['text'];
                    if ($desc === null && preg_match($placeholder, $s['text'])) qaAdd($P, 'ql-placeholder', "$k | " . $s['value'], 'state ' . $s['value'] . ' "' . qaShort($s['text'], 60) . '"', $ptr);
                    if ($desc === null && preg_match($entity, $s['text'])) qaAdd($P, 'ql-entity', "$k | " . $s['value'], 'state ' . $s['value'] . ' "' . qaShort($s['text'], 60) . '": the client shows the entity as typed', $ptr);
                } else {
                    $states[(string)$s['value']] = '(' . ($s['kind'] ?? '?') . ')';
                }
            }
            if ($desc !== null) continue; // a description (text or function) covers every value
            if (!$states) { qaAdd($P, 'ql-no-text', $k, 'neither a description nor states: the client shows "nil"', $ptr); continue; }
            $sv = $m['startValue'] ?? null;
            $ev = $m['endValue'] ?? null;
            if (!is_int($sv) && !is_float($sv) || !is_int($ev) && !is_float($ev) || $ev - $sv > 2000) continue;
            $setValues = [];
            foreach (explode(' | ', $m['storagePath'] ?? '') as $p1) foreach (array_keys($D['storageValues'][$p1] ?? []) as $v) $setValues[$v] = true;
            foreach (array_keys($D['storageNumValues'][(int)($m['storageId'] ?? 0)] ?? []) as $v) $setValues[$v] = true;
            $missing = [];
            for ($v = (int)$sv; $v <= (int)$ev; $v++) {
                if (!isset($states[(string)$v])) $missing[] = $v;
            }
            if (!$missing) continue;
            $reach = array_values(array_filter($missing, fn($v) => isset($setValues[$v])));
            foreach ($reach as $v) qaAdd($P, 'ql-nil-state', "$k | $v", "value $v is set by a script but has no state text: the client shows \"nil\"", $ptr);
            $gaps = array_values(array_diff($missing, $reach));
            if ($gaps) qaAdd($P, 'ql-state-gap', $k, count($gaps) . ' value(s) between startValue ' . $sv . ' and endValue ' . $ev . ' without a state (' . implode(',', array_slice($gaps, 0, 12)) . (count($gaps) > 12 ? ',...' : '') . '): "nil" if a script sets one', $ptr);
        }
    }
}

function qaQuestNameKey(string $s): string {
    $s = strtolower(preg_replace('/\s*\(top-40 #\d+\)/', '', $s));
    $s = preg_replace('/\bquest\b|^the\s+|[^a-z0-9 ]/', '', $s);
    return trim(preg_replace('/\s+/', ' ', $s));
}

function qaCheckCoverage(array $D, array &$P): void {
    $catalog = [];
    $catalogKeys = [];
    foreach ($D['questlog'] as $q) {
        if (empty($q['name'])) continue;
        $catalog[strtolower($q['name'])] = true;
        $catalogKeys[qaQuestNameKey($q['name'])] = $q['name'];
    }
    foreach ($D['register'] as $title => $r) {
        if ($r['status'] === 'OUT-OF-SCOPE') continue;
        $ptr = "register: $title" . ($r['batch'] !== '' ? " ({$r['batch']})" : '');
        $real = $D['h3'][$title]['real_quest_log'] ?? '';
        if (preg_match_all('/(?:yes: |; )([^;(]+?) \(\d+ missions?\)/', $r['ourLog'], $mm)) {
            foreach ($mm[1] as $n) {
                if (!isset($catalog[strtolower(trim($n))])) qaAdd($P, 'ql-register-mismatch', "$title | " . trim($n), 'the register says our Quest Log has "' . trim($n) . '", the catalog does not', $ptr);
            }
        } elseif (preg_match('/^no\b/i', $r['ourLog']) && isset($catalogKeys[qaQuestNameKey($title)])) {
            qaAdd($P, 'ql-register-stale', $title, 'the register row says "no" Quest Log (' . $r['status'] . '), but the catalog has "' . $catalogKeys[qaQuestNameKey($title)] . '": update the row (Status, Our log, Test, Commit)', $ptr);
        } elseif ($real === 'yes' && preg_match('/^no\b/i', $r['ourLog'])) {
            qaAdd($P, 'ql-coverage', $title, "real Tibia has a Quest Log entry for this quest; ours has none ({$r['status']})", $ptr);
        }
    }
}

function qaCheckIds(array $D, array &$P): void {
    $regAid = $regUid = $rangeAid = $rangeUid = $regItem = $regPos = [];
    foreach ($D['regs'] as $r) {
        if (!in_array($r['kind'], ['action', 'moveevent', 'bosslever'], true)) continue;
        $aids = array_filter(explode(',', $r['aids']), 'is_numeric');
        $uids = array_filter(explode(',', $r['uids']), 'is_numeric');
        foreach ($aids as $a) { if (count($aids) > 50) $rangeAid[(int)$a][] = $r['file']; else $regAid[(int)$a][] = $r['file']; }
        foreach ($uids as $u) { if (count($uids) > 50) $rangeUid[(int)$u][] = $r['file']; else $regUid[(int)$u][] = $r['file']; }
        foreach (array_filter(explode(',', $r['ids']), 'is_numeric') as $i) $regItem[(int)$i][$r['kind']][] = $r['file'];
        foreach (array_filter(explode(';', $r['positions'])) as $pp) if ($pos = qaPos($pp)) $regPos[qaPosStr($pos)][] = $r['file'];
    }
    $stAid = $stUid = [];
    foreach ($D['startup'] as $r) {
        if (str_ends_with($r['table'], 'Unique')) $stUid[(int)$r['id']][] = $r['table'];
        else $stAid[(int)$r['id']][] = $r['table'];
    }
    // ids that scripts put on items while the server runs (literal setters, and aid/uid fields in files that set ids)
    $dynAid = $dynUid = [];
    foreach ($D['src'] as $p => $src) {
        if (preg_match_all('/(?:setActionId\s*\(|ITEM_ATTRIBUTE_ACTIONID\s*,)\s*(\d{2,6})\b/', $src, $m)) foreach ($m[1] as $n) $dynAid[(int)$n][] = $p;
        if (preg_match_all('/(?:setUniqueId\s*\(|ITEM_ATTRIBUTE_UNIQUEID\s*,)\s*(\d{2,6})\b/', $src, $m)) foreach ($m[1] as $n) $dynUid[(int)$n][] = $p;
        // a file that sets ids from variables: its id fields (aid = N, COD.AID = 44017, doorActionId = N ...) are the values
        if (preg_match('/setActionId\s*\(\s*[^\d\s)]|ITEM_ATTRIBUTE_ACTIONID\s*,\s*[^\d\s]/', $src)) {
            if (preg_match_all('/\b\w*(?:action_?id|aid)\s*=\s*(\d{2,6})\b/i', $src, $m)) foreach ($m[1] as $n) $dynAid[(int)$n][] = $p;
            // tables of ids: RM.AID = { BONES = 47978 }
            if (preg_match_all('/\b\w*(?:action_?ids?|aids?)\s*=\s*\{([^{}]*)\}/i', $src, $m)) foreach ($m[1] as $list) if (preg_match_all('/=\s*(\d{2,6})\b/', $list, $nm)) foreach ($nm[1] as $n) $dynAid[(int)$n][] = $p;
        }
        if (preg_match('/ITEM_ATTRIBUTE_UNIQUEID\s*,\s*[^\d\s]/', $src) && preg_match_all('/\b\w*(?:unique_?id|uid)\s*=\s*(\d{2,6})\b/i', $src, $m)) foreach ($m[1] as $n) $dynUid[(int)$n][] = $p;
    }
    // ids that scripts read: `target.actionid == 4200` (tools, quest items used on map objects), table.contains lists,
    // ranges, aid = N config fields, tables indexed by the id
    $readAid = $readUid = [];
    $readAidRanges = [];
    $idExpr = ['aid' => '(?:\.actionid|:getActionId\(\)|\.actionId)', 'uid' => '(?:\.uid|:getUniqueId\(\)|\.uniqueid|\.uniqueId)'];
    foreach ($D['src'] as $p => $src) {
        foreach ($idExpr as $kind => $e) {
            $set = [];
            if (preg_match_all('/' . $e . '\s*(?:==|~=|>=|<=|>|<)\s*(\d{2,6})\b/', $src, $m)) foreach ($m[1] as $n) $set[] = (int)$n;
            if (preg_match_all('/\b(\d{2,6})\s*(?:==|~=)\s*[\w.:()\[\]]*' . $e . '/', $src, $m)) foreach ($m[1] as $n) $set[] = (int)$n;
            if (preg_match_all('/table\.contains\(\s*\{([^}]*)\}\s*,\s*[\w.:()\[\]]*' . $e . '/', $src, $m)) foreach ($m[1] as $list) if (preg_match_all('/\b(\d{2,6})\b/', $list, $nm)) foreach ($nm[1] as $n) $set[] = (int)$n;
            if (preg_match('/\[\s*[\w.:()]*' . $e . '\s*\]/', $src) && preg_match_all('/\[\s*(\d{2,6})\s*\]\s*=/', $src, $m)) foreach ($m[1] as $n) $set[] = (int)$n;
            if ($kind === 'aid') {
                // config fields: aid = N, actionId = N, targetAction = N, doorAid = N ...
                if (preg_match_all('/\b\w*(?:action(?:_?id)?|aid)\s*=\s*(\d{2,6})\b/i', $src, $m)) foreach ($m[1] as $n) $set[] = (int)$n;
                if (preg_match_all('/' . $e . '\s*>=?\s*(\d{2,6})\s+and\s+[\w.:()\[\]]*' . $e . '\s*<=?\s*(\d{2,6})/', $src, $m, PREG_SET_ORDER)) foreach ($m as $r) $readAidRanges[] = [(int)$r[1], (int)$r[2]];
            } elseif (preg_match_all('/\b(?:uid|uniqueId|uniqueid|UniqueId|unique_id)\s*=\s*(\d{2,6})\b/', $src, $m)) {
                foreach ($m[1] as $n) $set[] = (int)$n;
            }
            foreach ($set as $n) {
                if ($kind === 'aid') $readAid[$n][] = $p; else $readUid[$n][] = $p;
            }
        }
    }
    $aidRead = function ($n) use ($readAid, $readAidRanges) {
        if (isset($readAid[$n])) return true;
        foreach ($readAidRanges as [$a, $b]) if ($n >= $a && $n <= $b) return true;
        return false;
    };
    $mapAid = $mapUid = [];
    foreach ($D['ids'] as $r) {
        if ((int)$r['aid']) $mapAid[(int)$r['aid']][$r['live']][] = $r;
        if ((int)$r['uid']) $mapUid[(int)$r['uid']][$r['live']][] = $r;
    }
    // 1. registered in a script, on no item of a map the server has
    foreach (['aid' => [$regAid, $mapAid, $stAid, $dynAid], 'uid' => [$regUid, $mapUid, $stUid, $dynUid]] as $kind => [$reg, $map, $st, $dyn]) {
        foreach ($reg as $n => $files) {
            if (isset($map[$n]['live']) || isset($map[$n]['runtime']) || isset($st[$n]) || isset($dyn[$n])) continue;
            $files = array_values(array_unique($files));
            $where = isset($map[$n]['off']) ? ' (only on a custom map the server does not load)' : (isset($map[$n]['replaced']) ? ' (only on main-map squares a custom map replaces)' : '');
            $folder = qaQuestFolder($files[0]);
            qaAdd($P, "dead-$kind", (string)$n, "$kind $n is registered in " . implode(', ', array_slice($files, 0, 3)) . " but no item on a map has it$where", qaFilePointer($D, $files[0]) ?? QA_FINDING['ids']);
        }
    }
    // 2. on a map item, and nothing handles it
    foreach ($D['ids'] as $r) {
        if ($r['live'] === 'off' || $r['live'] === 'replaced') continue;
        $aid = (int)$r['aid'];
        $uid = (int)$r['uid'];
        $item = (int)$r['item'];
        if (($aid && (isset($regAid[$aid]) || isset($rangeAid[$aid]))) || ($uid && (isset($regUid[$uid]) || isset($rangeUid[$uid])))) {
            $inRangeOnly = ($uid && !isset($regUid[$uid]) && isset($rangeUid[$uid]) && !isset($stUid[$uid])) && !($aid && (isset($regAid[$aid]) || isset($rangeAid[$aid])));
            if (!$inRangeOnly) continue;
        } elseif (isset($regPos[$r['pos']]) || isset($regItem[$item])) {
            continue; // a script for this square or this item id (doors, levers: they read the id themselves)
        } elseif (($aid && $aidRead($aid)) || ($uid && isset($readUid[$uid]))) {
            continue; // a script compares the id (a tool or quest item used on it)
        }
        $name = $D['itemName'][$item] ?? '?';
        $key = "aid=$aid uid=$uid item=$item @{$r['pos']}" . ($r['map'] !== 'main' ? " ({$r['map']})" : '');
        $folder = qaNearestFolder($D, $r['pos']);
        $detail = "$name ($item) at {$r['pos']} on " . ($r['map'] === 'main' ? 'the main map' : $r['map']) . " has aid $aid / uid $uid: no script handles it";
        if ($folder === null) {
            // far from any quest script: grouped by id block (the old Rookgaard tutorial's aids 50058-50999 ...)
            $block = $aid ? 'aid ' . intdiv($aid, 100) . 'xx' : 'uid ' . intdiv($uid, 100) . 'xx';
            $loose[$block][] = [$key, $detail, "$name ($item) @{$r['pos']}"];
            continue;
        }
        qaAdd($P, 'unhandled-map-id', $key, $detail, qaFolderPointer($D, $folder) ?? QA_FINDING['ids']);
    }
    foreach ($loose ?? [] as $block => $list) {
        if (count($list) < 3) {
            foreach ($list as [$key, $detail]) qaAdd($P, 'unhandled-map-id', $key, $detail, QA_FINDING['ids']);
            continue;
        }
        $names = array_count_values(array_map(fn($e) => preg_replace('/ @.*$/', '', $e[2]), $list));
        arsort($names);
        $what = implode(', ', array_map(fn($n, $c) => "$c $n", array_keys(array_slice($names, 0, 4, true)), array_slice($names, 0, 4, true)));
        qaAdd($P, 'unhandled-map-id', "$block (" . count($list) . ' items, no quest script nearby)', count($list) . " map items with $block ids nothing handles ($what), e.g. " . implode('; ', array_map(fn($e) => preg_replace('/^.* @/', '', $e[2]), array_slice($list, 0, 4))), QA_FINDING['ids']);
    }
    // 3. startup tables: an id the table puts on the map that no script handles
    $stItem = $stSquares = [];
    foreach ($D['startup'] as $r) {
        $k = (str_ends_with($r['table'], 'Unique') ? 'uid' : 'aid') . (int)$r['id'];
        $stItem[$k][] = (int)$r['itemId'];
        foreach (array_filter(explode(';', $r['positions'])) as $p) $stSquares[$k][] = $p;
    }
    $handledUidAt = []; // squares holding an item whose unique id a script handles (chests: the uid, not the aid, matters)
    foreach ($D['ids'] as $r) {
        $u = (int)$r['uid'];
        if ($u && (isset($regUid[$u]) || isset($rangeUid[$u]))) $handledUidAt[$r['pos']] = true;
    }
    foreach ($D['startup'] as $r) {
        $u = (int)$r['id'];
        if (str_ends_with($r['table'], 'Unique') && (isset($regUid[$u]) || isset($rangeUid[$u]))) {
            foreach (array_filter(explode(';', $r['positions'])) as $p) $handledUidAt[$p] = true;
        }
    }
    foreach (['aid' => [$stAid, $regAid, $rangeAid], 'uid' => [$stUid, $regUid, $rangeUid]] as $kind => [$st, $reg, $range]) {
        foreach ($st as $n => $tables) {
            if (isset($reg[$n]) || isset($range[$n])) continue;
            if ($kind === 'aid' ? $aidRead($n) : isset($readUid[$n])) continue;
            $byItem = false;
            foreach ($stItem[$kind . $n] ?? [] as $it) if ($it && isset($regItem[$it])) $byItem = true;
            if ($byItem) continue; // the item's own script (by item id) reads the id
            $byUid = false;
            foreach ($stSquares[$kind . $n] ?? [] as $sq) if (isset($handledUidAt[$sq])) $byUid = true;
            if ($byUid) continue; // the square's item works by its unique id; this aid is extra
            $tables = array_values(array_unique($tables));
            // key and level doors: the door scripts handle them by item id
            if (count(array_diff($tables, ['KeyDoorAction', 'LevelDoorAction', 'QuestDoorAction', 'QuestDoorUnique', 'ItemUnmovableAction'])) === 0) continue;
            qaAdd($P, 'unhandled-startup-id', "$kind=$n", implode(', ', $tables) . " puts $kind $n on the map but no script registers it", QA_FINDING['ids']);
        }
    }
    $GLOBALS['QA_REG'] = compact('regAid', 'regUid', 'rangeAid', 'rangeUid', 'regItem', 'regPos', 'stAid', 'stUid');
}

// The squares an item a quest's startup script puts there blocks (StartupItems; a ground counts: water put back where
// our map had a bridge, K14).
function qaStartupBlocked(array $D): array {
    $blocked = [];
    foreach ($D['startupItems'] as $r) {
        if (!($D['app'][(int)$r['itemId']]['unpass'] ?? false)) continue;
        foreach (array_filter(explode(';', $r['positions'])) as $p) $blocked[$p] = true;
    }
    return $blocked;
}

function qaCheckTeleports(array $D, array &$P): void {
    extract($GLOBALS['QA_REG']);
    $idsAt = [];
    foreach ($D['ids'] as $r) $idsAt[$r['pos'] . '|' . $r['item']] = $r;
    $stPos = [];
    foreach (array_merge($D['startup'], $D['startupTeleports']) as $r) foreach (array_filter(explode(';', $r['positions'])) as $p) $stPos[$p] = true;
    $startupBlocked = qaStartupBlocked($D);
    foreach ($D['teleports'] as $t) {
        if ($t['live'] === 'off' || $t['live'] === 'replaced') continue;
        // nobody can step in (boats on water ...; a square a quest's startup script blocks)
        if (in_array($t['src_status'] ?? 'ok', ['blocked', 'no-ground'], true) || isset($startupBlocked[$t['src']])) continue;
        $item = (int)$t['item'];
        $type = $D['itemType'][$item] ?? null;
        $name = $D['itemName'][$item] ?? '?';
        $where = $t['map'] === 'main' ? 'the main map' : $t['map'];
        if ($t['dst'] === '0,0,0') {
            if ($type !== 'teleport') continue; // the engine ignores a destination on other items (decorations)
            $id = $idsAt[$t['src'] . '|' . $item] ?? null;
            $aid = $id ? (int)$id['aid'] : 0;
            $uid = $id ? (int)$id['uid'] : 0;
            if (($aid && (isset($regAid[$aid]) || isset($rangeAid[$aid]))) || ($uid && (isset($regUid[$uid]) || isset($rangeUid[$uid])))) continue;
            if (isset($regPos[$t['src']]) || isset($regItem[$item]['moveevent']) || isset($stPos[$t['src']])) continue;
            $folder = qaNearestFolder($D, $t['src']);
            if ($folder === null) { // far from any quest script: grouped by item (decorations typed as teleports)
                $loose[$item][] = $t['src'] . ($t['map'] !== 'main' ? " ({$t['map']})" : '');
                continue;
            }
            qaAdd($P, 'zero-teleport', "item=$item @{$t['src']}" . ($t['map'] !== 'main' ? " ({$t['map']})" : ''), "$name ($item) at {$t['src']} on $where leads to 0,0,0 and no script handles it: stepping in does nothing", qaFolderPointer($D, $folder) ?? QA_FINDING['ids']);
        } elseif (in_array($t['dst_status'], ['missing', 'custom-only'], true) || str_ends_with($t['dst_status'], ':no-ground')) {
            $folder = qaNearestFolder($D, $t['src']);
            qaAdd($P, 'teleport-bad-dest', "item=$item @{$t['src']}" . ($t['map'] !== 'main' ? " ({$t['map']})" : ''), "$name ($item) at {$t['src']} on $where leads to {$t['dst']} ({$t['dst_status']})", qaFolderPointer($D, $folder) ?? QA_FINDING['ids']);
        }
    }
    foreach ($loose ?? [] as $item => $srcs) {
        $name = $D['itemName'][$item] ?? '?';
        qaAdd($P, 'zero-teleport', "item=$item (" . count($srcs) . ' squares, no quest script nearby)', count($srcs) . " $name ($item) squares lead to 0,0,0 and no script handles them (stepping in does nothing), e.g. " . implode('; ', array_slice($srcs, 0, 4)), QA_FINDING['ids']);
    }
}

function qaCheckCreatures(array $D, array &$P): void {
    $types = [];
    foreach ($D['monsters'] as $m) $types[strtolower($m['name'])] = true;
    $refs = []; // name => [sources]
    $add = function ($name, $src) use (&$refs) { $refs[$name][$src] = true; };
    foreach ($D['src'] as $p => $src) {
        if (preg_match_all('/\bcreateMonster\s*\(\s*(["\'])([^"\']+)\1/', $src, $mm, PREG_OFFSET_CAPTURE)) {
            foreach ($mm[2] as $m) $add($m[0], $p . ':' . qaLine($src, $m[1]));
        }
        // Lua raids: raid:addSpawnMonsters({ { name = "X", ... } })
        if (($at = strpos($src, 'addSpawnMonsters')) !== false && preg_match_all('/\bname\s*=\s*"([^"]+)"/', $src, $mm, PREG_OFFSET_CAPTURE, $at)) {
            foreach ($mm[1] as $m) $add($m[0], $p . ':' . qaLine($src, $m[1]) . ' (raid)');
        }
    }
    foreach ($D['createdAtLoad'] as $c) $add($c['name'], $c['file'] . ' (at load)');
    foreach ($D['regs'] as $r) {
        if ($r['kind'] !== 'bosslever') continue;
        if ($r['name'] !== '' && $r['name'] !== 'DYN') $add($r['name'], $r['file'] . ' (BossLever boss)');
        foreach (array_filter(explode('|', $r['monsters'])) as $m) $add($m, $r['file'] . ' (BossLever monsters)');
    }
    foreach ($D['monsters'] as $m) foreach (array_filter(explode('|', $m['summons'])) as $s) $add($s, $m['file'] . ' (summon of ' . $m['name'] . ')');
    // spawn files the server loads (the main map's, active custom maps'); runtime maps' spawn files are never loaded
    foreach ($D['spawns'] as [$kind, $name, $file, $pos, $live]) if ($kind === 'monster' && $live) $add($name, $file);
    foreach (glob($D['server'] . '/data-otservbr-global/raids/*/*.xml') ?: [] as $f) {
        if (preg_match_all('/<(?:singlespawn|monster)\s+[^>]*name="([^"]+)"/', file_get_contents($f), $mm)) {
            foreach ($mm[1] as $n) $add(html_entity_decode($n, ENT_QUOTES), substr(str_replace('\\', '/', $f), strlen($D['server']) + 1) . ' (raid)');
        }
    }
    foreach ($refs as $name => $sources) {
        if (isset($types[strtolower($name)])) continue;
        $sources = array_keys($sources);
        $ptr = null;
        foreach ($sources as $s) if ($ptr = qaFilePointer($D, $s)) break;
        qaAdd($P, 'missing-creature', $name, '"' . $name . '" is no monster type; used in ' . implode(', ', array_slice($sources, 0, 4)) . (count($sources) > 4 ? ' (+' . (count($sources) - 4) . ')' : ''), $ptr ?? QA_FINDING['creature']);
    }
}

function qaCheckNpcs(array $D, array &$P): void {
    $types = [];
    foreach ($D['npcs'] as $n) $types[strtolower($n['name'])] = $n;
    $spawned = [];
    foreach ($D['spawns'] as [$kind, $name, $file, $pos, $live]) {
        if ($kind !== 'npc' || !$live) continue; // only spawn files the server loads
        $spawned[strtolower($name)] = true;
        if (!isset($types[strtolower($name)])) {
            qaAdd($P, 'npc-spawn-no-type', "$name @$pos", "$file spawns NPC \"$name\" at $pos but no NPC file defines it", QA_FINDING['npc']);
        }
    }
    // NPCs that scripts place (Game.createNpc with a name, NpcByTime-like tables in files that create NPCs)
    foreach ($D['src'] as $p => $src) {
        if (!preg_match('/createNpc\s*\(/', $src)) continue;
        if (preg_match_all('/createNpc\s*\(\s*["\']([^"\']+)["\']/', $src, $mm)) foreach ($mm[1] as $n) $spawned[strtolower($n)] = true;
        if (preg_match_all('/\bname\s*=\s*"([^"]+)"/', $src, $mm)) foreach ($mm[1] as $n) $spawned[strtolower($n)] = true;
    }
    foreach ($types as $lname => $n) {
        if (isset($spawned[$lname])) continue;
        qaAdd($P, 'npc-unspawned', $n['name'], 'NPC "' . $n['name'] . '" (' . $n['file'] . ') is never placed: no spawn on a loaded map and no script creates it', QA_FINDING['npc']);
    }
}

function qaCheckStorages(array $D, array &$P): void {
    foreach ($D['storages'] as $path => $value) {
        $u = $D['storageUse'][$path] ?? [0, 0, 0];
        $r = (int)($u[0] ?? 0);
        $w = (int)($u[1] ?? 0);
        $o = (int)($u[2] ?? 0);
        if ($o > 0 || qaStorageAliased($D, $path) || isset($D['storageNumUsed'][$value]) || qaStorageComputed($D, $value)) continue;
        if (count($D['storageByNum'][$value] ?? []) > 1) continue; // the same key under another name
        $folder = null;
        if ($r > 0 && $w === 0) qaAdd($P, 'storage-only-read', $path, "$path ($value) is read but no script writes it: the check is always \"not set\"", qaStoragePointer($D, $path) ?? QA_FINDING['q0']);
        elseif ($w > 0 && $r === 0) qaAdd($P, 'storage-only-written', $path, "$path ($value) is written but nothing reads it", qaStoragePointer($D, $path) ?? QA_FINDING['q0']);
    }
}

function qaCheckEvents(array $D, array &$P): void {
    $byName = ['creatureevent' => [], 'globalevent' => []];
    $words = [];
    $actionIds = [];
    $moveIds = [];
    $names = [];
    foreach ($D['regs'] as $r) {
        if (isset($byName[$r['kind']]) && $r['name'] !== '') $byName[$r['kind']][$r['name']][] = $r['file'];
        if ($r['kind'] === 'creatureevent' && $r['name'] !== '') $names[$r['name']] = true;
        if ($r['kind'] === 'talkaction') foreach (array_filter(explode('|', $r['words'])) as $w) $words[$w][] = $r['file'];
        if ($r['kind'] === 'action') {
            foreach (['aids' => 'aid', 'uids' => 'uid', 'ids' => 'id'] as $f => $label) foreach (array_filter(explode(',', $r[$f]), 'is_numeric') as $n) $actionIds["$label $n"][] = $r['file'];
            foreach (array_filter(explode(';', $r['positions'])) as $p) $actionIds["position $p"][] = $r['file'];
        }
        if ($r['kind'] === 'moveevent') {
            $types = $r['types'] !== '' ? explode(',', strtolower($r['types'])) : ['?'];
            foreach ($types as $t) {
                foreach (['aids' => 'aid', 'uids' => 'uid', 'ids' => 'id'] as $f => $label) foreach (array_filter(explode(',', $r[$f]), 'is_numeric') as $n) $moveIds["$t $label $n"][] = $r['file'];
                foreach (array_filter(explode(';', $r['positions'])) as $p) $moveIds["$t position $p"][] = $r['file'];
            }
        }
    }
    foreach ($byName as $kind => $list) {
        foreach ($list as $name => $files) {
            if (count($files) > 1) qaAdd($P, "dup-$kind", $name, "$kind \"$name\" is registered " . count($files) . ' times (the first wins): ' . implode(', ', array_slice(array_unique($files), 0, 4)), qaFilePointer($D, $files[1]) ?? QA_FINDING['q0']);
        }
    }
    foreach ($words as $w => $files) if (count($files) > 1) qaAdd($P, 'dup-talkaction', $w, "talkaction \"$w\" is registered " . count($files) . ' times: ' . implode(', ', array_slice(array_unique($files), 0, 4)), QA_FINDING['q0']);
    foreach (['action' => $actionIds, 'moveevent' => $moveIds] as $kind => $list) {
        foreach ($list as $what => $files) {
            if (count(array_unique($files)) > 1) qaAdd($P, "dup-$kind", $what, "$kind for $what is registered by " . count(array_unique($files)) . ' files (only one runs): ' . implode(', ', array_slice(array_unique($files), 0, 4)), qaFilePointer($D, $files[1]) ?? QA_FINDING['q0']);
        }
    }
    // the same monster or NPC type defined twice (types are keyed by lower-case name)
    foreach (['monsters' => 'dup-monster-type', 'npcs' => 'dup-npc-type'] as $list => $check) {
        $seen = [];
        foreach ($D[$list] as $m) $seen[strtolower($m['name'])][] = $m['file'];
        foreach ($seen as $name => $files) if (count($files) > 1) qaAdd($P, $check, $name, "\"$name\" is defined in " . count($files) . ' files (they share one type): ' . implode(', ', array_slice($files, 0, 4)), QA_FINDING['q0']);
    }
    // creature events named by monsters or by registerEvent("...") that nothing registers
    $used = [];
    foreach ($D['monsters'] as $m) foreach (array_filter(explode('|', $m['events'])) as $e) $used[$e][] = $m['file'];
    foreach ($D['src'] as $p => $src) {
        if (preg_match_all('/registerEvent\s*\(\s*["\']([^"\']+)["\']\s*\)/', $src, $mm)) foreach ($mm[1] as $e) $used[$e][] = $p;
        // events some scripts create while the server runs (inside a handler): known too
        if (preg_match_all('/\bCreatureEvent\s*\(\s*["\']([^"\']+)["\']\s*\)/', $src, $mm)) foreach ($mm[1] as $e) $names[$e] = true;
    }
    foreach ($used as $e => $files) {
        if (isset($names[$e])) continue;
        $files = array_values(array_unique($files));
        qaAdd($P, 'event-unknown', $e, "creature event \"$e\" is used by " . implode(', ', array_slice($files, 0, 4)) . (count($files) > 4 ? ' (+' . (count($files) - 4) . ')' : '') . ' but nothing registers it', qaFilePointer($D, $files[0]) ?? QA_FINDING['q0']);
    }
}

function qaItemTypeCode(array $D, int $id): string {
    // Canary: the client's container flag or market category, then items.xml's "type" overrides
    $map = ['container' => 'm4', 'rune' => 'm12'];
    if (isset($D['itemType'][$id])) return $map[$D['itemType'][$id]] ?? $D['itemType'][$id];
    $a = $D['app'][$id] ?? null;
    if (!$a) return 'none';
    if ($a['market'] >= 1 && $a['market'] <= 27) return 'm' . $a['market'];
    if ($a['market'] > 27) return 'm9';
    return $a['container'] ? 'm4' : 'none';
}

function qaCheckPitfalls(array $D, array &$P): void {
    // 1. `a and MsgContains(..) or MsgContains(..)`: the `or` part fires on its own (Inigo, 2026-10-04)
    foreach ($D['src'] as $p => $src) {
        if (!preg_match_all('/\band\s+(?:MsgContains|msgcontains)\s*\([^()]*\)\s+or\s+(?:MsgContains|msgcontains)\s*\(/', $src, $mm, PREG_OFFSET_CAPTURE)) continue;
        foreach ($mm[0] as $m) {
            $lineNo = qaLine($src, $m[1]);
            $line = explode("\n", $src)[$lineNo - 1] ?? $m[0];
            qaAdd($P, 'pitfall-and-or', "$p | " . qaShort($line, 120), "line $lineNo: `" . qaShort($line, 140) . '`: `and MsgContains(..) or MsgContains(..)` fires on the `or` alone; add brackets', qaFilePointer($D, $p) ?? QA_FINDING['q0']);
        }
    }
    // 2. transform to an item of another type drops the action/unique id (Item::transform makes a new item)
    extract($GLOBALS['QA_REG']);
    $itemsByAid = $itemsByUid = [];
    foreach ($D['ids'] as $r) {
        if ((int)$r['aid']) $itemsByAid[(int)$r['aid']][(int)$r['item']] = true;
        if ((int)$r['uid']) $itemsByUid[(int)$r['uid']][(int)$r['item']] = true;
    }
    foreach ($D['regs'] as $r) {
        if (!in_array($r['kind'], ['action', 'moveevent'], true)) continue;
        $src = $D['src'][$r['file']] ?? '';
        if ($src === '' || !str_contains($src, 'transform')) continue;
        $resets = (bool)preg_match('/setActionId|ITEM_ATTRIBUTE_ACTIONID|setAttribute\(\s*["\']aid/', $src);
        // the callback's item parameter: function x.onUse(player, item, ...) / x.onStepIn(creature, item, ...)
        $vars = [];
        if (preg_match_all('/function\s+[\w.:]+\.on(?:Use|StepIn|StepOut|AddItem)\s*\(\s*\w+\s*,\s*(\w+)/', $src, $vm)) $vars = array_unique($vm[1]);
        foreach ($vars as $var) {
            if (!preg_match_all('/\b' . preg_quote($var, '/') . '\s*:\s*transform\s*\(\s*(\d+)/', $src, $tm, PREG_OFFSET_CAPTURE)) continue;
            // a script that checks the item's id itself (if item.itemid == 1662 then ... return) picks what it transforms
            if (preg_match('/\b' . preg_quote($var, '/') . '(?:\.itemid|:getId\(\))\s*(?:==|~=)/', $src)) continue;
            foreach (['aid' => $itemsByAid, 'uid' => $itemsByUid] as $kind => $byId) {
                if ($kind === 'aid' && $resets) continue;
                foreach (array_filter(explode(',', $r[$kind . 's']), 'is_numeric') as $n) {
                    foreach (array_keys($byId[(int)$n] ?? []) as $from) {
                        foreach ($tm[1] as $t) {
                            $to = (int)$t[0];
                            if ($to === $from) continue;
                            $topFrom = ($D['app'][$from]['top'] ?? 0) !== 0;
                            $topTo = ($D['app'][$to]['top'] ?? 0) !== 0;
                            if ($topFrom !== $topTo) continue; // the same item object is kept
                            $a = qaItemTypeCode($D, $from);
                            $b = qaItemTypeCode($D, $to);
                            if ($a === $b) continue;
                            qaAdd($P, 'pitfall-transform', "{$r['file']} | $kind=$n | $from>$to", "line " . qaLine($src, $t[1]) . ": $var:transform($to) turns item $from ($a) into $to ($b), another item type: the new item has no $kind $n" . ($kind === 'aid' ? ' and the script never sets it again' : ''), qaFilePointer($D, $r['file']) ?? QA_FINDING['q0']);
                        }
                    }
                }
            }
        }
    }
    // 3. onHealthChange handlers written for TFS's positive damage: Canary hands the events the damage NEGATIVE and
    // healing positive (game.cpp combatChangeHealth runs them before its std::abs), so `damage > 0`, `health - damage`,
    // `total + damage` or `addHealth(damage)` do the wrong thing (lesson L32, 2026-10-07). A line with math.abs and the
    // lines of an `if <type> == COMBAT_HEALING` branch are fine; multiplying, `== 0`, `~= 0` and `< 0` are sign-safe
    foreach ($D['src'] as $p => $src) {
        if (!str_contains($src, 'onHealthChange')) continue;
        $lines = explode("\n", $src);
        foreach ($lines as $i => $l) {
            if (!preg_match('/^function\s+[\w.:]+[.:]onHealthChange\s*\(([^)]*)\)/', $l, $fm)) continue;
            $params = array_map('trim', explode(',', $fm[1]));
            $vars = array_values(array_filter([$params[2] ?? '', $params[4] ?? ''], fn($v) => (bool)preg_match('/^\w+$/', $v)));
            $types = array_values(array_filter([$params[3] ?? '', $params[5] ?? ''], fn($t) => (bool)preg_match('/^\w+$/', $t)));
            if (!$vars || !$types) continue;
            $type = '(?:' . implode('|', array_map(fn($x) => preg_quote($x, '/'), $types)) . ')';
            $v = '(?:' . implode('|', array_map(fn($x) => preg_quote($x, '/'), $vars)) . ')';
            // primary + secondary is one damage (both negative): read it as one value first
            $sum = count($vars) === 2 ? '/\(?\s*' . $v . '\s*\+\s*' . $v . '\s*\)?/' : null;
            $bad = function (string $code) use ($v, $vars, $sum): bool {
                if ($sum) $code = preg_replace($sum, $vars[0], $code);
                if (preg_match('/\b' . $v . '\s*<\s*0\b/', $code)) return false; // a line that tests the sign itself
                if (preg_match('/\b' . $v . '\s*>=?|<=?\s*\(?\s*' . $v . '\b|addHealth\s*\(\s*-?\s*' . $v . '\b/', $code)) return true;
                // `x + damage`, `health - damage`: wrong unless x is the damage too (scaling: `d - d * k`)
                if (preg_match_all('/(\w+|\))\s*[-+]\s*\(?\s*' . $v . '\b/', $code, $mm)) {
                    // (after a keyword the minus is a sign: `return -damage`)
                    foreach ($mm[1] as $left) if (!in_array($left, $vars, true) && !in_array($left, ['return', 'and', 'or', 'not', 'then', 'else', 'do', 'in'], true)) return true;
                }
                // `damage + x`: wrong unless x is made of the damage (doubling: `d + 100 / 100. * d`)
                if (preg_match('/\b' . $v . '\s*\+(.*)$/', $code, $m) && !preg_match('/\b' . $v . '\b/', $m[1])) return true;
                return false;
            };
            $healIndent = null;
            for ($j = $i + 1; $j < count($lines) && !preg_match('/^end\b/', $lines[$j]); $j++) {
                $code = preg_replace('/--.*$/', '', $lines[$j]);
                $indent = strlen($code) - strlen(ltrim($code));
                if ($healIndent !== null && trim($code) !== '' && $indent <= $healIndent) $healIndent = null;
                if ($healIndent === null && preg_match('/^\s*if\s+' . $type . '\s*==\s*COMBAT_HEALING\b.*\bthen\s*$/', $code)) {
                    $healIndent = $indent;
                    continue;
                }
                if ($healIndent !== null || str_contains($code, 'math.abs') || !$bad($code)) continue;
                qaAdd($P, 'pitfall-damage-sign', "$p | " . qaShort($code, 120), 'line ' . ($j + 1) . ': `' . qaShort($code, 140) . '`: onHealthChange gets damage negative in Canary (TFS: positive); use math.abs or `< 0` (lesson L32)', QA_FINDING['sign']);
            }
        }
    }
}

// An Action registered by square on a square players can stand on. Canary's Actions::getAction looks the used item's
// square up first, and an item a player carries is on the player's square: there it answers "no Action", so every
// potion, rune, food or tool a player standing on it uses from the bags does nothing ("You cannot use this object.";
// lesson L63, P0-F, 2026-10-08). Fine: a square blocked or without ground on the map the server loads, one an item a
// quest's startup script puts there blocks (StartupItems), a teleport or a floor change (whoever steps there moves on).
function qaCheckPositionActions(array $D, array &$P): void {
    if ($D['squares'] === null) {
        qaAdd($P, 'pitfall-position-action', '(no squares.tsv)', 'the map dumps have no squares.tsv (older dumps reused with --reuse?): run the audit without --reuse', QA_FINDING['posaction']);
        return;
    }
    $startupBlocked = qaStartupBlocked($D);
    foreach ($D['regs'] as $r) {
        if ($r['kind'] !== 'action') continue;
        foreach (array_filter(explode(';', $r['positions'])) as $pp) {
            if (!($pos = qaPos($pp))) continue;
            $p = qaPosStr($pos);
            $sq = $D['squares'][$p] ?? null;
            if (!$sq || !str_ends_with($sq['status'], ':ok') || isset($startupBlocked[$p])) continue;
            $movesOn = false;
            foreach ($sq['items'] as $id) {
                if (($D['itemType'][$id] ?? '') === 'teleport' || isset($D['itemFloorChange'][$id])) $movesOn = true;
            }
            if ($movesOn) continue;
            $on = implode(', ', array_map(fn($id) => ($D['itemName'][$id] ?? '?') . " ($id)", array_slice($sq['items'], 1)));
            qaAdd($P, 'pitfall-position-action', "{$r['file']} @$p", "registers an Action on $p ({$sq['status']}" . ($on !== '' ? ": $on" : '') . "), a square players can stand on: Canary finds no Action for the items a player carries there, so their potions, runes and food do nothing on it; register the Action by the item's unique or action id (lesson L63)", QA_FINDING['posaction']);
        }
    }
}

// An NPC's farewell or walk-away line set as a table of lines: the player never sees it. NpcHandler:unGreet says the
// farewell and then ends the talk, which cancels a table's delayed lines (one line, as text, goes another way and is
// said); onWalkAway hands its line to npc:say as it is (lesson L64, P0-F, 2026-10-08; deploy/tests/tools_npc_end_lines.php
// shows it with Canary's own npclib). The harness records every setMessage of these with a table, by file.
function qaCheckNpcTableEnds(array $D, array &$P): void {
    if ($D['tableEnds'] === null) {
        qaAdd($P, 'pitfall-npc-table-end', '(no npc-table-ends.tsv)', 'the Lua dumps have no npc-table-ends.tsv (older dumps reused with --reuse?): run the audit without --reuse', QA_FINDING['q0']);
        return;
    }
    foreach ($D['tableEnds'] as $r) {
        qaAdd($P, 'pitfall-npc-table-end', "{$r['file']} {$r['message']}", "sets {$r['message']} to a table of lines: the talk's end cancels a table's delayed lines (a walk-away hands the table to npc:say), so the player never sees it; set one line, as text (lesson L64)", qaFilePointer($D, $r['file']) ?? QA_FINDING['npc']);
    }
}

// An Action on item ids whose use handler reads its target while none of the ids has the client's "use with" (the
// appearance's multiuse flag): the client offers no "use with" for them and Canary's Game::playerUseItemEx refuses one,
// so a plain use hands the handler the engine's stand-in for no target and the code that waits for a target never runs
// in the game (lesson L66, P0-F, 2026-10-08: the Aspiring Oracle's wine). The harness reads each handler's own source
// (a handler that hands `target` on to a library counts as reading it).
function qaCheckUseTarget(array $D, array &$P): void {
    if (!$D['appMultiuse']) {
        qaAdd($P, 'pitfall-use-target', '(no multiuse column)', 'the map dumps\' appearances.tsv has no multiuse column (older dumps reused with --reuse?): run the audit without --reuse', QA_FINDING['usetarget']);
        return;
    }
    foreach ($D['regs'] as $r) {
        if ($r['kind'] !== 'action' || ($r['usetarget'] ?? '') !== 'yes') continue;
        $ids = array_values(array_filter(array_map('intval', explode(',', $r['ids'])), fn($id) => $id > 0));
        if (!$ids) continue;
        $aimable = array_filter($ids, fn($id) => $D['app'][$id]['multiuse'] ?? false);
        if ($aimable) continue;
        $names = implode(', ', array_map(fn($id) => ($D['itemName'][$id] ?? '?') . " ($id)", array_slice($ids, 0, 6))) . (count($ids) > 6 ? ', ...' : '');
        qaAdd($P, 'pitfall-use-target', "{$r['file']} ids " . implode(',', $ids), "its use handler reads its target, but none of its items can be used with something in the client ($names: no multiuse flag): a player can only use them, and the handler gets no target; go by the player's position or the item itself (lesson L66)", QA_FINDING['usetarget']);
    }
}

// ---------------------------------------------------------------- the owner's playtest of 2026-10-14 (A6, lesson L80)

// The words of a Lua source (comments already stripped) that open and close its blocks, with their offsets: strings
// skipped ("...", '...', [[...]]); a field or method of that name is no word (t.end, x:then).
function qaLuaTokens(string $src): array {
    $tokens = [];
    $n = strlen($src);
    for ($i = 0; $i < $n;) {
        $c = $src[$i];
        if ($c === '"' || $c === "'") {
            for ($j = $i + 1; $j < $n && $src[$j] !== $c && $src[$j] !== "\n"; $j++) if ($src[$j] === '\\') $j++;
            $i = $j + 1;
            continue;
        }
        if ($c === '[' && preg_match('/\G\[(=*)\[/', $src, $m, 0, $i)) {
            $end = strpos($src, ']' . $m[1] . ']', $i);
            $i = $end === false ? $n : $end + strlen($m[1]) + 2;
            continue;
        }
        if (ctype_alpha($c) || $c === '_') {
            preg_match('/\G[A-Za-z_]\w*/', $src, $m, 0, $i);
            $prev = $i > 0 ? $src[$i - 1] : ' ';
            if (in_array($m[0], ['function', 'if', 'then', 'elseif', 'else', 'end', 'do', 'while', 'for', 'repeat', 'until'], true) && $prev !== '.' && $prev !== ':') $tokens[] = [$m[0], $i];
            $i += strlen($m[0]);
            continue;
        }
        $i++;
    }
    return $tokens;
}

// The branches of every if in a Lua source (comments already stripped): [condition, body, offset of the `if` or
// `elseif`, the enclosing function's name]. An else branch has no condition and is not listed.
function qaLuaBranches(string $src): array {
    $tokens = qaLuaTokens($src);
    $out = [];
    $stack = []; // [kind, name, branch start: [cond, body start, offset]]
    $fnName = function (int $at) use ($src): string {
        $before = substr($src, max(0, $at - 120), min(120, $at));
        if (preg_match('/([\w.:]+)\s*=\s*$/', $before, $m)) return $m[1];
        if (preg_match('/\G\s*function\s+([\w.:]+)/', $src, $m, 0, $at)) return $m[1];
        return '(anonymous)';
    };
    $close = function (array &$frame, int $at) use (&$out, $src): void {
        if ($frame[0] === 'if' && $frame[2] !== null) {
            [$cond, $bodyFrom, $offset] = $frame[2];
            $out[] = [$cond, substr($src, $bodyFrom, $at - $bodyFrom), $offset, $frame[1]];
        }
        $frame[2] = null;
    };
    $currentFn = function () use (&$stack): string {
        for ($k = count($stack) - 1; $k >= 0; $k--) if ($stack[$k][0] === 'function') return $stack[$k][1];
        return '(file)';
    };
    $pendingCond = null; // [offset of if/elseif, condition start]
    $loopDo = 0; // while/for heads waiting for their do
    foreach ($tokens as [$w, $at]) {
        switch ($w) {
            case 'function': $stack[] = ['function', $fnName($at), null]; break;
            case 'if': $pendingCond = [$at, $at + 2]; $stack[] = ['if', $currentFn(), null]; break;
            case 'elseif':
                if ($stack && end($stack)[0] === 'if') { $close($stack[count($stack) - 1], $at); }
                $pendingCond = [$at, $at + 6];
                break;
            case 'then':
                if ($pendingCond !== null && $stack && end($stack)[0] === 'if') {
                    $stack[count($stack) - 1][2] = [trim(substr($src, $pendingCond[1], $at - $pendingCond[1])), $at + 4, $pendingCond[0]];
                }
                $pendingCond = null;
                break;
            case 'else':
                if ($stack && end($stack)[0] === 'if') { $close($stack[count($stack) - 1], $at); }
                break;
            case 'while': case 'for': $loopDo++; break;
            case 'do':
                if ($loopDo > 0) { $loopDo--; }
                $stack[] = ['do', '', null];
                break;
            case 'repeat': $stack[] = ['repeat', '', null]; break;
            case 'until': if ($stack && end($stack)[0] === 'repeat') array_pop($stack); break;
            case 'end':
                if ($stack) {
                    $frame = array_pop($stack);
                    $close($frame, $at);
                }
                break;
        }
    }
    return $out;
}

// The body of the function whose `function` word is at `$at`: up to its matching end (qaLuaTokens' reading; a while
// or for opens its block at its do).
function qaFunctionBody(string $src, int $at): string {
    $depth = 0;
    foreach (qaLuaTokens($src) as [$w, $o]) {
        if ($o < $at) continue;
        if (in_array($w, ['function', 'if', 'do', 'repeat'], true)) {
            $depth++;
        } elseif ($w === 'until' || $w === 'end') {
            $depth--;
            if ($depth === 0) return substr($src, $at, $o - $at);
        }
    }
    return substr($src, $at);
}

// The marked lines of each NPC's N3 spec entries (every spec): NPC name in lower case -> [the words of a marked part =>
// its marks as word runs], n3m_mark_lua's index. Every string of the entry counts (texts, greetings, farewells, a
// dialogue's greetings by vocation and answers) but its name, keywords, sources, words of ours and test lines.
function qaSpecMarksByNpc(string $root): array {
    $texts = function ($node) use (&$texts): array {
        $out = [];
        if (!is_array($node)) return $out;
        foreach ($node as $k => $v) {
            if (in_array($k, ['name', 'file', 'words', 'source', 'ours', 'test', 'testAt', 'testAtWhy', 'template'], true)) continue;
            if (is_string($v)) {
                $out[] = $v;
            } elseif (is_array($v)) {
                $out = array_merge($out, $texts($v));
            }
        }
        return $out;
    };
    $by = [];
    foreach (glob("$root/deploy/n3/*.json") ?: [] as $f) {
        $spec = json_decode((string)file_get_contents($f), true);
        foreach (is_array($spec) ? ($spec['npcs'] ?? []) : [] as $e) {
            $name = mb_strtolower((string)($e['name'] ?? ''));
            if ($name === '') continue;
            foreach ($texts($e) as $t) {
                foreach (explode("\n", $t) as $part) {
                    if (!preg_match_all('/\{([^{}]+)\}/', $part, $mm)) continue;
                    $by[$name][implode(' ', n3m_words(str_replace(['{', '}'], '', $part)))] = array_map('n3m_words', $mm[1]);
                }
            }
        }
    }
    return $by;
}

// (1) An NPC line without the highlights it should carry (owner D108; tools/npc-audit/n3-marks-lib.php): a line
// TibiaWiki records with marks that lacks them, in an NPC file (outside its N3 block: specs are checked as specs) or a
// quest library; an NPC's own line outside its N3 block that copies one of the NPC's spec lines without the spec's
// marks (an own keyword registered before the block answers first: P0-A2 gave such keywords the transcript's text, and
// the N3 regression of 2026-10-15 heard ten lines unmarked; a copy that answers the very word it would mark keeps it
// plain, D108's rule: accept it in the baseline with that note); and an N3 spec whose marks are not right
// (n3m_check_spec: n3-apply.php refuses it as well). Other words of ours in own lines are a person's work.
function qaCheckNpcHighlights(array $D, array &$P): void {
    require_once dirname(__DIR__) . '/npc-audit/n3-marks-lib.php';
    $index = n3m_marked_index(n3m_load($D['root']));
    foreach ($D['loaded'] as $p) {
        if (!preg_match('#^data-otservbr-global/(?:npc|lib/quests)/[^/]+\.lua$#', $p)) continue;
        $src = (string)file_get_contents("{$D['server']}/$p");
        $src = preg_replace_callback('/-- N3 BEGIN.*?-- N3 END/s', fn($m) => str_repeat("\n", substr_count($m[0], "\n")), $src);
        [, $changes] = n3m_mark_lua($src, $index);
        foreach ($changes as [$old, $new]) {
            qaAdd($P, 'pitfall-npc-no-highlight', "$p | " . qaShort($old, 90), 'TibiaWiki records this line with marks: "' . qaShort($new, 170) . '": tools\php\php.exe tools\npc-audit\n3-marks.php lua <repo> server/' . $p . ' puts them in (D108)', qaFilePointer($D, $p) ?? QA_FINDING['marks']);
        }
    }
    $own = qaSpecMarksByNpc($D['root']);
    foreach ($D['loaded'] as $p) {
        if (!preg_match('#^data-otservbr-global/npc/[^/]+\.lua$#', $p)) continue;
        $src = (string)file_get_contents("{$D['server']}/$p");
        if (!preg_match('/internalNpcName\s*=\s*"((?:[^"\\\\]|\\\\.)*)"/', $src, $m)) continue;
        $mine = $own[mb_strtolower(stripcslashes($m[1]))] ?? null;
        if ($mine === null) continue;
        // (n3m_mark_lua leaves the N3 block itself alone)
        [, $changes] = n3m_mark_lua($src, $mine);
        foreach ($changes as [$old, $new]) {
            qaAdd($P, 'pitfall-npc-no-highlight', "$p | own | " . qaShort($old, 90), 'the NPC\'s N3 spec has this line with marks: "' . qaShort($new, 170) . '": an own keyword outside the N3 block answers before it, so give this copy the same marks, less the word it answers (D108)', qaFilePointer($D, $p) ?? QA_FINDING['marks']);
        }
    }
    foreach (glob("{$D['root']}/deploy/n3/*.json") ?: [] as $f) {
        $spec = json_decode((string)file_get_contents($f), true);
        if (!is_array($spec)) continue;
        foreach (n3m_check_spec($spec, $D['root'], basename($f)) as $line) {
            qaAdd($P, 'pitfall-npc-no-highlight', qaShort($line, 160), "$line: n3-marks.php apply (or the spec's build script) puts them right; n3-apply refuses the spec until then (D108)", QA_FINDING['marks']);
        }
    }
}

// A Lua file's string literals as Lua reads them: [start offset, end offset, text]. Short strings with their escapes
// (a `\z` and the white space after it dropped, a `\` and a line break kept as the break, decimal escapes), long strings
// ([[...]], [==[...]==]) as they stand; comments (`--` to the line's end, `--[[ ... ]]`) are not read.
function qaLuaLiterals(string $src): array {
    $out = [];
    $n = strlen($src);
    $escapes = ['n' => "\n", 't' => "\t", 'r' => "\r", '\\' => '\\', '"' => '"', "'" => "'", 'a' => "\x07", 'b' => "\x08", 'f' => "\f", 'v' => "\v"];
    for ($i = 0; $i < $n;) {
        $c = $src[$i];
        if ($c === '-' && ($src[$i + 1] ?? '') === '-') {
            if (preg_match('/\G--\[(=*)\[/', $src, $m, 0, $i)) {
                $e = strpos($src, ']' . $m[1] . ']', $i + strlen($m[0]));
                $i = $e === false ? $n : $e + strlen($m[1]) + 2;
            } else {
                $e = strpos($src, "\n", $i);
                $i = $e === false ? $n : $e + 1;
            }
            continue;
        }
        if ($c === '[' && preg_match('/\G\[(=*)\[/', $src, $m, 0, $i)) {
            $s = $i;
            $e = strpos($src, ']' . $m[1] . ']', $i + strlen($m[0]));
            $end = $e === false ? $n : $e;
            $i = $e === false ? $n : $e + strlen($m[1]) + 2;
            $out[] = [$s, $i, substr($src, $s + strlen($m[0]), max(0, $end - $s - strlen($m[0])))];
            continue;
        }
        if ($c !== '"' && $c !== "'") {
            $i++;
            continue;
        }
        $start = $i++;
        $text = '';
        while ($i < $n && $src[$i] !== $c && $src[$i] !== "\n") {
            if ($src[$i] !== '\\') {
                $text .= $src[$i++];
                continue;
            }
            $e = $src[$i + 1] ?? '';
            if (isset($escapes[$e])) {
                $text .= $escapes[$e];
                $i += 2;
            } elseif ($e === 'z') {
                $i += 2;
                while ($i < $n && ctype_space($src[$i])) $i++;
            } elseif ($e === "\n") {
                $text .= "\n";
                $i += 2;
            } elseif (preg_match('/\G\\\\(\d{1,3})/', $src, $d, 0, $i)) {
                $text .= chr((int)$d[1] & 0xFF);
                $i += strlen($d[0]);
            } else {
                $text .= $e;
                $i += 2;
            }
        }
        if (($src[$i] ?? '') === $c) {
            $i++;
            $out[] = [$start, $i, $text];
        }
    }
    return $out;
}

// An NPC line (an NPC file or a quest library) that holds " ... " and then a new sentence inside one string: since 10.36
// CipSoft's NPC sends each such part as its own message, every one but the last ending " ..." (D113; s2ward's
// transcripts, one CipSoft message a line), and OTServBR joined some of them (Rotem Valos' "adventuring" was eleven).
// Split one into a table of parts (StdModule.say and npcHandler:say take a table: every part at once, G1). Kept on
// purpose, in the baseline with its source: a line CipSoft sends as one message with the pause inside (a joke, the
// frog). A line in an N3 block is fixed in its spec (deploy/n3/<city>.json, n3-apply.php). Monster voices are not talk.
function qaCheckJoinedParts(array $D, array &$P): void {
    foreach ($D['loaded'] as $p) {
        if (!preg_match('#^data-otservbr-global/(?:npc|lib/quests)/[^/]+\.lua$#', $p)) continue;
        $src = (string)file_get_contents("{$D['server']}/$p");
        foreach (qaLuaLiterals($src) as [$start, , $text]) {
            if (!preg_match('/[.!?)\]] \.\.\. +[A-Z{\'"]/', $text)) continue;
            $line = qaLine($src, $start);
            qaAdd($P, 'pitfall-joined-parts', "$p | " . qaShort($text, 90), "line $line: \"" . qaShort($text, 170) . '": CipSoft sends the parts apart; split it into a table of parts (or, if a transcript shows it as one message, add it to the baseline with that source)', qaFilePointer($D, $p) ?? QA_FINDING['joined']);
        }
    }
}

// (2) Quest code that checks the player's items and moves the quest on or rewards, with none of them taken in that
// branch (the owner's playtest; memory tibia-quest-mechanics: real Tibia's NPCs take a hand-in). A branch counts when
// its condition tests that items are there (getItemCount(..) >= n, > n, == n with n > 0, ~= 0, or a has-all helper: a
// call named has...All or has...Items) without a `not`, and its body sets a storage or a stage, or gives an item,
// experience, an achievement, an outfit or a mount, with no removeItem, :remove or take/remove helper in it. Kept on
// purpose (Milos' notes, D-CS8): in the baseline, its note naming the truth sheet.
function qaCheckHandins(array $D, array &$P): void {
    $hasAll = '/\bhas\w*(?:All|Items)\w*\s*\(/';
    foreach ($D['src'] as $p => $src) {
        if (!str_contains($src, 'getItemCount') && !preg_match($hasAll, $src)) continue;
        foreach (qaLuaBranches($src) as [$cond, $body, $offset, $fn]) {
            // a hand-in is an NPC's: the branch of an NPC file or one where an NPC speaks (a tool, a door or a square
            // that wants an item carried takes nothing in real Tibia either)
            if (!str_contains($p, '/npc/') && !str_contains($body, 'npcHandler')) continue;
            // (a count held in a variable is a count to have: getItemCount(id) >= need)
            $presence = preg_match('/getItemCount\s*\((?:[^()]|\([^()]*\))*\)\s*(?:>=\s*[1-9A-Za-z_]|>\s*\d|==\s*[1-9A-Za-z_]|~=\s*0\b)/', $cond) || preg_match($hasAll, $cond);
            if (!$presence || preg_match('/\bnot\b/', $cond)) continue;
            $moves = preg_match('/setStorageValue\s*\(|[.:]setStage\s*\(|\baddItem\s*\(|addExperience\s*\(|addAchievement\s*\(|addOutfit(?:Addon)?\s*\(|addMount\s*\(/', $body);
            // (taken in the condition itself counts: getItemCount(x) >= n and player:removeItem(x, n))
            $takes = preg_match('/removeItem\s*\(|:remove\s*\(|\b(?:remove|take)\w*\s*\(/i', $cond . "\n" . $body);
            if ($moves && !$takes) {
                qaAdd($P, 'pitfall-handin-kept', "$p | $fn | " . qaShort($cond, 90), 'line ' . qaLine($src, $offset) . ': `if ' . qaShort($cond, 120) . ' then` moves the quest on or rewards and takes none of the items it checked: real Tibia takes a hand-in; take them (removeItem, its result checked) before the step, or say in the baseline\'s note why they stay', qaFilePointer($D, $p) ?? QA_FINDING['handin']);
            }
        }
    }
}

// (3) A Quest Log text that shows progress kept in KV: Canary says "Your questlog has been updated." only when a quest
// storage (the catalog's keys) changes (Player.updateStorage), so a KV change shows silently unless its writer sends
// the message itself (Player:sendQuestLogUpdate, playtest chat A's A3). Every Quest Log function the catalog's
// descriptions call (and the descriptions themselves) is read for the KV scopes it uses; a file that writes such a
// scope and never sends the message is listed, and so is a Quest Log function whose scope is not written as text.
function qaCheckQuestLogProgress(array $D, array &$P): void {
    $logFns = [];
    $bodies = []; // [file, function, body]
    foreach ($D['src'] as $p => $src) {
        if (!str_contains($p, 'lib/core/quests/')) continue;
        if (preg_match_all('/description\s*=\s*function\s*\(/', $src, $dm, PREG_OFFSET_CAPTURE)) {
            foreach ($dm[0] as [$t, $o]) {
                $body = qaFunctionBody($src, $o + strpos($t, 'function'));
                $bodies[] = [$p, 'description', $body];
                if (preg_match_all('/\breturn\s+([A-Za-z_][\w.:]*)\s*\(/', $body, $cm)) foreach ($cm[1] as $fn) $logFns[str_replace(':', '.', $fn)] = true;
            }
        }
    }
    foreach ($D['src'] as $p => $src) {
        foreach (array_keys($logFns) as $fn) {
            if (preg_match('/function\s+' . preg_quote($fn, '/') . '\s*\(/', $src, $m, PREG_OFFSET_CAPTURE)) $bodies[] = [$p, $fn, qaFunctionBody($src, $m[0][1])];
        }
    }
    $scopes = [];
    foreach ($bodies as [$p, $fn, $body]) {
        if (!preg_match('/:kv\s*\(/', $body)) continue;
        if (preg_match_all('/scoped\s*\(\s*"([^"]+)"/', $body, $sm)) {
            foreach ($sm[1] as $s) $scopes[$s][] = "$p $fn";
        } else {
            qaAdd($P, 'pitfall-kv-progress-no-log', "$p | $fn | kv", "the Quest Log text $fn reads KV through a scope the check cannot read as text: its writers must send \"Your questlog has been updated.\" themselves (player:sendQuestLogUpdate()); check them by hand", qaFilePointer($D, $p) ?? QA_FINDING['qlmsg']);
        }
    }
    foreach ($D['src'] as $p => $src) {
        if (!str_contains($src, ':set') || str_contains($src, 'sendQuestLogUpdate')) continue;
        foreach ($scopes as $s => $readers) {
            if (!preg_match('/scoped\s*\(\s*"' . preg_quote($s, '/') . '"\s*\)\s*:\s*(?:set|remove)\s*\(|scoped\s*\(\s*"' . preg_quote($s, '/') . '"/', $src)) continue;
            if (!preg_match('/:\s*(?:set|remove)\s*\(/', $src)) continue;
            qaAdd($P, 'pitfall-kv-progress-no-log', "$p | kv $s", "writes the KV scope \"$s\" that the Quest Log shows (" . implode(', ', array_unique($readers)) . ") and never sends \"Your questlog has been updated.\": call player:sendQuestLogUpdate() after the change (A3)", qaFilePointer($D, $p) ?? QA_FINDING['qlmsg']);
        }
    }
}

// (4) An NPC's own code that answers without checking the talk (A5's reviews, 2026-10-15): NpcHandler:onSay runs the
// keywords for a player in no talk (one who never greeted, or whom the NPC refused) and then, when none matched, the
// message callback (CALLBACK_MESSAGE_DEFAULT). StdModule's handlers check the talk themselves; a message callback or a
// keyword handler of the NPC's own must too (npcHandler:checkInteraction, npc:isInteractingWithPlayer), or anyone near
// the NPC moves its quest (Captain Dreadnought took 4500 gold from a player who never greeted her). A function the file
// does not define (a library's) is not read. The library guard for all of them is a follow-up's (the baseline holds
// the ones of 2026-10-15).
function qaCheckNpcTalkGuard(array $D, array &$P): void {
    $guarded = fn(string $body): bool => (bool)preg_match('/checkInteraction|isInteractingWithPlayer/', $body);
    foreach ($D['src'] as $p => $src) {
        if (!str_starts_with($p, 'data-otservbr-global/npc/')) continue;
        // [name or "(inline)", offset of its `function`, what it is]
        $fns = [];
        if (preg_match_all('/setCallback\s*\(\s*CALLBACK_MESSAGE_DEFAULT\s*,\s*(?:([A-Za-z_]\w*)\s*\)|(function)\b)/', $src, $m, PREG_SET_ORDER | PREG_OFFSET_CAPTURE)) {
            foreach ($m as $hit) {
                if (isset($hit[2]) && $hit[2][1] >= 0) {
                    $fns[] = ['(inline)', $hit[2][1], 'message callback'];
                } else {
                    $fns[] = [$hit[1][0], null, 'message callback'];
                }
            }
        }
        if (preg_match_all('/(?:addKeyword|addChildKeyword|KeywordNode:new)\s*\(\s*\{[^{}]*\}\s*,\s*([A-Za-z_]\w*)\s*[,)]/', $src, $m)) {
            foreach (array_unique($m[1]) as $name) $fns[] = [$name, null, 'keyword handler'];
        }
        $seen = [];
        foreach ($fns as [$name, $at, $what]) {
            if ($at === null) {
                if (isset($seen[$name])) continue;
                $seen[$name] = true;
                if (!preg_match('/(?:\bfunction\s+' . preg_quote($name, '/') . '|\b' . preg_quote($name, '/') . '\s*=\s*function)\s*\(/', $src, $d, PREG_OFFSET_CAPTURE)) continue;
                $at = $d[0][1] + strpos($d[0][0], 'function');
            }
            if ($guarded(qaFunctionBody($src, $at))) continue;
            qaAdd($P, 'pitfall-npc-no-talk-check', "$p | $what $name", 'line ' . qaLine($src, $at) . ": the $what $name never checks the talk (npcHandler:checkInteraction): a player who never greeted the NPC, or whom it refused, reaches it; check the talk first (A5)", qaFilePointer($D, $p) ?? QA_FINDING['talk']);
        }
    }
}

// (5) A root alias made before its node's answers (A5's reviews): KeywordNode:addAliasKeyword copies the answers its
// node has at that moment, so the answers added later belong to the node only; the alias says the question and its
// "yes" goes to the root (Tom's "mission", "yes" made the offer again; fixed in A5 by giving the alias the answers).
// Fine: an alias kept in a variable that gets the answers too.
function qaCheckAliasAnswers(array $D, array &$P): void {
    foreach ($D['src'] as $p => $src) {
        if (!str_starts_with($p, 'data-otservbr-global/npc/') || !str_contains($src, 'addAliasKeyword')) continue;
        $lines = explode("\n", $src);
        $n = count($lines);
        for ($i = 0; $i < $n; $i++) {
            if (!preg_match('/^\s*local\s+([A-Za-z_]\w*)\s*=\s*keywordHandler:addKeyword\s*\(/', $lines[$i], $m)) continue;
            $node = $m[1];
            // the root alias made next (before another root keyword)
            $aliasAt = null;
            $aliasVar = null;
            for ($j = $i + 1; $j < $n; $j++) {
                if (preg_match('/keywordHandler:addKeyword\s*\(/', $lines[$j])) break;
                if (preg_match('/^\s*(?:local\s+([A-Za-z_]\w*)\s*=\s*)?keywordHandler:addAliasKeyword\s*\(/', $lines[$j], $a)) {
                    $aliasAt = $j;
                    $aliasVar = $a[1] ?? null;
                    break;
                }
            }
            if ($aliasAt === null) continue;
            for ($k = $aliasAt + 1; $k < $n; $k++) {
                if (!preg_match('/\b' . preg_quote($node, '/') . ':addChildKeyword(?:Node)?\s*\(/', $lines[$k])) continue;
                $rest = implode("\n", array_slice($lines, $k));
                if ($aliasVar !== null && $aliasVar !== '' && preg_match('/\b' . preg_quote($aliasVar, '/') . ':addChildKeyword(?:Node)?\s*\(/', $rest)) break;
                qaAdd($P, 'pitfall-alias-before-answers', "$p | $node", 'line ' . ($aliasAt + 1) . ": the alias of $node is made before $node gets its answers (line " . ($k + 1) . '): the alias asks the question and the answer goes to the root; give the alias the answers too, or make it after them (A5)', qaFilePointer($D, $p) ?? QA_FINDING['alias']);
                break;
            }
        }
    }
}

// (6) A quest's login event that calls its library straight (the quality backlog chat, 2026-10-15; finding (121), lesson
// L70): a Lua error in any login event refuses the login (CreatureEvents::playerLogin), so a library that failed to
// load, a nil or a throw keeps every player out. Fine: the library looked up when the event runs and called under
// pcall (`local f = Lib and Lib.onLogin; if f then pcall(f, player) end`). Straight: a call or a field read (`Lib.TOWN`
// errors as well when Lib is missing) on a global table of ours (not one of Canary's classes, not a local of the
// file) that is not right after `Lib and`.
const QA_ENGINE_ROOTS = ['Game', 'Player', 'Creature', 'Monster', 'Npc', 'Item', 'Container', 'Tile', 'Position', 'Result', 'House',
    'Party', 'Guild', 'Town', 'Vocation', 'Condition', 'Combat', 'ItemType', 'MonsterType', 'NpcType', 'Spell', 'Teleport', 'Zone',
    'Storage', 'GlobalStorage', 'Outfit', 'Variant', 'ModalWindow', 'NetworkMessage', 'Webhook', 'EventCallback', 'CreatureEvent',
    'GlobalEvent', 'MoveEvent', 'Action', 'TalkAction', 'Weapon', 'Raid', 'Mount', 'Familiar', 'Bosstiary', 'Imbuement', 'Loot',
    'Shop', 'Account', 'Achievements', 'Graphics', 'Spdlog'];

// (Widened by the second quality backlog chat, 2026-10-15; finding (7) and its adversarial review: every script folder,
// not only the quests'; the logout events too, since a Lua error in one refuses the logout the same way
// (CreatureEvents::playerLogout, called by ProtocolGame::logout and the ping timeout's kick; their keys end in
// " (logout)"); `x.onLogin = function` as well as `function x.onLogin`; every straight use of a function, not only its
// first: a field read, an index (`Lib[...]`) or a call (`Lib(...)`, `Fn(...)`) on a capitalised global of ours; a call
// right after `Lib and` (`Lib and Lib.f(player)`) is straight too, only the lookup is fine, as is a lookup after a nil guard
// (`if Lib then Lib[id] = nil end`). The bodies of functions made
// inside the event (an addEvent's closure runs later, in a timer) are left out. Not seen: methods our libraries add to
// Canary's classes (`player:checkVipOnLogin()`), and a global taken into a local (`local MH = MoonHunts`).)
function qaCheckLoginGuard(array $D, array &$P): void {
    foreach ($D['src'] as $p => $src) {
        if (!(str_starts_with($p, 'data/scripts/') || str_starts_with($p, 'data-otservbr-global/scripts/')) || !preg_match('/[.:]onLog(?:in|out)\b/', $src)) continue;
        preg_match_all('/^\s*local\s+(?:function\s+)?([A-Za-z_]\w*)/m', $src, $lm);
        $locals = array_flip($lm[1]);
        if (!preg_match_all('/\bfunction\s+[\w.:]+[.:]onLog(in|out)\s*\(|[\w.:]+[.:]onLog(in|out)\s*=\s*(function)\s*\(/', $src, $fm, PREG_OFFSET_CAPTURE)) continue;
        foreach ($fm[0] as $k => [$head, $at]) {
            $kind = ($fm[1][$k][0] ?? '') !== '' && $fm[1][$k][1] >= 0 ? $fm[1][$k][0] : $fm[2][$k][0];
            $event = $kind === 'in' ? 'login' : 'logout';
            if (($fm[3][$k][1] ?? -1) >= 0) $at = $fm[3][$k][1]; // (`x.onLogin = function`: the body starts at its `function`)
            $body = qaFunctionBody($src, $at);
            // (the strings out: a word in a message is no call; then the functions made inside, blanked to keep offsets)
            $code = preg_replace_callback(['/"(?:\\\\.|[^"\\\\])*"/', "/'(?:\\\\.|[^'\\\\])*'/"], fn($m) => str_repeat(' ', strlen($m[0])), $body);
            $first = true;
            foreach (qaLuaTokens($code) as [$w, $o]) {
                if ($w !== 'function') continue;
                if ($first) { $first = false; continue; }
                if (trim(substr($code, $o, 1)) === '') continue; // (already blanked)
                $inner = qaFunctionBody($code, $o);
                $code = substr_replace($code, preg_replace('/[^\n]/', ' ', $inner), $o, strlen($inner));
            }
            if (!preg_match_all('/(?<![\w.:])([A-Z]\w*)((?:[.:]\w+)+|\s*\[|\s*\()/', $code, $cm, PREG_SET_ORDER | PREG_OFFSET_CAPTURE)) continue;
            $seen = [];
            foreach ($cm as $c) {
                $root = $c[1][0];
                if (in_array($root, QA_ENGINE_ROOTS, true) || isset($locals[$root])) continue;
                $end = $c[0][1] + strlen($c[0][0]);
                $tail = trim($c[2][0]);
                $called = $tail === '(' || preg_match('/^\s*[(:{"\']/', substr($code, $end, 8));
                $before = substr($code, 0, $c[0][1]);
                if (!$called && preg_match('/\b' . preg_quote($root, '/') . '\s+and\s+$/', $before)) continue;
                // (a lookup after a nil guard, `if Lib then ... Lib[id] = nil`, cannot throw; a call can)
                if (!$called && preg_match('/\bif\s+(?:not\s+)?' . preg_quote($root, '/') . '\b/', $before)) continue;
                if ($tail === '(' && preg_match('/\bfunction\s+$/', substr($code, 0, $c[0][1]))) continue;
                $use = $root . ($tail === '(' || $tail === '[' ? $tail : $c[2][0]);
                if (isset($seen[$use])) continue;
                $seen[$use] = true;
                $line = qaLine($src, $at + $c[0][1]);
                qaAdd($P, 'pitfall-login-unguarded', "$p | $use" . ($event === 'logout' ? ' (logout)' : ''), "line $line: the $event event uses $use straight: a Lua error there refuses every $event; look the library up when the event runs and call it under pcall (lesson L70)", qaFilePointer($D, $p) ?? QA_FINDING['login']);
            }
        }
    }
}

function qaCheckHarness(array $D, array &$P): void {
    foreach ($D['status'] as $s) {
        if ($s['status'] === 'ok') continue;
        qaAdd($P, 'lua-load-error', $s['file'], qaShort($s['status'], 200), qaFilePointer($D, $s['file']) ?? QA_FINDING['q0']);
    }
}

// the newest Canary log with a startup: warnings, errors and Lua errors between the version line and "online"
function qaCheckLog(array $D, array &$P, array $opts): ?string {
    $file = $opts['log'] ?? null;
    if ($file === null) {
        $logs = glob($D['root'] . '/logs/canary-*.log') ?: [];
        $logs = array_values(array_filter($logs, fn($f) => !str_ends_with($f, '.err.log')));
        usort($logs, fn($a, $b) => filemtime($b) <=> filemtime($a));
        foreach ($logs as $f) {
            if (str_contains(file_get_contents($f, false, null, 0, 4096), 'Canary - Version')) { $file = $f; break; }
        }
    }
    if ($file === null || !is_file($file)) return null;
    $lines = file($file, FILE_IGNORE_NEW_LINES);
    $started = false;
    foreach ($lines as $i => $l) {
        if (str_contains($l, 'Canary - Version')) $started = true;
        if (!$started) continue;
        if (str_contains($l, 'server online!') || str_contains($l, 'Loaded all modules, server starting up')) break;
        if (preg_match('/\] \[(warning|error|critical)\] (.*)$/', $l, $m) || preg_match('/(Lua Script Error.*)$/', $l, $m)) {
            $msg = trim(end($m));
            $ctx = '';
            for ($j = $i + 1; $j < count($lines) && $j <= $i + 3; $j++) {
                if (preg_match('/^\[\d{4}-/', $lines[$j])) break;
                $ctx .= ' ' . trim($lines[$j]);
            }
            qaAdd($P, 'startup-log', qaShort($msg . $ctx, 200), basename($file) . ': ' . qaShort($msg . $ctx, 240), QA_FINDING['q0']);
        }
    }
    $err = preg_replace('/\.log$/', '.err.log', $file);
    if (is_file($err) && filesize($err) > 0) {
        foreach (array_slice(file($err, FILE_IGNORE_NEW_LINES), 0, 20) as $l) if (trim($l) !== '') qaAdd($P, 'startup-log', 'stderr: ' . qaShort($l, 180), basename($err) . ': ' . qaShort($l, 240), QA_FINDING['q0']);
    }
    return $file;
}

// ---------------------------------------------------------------- baseline and report

const QA_CHECKS = [
    'ql-error' => 'Quest Log: a catalog module that does not load',
    'ql-nil-storage' => 'Quest Log: a nil storage key',
    'ql-never-written' => 'Quest Log: a storage no script writes',
    'ql-camel-ignore' => 'Quest Log: ignoreEndValue spelt in camelCase',
    'ql-placeholder' => 'Quest Log: placeholder text',
    'ql-entity' => 'Quest Log: an XML entity (&quot; &amp;) the client shows as typed',
    'ql-no-text' => 'Quest Log: a mission without any text',
    'ql-nil-state' => 'Quest Log: a value scripts set that has no text ("nil")',
    'ql-state-gap' => 'Quest Log: values between start and end without text',
    'ql-coverage' => 'Quest Log coverage: real Tibia has an entry, we have none',
    'ql-register-mismatch' => 'Quest Log coverage: the register names an entry the catalog lacks',
    'ql-register-stale' => 'Quest Log coverage: the register row says "no", the catalog has it',
    'dead-aid' => 'Action id registered in a script, on no map item',
    'dead-uid' => 'Unique id registered in a script, on no map item',
    'unhandled-map-id' => 'Map item with an action/unique id nothing handles',
    'unhandled-startup-id' => 'Startup-table id no script handles',
    'zero-teleport' => 'Teleport to 0,0,0 without a handler',
    'teleport-bad-dest' => 'Teleport to a square that does not exist',
    'missing-creature' => 'Creature name that is no monster type',
    'npc-spawn-no-type' => 'NPC spawn without an NPC file',
    'npc-unspawned' => 'NPC file never placed',
    'storage-only-read' => 'Storage only read, never written',
    'storage-only-written' => 'Storage only written, never read',
    'dup-creatureevent' => 'Creature event name registered twice',
    'dup-globalevent' => 'Global event name registered twice',
    'dup-talkaction' => 'Talkaction words registered twice',
    'dup-action' => 'Action id/item/position registered by two files',
    'dup-moveevent' => 'Move event registered by two files',
    'dup-monster-type' => 'Monster type defined twice',
    'dup-npc-type' => 'NPC type defined twice',
    'event-unknown' => 'Creature event used but never registered',
    'pitfall-and-or' => 'Pitfall: `and MsgContains(..) or MsgContains(..)`',
    'pitfall-transform' => 'Pitfall: transform drops the action/unique id',
    'pitfall-damage-sign' => 'Pitfall: onHealthChange reads damage as positive (Canary: negative)',
    'pitfall-position-action' => 'Pitfall: an Action by square on a square players can stand on (their carried items do nothing there)',
    'pitfall-npc-table-end' => 'Pitfall: an NPC farewell or walk-away line set as a table (never said)',
    'pitfall-use-target' => 'Pitfall: a use handler reads its target, but none of its items has "use with" (the target never comes)',
    'pitfall-npc-no-highlight' => 'Pitfall: an NPC line without the {highlights} TibiaWiki records for it, or an N3 spec whose marks are not right (D108)',
    'pitfall-handin-kept' => 'Pitfall: quest code checks the player\'s items, then moves on or rewards without taking them',
    'pitfall-kv-progress-no-log' => 'Pitfall: Quest Log progress kept in KV changes with no "Your questlog has been updated."',
    'pitfall-npc-no-talk-check' => 'Pitfall: an NPC\'s message callback or own keyword handler never checks the talk (players who never greeted reach it)',
    'pitfall-alias-before-answers' => 'Pitfall: an NPC\'s alias made before its node\'s answers (the alias asks, the answer goes elsewhere)',
    'pitfall-login-unguarded' => 'Pitfall: a quest\'s login event calls its library straight (a Lua error there refuses every login)',
    'pitfall-joined-parts' => 'Pitfall: an NPC line that joins several of CipSoft\'s messages (" ... " and a new sentence inside one string: CipSoft sends them apart, D113)',
    'lua-load-error' => 'Lua file that fails while loading',
    'startup-log' => 'Startup log warning or error',
];

function questAuditMain(string $ROOT, string $TOOL, string $SERVER, string $OUT, array $opts): int {
    $D = qaLoad($ROOT, $SERVER, $OUT);
    qaStorageUse($D);
    $P = [];
    qaCheckQuestLog($D, $P);
    qaCheckCoverage($D, $P);
    qaCheckIds($D, $P);
    qaCheckTeleports($D, $P);
    qaCheckCreatures($D, $P);
    qaCheckNpcs($D, $P);
    qaCheckStorages($D, $P);
    qaCheckEvents($D, $P);
    qaCheckPitfalls($D, $P);
    qaCheckPositionActions($D, $P);
    qaCheckNpcTableEnds($D, $P);
    qaCheckUseTarget($D, $P);
    qaCheckNpcHighlights($D, $P);
    qaCheckJoinedParts($D, $P);
    qaCheckHandins($D, $P);
    qaCheckQuestLogProgress($D, $P);
    qaCheckNpcTalkGuard($D, $P);
    qaCheckAliasAnswers($D, $P);
    qaCheckLoginGuard($D, $P);
    qaCheckHarness($D, $P);
    $logFile = isset($opts['no-log']) ? null : qaCheckLog($D, $P, $opts);
    ksort($P);

    // the baseline: check, key, pointer, note
    $baseFile = str_replace('\\', '/', $opts['baseline'] ?? "$TOOL/baseline.tsv");
    $base = [];
    if (is_file($baseFile)) {
        foreach (qaTsv($baseFile) as $b) $base[$b['check'] . "\t" . $b['key']] = $b;
    }
    $new = array_diff_key($P, $base);
    $gone = array_diff_key($base, $P);

    // problems.tsv (this run, everything) and the counts
    $f = fopen("$OUT/problems.tsv", 'w');
    fwrite($f, "check\tkey\tpointer\tdetail\tknown\n");
    foreach ($P as $id => $p) fwrite($f, "{$p['check']}\t{$p['key']}\t" . ($base[$id]['pointer'] ?? $p['pointer']) . "\t{$p['detail']}\t" . (isset($base[$id]) ? 'yes' : 'NEW') . "\n");
    fclose($f);
    $count = [];
    foreach ($P as $id => $p) { $count[$p['check']]['now'] = ($count[$p['check']]['now'] ?? 0) + 1; if (isset($new[$id])) $count[$p['check']]['new'] = ($count[$p['check']]['new'] ?? 0) + 1; }
    foreach ($gone as $b) $count[$b['check']]['gone'] = ($count[$b['check']]['gone'] ?? 0) + 1;

    // report.md
    $md = "# Quest Audit " . date('Y-m-d H:i') . "\n\n";
    $md .= "Tool: `tools/quest-audit` (README there). Baseline: `tools/quest-audit/baseline.tsv` (" . count($base) . " known problems). ";
    $md .= "Startup log checked: " . ($logFile ? '`' . basename($logFile) . '`' : 'none') . ".\n\n";
    $md .= '**' . (count($new) === 0 ? '0 new problems' : count($new) . ' new problem(s)') . '**' . (count($gone) ? ', ' . count($gone) . ' known problem(s) gone (fixed? remove them with --write-baseline)' : '') . ".\n\n";
    $md .= "| Check | What | Now | New | Gone |\n|---|---|---:|---:|---:|\n";
    foreach (QA_CHECKS as $c => $label) {
        $n = $count[$c] ?? [];
        $md .= "| `$c` | $label | " . ($n['now'] ?? 0) . ' | ' . ($n['new'] ?? 0) . ' | ' . ($n['gone'] ?? 0) . " |\n";
    }
    $section = function ($title, $list, $pointerFrom) {
        if (!$list) return '';
        $s = "\n## $title\n\n";
        $byCheck = [];
        foreach ($list as $id => $p) $byCheck[$p['check']][] = $p;
        foreach ($byCheck as $c => $ps) {
            $s .= "### `$c` (" . count($ps) . ")\n\n";
            foreach ($ps as $p) $s .= '- ' . str_replace(["\t", "\n"], ' ', $p['key']) . ': ' . ($p['detail'] ?? $p['note'] ?? '') . ' -> ' . ($pointerFrom($p)) . "\n";
            $s .= "\n";
        }
        return $s;
    };
    $md .= $section('New problems', $new, fn($p) => $p['pointer']);
    $md .= $section('Gone (in the baseline, not found any more)', $gone, fn($p) => $p['pointer']);
    $known = array_intersect_key($P, $base);
    $md .= $section('Known problems (in the baseline)', $known, fn($p) => $p['pointer']);
    file_put_contents("$OUT/report.md", $md);

    // the baseline, rewritten on request: pointers and notes of known problems are kept
    if (isset($opts['write-baseline'])) {
        $b = fopen($baseFile, 'w');
        fwrite($b, "check\tkey\tpointer\tnote\n");
        foreach ($P as $id => $p) {
            $pointer = $base[$id]['pointer'] ?? $p['pointer'];
            $note = $base[$id]['note'] ?? qaShort($p['detail'], 200);
            fwrite($b, "{$p['check']}\t" . str_replace("\t", ' ', $p['key']) . "\t$pointer\t" . str_replace("\t", ' ', $note) . "\n");
        }
        fclose($b);
        say('baseline written: ' . count($P) . ' known problems -> ' . $baseFile);
    }

    // the console summary
    say(sprintf('checks: %d problems (%d known, %d new, %d gone) -> %s', count($P), count($P) - count($new), count($new), count($gone), str_replace('\\', '/', "$OUT/report.md")));
    if (!$new) {
        say('0 new problems');
    } else {
        say(count($new) . ' new problem(s):');
        foreach (array_slice($new, 0, 60, true) as $p) say("  [{$p['check']}] {$p['key']}: " . qaShort($p['detail'], 180));
        if (count($new) > 60) say('  ... (all in report.md)');
    }
    if ($gone) {
        say(count($gone) . ' known problem(s) gone (fixed?): ');
        foreach (array_slice($gone, 0, 20, true) as $g) say("  [{$g['check']}] {$g['key']}");
    }
    return ($new && !isset($opts['write-baseline'])) ? 1 : 0;
}
