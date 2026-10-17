<?php
/**
 * Houses
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @author    whiteblXK
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');
$title = 'Houses';

$errors = array();
if(!$db->hasColumn('houses', 'name')) {
	$errors[] = 'Houses list is not available on this server.';

	$twig->display('houses.html.twig', array(
		'errors' => $errors
	));
	return;
}

$rentType = trim(strtolower($config['lua']['houseRentPeriod']));
if($rentType != 'yearly' && $rentType != 'monthly' && $rentType != 'weekly' && $rentType != 'daily')
	$rentType = 'never';

$state = '';
$order = '';
$type = '';

if(isset($_REQUEST['name']))
{
	$beds = array("", "one", "two", "three", "fourth", "fifth");
	$houseName = urldecode($_REQUEST['name']);
	$houseId = (Validator::number($_REQUEST['name']) ? $_REQUEST['name'] : -1);
	$selectHouse = $db->query('SELECT * FROM ' . $db->tableName('houses') . ' WHERE ' . $db->fieldName('name') . ' LIKE ' . $db->quote($houseName) . ' OR `id` = ' . $db->quote($houseId));

	$house = array();
	if($selectHouse->rowCount() > 0)
	{
		$house = $selectHouse->fetch();
		$houseId = $house['id'];

		$title = $house['name'] . ' - ' . $title;

		$imgPath = 'images/houses/' . $houseId . '.gif';
		if(!file_exists($imgPath)) {
			$imgPath = 'images/houses/default.jpg';
		}

		$bedsMessage = null;
		$houseBeds = (int)$house['beds'];
		// TibiaOT (polish): plain English ("House have two beds", "This house dont have any beds")
		if($houseBeds > 0)
			$bedsMessage = 'The house has ' . ($houseBeds === 1 ? 'one bed' : ($houseBeds === 2 ? 'two beds' : $houseBeds . ' beds'));
		else
			$bedsMessage = 'The house has no beds';

		$houseOwner = $house['owner'];
		if($houseOwner > 0)
		{
			$guild = NULL;
			$owner = null;
			if(isset($house['guild']) && $house['guild'] == 1)
			{
				$guild = new OTS_Guild();
				$guild->load($houseOwner);
				$owner = getGuildLink($guild->getName());
			}
			else
				$owner = getCreatureName($houseOwner);

			if($rentType != 'never' && $house['paid'] > 0)
			{
				$who = '';
				if($guild)
					$who = $guild->getName();
				else
				{
					$player = new OTS_Player();
					$player->load($houseOwner);
					if($player->isLoaded())
					{
						$sexs = array('She', 'He');
						$who = $sexs[$player->getSex()];
					}
				}
				$owner .= ' ' . $who . ' has paid the rent until ' . date("M d Y, H:i:s T", $house['paid']) . '.';
			}
		}
	}
	else
		$errors[] =  'House with name ' . $houseName . ' does not exists.';

	$twig->display('houses.view.html.twig', array(
		'errors' => $errors,
		'imgPath' => isset($imgPath) ? $imgPath : null,
		'houseName' => isset($house['name']) ? $house['name'] : null,
		'bedsMessage' => isset($bedsMessage) ? $bedsMessage : null,
		'houseSize' => isset($house['size']) ? $house['size'] : null,
		'houseRent' => isset($house['rent']) ? $house['rent'] : null,
		'owner' => isset($owner) ? $owner : null,
		'rentType' => $rentType,
		// TibiaOT (polish): for the house card
		'houseBeds' => isset($houseBeds) ? $houseBeds : 0,
		'houseTown' => isset($house['town_id']) ? ($config['towns'][(int)$house['town_id']] ?? null) : null,
		'houseGuildhall' => !empty($house['guild']),
	));

	if (count($errors) > 0) {
		return;
	}
}

$cleanOldHouse = null;
if(isset($config['lua']['houseCleanOld'])) {
	$cleanOldHouse = (int)(eval('return ' . $config['lua']['houseCleanOld'] . ';') / (24 * 60 * 60));
}

$town = 'town';
if($db->hasColumn('houses', 'town_id'))
	$town = 'town_id';
else if($db->hasColumn('houses', 'townid'))
	$town = 'townid';

// TibiaOT (Phase 5): the search offers only towns that have houses (MyAAC listed every town and picked the first,
// "Dawnport Tutorial", which has none), and takes only a known town and plain words: an array (`town[]=`) was a 500
// and an unknown town printed PHP warnings into the page.
$houseTowns = [];
foreach ($db->query('SELECT DISTINCT `' . $town . '` AS `t` FROM `houses`')->fetchAll() as $row) {
	$houseTowns[] = (int)$row['t'];
}
foreach (['town', 'state', 'order', 'type'] as $field) {
	if (isset($_POST[$field]) && !is_string($_POST[$field])) {
		unset($_POST[$field]);
	}
}
if (isset($_POST['town']) && !isset($config['towns'][(int)$_POST['town']])) {
	unset($_POST['town']);
}

// TibiaOT (polish): the first view lists a town's houses right away (Thais when it has houses, else the first town
// with houses) as if it had been searched; the search above the list picks another
if (!isset($_POST['town']) && !isset($_REQUEST['name']) && $houseTowns) {
	$lxThais = array_search('Thais', $config['towns'], true);
	$_POST['town'] = (string)($lxThais !== false && in_array((int)$lxThais, $houseTowns, true) ? $lxThais : min($houseTowns));
	$_POST += ['state' => '', 'order' => '', 'type' => ''];
	unset($lxThais);
}

$housesSearch = false;
if(isset($_POST['town']) && isset($_POST['state']) && isset($_POST['order']) && (isset($_POST['type']) || !$db->hasColumn('houses', 'guild')))
{
	$townName = $config['towns'][(int)$_POST['town']];
	$order = $_POST['order'];
	$orderby = '`name`';
	if(!empty($order))
	{
		if($order == 'size')
			$orderby = '`size`';
		else if($order == 'rent')
			$orderby = '`rent`';
	}

	$whereby = '`' . $town . '` = ' .(int)$_POST['town'];
	$state = $_POST['state'];
	if(!empty($state))
		$whereby .= ' AND `owner` ' . ($state == 'free' ? '' : '!'). '= 0';

	$type = isset($_POST['type']) ? $_POST['type'] : NULL;
	if($type == 'guildhalls' && !$db->hasColumn('houses', 'guild'))
		$type = 'all';

	if (!empty($type) && $type != 'all')
	{
		$guildColumn = '';
		if ($db->hasColumn('houses', 'guild')) {
			$guildColumn = 'guild';
		}
		else if ($db->hasColumn('houses', 'guildid')) {
			$guildColumn = 'guildid';
		}

		if($guildColumn !== '') {
			$whereby .= ' AND `' . $guildColumn . '` ' . ($type == 'guildhalls' ? '!' : '') . '= 0';
		}
	}

	$houses_info = $db->query('SELECT * FROM `houses` WHERE ' . $whereby. ' ORDER BY ' . $orderby);

	$players_info = $db->query("SELECT `houses`.`id` AS `houseid` , `players`.`name` AS `ownername` FROM `houses` , `players` , `accounts` WHERE `players`.`id` = `houses`.`owner` AND `accounts`.`id` = `players`.`account_id`");
	$players = array();
	foreach($players_info->fetchAll() as $player)
		$players[$player['houseid']] = array('name' => $player['ownername']);

	$hasTilesColumn = $db->hasColumn('houses', 'tiles');

	$houses = array();
	foreach($houses_info->fetchAll() as $house)
	{
		$owner = isset($players[$house['id']]) ? $players[$house['id']] : array();

		$houseRent = null;
		if($db->hasColumn('houses', 'guild') && $house['guild'] == 1 && $house['owner'] != 0)
		{
			$guild = new OTS_Guild();
			$guild->load($house['owner']);
			$houseRent = 'Rented by ' . getGuildLink($guild->getName());
		}
		else
		{
			// LunarisOT (cloud T4-07): the link from the name the owners' query already has, as online.php does (B-04);
			// getPlayerLink() loaded every owner again by name, one query per rented house on every view of the list
			if(!empty($owner['name']))
				$houseRent = 'Rented by ' . generateLink(getLink('characters/' . urlencode($owner['name'])), escapeHtml($owner['name']));
			else
				$houseRent = 'Free';
		}

		$houses[] = array('owner' => $owner, 'name' => $house['name'], 'size' => ($hasTilesColumn ? $house['tiles'] : $house['size']), 'rent' => $house['rent'], 'rentedBy' => $houseRent, 'link' => getHouseLink($house['name'], false));
	}

	$housesSearch = true;
}

$guild = $db->hasColumn('houses', 'guild') ? ' or guildhall' : '';
$twig->display('houses.html.twig', array(
	'state' => $state,
	'order' => $order,
	'type' => $type,
	'houseType' => $type == 'guildhalls' ? 'Guildhalls' : 'Houses and Flats',
	'townName' => isset($townName) ? $townName : null,
	'townId' => isset($_POST['town']) ? $_POST['town'] : null,
	'houseTowns' => $houseTowns,
	'guild' => $guild,
	'cleanOldHouse' => isset($cleanOld) ? $cleanOld : null,
	'housesSearch' => $housesSearch,
	'houses' => isset($houses) ? $houses : null
));
