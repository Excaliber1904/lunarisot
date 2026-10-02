<?php
// The robot check on the sign-up form, just above the submit button (lib/Captcha.php).
defined('MYAAC') or die('Direct access not allowed!');

require_once PLUGINS . 'lunaris-security/lib/Captcha.php';
echo '<tr><td colspan="2" style="padding: 8px 0;">' . \LunarisSecurity\Captcha::widget() . '</td></tr>';

return true;
