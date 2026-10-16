<?php
/**
 * Change info
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */

use MyAAC\Models\Account;

defined('MYAAC') or die('Direct access not allowed!');

$title = 'Change Info';
require __DIR__ . '/base.php';

if(!$logged) {
	return;
}

csrfProtect();

if(setting('core.account_country'))
	require SYSTEM . 'countries.conf.php';

$account = Account::find($account_logged->getId());

$show_form = true;
$new_rlname = isset($_POST['info_rlname']) ? htmlspecialchars(stripslashes($_POST['info_rlname'])) : '';
$new_location = isset($_POST['info_location']) ? htmlspecialchars(stripslashes($_POST['info_location'])) : '';
$new_country = isset($_POST['info_country']) ? htmlspecialchars(stripslashes($_POST['info_country'])) : '';
if(isset($_POST['changeinfosave']) && $_POST['changeinfosave'] == 1) {
	if(setting('core.account_country') && !isset($config['countries'][$new_country])) {
		$errors[] = 'Please pick your country.'; // TibiaOT (wording review W-16 (d))
	}

	// TibiaOT (owner, 2026-10-04: "make sure we have this covered so players cant just immitate staff or create offenssive
	// names"): the real name and the location show on the character pages, so they follow the name rules too (admins may)
	if(!admin() && function_exists('tibiaot_name_filter')) {
		if($new_rlname !== '' && ($tibiaotRefused = tibiaot_name_filter(html_entity_decode($new_rlname, ENT_QUOTES))) !== null) {
			$errors[] = 'Real Name: ' . $tibiaotRefused;
		}
		if($new_location !== '' && ($tibiaotRefused = tibiaot_name_filter(html_entity_decode($new_location, ENT_QUOTES))) !== null) {
			$errors[] = $tibiaotRefused === \LunarisSite\NameFilter::STAFF_MESSAGE
				? 'Location: this looks like a staff title (GM, CM, God, Admin, Support ...). Please write another one.'
				: "Location: this isn't allowed. Please write another one.";
		}
	}

	if(empty($errors)) {
		//save data from form
		$account->rlname = $new_rlname;
		$account->location = $new_location;
		$account->country = $new_country;
		$account->save();

		$log = 'Changed Real Name to <b>' . $new_rlname . '</b>, Location to <b>' . $new_location . '</b>';
		if(setting('core.account_country')) {
			$log .= ' and Country to <b>' . $config['countries'][$new_country] . '</b>';
		}
		$log .= '.';

		tibiaot_log_action($account_logged, $log); // LunarisOT: a failed history line never stops the page (the quality backlog chat, 2026-10-15; Astra review 04, round 3, (3))
		$twig->display('success.html.twig', array(
			'title' => 'Public Information Changed',
			'description' => 'Your public information has been changed.'
		));
		$show_form = false;
	}
	else {
		$twig->display('error_box.html.twig', array('errors' => $errors));
	}
}

//show form
if($show_form) {
	$account_rlname = $account->rlname;
	$account_location = $account->location;
	if (setting('core.account_country')) {
		$account_country = $account->country;

		$countries = array();
		foreach (array('pl', 'se', 'br', 'us', 'gb',) as $country)
			$countries[$country] = $config['countries'][$country];

		$countries['--'] = '----------';

		foreach ($config['countries'] as $code => $country)
			$countries[$code] = $country;
	}

	$twig->display('account.change-info.html.twig', array(
		'countries' => $countries ?? [],
		'account_rlname' => $account_rlname,
		'account_location' => $account_location,
		'account_country' => $account_country ?? ''
	));
}
?>
