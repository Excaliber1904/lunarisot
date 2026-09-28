<?php
// "Payments" in the admin panel's side menu (admin-pages/payments.php).
defined('MYAAC') or die('Direct access not allowed!');

global $menus;
$menus[] = ['name' => 'Payments', 'icon' => 'coins', 'order' => 25, 'link' => 'payments'];

return true;
