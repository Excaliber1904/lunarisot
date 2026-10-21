<?php
/**
 * Cleanup guilds
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');

require __DIR__ . '/base.php';

if(!$logged)
{
	echo "You are not logged in.";
	$twig->display('guilds.back_button.html.twig');
	return;
}

// LunarisOT (cloud T4-10): only by this button (a POST with the page's token, which base.php checks), as Log Out. A
// plain link (the guild list's, or one another site sends a logged-in Admin) ran it: a Super Admin's deleted every
// guild whose leader was not in it, its bank with it.
if(!isRequestMethod('post')) {
	echo '<div class="lx-note"><b>Cleanup Guilds</b></div>'
		. '<form method="post" action="' . htmlspecialchars(getLink('guilds') . '?action=cleanup_guilds') . '" class="lx-buttonrow">' . csrf(true)
		. '<button type="submit" class="lx-btn lx-btn--gold">Cleanup Guilds</button>'
		. '<a class="lx-btn" href="' . htmlspecialchars(getLink('guilds')) . '">Back</a></form>';
	return;
}

// TibiaOT (Astra review 03, round 3, A-10): a player cleans up only guilds one of their own characters founded (as
// cleanup_players does for characters); every guild on the site only the owner (Super Admin). Any logged-in player
// deleted every guild whose leader was not in it at that moment, one being founded that very second included, and each
// view went through every guild.
if(superAdmin()) {
	$guilds_list = new OTS_Guilds_List();
	$guilds_list->init();
}
else {
	$guilds_list = [];
	$own = [];
	foreach($account_logged->getPlayersList(true) as $own_player) {
		$own[] = (int)$own_player->getId();
	}
	$ownerColumn = $db->hasColumn('guilds', 'owner_id') ? 'owner_id' : 'ownerid';
	if(!empty($own)) {
		foreach($db->query('SELECT `id` FROM `guilds` WHERE `' . $ownerColumn . '` IN (' . implode(',', $own) . ')')->fetchAll(PDO::FETCH_COLUMN) as $own_guild_id) {
			$own_guild = new OTS_Guild();
			$own_guild->load((int)$own_guild_id);
			if($own_guild->isLoaded()) {
				$guilds_list[] = $own_guild;
			}
		}
	}
}
if(count($guilds_list) > 0)
{
	/**
	 * @var OTS_Guild $guild
	 */
	foreach($guilds_list as $guild)
	{
		$error = 0;
		/**
		 * @var OTS_Player $leader
		 */
		$leader = $guild->getOwner();
		if($leader->isLoaded())
		{
			$leader_rank = $leader->getRank();
			if($leader_rank->isLoaded())
			{
				if($leader_rank->isLoaded())
				{
					$leader_guild = $leader_rank->getGuild();
					if($leader_guild->isLoaded())
					{
						if($leader_guild->getId() != $guild->getId())
							$error = 1;
					}
					else
						$error = 1;
				}
				else
					$error = 1;
			}
			else
				$error = 1;
		}
		else
			$error = 1;
		if($error == 1)
		{
			// LunarisOT (D119): listed as deleted only when it was; a guild whose bank holds gold or with a member
			// online stays, with the reason
			$refused = null;
			if(delete_guild($guild->getId(), $refused))
				$deleted_guilds[] = $guild->getName();
			else if($refused !== null)
				$kept_guilds[] = $guild->getName() . ': ' . $refused;
		}
	}
	echo "<b>Deleted guilds (leaders of this guilds are not members of this guild [fix bugged guilds]):</b>";
	if(!empty($deleted_guilds))
		foreach($deleted_guilds as $guild)
			echo "<li>".escapeHtml($guild);
	if(!empty($kept_guilds))
		$twig->display('error_box.html.twig', array('errors' => $kept_guilds));
}
else
	echo "0 guilds found.";

$twig->display('guilds.back_button.html.twig');
?>
