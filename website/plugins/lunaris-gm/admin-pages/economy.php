<?php
/**
 * Admin > Economy (Phase 3 #8a, owner decisions D21/D24): the game's daily gold snapshot as a weekly report. Alerts to
 * check (world +20%, an account's jump, rare items multiplying, rich low-level characters, market sales far above the
 * usual price), 8 weeks of totals, the last 30 days, where the gold sits, Lunari in circulation, the top 20 characters
 * and accounts, the week's biggest gainers, and big bank transfers and trades (with the receivers fed by many
 * accounts). The game server writes everything (server/data/libs/systems/economy.lua); this page reads it and records
 * the GMs' checks.
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisGm\Gm;
use LunarisGm\GoldChart;

require_once PLUGINS . 'lunaris-gm/lib/Gm.php';
require_once PLUGINS . 'lunaris-gm/lib/GoldChart.php';

$title = 'Economy';

(static function (OTS_Account $adminAccount): void {
	$e = [Gm::class, 'e'];
	$db = Gm::db();
	$self = ADMIN_URL . '?p=economy';
	$bot = ADMIN_URL . '?p=antibot';
	$adminId = (int)$adminAccount->getId();
	$now = time();

	$missing = Gm::missingTables(['lunaris_economy_daily', 'lunaris_economy_holders', 'lunaris_economy_items', 'lunaris_economy_alerts', 'lunaris_gold_transfers']);
	if ($missing) {
		echo '<div class="alert alert-info">The game server creates these tables at its next start: ' . $e(implode(', ', $missing)) . '.</div>';
		return;
	}

	// "1,234,567", "12.3kk" and "1.2kkk" like the game
	// a rounded amount carries the exact one on hover
	$gold = static function ($amount): string {
		$amount = (int)$amount;
		if (abs($amount) >= 1000000000) {
			return '<span title="' . number_format($amount) . ' gold">' . preg_replace('/\.0kkk$/', 'kkk', sprintf('%.1fkkk', $amount / 1000000000)) . '</span>';
		}
		if (abs($amount) >= 1000000) {
			return '<span title="' . number_format($amount) . ' gold">' . preg_replace('/\.0kk$/', 'kk', sprintf('%.1fkk', $amount / 1000000)) . '</span>';
		}
		return number_format($amount);
	};
	$signed = static fn($amount): string => ((int)$amount > 0 ? '+' : '') . $gold($amount);
	$percent = static fn($now, $before): string => (int)$before > 0 ? sprintf('%+.1f%%', ((int)$now - (int)$before) * 100 / (int)$before) : '-';
	$statusNames = ['open' => 'Open', 'checked' => 'Checked', 'false' => 'False alarm'];
	$kindNames = ['world' => 'World gold', 'account' => 'Account jump', 'item' => 'Rare item', 'lowlevel' => 'Rich low level', 'market' => 'Market price'];
	$placeNames = ['bank' => 'Bank', 'carried' => 'Carried', 'depot' => 'Depot', 'inbox' => 'Mail inbox', 'rewards' => 'Reward chest', 'market' => 'Market buy offers', 'houses' => 'Houses', 'guilds' => 'Guild banks'];
	$messages = [];

	if ($_SERVER['REQUEST_METHOD'] === 'POST' && ($_POST['action'] ?? '') === 'review') {
		csrfProtect();
		$status = (string)($_POST['status'] ?? '');
		$id = (int)($_POST['alert'] ?? 0);
		$was = $db->query('SELECT `kind`, `status`, `note`, `reviewed_by`, `reviewed_at` FROM `lunaris_economy_alerts` WHERE `id` = ' . $id)->fetch(PDO::FETCH_ASSOC);
		if (!isset($statusNames[$status]) || !$was) {
			$messages[] = ['danger', 'Unknown alert or review.'];
		} else {
			$alertNote = mb_substr(trim((string)($_POST['note'] ?? '')), 0, 512);
			$db->prepare('UPDATE `lunaris_economy_alerts` SET `status` = ?, `reviewed_by` = ?, `reviewed_at` = ?, `note` = ? WHERE `id` = ?')
				->execute([$status, $adminId, $now, $alertNote, $id]);
			// the history (website chat 2): the alert's note is overwritten by the next review, the audit log keeps it
			Gm::audit($adminId, 'economy', 'review alert', ($kindNames[$was['kind']] ?? $was['kind']) . ' alert ' . $id,
				['status' => $was['status'], 'note' => $was['note'], 'reviewed_by' => (int)$was['reviewed_by'], 'reviewed_at' => (int)$was['reviewed_at']],
				['status' => $status, 'note' => $alertNote, 'reviewed_by' => $adminId, 'reviewed_at' => $now]);
			$messages[] = ['success', 'Saved: ' . $statusNames[$status] . '.'];
		}
	}
	foreach ($messages as [$kind, $text]) {
		echo '<div class="alert alert-' . $kind . '">' . $e($text) . '</div>';
	}
	$csrf = csrf(true);

	$days = $db->query('SELECT * FROM `lunaris_economy_daily` ORDER BY `day` DESC LIMIT 400')->fetchAll(PDO::FETCH_ASSOC);
	$byDay = [];
	foreach ($days as $d) {
		$byDay[$d['day']] = $d;
	}
	$latest = $days[0] ?? null;
	// the snapshot of `$day` or the nearest earlier one
	$atOrBefore = static function (string $day) use ($days): ?array {
		foreach ($days as $d) {
			if ($d['day'] <= $day) {
				return $d;
			}
		}
		return null;
	};
	$minus = static fn(string $day, int $n): string => date('Y-m-d', strtotime($day . ' 12:00') - $n * 86400);

	if (!$latest) {
		echo '<div class="alert alert-info">No snapshot yet: the game takes the first one two minutes after it starts (then once a day, after the 06:00 server save).</div>';
		return;
	}
	$day = $latest['day'];
	// the change is measured against the snapshot before this one (the day before, or the last day the game ran)
	$dayBefore = $days[1] ?? null;
	$weekBefore = $atOrBefore($minus($day, 7));
	$openAlerts = (int)$db->query("SELECT COUNT(*) FROM `lunaris_economy_alerts` WHERE `status` = 'open'")->fetchColumn();

	echo '<p class="text-muted">Latest snapshot: <b>' . $e(date('D j M Y', strtotime($day))) . '</b>, taken ' . Gm::when((int)$latest['created_at']) . '. These numbers are that moment, not live: the game takes one a day after the 06:00 server save.'
		. ' To compare with the game right now, a GM says <code>/economy</code> in game (it saves the game and takes today\'s snapshot again within a minute).</p>';
	echo '<div class="row">'
		. '<div class="col-md-3"><div class="small-box bg-info"><div class="inner"><h3>' . $gold($latest['total']) . '</h3><p>Gold in the world</p></div></div></div>'
		. '<div class="col-md-3"><div class="small-box bg-light"><div class="inner"><h3>' . ($dayBefore ? $percent($latest['total'], $dayBefore['total']) : '-') . '</h3><p>'
		. (!$dayBefore ? 'No earlier snapshot yet' : ($dayBefore['day'] === $minus($day, 1) ? 'In a day' : 'Since ' . $e(date('D j M', strtotime($dayBefore['day'] . ' 12:00')))))
		. ($weekBefore && $weekBefore['day'] !== $day ? ' &middot; ' . $percent($latest['total'], $weekBefore['total']) . ' in a week' : '') . '</p></div></div></div>'
		. '<div class="col-md-3"><div class="small-box bg-light"><div class="inner"><h3>' . number_format((int)$latest['coins']) . '</h3><p>Lunari on accounts</p></div></div></div>'
		. '<div class="col-md-3"><div class="small-box ' . ($openAlerts > 0 ? 'bg-danger' : 'bg-success') . '"><div class="inner"><h3>' . $openAlerts . '</h3><p>Open alerts</p></div></div></div>'
		. '</div>';

	// ------------------------------------------------------------------------------------------------------------ alerts
	$status = (string)($_GET['status'] ?? 'open');
	$tabs = '';
	foreach (['open' => 'Open', 'checked' => 'Checked', 'false' => 'False alarms', 'all' => 'All'] as $value => $label) {
		$tabs .= '<li class="nav-item"><a class="nav-link' . ($status === $value ? ' active' : '') . '" href="' . $self . '&status=' . $value . '">' . $label . '</a></li>';
	}
	$stmt = $db->prepare('SELECT * FROM `lunaris_economy_alerts`' . ($status !== 'all' ? ' WHERE `status` = ?' : '') . ' ORDER BY `day` DESC, `id` DESC LIMIT 100');
	$stmt->execute($status !== 'all' ? [isset($statusNames[$status]) ? $status : 'open'] : []);
	$rows = '';
	foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $a) {
		$subject = $e($a['subject']);
		if ($a['kind'] === 'lowlevel') {
			$subject = '<a href="' . $bot . '&player=' . (int)$a['subject_id'] . '">' . $subject . '</a>';
		}
		$options = '<option value="">Your check...</option>';
		foreach ($statusNames as $value => $label) {
			if ($value !== $a['status']) {
				$options .= '<option value="' . $value . '">' . ($value === 'open' ? 'Open again' : $label) . '</option>';
			}
		}
		$rows .= '<tr><td style="white-space: nowrap;">' . $e(date('D j M', strtotime($a['day']))) . '</td><td>' . $e($kindNames[$a['kind']] ?? $a['kind']) . '</td><td><b>' . $e($a['text']) . '</b><br/><small class="text-muted">' . $subject
			. ($a['note'] !== '' ? ' &middot; note: ' . $e($a['note']) : '') . ((int)$a['reviewed_at'] > 0 ? ' &middot; ' . $e($statusNames[$a['status']] ?? $a['status']) . ' by account ' . (int)$a['reviewed_by'] . ', ' . Gm::when((int)$a['reviewed_at']) : '') . '</small></td>'
			. '<td><form method="post" action="' . $self . '&status=' . $e($status) . '" class="form-inline">' . $csrf . '<input type="hidden" name="action" value="review"/><input type="hidden" name="alert" value="' . (int)$a['id'] . '"/>'
			. '<select class="form-control form-control-sm mr-1" name="status" required>' . $options . '</select><input class="form-control form-control-sm mr-1" name="note" maxlength="512" placeholder="Note" value="' . $e($a['note']) . '"/><button class="btn btn-sm btn-primary" type="submit">Save</button></form></td></tr>';
	}
	echo '<div class="card"><div class="card-header p-0 border-bottom-0"><ul class="nav nav-tabs">' . $tabs . '</ul></div><div class="card-body">'
		. ($rows === '' ? '<p class="mb-0">No alerts here.</p>' : '<table class="table table-sm"><tr><th>Day</th><th>Kind</th><th>What</th><th>Check</th></tr>' . $rows . '</table>')
		. '<p class="text-muted mb-0">An alert is a lead, not proof: look at the character (Admin &gt; Anti-Bot), its trades and transfers below, and the game\'s logs.</p></div></div>';

	// ------------------------------------------------------------------------------------------------------------ weekly report
	$weeks = '';
	$previous = null;
	$weekRows = [];
	for ($k = 0; $k < 9; $k++) {
		$row = $atOrBefore($minus($day, 7 * $k));
		if (!$row || in_array($row['day'], array_column($weekRows, 'day'), true)) {
			break;
		}
		$weekRows[] = $row;
	}
	foreach ($weekRows as $i => $w) {
		$before = $weekRows[$i + 1] ?? null;
		if ($i === 8) {
			break;
		}
		$weeks .= '<tr style="white-space: nowrap;"><td>' . $e(date('D j M', strtotime($w['day']))) . '</td><td><b>' . $gold($w['total']) . '</b></td><td>' . ($before ? $signed($w['total'] - $before['total']) . ' (' . $percent($w['total'], $before['total']) . ')' : '-') . '</td>';
		foreach (array_keys($placeNames) as $place) {
			$weeks .= '<td>' . $gold($w[$place]) . '</td>';
		}
		$weeks .= '<td>' . number_format((int)$w['coins']) . '</td><td>' . (int)$w['alerts'] . '</td></tr>';
	}
	$head = '<tr><th>Week to</th><th>Total</th><th>Change</th>';
	foreach ($placeNames as $label) {
		$head .= '<th>' . $e($label) . '</th>';
	}
	echo '<div class="card"><div class="card-header"><h5 class="m-0">Weekly report (last 8 weeks)</h5></div><div class="card-body table-responsive">'
		. '<table class="table table-sm">' . $head . '<th>Lunari</th><th>Alerts that day</th></tr>' . $weeks . '</table></div></div>';

	// ------------------------------------------------------------------------------------------------------------ 30 days
	// a fixed axis of server days ending today (or at the latest snapshot, if that is later): a day without a snapshot
	// keeps its place, so one snapshot is one column and a gap in the history shows as a gap
	$range = (int)($_GET['range'] ?? 30) === 90 ? 90 : 30;
	$saveSeconds = (int)substr((string)(configLua('globalServerSaveTime') ?? '06:00'), 0, 2) * 3600;
	$serverDay = date('Y-m-d', $now - $saveSeconds);
	$endDay = max($serverDay, $day);
	$chart = GoldChart::build($byDay, $endDay, $range);
	$firstDay = (string)min(array_keys($byDay));
	$inRange = array_values(array_filter($chart['days'], static fn($d) => $d['row'] !== null));
	$summary = $chart['shown'] . ' of ' . $range . ' days have a snapshot';
	if ($firstDay > $chart['days'][0]['day']) {
		$summary .= ' (the first was taken ' . $e(date('D j M Y', strtotime($firstDay . ' 12:00'))) . ')';
	}
	if (count($inRange) >= 2) {
		$from = $inRange[0]['row'];
		$totals = array_map(static fn($d) => (int)$d['row']['total'], $inRange);
		$summary .= '. From ' . $e(date('j M', strtotime($from['day'] . ' 12:00'))) . ' to ' . $e(date('j M', strtotime($day . ' 12:00'))) . ': ' . $signed((int)$latest['total'] - (int)$from['total']) . ' (' . $percent($latest['total'], $from['total']) . ')'
			. '; highest ' . $gold(max($totals)) . ', lowest ' . $gold(min($totals));
	} else {
		$summary .= '. The chart fills in by itself: the game takes one snapshot a day after the 06:00 save (and <code>/economy</code> in game takes today\'s again)';
	}
	$legend = '';
	$latestParts = GoldChart::parts($latest);
	foreach (GoldChart::SERIES as $key => [$label, $color]) {
		$legend .= '<span><span class="gc-swatch" style="background:' . $color . '"></span>' . $e($label) . ' <b>' . $gold($latestParts[$key]) . '</b></span>';
	}
	$tableRows = '';
	foreach (array_reverse($inRange) as $i => $d) {
		$p = GoldChart::parts($d['row']);
		$previous = array_reverse($inRange)[$i + 1] ?? null;
		$tableRows .= '<tr style="white-space: nowrap;"><td>' . $e(date('D j M Y', strtotime($d['day'] . ' 12:00'))) . '</td><td><b>' . number_format((int)$d['row']['total']) . '</b></td><td>' . ($previous ? ((int)$d['row']['total'] >= (int)$previous['row']['total'] ? '+' : '') . number_format((int)$d['row']['total'] - (int)$previous['row']['total']) : '-') . '</td>'
			. '<td>' . number_format($p['bank']) . '</td><td>' . number_format($p['depot']) . '</td><td>' . number_format($p['houses']) . '</td><td>' . number_format($p['other']) . '</td></tr>';
	}
	$rangeLink = static fn(int $days): string => '<a class="btn btn-sm ' . ($range === $days ? 'btn-secondary' : 'btn-outline-secondary') . '" href="' . $self . '&range=' . $days . '#gold-chart">' . $days . ' days</a>';
	echo GoldChart::style()
		. '<div class="mb-2"><span class="text-muted mr-2">Chart range:</span><div class="btn-group">' . $rangeLink(30) . $rangeLink(90) . '</div></div>'
		. '<div class="card"><div class="card-header"><h5 class="m-0">Gold in the world, last ' . $range . ' days</h5></div><div class="card-body">'
		. '<div class="gc-legend">' . $legend . '</div>'
		. '<div id="gold-chart">' . $chart['svg'] . '<div class="gc-tip" role="status"></div></div>'
		. '<p class="text-muted mb-1">' . $summary . '. Other = carried, mail inbox, reward chest, market buy offers and guild banks. Hover or tab through the days for every amount.</p>'
		. '<details><summary>Show as a table</summary><div class="table-responsive"><table class="table table-sm mb-0 mt-2"><tr><th>Day</th><th>Gold in the world</th><th>Change</th><th>Bank</th><th>Depot</th><th>Houses</th><th>Other</th></tr>' . $tableRows . '</table></div></details>'
		. '</div></div>'
		. GoldChart::script(json_encode(GoldChart::readout($chart['days'], $firstDay), JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT));

	// ------------------------------------------------------------------------------------------------------------ where it sits
	$places = '';
	foreach ($placeNames as $place => $label) {
		$share = (int)$latest['total'] > 0 ? (int)$latest[$place] * 100 / (int)$latest['total'] : 0;
		$places .= '<tr><td>' . $e($label) . '</td><td>' . $gold($latest[$place]) . '</td><td class="text-muted">' . number_format((int)$latest[$place]) . '</td><td style="width: 45%;"><div style="background:#e9ecef;height:10px;"><div style="background:#17a2b8;height:10px;width:' . round($share, 1) . '%;"></div></div></td><td>' . sprintf('%.1f%%', $share) . '</td><td>' . ($weekBefore && $weekBefore['day'] !== $day ? $signed((int)$latest[$place] - (int)$weekBefore[$place]) : '-') . '</td></tr>';
	}
	echo '<div class="card"><div class="card-header"><h5 class="m-0">Where the gold is</h5></div><div class="card-body"><table class="table table-sm mb-0"><tr><th>Place</th><th>Gold</th><th>Exact</th><th colspan="2">Share</th><th>In a week</th></tr>' . $places . '<tr><th>Total</th><th>' . $gold($latest['total']) . '</th><th>' . number_format((int)$latest['total']) . '</th><th colspan="3"></th></tr></table>'
		. '<p class="text-muted mb-0 mt-2">' . (int)$latest['characters'] . ' characters (staff left out), ' . (int)$latest['holders'] . ' of them hold gold. Lunari on accounts: ' . number_format((int)$latest['coins']) . ' (transferable: ' . number_format((int)$latest['coins_transferable']) . ').</p></div></div>';

	// ------------------------------------------------------------------------------------------------------------ holders
	// every character with gold that day, and a week before (names as they were that day)
	$holdersOf = static function (string $day) use ($db): array {
		$stmt = $db->prepare('SELECT h.*, p.`name` AS `current_name` FROM `lunaris_economy_holders` h LEFT JOIN `players` p ON p.`id` = h.`player_id` WHERE h.`day` = ?');
		$stmt->execute([$day]);
		$list = [];
		foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $h) {
			$h['name'] = ($h['name'] ?? '') !== '' ? $h['name'] : ($h['current_name'] ?? '#' . $h['player_id']);
			$list[(int)$h['player_id']] = $h;
		}
		return $list;
	};
	$weekDay = $weekBefore && $weekBefore['day'] !== $day ? $weekBefore['day'] : null;
	$holders = $holdersOf($day);
	$weekHolders = $weekDay ? $holdersOf($weekDay) : [];
	uasort($holders, static fn($a, $b) => (int)$b['gold'] <=> (int)$a['gold']);
	$charLink = static fn(int $id, string $name): string => '<a href="' . $bot . '&player=' . $id . '">' . $e($name) . '</a>';
	$other = static fn(array $h): int => (int)($h['market'] ?? 0) + (int)($h['inbox'] ?? 0) + (int)($h['rewards'] ?? 0);
	$rows = '';
	$top = array_slice($holders, 0, 20, true);
	$i = 0;
	foreach ($top as $id => $h) {
		$week = $weekHolders[$id]['gold'] ?? 0;
		$rows .= '<tr style="white-space: nowrap;"><td>' . (++$i) . '</td><td>' . $charLink($id, $h['name']) . '</td><td>' . (int)$h['level'] . '</td><td>' . (int)$h['account_id'] . '</td><td><b>' . $gold($h['gold']) . '</b></td>'
			. '<td>' . $gold($h['bank']) . '</td><td>' . $gold($h['depot'] ?? 0) . '</td><td>' . $gold($h['carried'] ?? 0) . '</td><td>' . $gold($h['houses'] ?? 0) . '</td><td>' . $gold($other($h)) . '</td>'
			. '<td>' . ($weekDay ? $signed((int)$h['gold'] - (int)$week) : '-') . '</td></tr>';
	}
	// the numbers add up: characters' gold + guild banks = the world
	$allGold = array_sum(array_map(static fn($h) => (int)$h['gold'], $holders));
	$topGold = array_sum(array_map(static fn($h) => (int)$h['gold'], $top));
	$reconcile = '<p class="text-muted mb-0 mt-2">The ' . count($holders) . ' characters with gold hold ' . $gold($allGold) . ($holders ? ' (the top ' . count($top) . ': ' . $gold($topGold) . ', ' . sprintf('%.1f%%', $topGold * 100 / max(1, $allGold)) . ')' : '')
		. '; guild banks hold ' . $gold($latest['guilds']) . '. Together: ' . $gold($allGold + (int)$latest['guilds']) . ' = gold in the world'
		. ($allGold + (int)$latest['guilds'] === (int)$latest['total'] ? ' <span class="text-success">(adds up)</span>' : ' <b class="text-danger">(does not add up with ' . $gold($latest['total']) . ': this snapshot is from before every character was listed; say /economy in game for a fresh one)</b>') . '.</p>';

	$accounts = [];
	foreach ($holders as $id => $h) {
		$a = (int)$h['account_id'];
		$accounts[$a] ??= ['gold' => 0, 'chars' => 0, 'main' => $h['name'], 'mainId' => $id, 'week' => 0];
		$accounts[$a]['gold'] += (int)$h['gold'];
		$accounts[$a]['chars']++;
	}
	foreach ($weekHolders as $h) {
		if (isset($accounts[(int)$h['account_id']])) {
			$accounts[(int)$h['account_id']]['week'] += (int)$h['gold'];
		}
	}
	uasort($accounts, static fn($a, $b) => $b['gold'] <=> $a['gold']);
	$accountRows = '';
	$i = 0;
	foreach (array_slice($accounts, 0, 20, true) as $accountId => $a) {
		$accountRows .= '<tr style="white-space: nowrap;"><td>' . (++$i) . '</td><td>' . (int)$accountId . '</td><td>' . $charLink($a['mainId'], $a['main']) . ($a['chars'] > 1 ? ' <small class="text-muted">+' . ($a['chars'] - 1) . ' more</small>' : '') . '</td><td><b>' . $gold($a['gold']) . '</b></td><td>' . ($weekDay ? $signed($a['gold'] - $a['week']) : '-') . '</td></tr>';
	}
	echo '<div class="card"><div class="card-header"><h5 class="m-0">Top 20 characters</h5></div><div class="card-body table-responsive">'
		. ($rows === '' ? '<p class="mb-0">No character holds gold in this snapshot.</p>' : '<table class="table table-sm mb-0"><tr><th>#</th><th>Character</th><th>Level</th><th>Account</th><th>Gold</th><th>Bank</th><th>Depot</th><th>Carried</th><th>House</th><th title="Market buy offers, mail inbox and reward chest">Other</th><th>In a week</th></tr>' . $rows . '</table>')
		. $reconcile . '</div></div>'
		. '<div class="card"><div class="card-header"><h5 class="m-0">Top 20 accounts</h5></div><div class="card-body">'
		. ($accountRows === '' ? '<p class="mb-0">None.</p>' : '<table class="table table-sm mb-0"><tr><th>#</th><th>Account</th><th>Richest character</th><th>Gold (all its characters)</th><th>In a week</th></tr>' . $accountRows . '</table>')
		. '</div></div>';

	// ------------------------------------------------------------------------------------------------------------ gains and drops
	if ($weekDay) {
		$changes = [];
		foreach ($holders + $weekHolders as $id => $h) {
			$changes[$id] = ['name' => $h['name'], 'level' => (int)$h['level'], 'now' => (int)($holders[$id]['gold'] ?? 0), 'week' => (int)($weekHolders[$id]['gold'] ?? 0)];
		}
		$table = static function (array $list) use ($charLink, $signed, $gold): string {
			$rows = '';
			foreach ($list as $id => $c) {
				$rows .= '<tr style="white-space: nowrap;"><td>' . $charLink($id, $c['name']) . '</td><td>' . $c['level'] . '</td><td><b>' . $signed($c['now'] - $c['week']) . '</b></td><td>' . $gold($c['week']) . ' &rarr; ' . $gold($c['now']) . '</td></tr>';
			}
			return $rows === '' ? '<p class="mb-0">None.</p>' : '<table class="table table-sm mb-0"><tr><th>Character</th><th>Level</th><th>Change</th><th>Gold</th></tr>' . $rows . '</table>';
		};
		$gains = array_filter($changes, static fn($c) => $c['now'] > $c['week']);
		uasort($gains, static fn($a, $b) => ($b['now'] - $b['week']) <=> ($a['now'] - $a['week']));
		$drops = array_filter($changes, static fn($c) => $c['now'] < $c['week']);
		uasort($drops, static fn($a, $b) => ($a['now'] - $a['week']) <=> ($b['now'] - $b['week']));
		$since = $e(date('D j M', strtotime($weekDay)));
		echo '<div class="row"><div class="col-lg-6"><div class="card"><div class="card-header"><h5 class="m-0">Biggest gainers since ' . $since . '</h5></div><div class="card-body">' . $table(array_slice($gains, 0, 10, true)) . '</div></div></div>'
			. '<div class="col-lg-6"><div class="card"><div class="card-header"><h5 class="m-0">Biggest drops since ' . $since . '</h5></div><div class="card-body">' . $table(array_slice($drops, 0, 10, true))
			. '<p class="text-muted mb-0 mt-2">Gold spent at NPCs, on houses and on the market, or given away: compare with the transfers below.</p></div></div></div></div>';
	}

	// ------------------------------------------------------------------------------------------------------------ transfers
	$since = $now - 7 * 86400;
	$stmt = $db->prepare('SELECT t.*, f.`name` AS `from_name`, r.`name` AS `to_name` FROM `lunaris_gold_transfers` t LEFT JOIN `players` f ON f.`id` = t.`from_id` LEFT JOIN `players` r ON r.`id` = t.`to_id` WHERE t.`created_at` >= ? ORDER BY t.`amount` DESC, t.`id` DESC LIMIT 50');
	$stmt->execute([$since]);
	$rows = '';
	foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $t) {
		$rows .= '<tr><td>' . Gm::when((int)$t['created_at']) . '</td><td>' . $e($t['kind']) . '</td><td><a href="' . $bot . '&player=' . (int)$t['from_id'] . '">' . $e($t['from_name'] ?? '#' . $t['from_id']) . '</a> <small class="text-muted">acc ' . (int)$t['from_account'] . ', ' . Gm::ip((int)$t['from_ip']) . '</small></td>'
			. '<td><a href="' . $bot . '&player=' . (int)$t['to_id'] . '">' . $e($t['to_name'] ?? '#' . $t['to_id']) . '</a> <small class="text-muted">acc ' . (int)$t['to_account'] . ((int)$t['to_ip'] ? ', ' . Gm::ip((int)$t['to_ip']) : '') . '</small></td><td><b>' . $gold($t['amount']) . '</b></td><td>' . $e($t['note']) . '</td></tr>';
	}
	$stmt = $db->prepare('SELECT t.`to_account`, COUNT(DISTINCT t.`from_account`) AS `senders`, SUM(t.`amount`) AS `total`, COUNT(*) AS `n`, MAX(t.`to_id`) AS `to_id` FROM `lunaris_gold_transfers` t WHERE t.`created_at` >= ? AND t.`to_account` <> t.`from_account` GROUP BY t.`to_account` HAVING `senders` >= 3 ORDER BY `senders` DESC, `total` DESC LIMIT 20');
	$stmt->execute([$since]);
	$receivers = '';
	$nameOf = $db->prepare('SELECT `name` FROM `players` WHERE `id` = ?');
	foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $r) {
		$nameOf->execute([(int)$r['to_id']]);
		$receivers .= '<tr><td>' . (int)$r['to_account'] . ' (<a href="' . $bot . '&player=' . (int)$r['to_id'] . '">' . $e($nameOf->fetchColumn() ?: '#' . $r['to_id']) . '</a>)</td><td><b>' . (int)$r['senders'] . '</b></td><td>' . (int)$r['n'] . '</td><td>' . $gold($r['total']) . '</td></tr>';
	}
	echo '<div class="card"><div class="card-header"><h5 class="m-0">Big transfers and trades, last 7 days (1kk or more)</h5></div><div class="card-body">'
		. ($receivers !== '' ? '<p><b>Fed by many accounts</b> (3 or more sending accounts): a buyer of gold, or a farm\'s collector?</p><table class="table table-sm"><tr><th>Receiving account</th><th>Sending accounts</th><th>Transfers</th><th>Gold</th></tr>' . $receivers . '</table>' : '')
		. ($rows === '' ? '<p class="mb-0">None.</p>' : '<table class="table table-sm mb-0"><tr><th>When</th><th>How</th><th>From</th><th>To</th><th>Gold</th><th>Note</th></tr>' . $rows . '</table>') . '</div></div>';

	// ------------------------------------------------------------------------------------------------------------ how
	$s = Gm::luaSettings('data/libs/systems/economy.lua');
	$v = static fn(string $key, $default) => $e($s[$key] ?? $default);
	echo '<div class="card"><div class="card-header"><h5 class="m-0">How alerts are raised</h5></div><div class="card-body"><ul class="mb-0">'
		. '<li><b>World gold</b>: +' . $v('worldAlertPercent', 20) . '% in a day, once the world holds ' . $gold($s['worldAlertMin'] ?? 500000000) . ' (a duplication bug shows up like this).</li>'
		. '<li><b>Account jump</b>: an account gaining ' . $v('accountAlertPercent', 5) . '% of the world\'s gold in a day (at least ' . $gold($s['accountAlertMin'] ?? 10000000) . ', at most ' . $gold($s['accountAlertMax'] ?? 500000000) . ').</li>'
		. '<li><b>Rare item</b>: an item with at most ' . $v('rareMax', 200) . ' pieces in the world (there a week before) gaining ' . $v('rareMinGain', 5) . '+ pieces and ' . $v('rareGainPercent', 50) . '% in a day.</li>'
		. '<li><b>Rich low level</b>: a character below level ' . $v('lowLevel', 50) . ' holding ' . $gold($s['lowLevelGold'] ?? 10000000) . ' or more (again only when it doubled within 30 days).</li>'
		. '<li><b>Market price</b>: a sale at ' . $v('marketTimes', 10) . 'x the item\'s 30-day average (' . $v('marketMinTrades', 3) . '+ earlier trades, ' . $gold($s['marketMinPrice'] ?? 1000000) . '+ in total): real money dressed up as a market sale.</li>'
		. '<li>Transfers and trades of ' . $gold($s['transferMin'] ?? 1000000) . '+ are logged. Staff characters are left out of every number. Settings: <code>data/libs/systems/economy.lua</code>.</li>'
		. '</ul></div></div>';
	echo Gm::auditBox('economy');
})($account_logged);
