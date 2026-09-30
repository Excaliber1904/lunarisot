<?php
// "Anti-Bot" in the admin panel's side menu (admin-pages/antibot.php).
defined('MYAAC') or die('Direct access not allowed!');

global $menus;
$menus[] = ['name' => 'Anti-Bot', 'icon' => 'user-secret', 'order' => 26, 'link' => 'antibot'];

return true;
