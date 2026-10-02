<?php
// /outfit: outfit and mount pictures, drawn by us and animated (lunaris-site/lib/Outfit.php; the setting
// core.outfit_images_url points here). Answered before the page router, like the client's /client/hints, so it never
// renders a page and also works while the site is closed for maintenance.
defined('MYAAC') or die('Direct access not allowed!');

$lunarisOutfitPath = parse_url($_SERVER['REQUEST_URI'] ?? '', PHP_URL_PATH) ?? '';
if (preg_match('#^/+(index\.php/+)?outfit/?$#', $lunarisOutfitPath)) {
	require_once PLUGINS . 'lunaris-site/lib/Outfit.php';
	\LunarisSite\Outfit::serve();
}
unset($lunarisOutfitPath);

return true;
