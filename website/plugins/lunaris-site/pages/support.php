<?php
/**
 * /support: how to get help (website chat 2, Part 2; lib/Support.php): our promise, six topic tiles, the ways to reach
 * us, the FAQ with a search box (the same list as /faq) and how to tell real staff. The e-mail and Discord come from
 * their one place each (lib/Contact.php, deploy/OWNER-INPUTS.md).
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisSite\Support;

require_once PLUGINS . 'lunaris-site/lib/bootstrap.php';

$title = 'Support';

echo (static fn(): string => Support::page())();
