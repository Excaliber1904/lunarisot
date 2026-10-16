<?php
/**
 * Change comment
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */

use MyAAC\Models\Player;

defined('MYAAC') or die('Direct access not allowed!');

$title = 'Change Comment';
require PAGES . 'account/base.php';

if(!$logged) {
	return;
}

csrfProtect();

$player = null;
$player_name = isset($_REQUEST['name']) ? stripslashes(urldecode($_REQUEST['name'])) : null;
$new_comment = isset($_POST['comment']) ? htmlspecialchars(stripslashes(substr($_POST['comment'],0,2000))) : NULL;
$new_hideacc = isset($_POST['accountvisible']) ? (int)$_POST['accountvisible'] : NULL;

if($player_name != null) {
	if (Validator::characterName($player_name)) {
		$player = Player::query()
			->where('name', $player_name)
			->where('account_id', $account_logged->getId())
			->first();

		if ($player) {
			if ($player->is_deleted) {
				$errors[] = 'This character is deleted.';
				$player = null;
			}

			if (isset($_POST['changecommentsave']) && $_POST['changecommentsave'] == 1) {
				if(empty($errors)) {
					$player->hide = $new_hideacc;
					$player->comment = $new_comment;
					$player->save();
					tibiaot_log_action($account_logged, 'Changed comment for character <b>' . $player->name . '</b>.'); // LunarisOT: a failed history line never stops the page (the quality backlog chat, 2026-10-15; Astra review 04, round 3, (3))
					// TibiaOT (wording review W-19)
					$twig->display('success.html.twig', array(
						'title' => 'Character Page Saved',
						'description' => "Your character's page is updated."
					));
					$show_form = false;

					$hooks->trigger(HOOK_ACCOUNT_CHARACTERS_CHANGE_COMMENT_AFTER_SUCCESS, ['player' => $player]);
				}
			}
		} else {
			$errors[] = 'There is no character with this name on your account.';
		}
	} else {
		$errors[] = "This character name isn't valid.";
	}
}
else {
	$errors[] = 'Please enter a character name.';
}

if($show_form) {
	if(!empty($errors)) {
		$twig->display('error_box.html.twig', array('errors' => $errors));
	}

	if(isset($player) && $player) {
		$_player = $player->toArray();
		$_player['id'] = $player->id; // Hack, as it's somehow missing in the toArray() function

		$twig->display('account.characters.change-comment.html.twig', [
			'player' => $_player,
		]);
	}
}
