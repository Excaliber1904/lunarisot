<?php
/**
 * Delete character
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');

$title = 'Delete Character';
require PAGES . 'account/base.php';

if(!$logged) {
	return;
}

csrfProtect();

$player_name = isset($_POST['delete_name']) ? stripslashes($_POST['delete_name']) : null;
$password_verify = isset($_POST['delete_password']) ? $_POST['delete_password'] : null;
$password_verify = encrypt((USE_ACCOUNT_SALT ? $account_logged->getCustomField('salt') : '') . $password_verify);
if(isset($_POST['deletecharactersave']) && $_POST['deletecharactersave'] == 1) {
	// TibiaOT (wording review W-16 (e)): plain words that say what to do
	if(empty($player_name) || empty($password_verify)) {
		$errors[] = 'Please enter the character name and your password.';
	}

	if(empty($errors) && !Validator::characterName($player_name)) {
		$errors[] = "This character name isn't valid.";
	}

	$player = new OTS_Player();
	$player->find($player_name);
	if(empty($errors) && !$player->isLoaded()) {
		$errors[] = 'Character with this name doesn\'t exist.';
	}

	if(empty($errors)) {
		$player_account = $player->getAccount();
		if($account_logged->getId() != $player_account->getId()) {
			$errors[] = 'Character <b>' . $player_name . '</b> is not on your account.';
		}
	}

	if(empty($errors) && !hash_equals((string)$account_logged->getPassword(), (string)$password_verify)) { // TibiaOT: exact, not loose !=
		$errors[] = 'That password is not right.';
	}

	if(empty($errors) && $player->isOnline()) {
		$errors[] = 'Log this character out first.';
	}

	if(empty($errors) && $player->isDeleted()) {
		$errors[] = 'This character is already deleted.';
	}

	if(empty($errors) && $db->hasColumn('houses', 'id')) {
		$house = $db->query('SELECT `id` FROM `houses` WHERE `owner` = '.$player->getId());
		if($house->rowCount() > 0) {
			$errors[] = "A character that owns a house can't be deleted.";
		}
	}

	if(empty($errors)) {
		$ownerid = 'ownerid';
		if ($db->hasColumn('guilds', 'owner_id'))
			$ownerid = 'owner_id';
		$guild = $db->query('SELECT `name` FROM `guilds` WHERE `' . $ownerid . '` = ' . $player->getId());
		if ($guild->rowCount() > 0) {
			$errors[] = "A character that owns a guild can't be deleted.";
		}
	}

	if(empty($errors)) {
		// don't show table "delete character" again
		$show_form = false;
		/** @var OTS_DB_MySQL $db */
		if ($db->hasColumn('players', 'deletion'))
			$player->setCustomField('deletion', 1);
		else
			$player->setCustomField('deleted', 1);

		tibiaot_log_action($account_logged, 'Deleted character <b>' . $player->getName() . '</b>.'); // LunarisOT: a failed history line never stops the page (the quality backlog chat, 2026-10-15; Astra review 04, round 3, (3))
		// TibiaOT (Astra review 03, A-06): the game removes it at its next start, after the daily server save
		// (server_initialization.lua); until then it keeps its name and its place on the account
		$twig->display('success.html.twig', [
			'title' => 'Character Deleted',
			'description' => 'The character <b>' . $player_name . '</b> has been deleted. Its name and its place on your account are free again after the next server save (' . substr((string)(configLua('globalServerSaveTime') ?? '06:00'), 0, 5) . ' US Eastern).'
		]);
	}
}

if($show_form) {
	if(!empty($errors)) {
		$twig->display('error_box.html.twig', array('errors' => $errors));
	}

	$twig->display('account.characters.delete.html.twig');
}
