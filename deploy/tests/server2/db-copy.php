<?php
// The second test server's database (Q0 quest foundation chat, 2026-10-05; deploy/quest-chats/README.md "Servers"):
// lunaris_test2, a copy of the game database "canary" that holds test characters only. setup-server2.ps1 runs it
// (with server 2 stopped):
//   tools\php\php.exe deploy\tests\server2\db-copy.php
// - Created with MariaDB's root account (its password from secrets.local.txt, never printed); the game's database
//   user gets rights on this one database only (not MariaDB's open "test_%" databases: any local user may use those).
// - Every table is copied (structure, then rows, then the triggers, so they don't fire during the copy).
// - Then what a test server must not hold is removed: every account that is not a test account (all its characters
//   are test characters: GOD, the samples, Test/Web characters, the Bot, Wheel and Forge Testers; today that removes
//   only the owner's account) with all that cascades from it, their KV rows, the rows of tables that name them without
//   a foreign key, and the website's private history (payments, coin ledger, sessions, login tokens, store and coin
//   history, account actions, e-mail checks, the GM audit).
declare(strict_types=1);
error_reporting(E_ALL);

const SOURCE = 'canary';
const TARGET = 'lunaris_test2';
const TEST_CHARACTER = '/^(GOD|Bot Tester \d+|Wheel Tester|Forge Tester|Test [A-Za-z]+|Web [A-Za-z]+|[A-Za-z]+ Sample)$/';
const PRIVATE_TABLES = ['lunaris_payments', 'lunaris_payment_events', 'lunaris_coin_ledger', 'account_sessions', 'lunaris_login_tokens',
    'coins_transactions', 'store_history', 'myaac_account_actions', 'myaac_account_emails_verify', 'myaac_lunaris_gm_audit', 'players_online'];
// columns that hold an account or player id without a foreign key (the ones with a foreign key cascade); in Canary's
// and our tables these are named account_id / player_id (2026-10-05 survey), plus the houses' owner columns
const ACCOUNT_COLUMNS = ['account_id'];
const PLAYER_COLUMNS = ['player_id'];
const HOUSE_COLUMNS = ['owner', 'new_owner', 'bidder'];

if (TARGET === SOURCE) {
    fwrite(STDERR, "refusing: the copy would be the game database itself\n");
    exit(2);
}
$R = dirname(__DIR__, 3);
$secrets = [];
foreach (file("$R/secrets.local.txt", FILE_IGNORE_NEW_LINES) ?: [] as $l) {
    if (preg_match('/^([A-Z_]+)=(.*)$/', $l, $m)) $secrets[$m[1]] = $m[2];
}
if (!isset($secrets['DB_ROOT_PASSWORD'])) {
    fwrite(STDERR, "secrets.local.txt has no DB_ROOT_PASSWORD\n");
    exit(2);
}
$pdo = new PDO('mysql:host=127.0.0.1;charset=utf8mb4', 'root', $secrets['DB_ROOT_PASSWORD'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
$q = fn(string $s) => '`' . str_replace('`', '``', $s) . '`';
$S = $q(SOURCE);
$T = $q(TARGET);

// --if-missing: nothing to do when the copy exists (setup-server2.ps1 without -Database)
if (in_array('--if-missing', $argv, true)) {
    $n = (int)$pdo->query("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = " . $pdo->quote(TARGET))->fetchColumn();
    if ($n > 0) {
        echo TARGET . ": exists ($n tables), kept as it is (rebuild with setup-server2.ps1 -Database)\n";
        exit(0);
    }
}

// 1. the database and its one grant
$schema = $pdo->query("SELECT default_character_set_name cs, default_collation_name co FROM information_schema.schemata WHERE schema_name = " . $pdo->quote(SOURCE))->fetch();
if (!$schema) {
    fwrite(STDERR, "no database " . SOURCE . "\n");
    exit(2);
}
$pdo->exec("CREATE DATABASE IF NOT EXISTS $T CHARACTER SET {$schema['cs']} COLLATE {$schema['co']}");
$pdo->exec("GRANT ALL PRIVILEGES ON $T.* TO 'canary'@'localhost'");

// 2. a fresh copy: drop what is there, then the tables, their rows, the triggers
$pdo->exec('SET FOREIGN_KEY_CHECKS = 0');
foreach ($pdo->query("SELECT trigger_name FROM information_schema.triggers WHERE trigger_schema = " . $pdo->quote(TARGET))->fetchAll(PDO::FETCH_COLUMN) as $tr) {
    $pdo->exec("DROP TRIGGER $T." . $q($tr));
}
foreach ($pdo->query("SELECT table_name FROM information_schema.tables WHERE table_schema = " . $pdo->quote(TARGET))->fetchAll(PDO::FETCH_COLUMN) as $t) {
    $pdo->exec("DROP TABLE $T." . $q($t));
}
$tables = $pdo->query("SELECT table_name t, engine e FROM information_schema.tables WHERE table_schema = " . $pdo->quote(SOURCE) . " AND table_type = 'BASE TABLE' ORDER BY table_name")->fetchAll();
$rows = 0;
foreach ($tables as $t) {
    $create = $pdo->query("SHOW CREATE TABLE $S." . $q($t['t']))->fetch(PDO::FETCH_NUM)[1];
    $pdo->exec("USE $T");
    $pdo->exec($create);
    if (strtoupper((string)$t['e']) === 'MEMORY' || in_array($t['t'], PRIVATE_TABLES, true)) continue; // runtime-only or private: left empty
    $rows += $pdo->exec("INSERT INTO $T." . $q($t['t']) . " SELECT * FROM $S." . $q($t['t']));
}
$pdo->exec("USE $T");
foreach ($pdo->query("SELECT trigger_name FROM information_schema.triggers WHERE trigger_schema = " . $pdo->quote(SOURCE))->fetchAll(PDO::FETCH_COLUMN) as $tr) {
    $def = $pdo->query("SHOW CREATE TRIGGER $S." . $q($tr))->fetch(PDO::FETCH_ASSOC);
    $sql = $def['SQL Original Statement'] ?? null;
    if ($sql === null) throw new RuntimeException("trigger $tr: no statement");
    $pdo->exec($sql);
}
$pdo->exec('SET FOREIGN_KEY_CHECKS = 1');

// 3. keep test accounts only
$accounts = [];
foreach ($pdo->query("SELECT a.id, p.id pid, p.name FROM $T.accounts a LEFT JOIN $T.players p ON p.account_id = a.id") as $r) {
    $accounts[(int)$r['id']][] = $r['name'] === null ? null : [(int)$r['pid'], $r['name']];
}
$keep = $drop = $dropPlayers = [];
foreach ($accounts as $id => $chars) {
    $test = true;
    foreach ($chars as $c) if ($c === null || !preg_match(TEST_CHARACTER, $c[1])) $test = false;
    if ($test) {
        $keep[] = $id;
    } else {
        $drop[] = $id;
        foreach ($chars as $c) if ($c !== null) $dropPlayers[] = $c[0];
    }
}
if ($drop) {
    $ids = implode(',', $drop);
    $pids = $dropPlayers ? implode(',', $dropPlayers) : '0';
    // tables that name them without a foreign key
    foreach ($pdo->query("SELECT c.table_name t, c.column_name c FROM information_schema.columns c WHERE c.table_schema = " . $pdo->quote(TARGET)
        . " AND NOT EXISTS (SELECT 1 FROM information_schema.key_column_usage k WHERE k.table_schema = c.table_schema AND k.table_name = c.table_name AND k.column_name = c.column_name AND k.referenced_table_name IS NOT NULL)") as $c) {
        $col = strtolower($c['c']);
        if ($c['t'] === 'accounts' || $c['t'] === 'players') continue;
        if ($c['t'] === 'houses' && in_array($col, HOUSE_COLUMNS, true)) {
            $pdo->exec("UPDATE $T." . $q($c['t']) . " SET " . $q($c['c']) . " = 0 WHERE " . $q($c['c']) . " IN ($pids)");
        } elseif (in_array($col, ACCOUNT_COLUMNS, true)) {
            $pdo->exec("DELETE FROM $T." . $q($c['t']) . " WHERE " . $q($c['c']) . " IN ($ids)");
        } elseif (in_array($col, PLAYER_COLUMNS, true)) {
            $pdo->exec("DELETE FROM $T." . $q($c['t']) . " WHERE " . $q($c['c']) . " IN ($pids)");
        }
    }
    foreach ($dropPlayers as $pid) {
        $pdo->exec("DELETE FROM $T.kv_store WHERE key_name = 'player.$pid' OR key_name LIKE 'player.$pid.%'");
    }
    foreach ($drop as $aid) {
        $pdo->exec("DELETE FROM $T.kv_store WHERE key_name = 'account.$aid' OR key_name LIKE 'account.$aid.%'");
    }
    // the accounts last: their characters and everything with a foreign key go with them (ON DELETE CASCADE)
    $pdo->exec("DELETE FROM $T.accounts WHERE id IN ($ids)");
}

// 4. what is left
$left = (int)$pdo->query("SELECT COUNT(*) FROM $T.accounts WHERE id IN (" . implode(',', $drop ?: [0]) . ")")->fetchColumn();
$players = $pdo->query("SELECT COUNT(*) FROM $T.players")->fetchColumn();
printf("%s: %d tables, %d rows copied; kept %d test accounts (%d characters), removed %d other account(s)%s; private tables left empty: %d\n",
    TARGET, count($tables), $rows, count($keep), $players, count($drop), $left ? " - FAILED: $left still there" : '', count(array_intersect(PRIVATE_TABLES, array_column($tables, 't'))));
exit($left ? 1 : 0);
