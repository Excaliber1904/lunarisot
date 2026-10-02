<?php
$config['menu_default_links_color'] = '#ffffff';

// LunarisOT: the menu shows these names as text (index.php), each with an item sprite
$config['menu_categories'] = [
	MENU_CATEGORY_NEWS => ['id' => 'news', 'name' => 'News'],
	MENU_CATEGORY_ACCOUNT => ['id' => 'account', 'name' => 'Account'],
	MENU_CATEGORY_COMMUNITY => ['id' => 'community', 'name' => 'Community'],
	MENU_CATEGORY_FORUM => ['id' => 'forum', 'name' => 'Forum'],
	MENU_CATEGORY_LIBRARY => ['id' => 'library', 'name' => 'Library'],
	MENU_CATEGORY_SHOP => ['id' => 'shops', 'name' => 'Shop'],
];

$config['menus'] = require __DIR__ . '/menus.php';
