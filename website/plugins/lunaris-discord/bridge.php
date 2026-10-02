<?php
/**
 * LunarisOT Discord bridge (owner decision D-W6; how to set it up: deploy/DISCORD.md). Posts the website's news,
 * deaths from level 150, Hall of Fame firsts, the players online and staff notes to Discord webhooks. A command-line
 * job that cron runs every minute (deploy/linux/install.sh); no Lua and no game server restart. It never runs over the
 * web: a web request gets an empty 404.
 *
 *   php bridge.php --once                    one pass (what cron runs)
 *   php bridge.php --once --dry-run          print what would be sent; nothing is sent or written
 *   php bridge.php --once --backfill-news 1  also post the newest visible news
 *   php bridge.php --help                    every option
 *
 * Settings: discord.local.php (template deploy/discord.example.php; never in git, never in chat).
 */
declare(strict_types=1);

if (PHP_SAPI !== 'cli') {
	http_response_code(404);
	exit(1);
}

define('LUNARIS_DISCORD', true);
foreach (['Log', 'Text', 'Webhook', 'Config', 'Store', 'Health', 'Discord', 'Feeds', 'Bridge'] as $class) {
	require __DIR__ . '/lib/' . $class . '.php';
}

exit(\LunarisDiscord\Bridge::main($argv));
