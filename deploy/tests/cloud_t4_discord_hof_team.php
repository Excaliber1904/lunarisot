<?php
// Cloud T4-11 (2026-10-17): the Discord bridge posts a first boss kill it read before the game wrote its team. The game
// writes a kill, then its team, in two statements (data/libs/systems/hall_of_fame.lua: lunaris_hof_kills, then
// lunaris_hof_kill_members). The bridge took a kill without visible team members for a staff or test kill and skipped
// it for good, so a run that read between the two statements never posted that first kill. Runs the real Feeds in
// the bridge's --dry-run mode (nothing sent or written) on a SQLite stand-in made from hall_of_fame.lua's tables.
//   php deploy/tests/cloud_t4_discord_hof_team.php [Feeds.php to test]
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

$settings = sys_get_temp_dir() . '/cloud-t4-discord-' . getmypid() . '.php';
file_put_contents($settings, "<?php return ['enabled' => true, 'site_url' => 'https://lunarisot.example', 'webhooks' => ['halloffame' => 'https://discord.com/api/webhooks/123456789012345603/abcdefghijklmnopqrstuvwxyz0123456789']];");
register_shutdown_function(static fn() => @unlink($settings));
$config = Config::load($settings, []);

$db = new CloudT4Db();
preg_match_all('/CREATE TABLE IF NOT EXISTS `lunaris_discord_\w+` \((?:[^;]*?)\) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4/s', (string)file_get_contents($lib . 'Store.php'), $m);
foreach ($m[0] as $ddl) {
	$db->exec($ddl);
}
$db->tablesFrom(cloud_t4_root() . '/deploy/server-overrides/data/libs/systems/hall_of_fame.lua');
$db->exec('CREATE TABLE `accounts` (`id` INTEGER PRIMARY KEY, `type` INT, `email` VARCHAR(255))');
$db->exec('CREATE TABLE `players` (`id` INTEGER PRIMARY KEY, `name` VARCHAR(255), `group_id` INT, `account_id` INT)');
$db->exec("INSERT INTO `accounts` VALUES (1, 1, 'player@example.com'), (2, 6, 'owner@example.com')");
$db->exec("INSERT INTO `players` VALUES (10, 'Aldo', 1, 1), (11, 'Bera', 1, 1), (20, 'Staff Sample', 6, 2)");
$now = time();
$db->exec("INSERT INTO `lunaris_discord_state` (`key`, `value`, `updated_at`) VALUES ('seeded:halloffame', '" . ($now - 86400) . "', $now)");

// a staff character's first kill of one boss (its team written), and a player team's kill of another, read by the bridge
// between the game's two statements: the kill is there, its team not yet
$db->exec("INSERT INTO `lunaris_hof_kills` (`id`, `race_id`, `boss`, `class`, `killed_at`, `beta`) VALUES (1, 900, 'Staff Test Boss', 'Bane', $now - 120, 0), (2, 901, 'The Pale Worm', 'Archfoe', $now - 60, 0)");
$db->exec("INSERT INTO `lunaris_hof_kill_members` (`kill_id`, `player_id`, `name`, `level`, `vocation`, `share`) VALUES (1, 20, 'Staff Sample', 999, 4, 100)");

$store = new Store($db, true); // one store for both runs: a dry run keeps what it would have written
$run = static function () use ($db, $config, $store): array {
	$log = new Log();
	$health = new Health($store, $log);
	$discord = new Discord($config, $store, $log, $health, true, 'DiscordBot (https://lunarisot.example, 1.0)');
	ob_start();
	(new Feeds($config, $store, $discord, $health, $log))->hallOfFame();
	ob_end_clean();
	return array_values(array_filter($log->lines, static fn(string $l): bool => str_contains($l, 'dry run: POST to the halloffame webhook')));
};

$posts = $run();
cloud_t4_check($posts === [], 'nothing posted: the staff kill is hidden, the other has no team yet (' . count($posts) . ' posted)');

// the game's second statement lands: the team
$db->exec("INSERT INTO `lunaris_hof_kill_members` (`kill_id`, `player_id`, `name`, `level`, `vocation`, `share`) VALUES (2, 10, 'Aldo', 420, 8, 60), (2, 11, 'Bera', 400, 5, 40)");
$posts = $run();
cloud_t4_check(count($posts) === 1 && str_contains($posts[0], 'The Pale Worm') && str_contains($posts[0], 'Aldo'), 'the next run posts the first kill of The Pale Worm with its team (' . count($posts) . ' posted)');
cloud_t4_check(!str_contains(implode("\n", $posts), 'Staff Test Boss'), 'the staff character\'s kill is still never posted');

// a kill whose team never came (its insert failed) is named in the log once it has waited 10 minutes
$db->exec("INSERT INTO `lunaris_hof_kills` (`id`, `race_id`, `boss`, `class`, `killed_at`, `beta`) VALUES (3, 902, 'Ferumbras', 'Nemesis', $now - 1200, 0)");
$log = new Log();
$health = new Health($store, $log);
ob_start();
(new Feeds($config, $store, new Discord($config, $store, $log, $health, true, 'DiscordBot (https://lunarisot.example, 1.0)'), $health, $log))->hallOfFame();
ob_end_clean();
$lines = implode("\n", $log->lines);
cloud_t4_check(str_contains($lines, 'hof:k:3:') && str_contains($lines, 'no team') && !str_contains($lines, 'dry run: POST'), 'a kill without a team after 10 minutes is named in the log, not posted');

cloud_t4_done('cloud_t4_discord_hof_team');
