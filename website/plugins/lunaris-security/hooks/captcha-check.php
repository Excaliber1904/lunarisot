<?php
// Sign-up: the robot check must be solved before MyAAC creates the account. A failed check is one more error on the
// form (returning false here would end the page without the form).
defined('MYAAC') or die('Direct access not allowed!');

require_once PLUGINS . 'lunaris-security/lib/Captcha.php';
global $errors;
$lunarisCaptcha = \LunarisSecurity\Captcha::verify($_POST[\LunarisSecurity\Captcha::FIELD] ?? null);
if ($lunarisCaptcha !== true) {
	$errors['captcha'] = $lunarisCaptcha;
}
unset($lunarisCaptcha);

return true;
