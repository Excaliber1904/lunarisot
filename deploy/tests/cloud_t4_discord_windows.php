<?php
// Cloud T4-02 (2026-10-17), the deaths and the anti-bot flags: the Discord bridge reads each feed's rows in a window
// with a LIMIT (deaths of the last hour: 500; open review flags: 200) and only then drops the ones already posted.
// Rows already posted filled the window: more than 500 deaths from level 150 in an hour hid the newer ones (they aged
// out and were reported as "not listed: this feed was paused"), and 200 open review flags no GM had reviewed yet hid
// every new one for good. Runs the real Feeds in the bridge's --dry-run mode (nothing sent or written) on a SQLite
// stand-in: no network, no MariaDB.
//   php deploy/tests/cloud_t4_discord_windows.php [Feeds.php to test]
//   (or CLOUD_T4_DISCORD_FEEDS=<path>); base: git show 1ce50bcf:website/plugins/lunaris-discord/lib/Feeds.php
declare(strict_types=1);

require __DIR__ . '/cloud_t4_lib.php';

$feeds = cloud_t4_path(1, 'CLOUD_T4_DISCORD_FEEDS', 'website/plugins/lunaris-discord/lib/Feeds.php');
$lib = cloud_t4_root() . '/website/plugins/lunaris-discord/lib/';

define('LUNARIS_DISCORD', true);
foreach (['Log', 'Text', 'Webhook', 'Config', 'Store', 'Health', 'Discord'] as $class) {
	require $lib . $class . '.php';
}
require $feeds;

use LunarisDiscord\{Config, Discord, Feeds, Health, Log, Store};

// made-up webhook addresses: a dry run never calls them
$settings = sys_get_temp_dir() . '/cloud-t4-discord-' . getmypid() . '.php';
file_put_contents($settings, "<?php return ['enabled' => true, 'site_url' => 'https://lunarisot.example', 'webhooks' => ["
	. "'deaths' => 'https://discord.com/api/webhooks/123456789012345601/abcdefghijklmnopqrstuvwxyz0123456789', "
	. "'staff' => 'https://discord.com/api/webhooks/123456789012345602/abcdefghijklmnopqrstuvwxyz0123456789']];");
register_shutdown_function(static fn() => @unlink($settings));
$config = Config::load($settings, []);

$db = new CloudT4Db();
preg_match_all('/CREATE TABLE IF NOT EXISTS `lunaris_discord_\w+` \((?:[^;]*?)\) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4/s', (string)file_get_contents($lib . 'Store.php'), $m);
foreach ($m[0] as $ddl) {
	$db->exec($ddl);
}
$db->tablesFrom(cloud_t4_root() . '/deploy/server-overrides/data/libs/systems/anti_bot.lua');
$db->exec('CREATE TABLE `accounts` (`id` INTEGER PRIMARY KEY, `type` INT, `email` VARCHAR(255))');
$db->exec('CREATE TABLE `players` (`id` INTEGER PRIMARY KEY, `name` VARCHAR(255), `level` INT, `vocation` INT, `group_id` INT, `account_id` INT)');
$db->exec('CREATE TABLE `player_deaths` (`player_id` INT, `time` INT, `level` INT, `killed_by` VARCHAR(255), `is_player` INT, `mostdamage_by` VARCHAR(255), `mostdamage_is_player` INT, `unjustified` INT, `mostdamage_unjustified` INT)');
$db->exec("INSERT INTO `accounts` VALUES (1, 1, 'player@example.com')");
$now = time();
$state = $db->prepare('INSERT INTO `lunaris_discord_state` (`key`, `value`, `updated_at`) VALUES (?, ?, ?)');
foreach (['seeded:deaths' => $now - 86400, 'deaths:from' => $now - 1800, 'seeded:botflags' => $now - 86400] as $key => $value) {
	$state->execute([$key, (string)$value, $now]);
}
$sent = $db->prepare("INSERT INTO `lunaris_discord_sent` (`kind`, `ref`, `message_id`, `status`, `attempts`, `created_at`, `tried_at`, `sent_at`) VALUES (?, ?, '1', 'sent', 1, ?, ?, ?)");

// 500 deaths from level 150 in the last half hour, all posted (a busy evening), then one more
$player = $db->prepare('INSERT INTO `players` VALUES (?, ?, 200, 4, 1, 1)');
$death = $db->prepare("INSERT INTO `player_deaths` VALUES (?, ?, 200, 'a dragon lord', 0, 'a dragon lord', 0, 0, 0)");
$db->beginTransaction();
for ($i = 1; $i <= 500; $i++) {
	$player->execute([$i, 'Knight ' . chr(65 + $i % 26) . chr(65 + intdiv($i, 26) % 26)]);
	$death->execute([$i, $now - 1700 + $i]);
	$sent->execute(['death', "death:$i:" . ($now - 1700 + $i), $now - 60, $now - 60, $now - 60]);
}
$player->execute([501, 'Newest Victim']);
$death->execute([501, $now - 30]);
// 200 open review flags already posted, no GM has reviewed them yet; then a new one
$flag = $db->prepare("INSERT INTO `lunaris_bot_flags` (`id`, `kind`, `player_id`, `account_id`, `level`, `status`, `reason`, `first_at`, `last_at`) VALUES (?, 'hunting', ?, 1, 2, 'open', ?, ?, ?)");
for ($i = 1; $i <= 200; $i++) {
	$flag->execute([$i, $i, '13 hours of hunting without a break', $now - 7200 + $i, $now - 7200 + $i]);
	$sent->execute(['botflag', "bot:$i:" . ($now - 7200 + $i) . ':0', $now - 3600, $now - 3600, $now - 3600]);
}
$flag->execute([201, 501, 'A new flag nobody has seen', $now - 20, $now - 20]);
$db->commit();

$run = static function (string $feed) use ($db, $config): array {
	$store = new Store($db, true);
	$log = new Log();
	$health = new Health($store, $log);
	$discord = new Discord($config, $store, $log, $health, true, 'DiscordBot (https://lunarisot.example, 1.0)');
	ob_start();
	(new Feeds($config, $store, $discord, $health, $log))->$feed();
	ob_end_clean();
	return array_values(array_filter($log->lines, static fn(string $l): bool => str_contains($l, 'dry run: POST to the ' . ($feed === 'staff' ? 'staff' : 'deaths') . ' webhook')));
};

$posts = $run('deaths');
cloud_t4_check(count($posts) === 1 && str_contains($posts[0], 'Newest Victim'), 'after 500 deaths posted in the hour, the next death is posted (' . count($posts) . ' message(s))');
cloud_t4_check(!str_contains(implode("\n", $posts), 'Knight '), 'no death posted twice');

$posts = $run('staff');
cloud_t4_check(count($posts) === 1 && str_contains($posts[0], 'A new flag nobody has seen'), 'with 200 open review flags already posted, a new review flag is posted (' . count($posts) . ' message(s))');

// a first run of the flags (a new staff webhook) still posts none of the open flags already there, however many
$db->exec("DELETE FROM `lunaris_discord_state` WHERE `key` = 'seeded:botflags'");
$db->exec("DELETE FROM `lunaris_discord_sent` WHERE `kind` = 'botflag'");
for ($i = 202; $i <= 260; $i++) {
	$flag->execute([$i, $i, 'Another old flag', $now - 100 + $i, $now - 100 + $i]);
}
$posts = $run('staff');
cloud_t4_check($posts === [], 'a first run posts none of the 260 open review flags already there (' . count($posts) . ' posted)');

cloud_t4_done('cloud_t4_discord_windows');
