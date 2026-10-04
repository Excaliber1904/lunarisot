<?php
/**
 * Bans
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');
$title = 'Bans';

$configBansPerPage = setting('core.bans_per_page');
$_page = $_GET['page'] ?? 1;

if(!is_numeric($_page) || $_page < 1 || $_page > PHP_INT_MAX) {
	$_page = 1;
}

$offset = ($_page - 1) * $configBansPerPage;

/**
 * @var OTS_DB_MySQL $db
 */
$configBans = [];
$configBans['hasType'] = false;
$configBans['hasReason'] = false;

$limit = 'LIMIT ' . ($configBansPerPage + 1) . ' OFFSET ' . $offset;
// TibiaOT (Phase 5 security pass): a payment lock (plugins/lunaris-payments, Payments::LOCK_REASON; a chargeback, or
// since 2026-10-04 a refund of coins already spent) is an account lock, not a rule ban, and a player's payments are
// private: it never shows on this public list (staff see it in Admin > Payments). The lock's old wording too.
$hiddenReasons = [];
if (is_file(PLUGINS . 'lunaris-payments/lib/Payments.php')) {
	require_once PLUGINS . 'lunaris-payments/lib/Payments.php';
	$hiddenReasons[] = \LunarisPayments\Payments::LOCK_REASON;
	$hiddenReasons[] = \LunarisPayments\Payments::LOCK_REASON_OLD;
}
if ($db->hasTable('account_bans')) {
	$bansQuery = $db->prepare('SELECT * FROM `account_bans`' . ($hiddenReasons ? ' WHERE `reason` NOT IN (' . implode(', ', array_fill(0, count($hiddenReasons), '?')) . ')' : '') . ' ORDER BY `banned_at` DESC ' . $limit);
	$bansQuery->execute($hiddenReasons);
}
else if ($db->hasTable('bans') && $db->hasColumn('bans', 'active')
	&& $db->hasColumn('bans', 'type') && $db->hasColumn('bans', 'reason')) {
	$bansQuery = $db->query('SELECT * FROM `bans` WHERE `active` = 1 ORDER BY `added` DESC ' . $limit);
	$configBans['hasType'] = true;
	$configBans['hasReason'] = true;
}
else {
	echo 'Bans list is not supported in your distribution.';
	return;
}

if(!$bansQuery->rowCount())
{
	echo '<div class="lx-empty"><img src="images/items/3266.png" width="32" height="32" alt=""/><p>There are no banishments yet.</p></div>'; // TibiaOT (polish): an empty state
	return;
}

$nextPage = false;
$i = 0;
$bans = $bansQuery->fetchAll(PDO::FETCH_ASSOC);

foreach ($bans as $id => &$ban)
{
	if(++$i > $configBansPerPage)
	{
		unset($bans[$id]);
		$nextPage = true;
		break;
	}

	$ban['i'] = $i;
	if ($db->hasColumn('bans', 'value')) {
		$accountId = $ban['value'];
	}
	else {
		// TFS 1.x
		$accountId = $ban['account_id'];
	}

	$playerName = 'Unknown';
	if ($configBans['hasType']) {
		$ban['type'] = getBanType($ban['type']);

		if ($ban['type'] == 2) { // namelock
			$playerName = getPlayerNameById($accountId);
		}
		else {
			$playerName = getPlayerNameByAccount($accountId);
		}
	}
	else {
		$playerName = getPlayerNameByAccount($accountId);
	}

	$ban['player'] = getPlayerLink($playerName);

	$expiresColumn = 'expires_at';
	if ($db->hasColumn('bans', 'expires')) {
		$expiresColumn = 'expires';
	}

	// Canary's permanent ban is expires_at 0 (IOBan); MyAAC only knew -1 and printed 0 as a date in 1969
	if ((int)$ban[$expiresColumn] <= 0) {
		$ban['expires'] = 'Never';
	}
	else {
		$ban['expires'] = date('H:i:s', $ban[$expiresColumn]) . '<br/>' . date('d.M.Y', $ban[$expiresColumn]);
	}

	if ($configBans['hasReason']) {
		$ban['reason'] = getBanReason($ban['reason']);
	}
	else {
		$ban['comment'] = $ban['reason'];
	}

	$addedBy = '';
	if ($db->hasColumn('bans', 'admin_id')) {
		if ((int)$ban['admin_id'] === 0) {
			$addedBy = 'Autoban';
		}
		else {
			$addedBy = getPlayerLink(getPlayerNameByAccount($ban['admin_id']));
		}
	}
	else {
		$addedBy = getPlayerLink(getPlayerNameById($ban['banned_by']));
	}

	if ($db->hasColumn('bans', 'added')) {
		$addedTime = $ban['added'];
	}
	else {
		$addedTime = $ban['banned_at'];
	}

	$ban['addedTime'] = date('H:i:s', $addedTime) . '<br/>' . date('d.M.Y', $addedTime);
	$ban['addedBy'] = $addedBy;
}

$twig->display('bans.html.twig', [
	'bans' => $bans,
	'configBans' => $configBans,
	'page' => $_page,
	'nextPage' => $nextPage,
]);
