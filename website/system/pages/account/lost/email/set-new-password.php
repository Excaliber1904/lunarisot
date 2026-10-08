<?php
defined('MYAAC') or die('Direct access not allowed!');

csrfProtect();

$title = 'Lost Account';

$newPassword = $_POST['password'] ?? '';
$passwordRepeat = $_POST['password_repeat'] ?? '';
$code = $_POST['code'] ?? '';
$character = $_POST['character'] ?? '';

if(empty($code) || empty($character)) {
	$errors[] = 'Please enter the code from the e-mail and a character name.';

	$twig->display('error_box.html.twig', [
		'errors' => $errors,
	]);

	$twig->display('account/lost/check-code.html.twig', [
		'code' => $code,
		'character' => $character,
	]);

	$twig->display('account.back_button.html.twig', [
		'new_line' => true,
		'center' => true,
		'action' => getLink('account/lost/check-code')
	]);

	return;
}

if (empty($newPassword) || empty($passwordRepeat)) {
	$errors[] = 'Please type the new password twice.';

	$twig->display('error_box.html.twig', [
		'errors' => $errors,
	]);

	$twig->display('account/lost/check-code.finish.html.twig', [
		'character' => $character,
		'code' => $code,
	]);

	return;
}

$player = new OTS_Player();
$account = new OTS_Account();
$player->find($character);
if($player->isLoaded()) {
	$account = $player->getAccount();
}

$passwordFailed = false;

if($account->isLoaded()) {
	// TibiaOT: exact, not loose ==; at most TIBIAOT_RESET_CODE_HOURS old (Astra review 03, A-04); code and time in one read (round 3)
	if(tibiaot_reset_code_valid((int)$account->getId(), is_string($code) ? $code : '')) {
		if ($newPassword == $passwordRepeat) {
			if (Validator::password($newPassword)) {

				$hooks->trigger(HOOK_ACCOUNT_LOST_EMAIL_SET_NEW_PASSWORD_POST);

				// TibiaOT (Astra review 03, round 3, A-04): the code is used up first, in one update that checks it and its age
				// again; a second request with the same code, or one replaced or ended meanwhile, sets nothing
				if (empty($errors) && !tibiaot_take_reset_code((int)$account->getId(), (string)$code)) {
					$errors[] = 'That code is not right, or it has expired.';
				}

				if (empty($errors)) {
					$tmp_new_pass = $newPassword;
					if (USE_ACCOUNT_SALT) {
						$salt = generateRandomString(10, false, true, true);
						$tmp_new_pass = $salt . $newPassword;
						$account->setCustomField('salt', $salt);
					}

					$account->setPassword(encrypt($tmp_new_pass));
					$account->save();
					$gameLoginsEnded = tibiaot_end_game_logins((int)$account->getId(), 'lost account by e-mail'); // TibiaOT: remembered devices and game sessions end
					tibiaot_log_action($account, 'Password reset with the link from the e-mail.'); // TibiaOT (Astra review 03, B-01): in the account's history, as Change Password is; never stops the page (Astra review 04, round 3, A-15)

					$mailBody = $twig->render('mail.account.lost.new-password.html.twig', [
						'account' => $account,
					]);

					// TibiaOT: the e-mail says the password changed, never what it is (mail.account.lost.new-password.html.twig)
					$statusMsg = '';
					if (_mail($account->getCustomField('email'), 'Your ' . configLua('serverName') . ' password was reset', $mailBody)) {
						$statusMsg = '<br /><small>You can log in with your new password now. We sent a note about the change to your e-mail address.</small>';
					} else {
						$statusMsg = '<br /><p class="error">You can log in with your new password now, but the e-mail about the change could not be sent.</p>'; // TibiaOT (wording review W-16f): no file path for players
					}
					if (!$gameLoginsEnded) {
						$statusMsg .= '<p class="error">' . tibiaot_game_logins_not_ended(false) . '</p>'; // TibiaOT (Astra review 04, round 2, A-09)
					}

					$twig->display('account/lost/finish.new-password.html.twig', [
						'statusMsg' => $statusMsg,
					]);
				}
			} else {
				$passwordFailed = true;
				$errors[] = Validator::getLastError();
			}
		}
		else {
			$passwordFailed = true;
			$errors[] = "The two passwords don't match.";
		}
	}
	else {
		$errors[] = 'That code is not right, or it has expired.';
	}
}
else {
	$errors[] = 'There is no such character.';
}

if(!empty($errors)) {
	$twig->display('error_box.html.twig', [
		'errors' => $errors,
	]);

	echo '<br/>';

	$template = 'account/lost/check-code.html.twig';
	if($passwordFailed) {
		$template = 'account/lost/check-code.finish.html.twig';
	}

	$twig->display($template, [
		'code' => $code,
		'character' => $character,
	]);
}
