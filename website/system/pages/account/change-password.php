<?php
/**
 * Change password
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');

$title = 'Change Password';
require __DIR__ . '/base.php';

if(!$logged) {
	return;
}

csrfProtect();

$new_password = $_POST['new_password'] ?? null;
$new_password_confirm = $_POST['new_password_confirm'] ?? null;
$old_password = $_POST['old_password'] ?? null;
if(is_null($new_password) && is_null($new_password_confirm) && is_null($old_password)) {
	$twig->display('account.change-password.html.twig');
}
else {
	// TibiaOT (wording review W-16 (c)): plain words that say what to do
	if(empty($new_password) || empty($new_password_confirm) || empty($old_password)){
		$errors[] = 'Please fill in every field.';
	}

	if($new_password != $new_password_confirm) {
		$errors[] = "The two new passwords don't match.";
	}

	if(empty($errors)) {
		if(!Validator::password($new_password)) {
			$errors[] = Validator::getLastError();
		}

		/** @var OTS_Account $account_logged */
		$old_password_hashed = encrypt((USE_ACCOUNT_SALT ? $account_logged->getCustomField('salt') : '') . $old_password);
		if(!hash_equals((string)$account_logged->getPassword(), $old_password_hashed)) { // TibiaOT: exact, not loose !=
			$errors[] = 'Your current password is not right.';
		}
		else if ($old_password == $new_password) {
			$errors[] = 'The new password must differ from the current one.';
		}

		$hooks->trigger(HOOK_ACCOUNT_CHANGE_PASSWORD_POST);
	}

	if(!empty($errors)){
		//show errors
		$twig->display('error_box.html.twig', array('errors' => $errors));

		//show form
		$twig->display('account.change-password.html.twig');
	}
	else {
		if(USE_ACCOUNT_SALT) {
			$salt = generateRandomString(10, false, true, true);
			$new_password = $salt . $new_password;
			$account_logged->setCustomField('salt', $salt);
		}

		$new_password = encrypt($new_password);
		$account_logged->setPassword($new_password);
		$account_logged->save();
		// TibiaOT: remembered devices and game sessions end, right after the save (Astra review 04, round 2: the log line
		// came first, so a database error there skipped the logout and kept the new password; the resets end them first)
		$gameLoginsEnded = tibiaot_end_game_logins((int)$account_logged->getId(), 'change password');
		tibiaot_log_action($account_logged, 'Account password changed.'); // TibiaOT: never stops the page (Astra review 04, round 3, A-15)

		$message = '';
		if(setting('core.mail_enabled') && setting('core.mail_send_when_change_password')) {
			$mailBody = $twig->render('mail.password_changed.html.twig', array(
				'ip' => get_browser_real_ip(),
			));

			// TibiaOT (wording review W-23): the subject says what happened
			if(_mail($account_logged->getEMail(), 'Your ' . $config['lua']['serverName'] . ' password was changed', $mailBody)) {
				// TibiaOT: the e-mail says the password changed, never what it is (mail.password_changed.html.twig)
				$message = '<br/><small>We sent a note about the change to <b>' . escapeHtml($account_logged->getEMail()) . '</b>.</small>';
			}
			else {
				// the password is changed all the same, so nothing to try again (W-16f: no file path for players)
				$message = '<br/><p class="error">We could not send the e-mail about the change.</p>';
			}
		}

		// TibiaOT (wording review W-16 (c)): true, tibiaot_end_game_logins() above; when it could not end them all, the page
		// says so and where to finish it (Astra review 04, round 2, A-09)
		$twig->display('success.html.twig', array(
			'title' => 'Password Changed',
			'description' => ($gameLoginsEnded ? 'Your password is changed. Every remembered device and game login was logged out.'
				: 'Your password is changed. ' . tibiaot_game_logins_not_ended(true)) . $message
		));
		setSession('password', $new_password);
	}
}
