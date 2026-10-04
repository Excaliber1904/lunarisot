<?php
// The template's default menu (MyAAC installs it when the template has no menu yet, or on Admin > Menus > Reset):
// LunarisOT's working, current pages (deploy/WEBSITE-PLAN.md D-W12). Rules, Terms, Refunds and Privacy are also in the
// footer. The live menu is in the database (setup/myaac-bootstrap.php).
return [
	MENU_CATEGORY_NEWS => [
		'Latest News' => 'news',
		'News Archive' => 'news/archive',
		'Event Schedule' => 'events',
	],
	MENU_CATEGORY_ACCOUNT => [
		'Account Management' => 'account/manage',
		'Create Account' => 'account/create',
		'Lost Account?' => 'account/lost',
		'Server Rules' => 'rules',
		'Support' => 'support',
		'Downloads' => 'downloads',
	],
	MENU_CATEGORY_COMMUNITY => [
		'Characters' => 'characters',
		'Who Is Online?' => 'online',
		'Highscores' => 'highscores',
		'Hall of Fame' => 'halloffame',
		'Moon Hunts' => 'moonhunts',
		'Livestreams' => 'livestreams',
		'Last Kills' => 'last-kills',
		'Houses' => 'houses',
		'Guilds' => 'guilds',
		'Bans' => 'bans',
		'Our Team' => 'team',
	],
	MENU_CATEGORY_LIBRARY => [
		'Server Info' => 'server-info',
		'Creatures' => 'monsters',
		'Spells' => 'spells',
		'Commands' => 'commands',
	],
	MENU_CATEGORY_SHOP => [
		'Buy Lunari' => 'coins',
		'VIP' => 'vip',
		'Founder Packs' => 'founder',
		'Where Your Money Goes' => 'where-your-money-goes',
	],
];
