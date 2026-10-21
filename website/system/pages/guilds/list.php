<?php
/**
 * List of guilds
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @author    whiteblXK
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');

require __DIR__ . '/base.php';

// LunarisOT (the website stability 2 chat, 2026-10-21; cloud T4-16): every guild's name, logo and description from one
// query; OTS_Guilds_List loaded each guild again (a query) and getCustomField() read its logo and its description (two
// more), about 3 queries per guild on every view of the list
$guilds = array();
foreach ($db->query('SELECT `name`, `logo_name`, `description` FROM `guilds` ORDER BY `name`')->fetchAll(PDO::FETCH_ASSOC) as $row) {
	$guild_logo = (string)$row['logo_name'];
	if (empty($guild_logo) || !file_exists(GUILD_IMAGES_DIR . $guild_logo)) {
		$guild_logo = 'default.gif';
	}

	$description = (string)$row['description'];
	$description_with_lines = str_replace(array("\r\n", "\n", "\r"), '<br />', $description, $count);
	if ($count < setting('core.guild_description_lines_limit')) {
		$description = nl2br($description);
	}

	$guildName = (string)$row['name'];
	$guilds[] = array('name' => $guildName, 'logo' => $guild_logo, 'link' => getGuildLink($guildName, false), 'description' => $description);
}

$twig->display('guilds.list.html.twig', array(
	'guilds' => $guilds,
	'isAdmin' => admin(),
));
