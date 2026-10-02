<?php
// LunarisOT Discord bridge settings (website/plugins/lunaris-discord; setup steps in deploy/DISCORD.md).
// Copy this file to discord.local.php:
//   local:  C:\Users\...\TibiaOT\discord.local.php (next to the website folder)
//   VPS:    /opt/tibiaot/discord.local.php (install.sh makes it from this file once and never overwrites it)
// Then paste each webhook address between its quotes and set 'enabled' => true.
//
// A webhook address is a password: anyone who has it can post in that channel as LunarisOT. Keep it only in
// discord.local.php: never in git (the file is git-ignored), chat, Discord, tickets or screenshots. If one leaks,
// delete that webhook in Discord (Server Settings > Integrations > Webhooks) and make a new one.
//
// Check before the first real run (prints what would be sent, sends nothing):
//   VPS:    sudo -u www-data php /var/www/tibiaot/plugins/lunaris-discord/bridge.php --once --dry-run
//   local:  tools\php\php.exe website\plugins\lunaris-discord\bridge.php --once --dry-run
return [
	// false: the bridge does nothing (cron still starts it every minute; it stops at once).
	'enabled' => false,

	// One webhook per channel. Copy each address with "Copy Webhook URL" in Discord. Empty = that feed is off.
	'webhooks' => [
		'news' => '',        // #announcements: website news
		'deaths' => '',      // #deaths: deaths from death_min_level, up to 10 per message, silent
		'halloffame' => '',  // #hall-of-fame: Hall of Fame firsts (edited when a GM voids one)
		'status' => '',      // #server-status: ONE message with the players online, edited when the number changes
		'staff' => '',       // #staff-reports (staff only): weekly economy summary, anti-bot review flags, bridge notes
	],

	// Deaths from this level are posted (owner decision D-W6: 150; raise it if #deaths gets too busy).
	'death_min_level' => 150,

	// The website's address for links in messages, e.g. 'https://lunarisot.com'. Empty: the website's own setting.
	// An address that is only an IP gets no links (no IP addresses on Discord).
	'site_url' => '',

	// Messages per run (one run a minute). Discord allows about 30 a minute per channel; these stay well below.
	'caps' => ['news' => 2, 'deaths' => 3, 'halloffame' => 5, 'status' => 1, 'staff' => 3],

	// The online-count message is edited at most this often (minutes, 5 or more), and only when the number changes.
	'status_every_minutes' => 5,

	// Quiet hours: null = none. ['23:00', '08:00'] = news and staff posts in that window come without a ping.
	// (Deaths, Hall of Fame and the online count are always silent.)
	'quiet_hours' => null,

	// The launch, shown under the players online until it has passed (Sat 12 Dec 2026 00:00 US Eastern). 0 = none.
	'launch_at' => 1797051600,

	// The name and picture on every post. The name must not contain "discord" or "clyde" (Discord refuses it).
	// avatar_url: a picture on our own https site, e.g. 'https://lunarisot.com/images/discord-moon.png' (empty: the
	// webhook's own picture).
	'username' => 'LunarisOT',
	'avatar_url' => '',

	// Only if the bridge must use other database settings than the website's (website/config.local.php):
	// 'database' => ['host' => '127.0.0.1', 'port' => '3306', 'name' => 'canary', 'user' => '...', 'password' => '...'],

	// Tests only: allows http://127.0.0.1 webhook addresses (the local mock, deploy/tests/discord-mock). Keep false.
	'mock' => false,
];
