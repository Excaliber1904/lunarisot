<?php
// GET /suggest-name: one character name idea for the sign-up and Create Character pages (lib/NameIdeas.php), as JSON.
// Answered before the page router, like /outfit; nginx limits it per address (deploy/linux/install.sh).
defined('MYAAC') or die('Direct access not allowed!');

$lunarisNamePath = parse_url($_SERVER['REQUEST_URI'] ?? '', PHP_URL_PATH) ?? '';
if (preg_match('#^/+(index\.php/+)?suggest-name/?$#', $lunarisNamePath)) {
	require_once PLUGINS . 'lunaris-site/lib/NameIdeas.php';
	\LunarisSite\NameIdeas::serve();
}
unset($lunarisNamePath);

return true;
