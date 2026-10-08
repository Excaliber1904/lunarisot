<?php
/**
 * Register Account
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');

$title = 'Recovery Key'; // TibiaOT (wording review W-15): "Register Account" read as if the account were not made yet
require __DIR__ . '/base.php';

if(!$logged) {
	return;
}

csrfProtect();

$_POST['reg_password'] = $_POST['reg_password'] ?? '';
$reg_password = encrypt((USE_ACCOUNT_SALT ? $account_logged->getCustomField('salt') : '') . $_POST['reg_password']);
$old_key = $account_logged->getCustomField("key");

if(isset($_POST['registeraccountsave']) && $_POST['registeraccountsave'] == "1") {
	if(hash_equals((string)$account_logged->getPassword(), (string)$reg_password)) { // TibiaOT: exact, not loose ==
		$keyStored = false;
		if(empty($old_key)) {
			$new_rec_key = generateRandomString(10, false, true, true);
			// TibiaOT (Astra review 03, round 3, B-12): stored only while the account has no key (one conditional update). Two
			// requests at once both found none, and the first page showed a key the second had already replaced.
			$storeKey = $db->prepare("UPDATE `accounts` SET `key` = ? WHERE `id` = ? AND `key` = ''");
			$storeKey->execute([$new_rec_key, (int)$account_logged->getId()]);
			$keyStored = $storeKey->rowCount() === 1;
		}

		if($keyStored) {
			$show_form = false;
			tibiaot_log_action($account_logged, 'Generated recovery key.'); // TibiaOT: never stops the page, which shows the key only once (Astra review 04, round 3, A-15's review)
			$message = '';

			if(setting('core.mail_enabled') && setting('core.mail_send_when_generate_reckey'))
			{
				$mailBody = $twig->render('mail.account.register.html.twig', array(
					'recovery_key' => $new_rec_key
				));
				// TibiaOT (wording review W-24): the subject says what the e-mail is
				if(_mail($account_logged->getEMail(), 'Your ' . $config['lua']['serverName'] . ' recovery key', $mailBody))
					$message = '<p><small>We also sent it to <b>' . escapeHtml($account_logged->getEMail()) . '</b>.</small></p>';
				else
					// the key is made and shown here, so nothing to try again (W-16f: no file path for players)
					$message = '<p class="error">We could not send the e-mail with your key, so write it down now.</p>';
			}
			// TibiaOT (wording review W-15)
			$twig->display('success.html.twig', array(
				'title' => 'Your Recovery Key',
				'description' => '<p>Write this key down and keep it somewhere safe, away from this computer:</p><p style="font-size: 24px"><b>' . $new_rec_key . '</b></p><p>It lets you set a new password and e-mail address if you ever lose them. We show it only this once.</p>' . $message
			));
		}
		else
			$errors[] = 'Your account already has a recovery key.';
	}
	else
		$errors[] = 'That password is not right.';
}

if($show_form) {
	if(!empty($errors)) {
		//show errors
		$twig->display('error_box.html.twig', array('errors' => $errors));
	}

	//show form
	$twig->display('account.generate_recovery_key.html.twig');
}
