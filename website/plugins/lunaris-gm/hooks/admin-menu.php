<?php
// "Anti-Bot", "Economy" and "Hall of Fame" in the admin panel's side menu (admin-pages/antibot.php, economy.php, halloffame.php).
defined('MYAAC') or die('Direct access not allowed!');

global $menus;
$menus[] = ['name' => 'Anti-Bot', 'icon' => 'user-secret', 'order' => 26, 'link' => 'antibot'];
$menus[] = ['name' => 'Economy', 'icon' => 'chart-line', 'order' => 27, 'link' => 'economy'];
$menus[] = ['name' => 'Hall of Fame', 'icon' => 'trophy', 'order' => 28, 'link' => 'halloffame'];

return true;
