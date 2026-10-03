<?php
/**
 * Lost account
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');
$title = 'Lost Account';

if(!setting('core.mail_enabled')) {
	// TibiaOT (Phase 5): MyAAC's line here was a dead end ("Account maker is not configured to send e-mails ...
	// Contact with admin"); until mail is set up (deploy/WEBSITE-PLAN.md D-W4) it says what to do instead. The address
	// comes from its one place (config.lua ownerEmail), with the site's one fallback while it is empty (D-W14,
	// plugins/lunaris-site/lib/Contact.php).
	$contact = class_exists(\LunarisSite\Contact::class) ? \LunarisSite\Contact::emailHtml() : 'our support e-mail (coming before the launch)';
	echo '<div class="lx-note"><b>Password resets by e-mail are not switched on yet.</b> Lost your password? Write to ' . $contact
		. ' from your account&#039;s e-mail address and name one of your characters: staff will help you. Staff never ask for your password.</div>'
		// TibiaOT (polish): the ways on
		. '<p class="lx-buttonrow"><a class="lx-btn lx-btn--gold" href="' . htmlspecialchars(getLink('account/manage')) . '">Back to Log In</a>'
		. '<a class="lx-btn" href="' . htmlspecialchars(getLink('account/create')) . '">Create Account</a></p>';
	return;
}

$twig->display('account/lost/form.html.twig');
