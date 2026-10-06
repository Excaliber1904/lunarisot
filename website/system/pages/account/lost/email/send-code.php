<?php
defined('MYAAC') or die('Direct access not allowed!');

csrfProtect();

require __DIR__ . '/../base.php';

$title = 'Lost Account';

$email = $_POST['email'] ?? '';
$nick = $_POST['nick'] ?? '';

$player = new OTS_Player();
$account = new OTS_Account();
$player->find($nick);
if($player->isLoaded()) {
	$account = $player->getAccount();
}

if($account->isLoaded()) {
	if($account->getCustomField('email_next') < time()) {
		if($account->getEMail() == $email) {
			$newCode = generateRandomString(30, true, false, true);
			$mailBody = $twig->render('mail.account.lost.code.html.twig', [
				'newCode' => $newCode,
				'account' => $account,
				'nick' => $nick,
				'hours' => TIBIAOT_RESET_CODE_HOURS, // TibiaOT (Astra review 03, A-04): how long the link works
			]);

			// TibiaOT (Astra review 03, round 2, A-04): the code (with its send time: it works TIBIAOT_RESET_CODE_HOURS) is stored
			// before the e-mail goes out, and only while the account's address is still the one checked above, which the e-mail
			// goes to. It was stored after the e-mail was sent: a new address confirmed during a slow e-mail (Change E-mail ends
			// unused codes) left the old mailbox a working code.
			// (round 3, A-13: the wait before another e-mail starts in the same update, so requests sent at once get one e-mail)
			if(!tibiaot_store_reset_code((int)$account->getId(), (string)$email, $newCode)) {
				if((int)$account->getCustomField('email_next') >= time()) {
					lostAccountWriteCooldown($nick, (int)$account->getCustomField('email_next')); // another request just sent one
				}
				else {
					$errors[] = "That is not the e-mail address of <b>" . escapeHtml($nick) . "</b>'s account."; // it changed meanwhile
				}
			}
			else if(_mail($email, 'Reset your ' . configLua('serverName') . ' password', $mailBody)) {
				$twig->display('success.html.twig', [
					'title' => 'E-mail Sent',
					'description' => 'We sent a link to <b>' . escapeHtml($email) . '</b>. It should arrive within 15 minutes; check your spam folder too.',
					'custom_buttons' => '',
				]);

				$twig->display('account.back_button.html.twig', [
					'new_line' => true,
					'center' => true,
					'action' => getLink('news'),
				]);

				return;
			}
			else {
				tibiaot_drop_reset_code((int)$account->getId(), $newCode); // the e-mail with it did not go out (round 3, A-13: only this code)
				error(tibiaot_mail_failed()); // TibiaOT (wording review W-16f): no file path for players
			}
		}
		else {
			$errors[] = "That is not the e-mail address of <b>" . escapeHtml($nick) . "</b>'s account.";
		}
	}
	else {
		lostAccountWriteCooldown($nick, (int)$account->getCustomField('email_next'));
	}
}
else {
	$errors[] =  "There is no character named <b>" . escapeHtml($nick) . "</b>.";
}

if (!empty($errors)) {
	$twig->display('error_box.html.twig', [
		'errors' => $errors,
	]);
}

$twig->display('account.back_button.html.twig', [
	'new_line' => true,
	'center' => true,
	'action' => getLink('account/lost/step-1') . '?action=email&nick=' . urlencode($nick),
]);
