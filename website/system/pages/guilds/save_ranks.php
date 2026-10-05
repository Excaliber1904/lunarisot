<?php
/**
 * Save ranks
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');

require __DIR__ . '/base.php';

// TibiaOT (Astra review 03, A-05): only the Guild Manager's form (a POST, checked for its token by base.php) changes
// ranks. csrfProtect() lets every GET through, so a link carrying the rank fields changed them for the owner who opened it
if(!isRequestMethod('post')) {
	$errors[] = 'Please change the ranks with the form in the Guild Manager.';
}

$guild_name = isset($_REQUEST['guild']) ? urldecode($_REQUEST['guild']) : null;
if(empty($errors) && !Validator::guildName($guild_name)) {
	$errors[] = Validator::getLastError();
}

if(empty($errors)) {
	$guild = new OTS_Guild();
	$guild->find($guild_name);
	if(!$guild->isLoaded()) {
		$errors[] = 'Guild with name <b>'.$guild_name.'</b> doesn\'t exist.';
	}
}

if(empty($errors)) {
	if($logged) {
		$guild_leader_char = $guild->getOwner();
		$rank_list = $guild->getGuildRanksList();
		$rank_list->orderBy('level', POT::ORDER_DESC);
		$guild_leader = false;
		$account_players = $account_logged->getPlayersList();

		foreach($account_players as $player) {
			if($guild_leader_char->getId() == $player->getId()) {
				$guild_vice = true;
				$guild_leader = true;
				$level_in_guild = 3;
			}
		}

		if($guild_leader) {
			foreach($rank_list as $rank) {
				$rank_id = $rank->getId();
				$name = (string)($_POST[$rank_id.'_name'] ?? ''); // TibiaOT (A-05): from the form only
				$level = (int)($_POST[$rank_id.'_level'] ?? 0);
				if(Validator::rankName($name)) {
					$rank->setName($name);
				}
				else {
					$errors[] = Validator::getLastError() . ' Rank ID <b>'.$rank_id.'</b>.';
				}
				if($level > 0 && $level < 4) {
					$rank->setLevel($level);
				}
				else {
					$errors[] = 'Invalid rank level. Contact with admin. Rank ID <b>'.$rank_id.'</b>.';
				}

				$rank->save();
			}

			//show errors or redirect
			if(empty($errors)) {
				header("Location: " . getLink('guilds') . "?action=manager&guild=".$guild->getName());
			}
		}
		else
		{
			$errors[] = 'You are not a leader of guild!';
		}
	}
	else
	{
		$errors[] = "You are not logged. You can't manage guild.";
	}
}

if(!empty($errors)) {
	$twig->display('error_box.html.twig', ['errors' => $errors]);
}
