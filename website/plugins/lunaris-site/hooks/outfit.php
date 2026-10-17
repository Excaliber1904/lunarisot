<?php
// /outfit: outfit and mount pictures, drawn by us and animated (lunaris-site/lib/Outfit.php; the setting
// core.outfit_images_url points here). Answered before the page router, like the client's /client/hints, so it never
// renders a page and also works while the site is closed for maintenance.
defined('MYAAC') or die('Direct access not allowed!');

$lunarisOutfitPath = parse_url($_SERVER['REQUEST_URI'] ?? '', PHP_URL_PATH) ?? '';
// LunarisOT (cloud T4-14): only the address the site builds (Outfit::url(), core.outfit_images_url '/outfit'), the one
// nginx's limit counts ("~^/outfit"): /index.php/outfit and //outfit were drawn here unlimited
if (preg_match('#^/outfit/?$#', $lunarisOutfitPath)) {
	require_once PLUGINS . 'lunaris-site/lib/Outfit.php';
	\LunarisSite\Outfit::serve();
}
unset($lunarisOutfitPath);

return true;
