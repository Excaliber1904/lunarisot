<?php
// The robot check on the sign-up form, just above the submit button (lib/Captcha.php). A block of its own: the theme's
// form (templates/tibiacom/account.create.html.twig) is not a table, and a table row here broke out of its box.
defined('MYAAC') or die('Direct access not allowed!');

require_once PLUGINS . 'lunaris-security/lib/Captcha.php';
echo '<div class="lx-captcha">' . \LunarisSecurity\Captcha::widget() . '</div>';

return true;
