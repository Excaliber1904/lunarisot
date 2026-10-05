<?php
/**
 * Create account
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */

use MyAAC\CreateCharacter;
use MyAAC\Models\AccountAction;
use MyAAC\Models\AccountEmailVerify;

defined('MYAAC') or die('Direct access not allowed!');
$title = 'Create Account';

if (setting('core.account_country'))
	require SYSTEM . 'countries.conf.php';

if($logged)
{
	echo 'You are logged in. To make another account, log out first.'; // TibiaOT (owner, 2026-10-04: plain words)
	return;
}

csrfProtect();

if(setting('core.account_create_character_create')) {
	$createCharacter = new CreateCharacter();
}

$account_type = 'number';
if (config('account_login_by_email')) {
	$account_type = 'Email Address';
}
else {
	if(USE_ACCOUNT_NAME) {
		$account_type = 'name';
	}
}

$errors = array();
$save = isset($_POST['save']) && $_POST['save'] == 1;
if($save)
{
	$cooldown = setting('core.account_create_ip_block_cooldown');;
	if ($cooldown > 0) {
		$accountAction = AccountAction::where('ip', get_browser_real_ip())->where('action', 'Account created.')->where('date', '>=', time() - ($cooldown * 60))->first();

		if ($accountAction) {
			$minute = ($cooldown > 1 ? 'minutes' : 'minute');
			$errors['account'] = "You have to wait $cooldown $minute before creating another account.";
		}
	}

	if(!config('account_login_by_email')) {
		if(USE_ACCOUNT_NAME) {
			$account_name = $_POST['account'];
		}
		else {
			$account_id = $_POST['account'];
		}
	}

	$email = $_POST['email'];
	$password = $_POST['password'];
	$password_confirm = $_POST['password_confirm'];

	// account
	if(!config('account_login_by_email')) {
		if (isset($account_id)) {
			if (!Validator::accountId($account_id)) {
				$errors['account'] = Validator::getLastError();
			}
		} else if (!Validator::accountName($account_name))
			$errors['account'] = Validator::getLastError();
	}

	// email
	if(!Validator::email($email))
		$errors['email'] = Validator::getLastError();

	// country
	$country = '';
	if (setting('core.account_country'))
	{
		$country = $_POST['country'];
		// TibiaOT (wording review W-11): the sign-up messages in plain words that say what to do
		if(!isset($country))
			$errors['country'] = 'Please pick your country.';
		elseif(!isset($config['countries'][$country]))
			$errors['country'] = 'Please pick your country.';
	}

	// password
	if(empty($password)) {
		$errors['password'] = 'Please enter the password for your new account.';
	}
	elseif($password != $password_confirm) {
		$errors['password'] = "The two passwords don't match.";
	}
	else if(!Validator::password($password)) {
		$errors['password'] = Validator::getLastError();
	}

	// check if account name is not equal to password
	if(!config('account_login_by_email') && USE_ACCOUNT_NAME && strtoupper($account_name) == strtoupper($password)) {
		$errors['password'] = 'Password may not be the same as account name.';
	}

	if(setting('core.account_mail_unique'))
	{
		$test_email_account = new OTS_Account();
		$test_email_account->findByEMail($email);
		if($test_email_account->isLoaded())
			$errors['email'] = 'An account with this e-mail address already exists. Log in, or use Lost Account if you forgot your password.';
	}

	$account_db = new OTS_Account();
	if (config('account_login_by_email')) {
		$account_db->findByEMail($email);
	}
	else {
		if(USE_ACCOUNT_NAME) {
			$account_db->find($account_name);
		}
		else {
			$account_db->load($account_id);
		}
	}

	if($account_db->isLoaded()) {
		if (config('account_login_by_email') && !setting('core.account_mail_unique')) {
			$errors['account'] = 'An account with this e-mail address already exists. Log in, or use Lost Account if you forgot your password.';
		}
		else if (!config('account_login_by_email')) {
			if (USE_ACCOUNT_NAME)
				$errors['account'] = 'An account with this name already exists.';
			else
				$errors['account'] = 'An account with this number already exists.';
		}
	}

	if(!isset($_POST['accept_rules']) || $_POST['accept_rules'] !== 'true')
		$errors['accept_rules'] = 'Please tick the box to agree to the Server Rules.';

	$params = array(
		'account' => $account_db,
		'email' => $email,
		'country' => $country,
		'password' => $password,
		'password_confirm' => $password_confirm,
		'accept_rules' => isset($_POST['accept_rules']) && $_POST['accept_rules'] === 'true',
	);

	if (!config('account_login_by_email')) {
		if (USE_ACCOUNT_NAME) {
			$params['account_name'] = $_POST['account'];
		} else {
			$params['account_id'] = $_POST['account'];
		}
	}

	/**
	 * two hooks for compatibility
	 */
	$hooks->trigger(HOOK_ACCOUNT_CREATE_AFTER_SUBMIT, $params);
	if (!$hooks->trigger(HOOK_ACCOUNT_CREATE_POST, $params)) {
		return;
	}

	if(setting('core.account_create_character_create')) {
		$character_name = isset($_POST['name']) ? trim(stripslashes($_POST['name'])) : null;
		$character_sex = isset($_POST['sex']) ? (int)$_POST['sex'] : null;
		$character_vocation = isset($_POST['vocation']) ? (int)$_POST['vocation'] : null;
		$character_town = isset($_POST['town']) ? (int)$_POST['town'] : null;

		$createCharacter->check($character_name, $character_sex, $character_vocation, $character_town, $errors);
	}

	if(empty($errors))
	{
		$hasBeenCreatedByEMail = false;

		$new_account = new OTS_Account();
		if (config('account_login_by_email')) {
			$new_account->createWithEmail($email);
			$hasBeenCreatedByEMail = true;
		}
		else {
			if(USE_ACCOUNT_NAME)
				$new_account->create($account_name);
			else
				$new_account->create(NULL, $account_id);
		}

		if(USE_ACCOUNT_SALT)
		{
			$salt = generateRandomString(10, false, true, true);
			$password = $salt . $password;
		}

		$new_account->setPassword(encrypt($password));
		$new_account->setEMail($email);

		$settingAccountPremiumDays = setting('core.account_premium_days');
		if($settingAccountPremiumDays && $settingAccountPremiumDays > 0) {
			$new_account->setPremDays($settingAccountPremiumDays);
		}

		$new_account->save();

		$hooks->trigger(HOOK_ACCOUNT_CREATE_AFTER_SAVED, ['account' => $new_account]);

		if(USE_ACCOUNT_SALT)
			$new_account->setCustomField('salt', $salt);

		$new_account->setCustomField('created', time());
		$new_account->logAction('Account created.');

		if(setting('core.account_country')) {
			$new_account->setCustomField('country', $country);
		}

		$accountDefaultPremiumPoints = setting('core.account_premium_points');
		if($accountDefaultPremiumPoints > 0) {
			$new_account->setCustomField('premium_points', $accountDefaultPremiumPoints);
		}

		$accountDefaultCoins = setting('core.account_coins');
		if(HAS_ACCOUNT_COINS && $accountDefaultCoins > 0) {
			$new_account->setCustomField('coins', $accountDefaultCoins);
		}

		$accountDefaultCoinsTransferable = setting('core.account_coins_transferable');
		if((HAS_ACCOUNT_COINS_TRANSFERABLE || HAS_ACCOUNT_TRANSFERABLE_COINS) && $accountDefaultCoinsTransferable > 0) {
			$new_account->setCustomField(ACCOUNT_COINS_TRANSFERABLE_COLUMN, $accountDefaultCoinsTransferable);
		}

		$tmp_account = $email;
		if (!config('account_login_by_email')) {
			$tmp_account = (USE_ACCOUNT_NAME ? $account_name : $account_id);
		}

		// TibiaOT (wording review W-12, W-20, W-21): one box after the sign-up that says how to log in and what comes next,
		// with the next steps as buttons (MyAAC said "account Email Address" four times and offered no next step). Shown
		// after the character is made, so it never says the character is ready when it is not. $mailLine: what happened
		// to this sign-up's e-mail, if one was sent.
		$tibiaotCreated = static function (?string $character, string $mailLine) use ($email, $tmp_account, $account_type, $hasBeenCreatedByEMail): array {
			$server = escapeHtml(configLua('serverName'));
			$launchAt = (int)strtotime((string)(config('launch_utc') ?? '')) ?: (int)strtotime('2026-12-12T05:00:00Z');
			$login = $hasBeenCreatedByEMail ? 'your e-mail address, <b>' . escapeHtml($email) . '</b>,'
				: 'your account ' . $account_type . ', <b>' . escapeHtml((string)$tmp_account) . '</b>,';
			return [
				'title' => 'Account Created',
				'description' => '<p><b>Welcome to ' . $server . '!</b> ' . ($character !== null ? 'Your account and your first character, <b>' . escapeHtml($character) . '</b>, are ready.' : 'Your account is ready: log in to make your first character.') . '</p>'
					. '<p>You log in with ' . $login . ' and your password: on this website and in the game.</p>'
					. $mailLine
					. '<p>' . (tibiaot_now() < $launchAt
						? $server . ' opens on ' . (new DateTimeImmutable('@' . $launchAt))->setTimezone(new DateTimeZone('America/New_York'))->format('l, j F Y, \a\t H:i') . ' US Eastern. You can download the client now.'
						: 'Download the client and log in.') . '</p>'
					. '<p>Keep your password to yourself: staff never ask for it.</p>',
				'custom_buttons' => '<p class="lx-buttonrow"><a class="lx-btn lx-btn--gold" href="' . getLink('downloads') . '">Download the Client</a> <a class="lx-btn" href="' . getLink('account/manage') . '">My Account</a></p>',
			];
		};
		$tibiaotMailLine = '';

		if(setting('core.mail_enabled') && setting('core.account_mail_verify'))
		{
			$hash = md5(generateRandomString(16, true, true) . $email);

			AccountEmailVerify::create([
				'account_id' => $new_account->getId(),
				'hash' => $hash,
				'sent_at' => time(),
			]);

			$verify_url = getLink('account/confirm-email/' . $hash);
			$body_html = $twig->render('mail.account.verify.html.twig', array(
				'account' => $tmp_account,
				'verify_url' => generateLink($verify_url, $verify_url, true)
			));

			if(_mail($email, 'Confirm your ' . $config['lua']['serverName'] . ' e-mail address', $body_html))
			{
				$tibiaotMailLine = '<p><b>Before you can log in, confirm your e-mail address:</b> we sent a link to <b>' . escapeHtml($email) . '</b>. No e-mail after a few minutes? Check your spam folder.</p>';
			}
			else
			{
				error(tibiaot_mail_failed('We could not send the e-mail right now, so your account was not made.'));
				$new_account->delete();

				return;
			}
		}
		else
		{
			if(setting('core.account_create_auto_login')) {
				if ($hasBeenCreatedByEMail) {
					$_POST['account_login'] = $email;
				}
				else {
					$_POST['account_login'] = USE_ACCOUNT_NAME ? $account_name : $account_id;
				}

				$_POST['password_login'] = $password_confirm;

				require PAGES . 'account/login.php';
				header('Location: ' . getLink('account/manage'));
			}

			if(setting('core.mail_enabled') && setting('core.account_welcome_mail'))
			{
				$mailBody = $twig->render('account.welcome_mail.html.twig', array(
					'account' => $tmp_account
				));

				// a failed welcome e-mail stops nothing: the account is made (wording review W-16f: no file path)
				$tibiaotMailLine = _mail($email, 'Welcome to ' . $config['lua']['serverName'], $mailBody)
					? '<p>We sent a welcome e-mail to <b>' . escapeHtml($email) . '</b>.</p>'
					: '<p>We could not send the welcome e-mail. Your account is ready all the same.</p>';
			}
		}

		$tibiaotCharacter = null;
		if(setting('core.account_create_character_create')) {
			// character creation; its own "Character Created" box is left out (the Account Created box names the
			// character) and shown only when something went wrong
			ob_start();
			$character_created = $createCharacter->doCreate($character_name, $character_sex, $character_vocation, $character_town, $new_account, $errors);
			$tibiaotCharacterOutput = ob_get_clean();
			if ($character_created) {
				$tibiaotCharacter = (string)$character_name;
			}
			else {
				echo $tibiaotCharacterOutput;
				error('Your account is ready, but your character could not be made. Make one in Account Management: Create Character.');
				error(implode(' ', $errors));
			}
		}

		$twig->display('success.html.twig', $tibiaotCreated($tibiaotCharacter, $tibiaotMailLine));
		return;
	}
}

$country_recognized = null;
if(setting('core.account_country_recognize')) {
	$country_session = getSession('country');
	if($country_session !== false) { // get from session
		$country_recognized = $country_session;
	}
	else {
		ini_set('default_socket_timeout', 5);

		$info = json_decode(@file_get_contents('https://ipinfo.io/' . get_browser_real_ip() . '/geo'), true);
		if(isset($info['country'])) {
			$country_recognized = strtolower($info['country']);
			setSession('country', $country_recognized);
		}
	}
}

if(!empty($errors))
	$twig->display('error_box.html.twig', array('errors' => $errors));

if (setting('core.account_country')) {
	$countries = array();
	foreach (setting('core.account_countries_most_popular') ?? [] as $c)
		$countries[$c] = $config['countries'][$c];

	$countries['--'] = '----------';
	foreach ($config['countries'] as $code => $c)
		$countries[$code] = $c;
}

$twig->display('account.create.js.html.twig');

$params = array(
	'account' => isset($_POST['account']) ? $_POST['account'] : '',
	'email' => isset($_POST['email']) ? $_POST['email'] : '',
	'countries' => isset($countries) ? $countries : null,
	'accept_rules' => isset($_POST['accept_rules']) ? $_POST['accept_rules'] : false,
	'country_recognized' => $country_recognized,
	'country' => isset($country) ? $country : null,
	'errors' => $errors,
	'save' => $save
);

if($save && setting('core.account_create_character_create')) {
	$params = array_merge($params, array(
		'name' => $character_name,
		'sex' => $character_sex,
		'vocation' => $character_vocation,
		'town' => $character_town
	));
}

$twig->display('account.create.html.twig', $params);
