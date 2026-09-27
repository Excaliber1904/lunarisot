<?php
// Clears MyAAC's file cache (settings, status, twig, menus). Run after changing settings in the database.
// TIBIAOT_WEB overrides the website folder (the VPS installer sets it).
$web = getenv('TIBIAOT_WEB') ?: __DIR__ . '/../website';
chdir($web);
require 'common.php';
require SYSTEM . 'functions.php';
require SYSTEM . 'init.php';

clearCache();

// clearCache() does not cover the per-template menu cache (10 min TTL).
$cache = \MyAAC\Cache\Cache::getInstance();
if ($cache->enabled()) {
	foreach (glob(TEMPLATES . '*', GLOB_ONLYDIR) as $dir) {
		$cache->delete('template_menus_' . basename($dir));
	}
}
echo "MyAAC cache cleared.\n";
