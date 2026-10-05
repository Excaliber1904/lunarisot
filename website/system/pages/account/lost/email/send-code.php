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

			$accountEMail = $account->getCustomField('email');
			if(_mail($accountEMail, 'Reset your ' . configLua('serverName') . ' password', $mailBody)) {
				$account->setCustomField('email_code', $newCode);
				$account->setCustomField('email_code_time', time()); // TibiaOT (Astra review 03, A-04): it works TIBIAOT_RESET_CODE_HOURS
				$account->setCustomField('email_next', (time() + setting('core.mail_lost_account_interval')));

				$twig->display('success.html.twig', [
					'title' => 'E-mail Sent',
					'description' => 'We sent a link to <b>' . escapeHtml($accountEMail) . '</b>. It should arrive within 15 minutes; check your spam folder too.',
					'custom_buttons' => '',
				]);

				$twig->display('account.back_button.html.twig', [
					'new_line' => true,
					'center' => true,
					'action' => getLink('news'),
				]);

				return;
			}

			$account->setCustomField('email_next', (time() + 60));
			error(tibiaot_mail_failed()); // TibiaOT (wording review W-16f): no file path for players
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
