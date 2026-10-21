<?php
// Cloud T4-02 (2026-10-17): the Discord bridge's news feed keeps posting after its 50th news. The feed read the visible
// news after `news:after` with LIMIT 50, but `news:after` is set only at the first run (and by --backfill-news), so
// once 50 news had been posted those same 50 came back every minute, each one "already sent", and news 51 onwards was
// never posted (nothing logged). Runs the real Feeds::news() in the bridge's own --dry-run mode (nothing is sent or
// written; what would be posted is printed) on a SQLite stand-in: no network, no MariaDB.
//   php deploy/tests/cloud_t4_discord_news.php [Feeds.php to test]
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

// the settings: only the news webhook (a made-up address: a dry run never calls it)
$settings = sys_get_temp_dir() . '/cloud-t4-discord-' . getmypid() . '.php';
file_put_contents($settings, "<?php return ['enabled' => true, 'site_url' => 'https://lunarisot.example', 'webhooks' => ['news' => 'https://discord.com/api/webhooks/123456789012345678/abcdefghijklmnopqrstuvwxyz0123456789']];");
register_shutdown_function(static fn() => @unlink($settings));
$config = Config::load($settings, []);

$db = new CloudT4Db();
$db->exec('CREATE TABLE `myaac_news` (`id` INTEGER PRIMARY KEY, `title` VARCHAR(100), `body` TEXT, `type` INT, `hide` INT, `date` INT)');
// the ledger and the state as the bridge makes them (Store::ensureTables, which a dry run skips)
$source = (string)file_get_contents($lib . 'Store.php');
preg_match_all('/CREATE TABLE IF NOT EXISTS `lunaris_discord_\w+` \((?:[^;]*?)\) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4/s', $source, $m);
foreach ($m[0] as $ddl) {
	$db->exec($ddl);
}
$now = time();
$insert = $db->prepare('INSERT INTO `myaac_news` (`id`, `title`, `body`, `type`, `hide`, `date`) VALUES (?, ?, ?, ?, ?, ?)');
$sent = $db->prepare("INSERT INTO `lunaris_discord_sent` (`kind`, `ref`, `message_id`, `status`, `attempts`, `created_at`, `tried_at`, `sent_at`) VALUES ('news', ?, ?, 'sent', 1, ?, ?, ?)");
// 50 news posted since the first run (the cursor was set at 0: the site had no news then)
for ($id = 1; $id <= 50; $id++) {
	$insert->execute([$id, "Weekly news $id", 'Old text.', 1, 0, $now - 86400 * (60 - $id)]);
	$sent->execute(["news:$id", (string)(1000 + $id), $now - 86400, $now - 86400, $now - 86400]);
}
// a ticker (type 2) and a news written hidden, then published (52), and the new one (53)
$insert->execute([51, 'A ticker', 'Not for Discord.', 2, 0, $now - 300]);
$insert->execute([52, 'Drafted Hidden Then Published', 'Second text.', 1, 0, $now - 200]);
$insert->execute([53, 'Double Experience Weekend', 'The newest news.', 1, 0, $now - 100]);
$state = $db->prepare('INSERT INTO `lunaris_discord_state` (`key`, `value`, `updated_at`) VALUES (?, ?, ?)');
$state->execute(['seeded:news', (string)($now - 86400 * 60), $now]);
$state->execute(['news:after', '0', $now]);

$run = static function () use ($db, $config): array {
	$store = new Store($db, true);
	$log = new Log();
	$health = new Health($store, $log);
	$discord = new Discord($config, $store, $log, $health, true, 'DiscordBot (https://lunarisot.example, 1.0)');
	ob_start();
	(new Feeds($config, $store, $discord, $health, $log))->news();
	ob_end_clean();
	return array_values(array_filter($log->lines, static fn(string $l): bool => str_contains($l, 'dry run: POST to the news webhook')));
};

$posts = $run();
cloud_t4_check(count($posts) === 2, 'after 50 news already posted, the next run posts the 2 new visible news (it posts ' . count($posts) . ')');
cloud_t4_check(isset($posts[0]) && str_contains($posts[0], 'Drafted Hidden Then Published') && isset($posts[1]) && str_contains($posts[1], 'Double Experience Weekend'), 'in order: news 52, then 53');
cloud_t4_check(!str_contains(implode("\n", $posts), 'Weekly news') && !str_contains(implode("\n", $posts), 'A ticker'), 'no news posted twice, no ticker');

// news the feed could not post yet (pending, waiting for its back-off) still come back when due
$db->exec("INSERT INTO `lunaris_discord_sent` (`kind`, `ref`, `status`, `attempts`, `created_at`, `tried_at`) VALUES ('news', 'news:52', 'pending', 1, $now - 600, $now - 600)");
$db->exec("INSERT INTO `lunaris_discord_sent` (`kind`, `ref`, `status`, `attempts`, `created_at`, `tried_at`, `sent_at`) VALUES ('news', 'news:53', 'sent', 1, $now, $now, $now)");
$posts = $run();
cloud_t4_check(count($posts) === 1 && str_contains($posts[0], 'Drafted Hidden Then Published'), 'a news waiting for a retry is posted again, a sent one is not');

cloud_t4_done('cloud_t4_discord_news');
