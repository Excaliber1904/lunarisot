<?php
// "Anti-Bot" and "Economy" in the admin panel's side menu (admin-pages/antibot.php, economy.php).
defined('MYAAC') or die('Direct access not allowed!');

global $menus;
$menus[] = ['name' => 'Anti-Bot', 'icon' => 'user-secret', 'order' => 26, 'link' => 'antibot'];
$menus[] = ['name' => 'Economy', 'icon' => 'chart-line', 'order' => 27, 'link' => 'economy'];

return true;
