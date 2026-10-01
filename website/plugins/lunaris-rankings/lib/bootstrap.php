<?php
// Loads the LunarisOT rankings plugin classes (highscores and the Hall of Fame). The page pieces (boxes, tables,
// times in the visitor's own zone) are the events plugin's, so every LunarisOT page looks the same.
defined('MYAAC') or die('Direct access not allowed!');

require_once PLUGINS . 'lunaris-events/lib/bootstrap.php';
require_once __DIR__ . '/Kv.php';
require_once __DIR__ . '/Highscores.php';
require_once __DIR__ . '/HallOfFame.php';
require_once __DIR__ . '/MoonHunts.php';
