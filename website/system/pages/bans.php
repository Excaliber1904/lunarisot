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

// LunarisOT (cloud T4-06): whole page numbers only, and not past what the list could hold. is_numeric() let "1.5",
// "1e3" and 9223372036854775807 through: the offset became 10.0 or 1.8E+20 in the SQL, a syntax error, a blank 500.
if(!is_string($_page) || !ctype_digit($_page) || strlen($_page) > 6 || (int)$_page < 1) {
	$_page = 1;
}
$_page = (int)$_page;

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
	echo '<div class="lx-empty"><img src="images/items/3266.png" width="32" height="32" alt=""/><p>No bans yet.</p></div>'; // TibiaOT (polish): an empty state
	return;
}

$nextPage = false;
$i = 0;
$bans = $bansQuery->fetchAll(PDO::FETCH_ASSOC);

// LunarisOT (the website stability 2 chat, 2026-10-21; cloud T4's improvement 5): the names on the page from two queries
// (Canary's account_bans): each banned account's character as getPlayerNameByAccount() picks it (the last login first)
// and each banner's name by id; the links from those names. Every row asked for them one by one: about 5 queries a row.
$nameOfAccount = null;
$nameOfPlayer = null;
if (!$configBans['hasType'] && !$db->hasColumn('bans', 'value') && !$db->hasColumn('bans', 'admin_id')) {
	$nameOfAccount = [];
	$nameOfPlayer = [];
	$accountIds = array_values(array_unique(array_map(static fn($b) => (int)$b['account_id'], $bans)));
	if ($accountIds) {
		foreach ($db->query('SELECT `account_id`, `name` FROM `players` WHERE `account_id` IN (' . implode(',', $accountIds) . ') ORDER BY `lastlogin` DESC')->fetchAll(PDO::FETCH_ASSOC) as $row) {
			$nameOfAccount[(int)$row['account_id']] ??= $row['name'];
		}
	}
	$bannerIds = array_values(array_unique(array_map(static fn($b) => (int)$b['banned_by'], $bans)));
	if ($bannerIds) {
		foreach ($db->query('SELECT `id`, `name` FROM `players` WHERE `id` IN (' . implode(',', $bannerIds) . ')')->fetchAll(PDO::FETCH_ASSOC) as $row) {
			$nameOfPlayer[(int)$row['id']] = $row['name'];
		}
	}
}
$linkOf = static fn(string $name): string => $name === '' ? getPlayerLink($name) : generateLink(getLink('characters/' . urlencode($name)), escapeHtml($name));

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
		$playerName = $nameOfAccount !== null ? ($nameOfAccount[(int)$accountId] ?? '') : getPlayerNameByAccount($accountId);
	}

	$ban['player'] = $nameOfAccount !== null ? $linkOf($playerName) : getPlayerLink($playerName);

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
		$addedBy = $nameOfPlayer !== null ? $linkOf($nameOfPlayer[(int)$ban['banned_by']] ?? '') : getPlayerLink(getPlayerNameById($ban['banned_by']));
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
