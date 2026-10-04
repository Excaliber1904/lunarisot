<?php
defined('MYAAC') or die('Direct access not allowed!');

csrfProtect();

$title = 'Lost Account';

$newPassword = $_POST['password'] ?? '';
$passwordRepeat = $_POST['password_repeat'] ?? '';
$code = $_POST['code'] ?? '';
$character = $_POST['character'] ?? '';

if(empty($code) || empty($character)) {
	$errors[] = 'Please enter code from e-mail and name of one character from account.';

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
	$errors[] = 'Please enter both passwords.';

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
	if(hash_equals((string)$account->getCustomField('email_code'), (string)$code)) { // TibiaOT: exact, not loose ==
		if ($newPassword == $passwordRepeat) {
			if (Validator::password($newPassword)) {

				$hooks->trigger(HOOK_ACCOUNT_LOST_EMAIL_SET_NEW_PASSWORD_POST);

				if (empty($errors)) {
					$tmp_new_pass = $newPassword;
					if (USE_ACCOUNT_SALT) {
						$salt = generateRandomString(10, false, true, true);
						$tmp_new_pass = $salt . $newPassword;
						$account->setCustomField('salt', $salt);
					}

					$account->setPassword(encrypt($tmp_new_pass));
					$account->save();
					$account->setCustomField('email_code', '');
					tibiaot_end_game_logins((int)$account->getId(), 'lost account by e-mail'); // TibiaOT: remembered devices and game sessions end

					$mailBody = $twig->render('mail.account.lost.new-password.html.twig', [
						'account' => $account,
					]);

					// TibiaOT: the e-mail says the password changed, never what it is (mail.account.lost.new-password.html.twig)
					$statusMsg = '';
					if (_mail($account->getCustomField('email'), configLua('serverName') . ' - Your password was reset', $mailBody)) {
						$statusMsg = '<br /><small>You can log in with your new password now. We sent a note about the change to your e-mail address.</small>';
					} else {
						$statusMsg = '<br /><p class="error">You can log in with your new password now, but the e-mail about the change could not be sent. For Admin: More info can be found in system/logs/mailer-error.log</p>';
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
			$errors[] = 'Passwords are not the same!';
		}
	}
	else {
		$errors[] = 'Wrong code to change password.';
	}
}
else {
	$errors[] = "Account of this character or this character doesn't exist.";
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
