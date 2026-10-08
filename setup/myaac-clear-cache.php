<?php
// Clears MyAAC's file cache (settings, status, twig, menus). Run after changing settings in the database.
// TIBIAOT_WEB overrides the website folder (the VPS installer sets it).
$web = getenv('TIBIAOT_WEB') ?: __DIR__ . '/../website';
chdir($web);
require 'common.php';
require SYSTEM . 'functions.php';
require SYSTEM . 'init.php';

clearCache();

// LunarisOT (the reward wall chat, 2026-10-08): nor what MyAAC knows of the database's tables and columns (an hour's
// cache for hasTable/hasColumn, OTS_DB_MySQL), so a column that setup/myaac-bootstrap.php or the game just added (the
// death lists' summon columns) was not read for up to an hour: MyAAC's own switch drops it when this script ends.
$db->setClearCacheAfter(true);

// clearCache() does not cover the per-template menu cache (10 min TTL).
$cache = \MyAAC\Cache\Cache::getInstance();
if ($cache->enabled()) {
	foreach (glob(TEMPLATES . '*', GLOB_ONLYDIR) as $dir) {
		$cache->delete('template_menus_' . basename($dir));
	}
}
echo "MyAAC cache cleared.\n";
