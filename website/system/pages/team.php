<?php
/**
 * Team
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');
// TibiaOT (website chat 2): "Our Team" (the address stays /team): role cards, each member's languages (Admin > Settings >
// LunarisOT Support, plugins/lunaris-site/lib/Contact.php) and how to tell real staff (templates/tibiacom/team.html.twig).
$title = 'Our Team';
$tibiaotTeamLanguages = class_exists(\LunarisSite\Contact::class) ? \LunarisSite\Contact::languages() : [];

if(setting('core.account_country'))
	require SYSTEM . 'countries.conf.php';

$groups = new OTS_Groups_List();
if(!$groups->count())
{
	echo 'Error while reading groups.xml';
	return;
}

$outfit_addons = false;
$outfit = '';
if(setting('core.team_outfit')) {
	$outfit = ', lookbody, lookfeet, lookhead, looklegs, looktype';
	if($db->hasColumn('players', 'lookaddons')) {
		$outfit .= ', lookaddons';
		$outfit_addons = true;
	}
}

$groupMember = array();
$groupList = $groups->getGroups();
foreach($groupList as $id => $group)
{
	if($id <= 1)
		continue;

	$group_members = $group->getPlayersList();
	if(!count($group_members))
		continue;

	$members = array();
	foreach($group_members as $member)
	{
		/** @var OTS_Player $member */
		if(!admin() && $member->isHidden())
			continue;

		$lastLogin = 'Never.';
		if($member->getLastLogin() > 0)
			$lastLogin = date("j F Y, g:i a", $member->getLastLogin());

		$members[] = array(
			'group_name' => $group->getName(),
			'player' => $member,
			'outfit' => setting('core.team_outfit') ? tibiaot_outfit_url((int)$member->getLookType(), $outfit_addons ? (int)$member->getLookAddons() : 0, (int)$member->getLookHead(), (int)$member->getLookBody(), (int)$member->getLookLegs(), (int)$member->getLookFeet(), true) : null, // TibiaOT: our animated pictures, the figure only (the theme's tile scales it up, centred)
			// TibiaOT: staff never count as online elsewhere (isOnlinePublic); here, with team_status on, a listed staff
			// character shows its real state (hidden ones are never listed for visitors), except a god's (owner,
			// 2026-10-03, D-W16: "Show online/offline for game master and tutors and cm's but not god")
			'status' => setting('core.team_status') && $id < 6 ? $member->isOnline() : null,
			'languages' => $tibiaotTeamLanguages[mb_strtolower($member->getName())] ?? [],
			'link' => getPlayerLink($member->getName()),
			'flag_image' => setting('core.account_country') ? getFlagImage($member->getAccount()->getCountry()) : null,
			'world_name' => (setting('core.multiworld') || setting('core.team_world')) ? getWorldName($member->getWorldId()) : null,
			'last_login' => setting('core.team_lastlogin') ? $lastLogin : null
		);
	}

	$groupMember[] = array(
		'group_id' => $id, // TibiaOT: the role card's text (team.html.twig)
		'group_name' => $group->getName(),
		'members' => $members
	);
}

$twig->display('team.html.twig', array(
	'groupmember' => $groupMember
));
