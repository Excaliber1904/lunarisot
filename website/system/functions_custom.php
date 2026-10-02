<?php
/**
 * Custom functions
 *
 * @package   MyAAC
 * @author    Slawkens <slawkens@gmail.com>, Lee
 * @copyright 2020 MyAAC
 * @link      https://my-aac.org
 */

// Insert your custom functions here.

// ---- TibiaOT ----

/**
 * Staff never appear online on the website: characters in a staff group (gamemaster, community manager,
 * god: group id 4+) and every character on a staff account (account type 4+), e.g. the Sample characters
 * on the admin account. Used by the online list, character/guild/team pages, highscores and the
 * header's player count.
 */
const TIBIAOT_STAFF_LEVEL = 4;

/** SQL condition (players `p`, accounts `a`) that is true for characters the website may show as online. */
function tibiaot_public_player_sql(string $players = 'players', string $accounts = 'accounts'): string
{
	return "`{$players}`.`group_id` < " . TIBIAOT_STAFF_LEVEL . " AND `{$accounts}`.`type` < " . TIBIAOT_STAFF_LEVEL;
}

/** Ids of online non-staff players, as [id => true]. One query per page load. */
function tibiaot_public_online_ids(): array
{
	static $ids = null;
	if ($ids !== null) {
		return $ids;
	}

	global $db;
	$ids = [];
	if (!$db || !$db->hasTable('players_online')) {
		return $ids;
	}
	$query = $db->query('SELECT `players_online`.`player_id` FROM `players_online`'
		. ' JOIN `players` ON `players`.`id` = `players_online`.`player_id`'
		. ' JOIN `accounts` ON `accounts`.`id` = `players`.`account_id`'
		. ' WHERE ' . tibiaot_public_player_sql());
	foreach ($query->fetchAll(PDO::FETCH_ASSOC) as $row) {
		$ids[(int)$row['player_id']] = true;
	}
	return $ids;
}

/**
 * The extension an uploaded image is saved with: the type PHP finds in the file itself (gif, jpg, png, webp or bmp),
 * never the uploaded name's. Null for anything else (SVG, scripts, unknown types). MyAAC kept the name's extension,
 * so a GIF with PHP code in it, uploaded as "shell.php", was saved as images/guilds/<guild>.php and ran on the server.
 */
function tibiaot_image_extension(string $path): ?string
{
	$types = [IMAGETYPE_GIF => 'gif', IMAGETYPE_JPEG => 'jpg', IMAGETYPE_PNG => 'png', IMAGETYPE_WEBP => 'webp', IMAGETYPE_BMP => 'bmp'];
	$info = is_file($path) ? @getimagesize($path) : false;
	return ($info !== false && isset($types[$info[2]])) ? $types[$info[2]] : null;
}
