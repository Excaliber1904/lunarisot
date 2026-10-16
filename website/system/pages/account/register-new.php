<?php
/**
 * Register Account New
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');

$title = 'Register Account';
require __DIR__ . '/base.php';

if(!$logged) {
	return;
}

csrfProtect();

if(isset($_POST['reg_password']))
	$reg_password = encrypt((USE_ACCOUNT_SALT ? $account_logged->getCustomField('salt') : '') . $_POST['reg_password']);

$reckey = $account_logged->getCustomField('key');
if((!setting('core.account_generate_new_reckey') || !setting('core.mail_enabled')) || empty($reckey)) {
	$errors[] = "New recovery keys can't be made here."; // TibiaOT (wording review W-15)
	$twig->display('error_box.html.twig', array('errors' => $errors));
}
else
{
	$points = $account_logged->getCustomField(setting('core.donate_column'));
	if(isset($_POST['registeraccountsave']) && $_POST['registeraccountsave'] == '1')
	{
		if(hash_equals((string)$account_logged->getPassword(), (string)$reg_password)) // TibiaOT: exact, not loose ==
		{
			if($points >= setting('core.account_generate_new_reckey_price'))
			{
				$show_form = false;
				$new_rec_key = generateRandomString(10, false, true, true);

				$mailBody = $twig->render('mail.account.register.html.twig', array(
					'recovery_key' => $new_rec_key
				));

				if(_mail($account_logged->getEMail(), 'Your ' . $config['lua']['serverName'] . ' recovery key', $mailBody)) // TibiaOT (W-24)
				{
					$account_logged->setCustomField('key', $new_rec_key);
					$account_logged->setCustomField(setting('core.donate_column'), $account_logged->getCustomField(setting('core.donate_column')) - setting('core.account_generate_new_reckey_price'));
					tibiaot_log_action($account_logged, 'Generated new recovery key for ' . setting('core.account_generate_new_reckey_price') . ' premium points.'); // LunarisOT: a failed history line never stops the page, which shows the key only once (the quality backlog chat, 2026-10-15; the sweep of Astra review 04, round 3, (3))
					$message = '<br />Your recovery key was sent on email address <b>'.$account_logged->getEMail().'</b> for '.setting('core.account_generate_new_reckey_price').' premium points.';
				}
				else
					// TibiaOT (wording review W-16f): no file path for players
					$message = '<p class="error">' . tibiaot_mail_failed('We could not send the e-mail with your new key, so it was not changed.') . '</p>';

				$twig->display('success.html.twig', array(
					'title' => 'Account Registered',
					'description' => '<ul>' . $message . '</ul>'
				));
			}
			else
				$errors[] = 'You need ' . setting('core.account_generate_new_reckey_price') . ' premium points to generate new recovery key. You have <b>'.$points.'<b> premium points.';
		}
		else
			$errors[] = 'Wrong password to account.';
	}

	//show errors if not empty
	if(!empty($errors)) {
		$twig->display('error_box.html.twig', array('errors' => $errors));
	}

	if($show_form)
	{
		//show form
		$twig->display('account.generate_new_recovery_key.html.twig', array(
			'points' => $points
		));
	}
}
