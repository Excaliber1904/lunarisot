<?php
// Engine chat K (2026-10-07): drops the test trigger `lunaris_k02_refuse` of k02's tests (deploy/tests/k_kv_lib.lua)
// straight in server 2's database, when a test could not (k02_crash.ps1 calls it if its part b never ran). The trigger
// refuses only keys containing "lunaris-k02-test.refused", so a left one harms nothing else; this takes it away.
//   tools\php\php.exe deploy\tests\k02_drop_trigger.php
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$config = (string)file_get_contents("$R/server2/config.lua");
$setting = fn(string $key, string $default) => preg_match('/^' . $key . '\s*=\s*"([^"]*)"/m', $config, $sv) ? $sv[1] : $default;
$pdo = new PDO('mysql:host=' . $setting('mysqlHost', '127.0.0.1') . ';dbname=' . $setting('mysqlDatabase', 'canary') . ';charset=utf8mb4', $setting('mysqlUser', 'canary'), $setting('mysqlPass', ''), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$pdo->exec('DROP TRIGGER IF EXISTS `lunaris_k02_refuse`');
$left = (int)$pdo->query("SELECT COUNT(*) FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = DATABASE() AND TRIGGER_NAME = 'lunaris_k02_refuse'")->fetchColumn();
echo $left === 0 ? "the test trigger is gone\n" : "the test trigger is still there\n";
exit($left === 0 ? 0 : 1);
