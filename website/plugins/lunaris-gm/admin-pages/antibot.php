<?php
/**
 * Admin > Anti-Bot (Phase 3 #9, owner decisions D22/D23): the flags the game raises (long hunting, player reports,
 * GM checks, several characters from one IP hunting together), the reports and checks behind them, and the review:
 * false alarm / keep watching / banned, with a note. Flags never ban anyone: a GM looks, checks in game (/botcheck)
 * and bans there. Characters, IPs and the known homes/cafés (shared IPs) have their own views.
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisGm\Gm;

require_once PLUGINS . 'lunaris-gm/lib/Gm.php';

$title = 'Anti-Bot';

// a closure: admin pages run in the global scope and must not overwrite the template's variables
(static function (OTS_Account $adminAccount): void {
	$e = [Gm::class, 'e'];
	$db = Gm::db();
	$self = ADMIN_URL . '?p=antibot';
	$adminId = (int)$adminAccount->getId();
	$now = time();

	$missing = Gm::missingTables(['lunaris_bot_flags', 'lunaris_bot_flag_log', 'lunaris_activity', 'lunaris_player_reports', 'lunaris_bot_checks', 'lunaris_shared_ips']);
	if ($missing) {
		echo '<div class="alert alert-info">The game server creates these tables at its next start: ' . $e(implode(', ', $missing)) . '.</div>';
		return;
	}

	$levelBadge = static fn(int $level): string => $level >= 2 ? '<span class="badge badge-danger">Review</span>' : '<span class="badge badge-warning">Watch</span>';
	$statusNames = ['open' => 'Open', 'watching' => 'Keep watching', 'cleared' => 'False alarm', 'banned' => 'Banned'];
	$kindNames = ['hunting' => 'Hunting time', 'reports' => 'Player reports', 'botcheck' => 'GM check', 'multiclient' => 'Several characters, one IP'];
	$messages = [];

	// ------------------------------------------------------------------------------------------------------------ actions
	if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['action'])) {
		csrfProtect();
		// (LunarisOT, the cloud steward for T4's adversarial review: a field sent as an array is refused, never cast:
		// flag[]=5 read as flag 1, and an array note or status raised PHP's "Array to string conversion")
		$text = static fn(string $field): string => is_string($_POST[$field] ?? null) ? $_POST[$field] : '';
		$note = mb_substr(trim($text('note')), 0, 1000);
		switch ($_POST['action']) {
			case 'review':
				$status = $text('status');
				$flagId = ctype_digit($text('flag')) ? (int)$text('flag') : 0;
				$stmt = $db->prepare('SELECT `id`, `level`, `player_id`, `ip_key`, `kind`, `status`, `note`, `reviewed_by`, `reviewed_at` FROM `lunaris_bot_flags` WHERE `id` = ?');
				$stmt->execute([$flagId]);
				$flag = $stmt->fetch(PDO::FETCH_ASSOC);
				if (!$flag || !isset($statusNames[$status])) {
					$messages[] = ['danger', 'Unknown flag or review.'];
					break;
				}
				// LunarisOT (cloud T4-01): the review counts only for the flag as the GM saw it. The game raises a flag while
				// the page is open (AntiBot.raise), and a false alarm reopens only above its reviewed level (or after
				// reopenDays): a "watch" reviewed after it became "review", or a false alarm reopened meanwhile, was closed
				// unseen. The form sends the level and status it showed (a request with neither: the ones read here, as
				// before; one of them malformed: refused); the update waits for both, and refuses when the game changed
				// them meanwhile.
				$sentLevel = $_POST['level'] ?? null;
				$sentStatus = $_POST['seen_status'] ?? null;
				if (($sentLevel !== null || $sentStatus !== null) && !(is_string($sentLevel) && ctype_digit($sentLevel) && is_string($sentStatus) && isset($statusNames[$sentStatus]))) {
					$messages[] = ['danger', 'Unknown flag or review.'];
					break;
				}
				$seenLevel = $sentLevel !== null ? (int)$sentLevel : (int)$flag['level'];
				$seenStatus = $sentStatus !== null ? $sentStatus : (string)$flag['status'];
				$stmt = $db->prepare('UPDATE `lunaris_bot_flags` SET `status` = ?, `reviewed_by` = ?, `reviewed_at` = ?, `reviewed_level` = `level`, `note` = ? WHERE `id` = ? AND `level` = ? AND `status` = ?');
				$stmt->execute([$status, $adminId, $now, $note, $flagId, $seenLevel, $seenStatus]);
				if ($stmt->rowCount() === 0) {
					// no row changed: the flag holds this review already (a double click, or the same review saved again
					// in one second: MariaDB counts changed rows), or the game or another GM changed it meanwhile. Saved
					// only when the row holds what this request wrote, so no second history line either.
					$read = $db->prepare('SELECT `status`, `reviewed_by`, `note` FROM `lunaris_bot_flags` WHERE `id` = ?');
					$read->execute([$flagId]);
					$current = $read->fetch(PDO::FETCH_ASSOC) ?: null;
					if ($current === null) {
						$messages[] = ['danger', 'Unknown flag or review.'];
						break;
					}
					$messages[] = (string)$current['status'] === $status && (int)$current['reviewed_by'] === $adminId && (string)$current['note'] === $note
						? ['success', 'Saved: ' . $statusNames[$status] . '.']
						: ['warning', 'This flag changed since the page was shown (raised again, or reopened): look at it again, then save your review.'];
					if ((int)$flag['player_id'] > 0) {
						$_GET['player'] = (int)$flag['player_id'];
					} else {
						$_GET['ip'] = (int)$flag['ip_key'];
					}
					break;
				}
				// the history (website chat 2): the note and review are overwritten in the flag, the audit log keeps them
				Gm::audit($adminId, 'antibot', 'review flag', ($kindNames[$flag['kind']] ?? $flag['kind']) . ' flag ' . $flagId . ((int)$flag['player_id'] > 0 ? ' (player ' . (int)$flag['player_id'] . ')' : ' (' . Gm::ip((int)$flag['ip_key']) . ')'),
					['status' => $flag['status'], 'note' => $flag['note'], 'reviewed_by' => (int)$flag['reviewed_by'], 'reviewed_at' => (int)$flag['reviewed_at']],
					['status' => $status, 'note' => $note, 'reviewed_by' => $adminId, 'reviewed_at' => $now]);
				$db->prepare('INSERT INTO `lunaris_bot_flag_log` (`flag_id`, `level`, `text`, `created_at`) VALUES (?, ?, ?, ?)')
					->execute([$flagId, (int)$flag['level'], mb_substr('Reviewed by account ' . $adminId . ': ' . $statusNames[$status] . ($note !== '' ? ' - ' . $note : ''), 0, 512), $now]);
				$messages[] = ['success', 'Saved: ' . $statusNames[$status] . '.'];
				if ((int)$flag['player_id'] > 0) {
					$_GET['player'] = (int)$flag['player_id'];
				} else {
					$_GET['ip'] = (int)$flag['ip_key'];
				}
				break;
			case 'shared':
				$ip = Gm::ipNumber($text('ip'));
				$max = max(1, min(50, (int)($_POST['max'] ?? 0)));
				if ($ip === null || $note === '') {
					$messages[] = ['danger', 'Give an IPv4 address and a note (who plays there).'];
					break;
				}
				$stmt = $db->prepare('SELECT `max_chars`, `note`, `added_by`, `added_at` FROM `lunaris_shared_ips` WHERE `ip` = ?');
				$stmt->execute([$ip]);
				$was = $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
				$db->prepare('REPLACE INTO `lunaris_shared_ips` (`ip`, `max_chars`, `note`, `added_by`, `added_at`) VALUES (?, ?, ?, ?, ?)')
					->execute([$ip, $max, mb_substr($note, 0, 255), $adminId, $now]);
				Gm::audit($adminId, 'antibot', $was ? 'change home mark' : 'mark home', Gm::ip($ip), $was, ['max_chars' => $max, 'note' => mb_substr($note, 0, 255), 'added_by' => $adminId, 'added_at' => $now]);
				// the open flag about this IP is answered by the mark
				$stmt = $db->prepare("SELECT `id`, `level` FROM `lunaris_bot_flags` WHERE `kind` = 'multiclient' AND `ip_key` = ? AND `status` IN ('open', 'watching')");
				$stmt->execute([$ip]);
				foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $flag) {
					// (LunarisOT, the cloud steward for T4's adversarial review: only while still open or watched; a GM's
					// "Banned" saved since the read above stays, and gets no history line)
					$clear = $db->prepare("UPDATE `lunaris_bot_flags` SET `status` = 'cleared', `reviewed_by` = ?, `reviewed_at` = ?, `reviewed_level` = `level`, `note` = ? WHERE `id` = ? AND `status` IN ('open', 'watching')");
					$clear->execute([$adminId, $now, 'Known home or cafe (up to ' . $max . '): ' . $note, $flag['id']]);
					if ($clear->rowCount() === 0) {
						continue;
					}
					$db->prepare('INSERT INTO `lunaris_bot_flag_log` (`flag_id`, `level`, `text`, `created_at`) VALUES (?, ?, ?, ?)')
						->execute([$flag['id'], $flag['level'], mb_substr('Marked by account ' . $adminId . ' as a known home or cafe (up to ' . $max . '): ' . $note, 0, 512), $now]);
				}
				$messages[] = ['success', Gm::ip($ip) . ' is a known home or cafe for up to ' . $max . ' characters (the game reads it within 10 minutes).'];
				$_GET['ip'] = $ip;
				break;
			case 'unshare':
				// the history (website chat 2): the mark is deleted, the audit log keeps what it said
				$stmt = $db->prepare('SELECT `max_chars`, `note`, `added_by`, `added_at` FROM `lunaris_shared_ips` WHERE `ip` = ?');
				$stmt->execute([(int)($_POST['ip'] ?? 0)]);
				$was = $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
				$db->prepare('DELETE FROM `lunaris_shared_ips` WHERE `ip` = ?')->execute([(int)($_POST['ip'] ?? 0)]);
				if ($was) {
					Gm::audit($adminId, 'antibot', 'remove home mark', Gm::ip((int)($_POST['ip'] ?? 0)), $was, null);
				}
				$messages[] = ['success', Gm::ip((int)($_POST['ip'] ?? 0)) . ' is no longer marked.'];
				break;
		}
	}
	foreach ($messages as [$kind, $text]) {
		echo '<div class="alert alert-' . $kind . '">' . $e($text) . '</div>';
	}
	$csrf = csrf(true);

	$reviewForm = static function (array $flag) use ($self, $csrf, $statusNames, $e): string {
		// no default: a GM always picks the outcome
		$options = '<option value="">Your review...</option>';
		foreach ($statusNames as $value => $label) {
			if ($value !== $flag['status']) {
				$options .= '<option value="' . $value . '">' . $e($value === 'open' ? 'Open again' : $label) . '</option>';
			}
		}
		return '<form method="post" action="' . $self . '" class="form-inline mt-2">' . $csrf
			. '<input type="hidden" name="action" value="review"/><input type="hidden" name="flag" value="' . (int)$flag['id'] . '"/><input type="hidden" name="level" value="' . (int)$flag['level'] . '"/><input type="hidden" name="seen_status" value="' . $e($flag['status']) . '"/>'
			. '<select class="form-control form-control-sm mr-2" name="status" required>' . $options . '</select>'
			. '<input class="form-control form-control-sm mr-2" style="width: 420px;" name="note" maxlength="1000" placeholder="Note (what you saw, why)" value="' . $e($flag['note']) . '"/>'
			. '<button class="btn btn-sm btn-primary" type="submit">Save review</button></form>';
	};

	$flagCard = static function (array $flag, array $log) use ($e, $levelBadge, $statusNames, $kindNames, $reviewForm): string {
		$html = '<div class="card card-outline card-' . ((int)$flag['level'] >= 2 ? 'danger' : 'warning') . '"><div class="card-header"><h5 class="m-0">'
			. $levelBadge((int)$flag['level']) . ' ' . $e($kindNames[$flag['kind']] ?? $flag['kind']) . ': ' . $e($flag['reason']) . '</h5></div><div class="card-body">'
			. '<p class="mb-1">' . $e($flag['details']) . '</p>'
			. '<p class="mb-1 text-muted">First ' . Gm::when((int)$flag['first_at']) . ', last ' . Gm::when((int)$flag['last_at']) . ', raised ' . (int)$flag['hits'] . ' time' . ((int)$flag['hits'] === 1 ? '' : 's')
			. '. Status: <b>' . $e($statusNames[$flag['status']] ?? $flag['status']) . '</b>' . ((int)$flag['reviewed_at'] > 0 ? ' (account ' . (int)$flag['reviewed_by'] . ', ' . Gm::when((int)$flag['reviewed_at']) . ')' : '')
			. ($flag['note'] !== '' ? '. Note: ' . $e($flag['note']) : '') . '</p>'
			. $reviewForm($flag);
		if ($log) {
			$html .= '<details class="mt-2"><summary>History (' . count($log) . ')</summary><table class="table table-sm mb-0">';
			foreach ($log as $line) {
				$html .= '<tr><td style="width: 150px;">' . Gm::when((int)$line['created_at']) . '</td><td>' . $e($line['text']) . '</td></tr>';
			}
			$html .= '</table></details>';
		}
		return $html . '</div></div>';
	};

	$logOf = static function (int $flagId) use ($db): array {
		$stmt = $db->prepare('SELECT `text`, `created_at` FROM `lunaris_bot_flag_log` WHERE `flag_id` = ? ORDER BY `id` DESC LIMIT 50');
		$stmt->execute([$flagId]);
		return $stmt->fetchAll(PDO::FETCH_ASSOC);
	};

	$playerLink = static fn(int $id, ?string $name): string => '<a href="' . $self . '&player=' . $id . '">' . $e($name ?? ('#' . $id)) . '</a>';
	$ipLink = static fn(int $ip): string => '<a href="' . $self . '&ip=' . $ip . '">' . Gm::ip($ip) . '</a>';

	$reportTable = static function (array $rows, bool $showTarget) use ($e, $playerLink): string {
		if (!$rows) {
			return '<p class="mb-0">None.</p>';
		}
		$html = '<table class="table table-sm table-striped mb-0"><tr><th>When</th><th>By</th>' . ($showTarget ? '<th>About</th>' : '') . '<th>Reason</th><th>Saw it</th><th>Where</th></tr>';
		foreach ($rows as $r) {
			$html .= '<tr><td>' . Gm::when((int)$r['created_at']) . '</td><td>' . $playerLink((int)$r['reporter_id'], $r['reporter']) . ' <small class="text-muted">' . Gm::ip((int)$r['reporter_ip']) . '</small></td>'
				. ($showTarget ? '<td>' . $playerLink((int)$r['target_id'], $r['target']) . '</td>' : '')
				. '<td>' . $e($r['reason']) . '</td><td>' . ((int)$r['witness'] ? 'yes' : '') . '</td><td><small>' . $e($r['place']) . '</small></td></tr>';
		}
		return $html . '</table>';
	};

	$checkTable = static function (array $rows, bool $showPlayer) use ($e, $playerLink): string {
		if (!$rows) {
			return '<p class="mb-0">None.</p>';
		}
		$outcomes = ['waiting' => 'waiting', 'answered' => 'answered', 'hunting' => '<b class="text-danger">no answer, kept hunting</b>', 'no answer' => 'no answer (not hunting)', 'logged out' => 'logged out'];
		$html = '<table class="table table-sm table-striped mb-0"><tr><th>Sent</th>' . ($showPlayer ? '<th>Character</th>' : '') . '<th>GM</th><th>Outcome</th><th>Answer after</th><th>Experience meanwhile</th></tr>';
		foreach ($rows as $r) {
			$html .= '<tr><td>' . Gm::when((int)$r['sent_at']) . '</td>' . ($showPlayer ? '<td>' . $playerLink((int)$r['player_id'], $r['name']) . '</td>' : '')
				. '<td>' . $e($r['gm'] ?? '#' . $r['gm_id']) . '</td><td>' . ($outcomes[$r['outcome']] ?? $e($r['outcome'])) . '</td>'
				. '<td>' . ((int)$r['answered_at'] > 0 ? ((int)$r['answered_at'] - (int)$r['sent_at']) . ' s' : '') . '</td><td>' . number_format((int)$r['exp_during']) . '</td></tr>';
		}
		return $html . '</table>';
	};

	$sharedForm = static function (int $ip, int $max, string $note) use ($self, $csrf, $e): string {
		return '<form method="post" action="' . $self . '" class="form-inline">' . $csrf . '<input type="hidden" name="action" value="shared"/>'
			. '<input class="form-control form-control-sm mr-2" name="ip" placeholder="IPv4 address" value="' . ($ip ? Gm::ip($ip) : '') . '" required/>'
			. '<input class="form-control form-control-sm mr-2" style="width: 90px;" type="number" min="1" max="50" name="max" value="' . max(1, $max) . '" title="How many characters play there"/>'
			. '<input class="form-control form-control-sm mr-2" style="width: 360px;" name="note" maxlength="255" placeholder="Who plays there (e.g. brothers Ana and Leo, internet cafe)" value="' . $e($note) . '" required/>'
			. '<button class="btn btn-sm btn-secondary" type="submit">Mark as a known home or cafe</button></form>';
	};

	if (isset($_GET['player']) || isset($_GET['ip'])) {
		echo '<p><a href="' . $self . '">&laquo; All flags</a></p>';
	}

	if (isset($_GET['player'])) {
		// -------------------------------------------------------------------------------------------------------- one character
		$playerId = (int)$_GET['player'];
		$stmt = $db->prepare('SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, p.`account_id`, p.`lastlogin`, p.`lastip`, p.`group_id`, (SELECT COUNT(*) FROM `players_online` o WHERE o.`player_id` = p.`id`) AS `online` FROM `players` p WHERE p.`id` = ?');
		$stmt->execute([$playerId]);
		$p = $stmt->fetch(PDO::FETCH_ASSOC);
		if (!$p) {
			echo '<div class="alert alert-warning">No character #' . $playerId . '.</div>';
			return;
		}
		$stmt = $db->prepare('SELECT `reason`, `banned_at`, `expires_at` FROM `account_bans` WHERE `account_id` = ?');
		$stmt->execute([$p['account_id']]);
		$ban = $stmt->fetch(PDO::FETCH_ASSOC);
		echo '<div class="card"><div class="card-header"><h5 class="m-0">' . $e($p['name']) . ' &mdash; level ' . (int)$p['level'] . ' ' . $e(Gm::vocation((int)$p['vocation'])) . '</h5></div><div class="card-body">'
			. '<p class="mb-1">' . ((int)$p['online'] ? '<b class="text-success">Online now</b>' : 'Offline, last login ' . Gm::when((int)$p['lastlogin'])) . ' &middot; account ' . (int)$p['account_id'] . ' &middot; last IP ' . $ipLink((int)$p['lastip'])
			. ($ban ? ' &middot; <b class="text-danger">banned' . ((int)$ban['expires_at'] > 0 ? ' until ' . Gm::when((int)$ban['expires_at']) : ' for good') . '</b> (' . $e($ban['reason']) . ')' : '') . '</p>'
			. '<p class="mb-0 text-muted">In game: <code>/botcheck ' . $e($p['name']) . '</code> asks for !here within 5 minutes; <code>/ban</code> bans. Flags never ban anyone by themselves.</p></div></div>';

		$stmt = $db->prepare('SELECT * FROM `lunaris_bot_flags` WHERE `player_id` = ? ORDER BY `level` DESC, `last_at` DESC');
		$stmt->execute([$playerId]);
		$flags = $stmt->fetchAll(PDO::FETCH_ASSOC);
		foreach ($flags as $flag) {
			echo $flagCard($flag, $logOf((int)$flag['id']));
		}
		if (!$flags) {
			echo '<div class="alert alert-light">No flags.</div>';
		}

		// the character's gold at the latest economy snapshot (Admin > Economy)
		$stmt = $db->prepare('SELECT d.`day`, d.`created_at`, h.`gold`, h.`bank`, h.`depot`, h.`carried`, h.`houses`, h.`market`, h.`inbox`, h.`rewards` FROM (SELECT `day`, `created_at` FROM `lunaris_economy_daily` ORDER BY `day` DESC LIMIT 1) d LEFT JOIN `lunaris_economy_holders` h ON h.`day` = d.`day` AND h.`player_id` = ?');
		$stmt->execute([$playerId]);
		if ($g = $stmt->fetch(PDO::FETCH_ASSOC)) {
			$money = static fn($n) => number_format((int)$n);
			echo '<div class="card"><div class="card-body py-2"><b>Gold</b> at the economy snapshot of ' . Gm::when((int)$g['created_at']) . ': '
				. ($g['gold'] === null ? 'none.' : '<b>' . $money($g['gold']) . '</b> (bank ' . $money($g['bank']) . ', depot ' . $money($g['depot']) . ', carried ' . $money($g['carried']) . ', house ' . $money($g['houses']) . ', market offers ' . $money($g['market']) . ', mail and reward chest ' . $money((int)$g['inbox'] + (int)$g['rewards']) . ').')
				. ' <a href="' . ADMIN_URL . '?p=economy">Admin &gt; Economy</a></div></div>';
		}

		// the last 14 server days of hunting, every day (a day without a row had no hunting)
		$today = tibiaot_server_day($now); // LunarisOT (cloud T4-04): by the clock, as the game counts it (DST)
		$stmt = $db->prepare('SELECT `day`, `hunt_minutes`, `longest_stretch`, `experience` FROM `lunaris_activity` WHERE `player_id` = ? AND `day` > ?');
		$stmt->execute([$playerId, date('Y-m-d', strtotime($today . ' 12:00') - 14 * 86400)]);
		$byDay = [];
		foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $a) {
			$byDay[$a['day']] = $a;
		}
		$rows = '';
		for ($k = 0; $k < 14; $k++) {
			$day = date('Y-m-d', strtotime($today . ' 12:00') - $k * 86400);
			$a = $byDay[$day] ?? ['hunt_minutes' => 0, 'longest_stretch' => 0, 'experience' => 0];
			$minutes = (int)$a['hunt_minutes'];
			$width = min(100, (int)round($minutes / 1440 * 100));
			$bar = '<div style="background:#e9ecef;width:160px;height:12px;display:inline-block;vertical-align:middle;"><div style="background:' . ($minutes >= 720 ? '#dc3545' : ($minutes >= 480 ? '#ffc107' : '#28a745')) . ';width:' . $width . '%;height:12px;"></div></div>';
			$rows .= '<tr style="white-space: nowrap;' . ($minutes === 0 ? ' color: #6c757d;' : '') . '"><td>' . $e(date('D j M', strtotime($day))) . ($k === 0 ? ' (today so far)' : '') . '</td><td>' . $bar . ' ' . Gm::hours($minutes) . '</td><td>' . Gm::hours((int)$a['longest_stretch']) . '</td><td>' . number_format((int)$a['experience']) . '</td></tr>';
		}
		echo '<div class="card"><div class="card-header"><h5 class="m-0">Hunting, last 14 server days</h5></div><div class="card-body">'
			. '<table class="table table-sm mb-0"><tr><th>Day (06:00 to 06:00)</th><th>Hunted (of 24 h)</th><th>Longest without a 20-min break</th><th>Experience</th></tr>' . $rows . '</table>'
			. '<p class="text-muted mb-0 mt-2">A minute counts as hunting when the character gains experience. The game writes these every 15 minutes, so today can be up to 15 minutes behind. Green under 8 h, yellow 8-12 h, red 12 h or more.</p></div></div>';

		$stmt = $db->prepare('SELECT r.*, rp.`name` AS `reporter`, tp.`name` AS `target` FROM `lunaris_player_reports` r LEFT JOIN `players` rp ON rp.`id` = r.`reporter_id` LEFT JOIN `players` tp ON tp.`id` = r.`target_id` WHERE r.`target_id` = ? ORDER BY r.`id` DESC LIMIT 50');
		$stmt->execute([$playerId]);
		echo '<div class="card"><div class="card-header"><h5 class="m-0">Reports about ' . $e($p['name']) . '</h5></div><div class="card-body">' . $reportTable($stmt->fetchAll(PDO::FETCH_ASSOC), false) . '</div></div>';
		$stmt = $db->prepare('SELECT r.*, rp.`name` AS `reporter`, tp.`name` AS `target` FROM `lunaris_player_reports` r LEFT JOIN `players` rp ON rp.`id` = r.`reporter_id` LEFT JOIN `players` tp ON tp.`id` = r.`target_id` WHERE r.`reporter_id` = ? ORDER BY r.`id` DESC LIMIT 20');
		$stmt->execute([$playerId]);
		echo '<div class="card"><div class="card-header"><h5 class="m-0">Reports made by ' . $e($p['name']) . '</h5></div><div class="card-body">' . $reportTable($stmt->fetchAll(PDO::FETCH_ASSOC), true) . '</div></div>';
		$stmt = $db->prepare('SELECT c.*, g.`name` AS `gm` FROM `lunaris_bot_checks` c LEFT JOIN `players` g ON g.`id` = c.`gm_id` WHERE c.`player_id` = ? ORDER BY c.`id` DESC LIMIT 20');
		$stmt->execute([$playerId]);
		echo '<div class="card"><div class="card-header"><h5 class="m-0">GM checks</h5></div><div class="card-body">' . $checkTable($stmt->fetchAll(PDO::FETCH_ASSOC), false) . '</div></div>';

		// other characters of the account and of the last IP
		$stmt = $db->prepare('SELECT `id`, `name`, `level`, `account_id`, `lastip` FROM `players` WHERE (`account_id` = ? OR (`lastip` = ? AND `lastip` <> 0)) AND `id` <> ? ORDER BY `account_id` = ? DESC, `level` DESC LIMIT 30');
		$stmt->execute([$p['account_id'], $p['lastip'], $playerId, $p['account_id']]);
		$others = '';
		foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $o) {
			$others .= '<tr><td>' . $playerLink((int)$o['id'], $o['name']) . '</td><td>' . (int)$o['level'] . '</td><td>' . ((int)$o['account_id'] === (int)$p['account_id'] ? 'same account' : 'account ' . (int)$o['account_id'] . ', same last IP') . '</td></tr>';
		}
		echo '<div class="card"><div class="card-header"><h5 class="m-0">Other characters (same account or same last IP)</h5></div><div class="card-body">'
			. ($others === '' ? '<p class="mb-0">None.</p>' : '<table class="table table-sm mb-0"><tr><th>Name</th><th>Level</th><th>Link</th></tr>' . $others . '</table>') . '</div></div>';
		return;
	}

	if (isset($_GET['ip'])) {
		// -------------------------------------------------------------------------------------------------------- one IP
		$ip = (int)$_GET['ip'];
		echo '<h4>IP ' . Gm::ip($ip) . '</h4>';
		$stmt = $db->prepare("SELECT * FROM `lunaris_bot_flags` WHERE `ip_key` = ? AND `kind` = 'multiclient'");
		$stmt->execute([$ip]);
		foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $flag) {
			echo $flagCard($flag, $logOf((int)$flag['id']));
		}
		$stmt = $db->prepare('SELECT p.`id`, p.`name`, p.`level`, p.`account_id`, p.`lastlogin`, (SELECT COUNT(*) FROM `players_online` o WHERE o.`player_id` = p.`id`) AS `online` FROM `players` p WHERE p.`lastip` = ? AND ? <> 0 ORDER BY `online` DESC, p.`lastlogin` DESC LIMIT 50');
		$stmt->execute([$ip, $ip]);
		$rows = '';
		foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $o) {
			$rows .= '<tr><td>' . $playerLink((int)$o['id'], $o['name']) . '</td><td>' . (int)$o['level'] . '</td><td>' . (int)$o['account_id'] . '</td><td>' . ((int)$o['online'] ? '<b class="text-success">online</b>' : Gm::when((int)$o['lastlogin'])) . '</td></tr>';
		}
		echo '<div class="card"><div class="card-header"><h5 class="m-0">Characters whose last login came from this IP</h5></div><div class="card-body">'
			. ($rows === '' ? '<p class="mb-0">None.</p>' : '<table class="table table-sm mb-0"><tr><th>Name</th><th>Level</th><th>Account</th><th>Online / last login</th></tr>' . $rows . '</table>') . '</div></div>';
		$stmt = $db->prepare('SELECT * FROM `lunaris_shared_ips` WHERE `ip` = ?');
		$stmt->execute([$ip]);
		$shared = $stmt->fetch(PDO::FETCH_ASSOC);
		echo '<div class="card"><div class="card-header"><h5 class="m-0">Known home or cafe?</h5></div><div class="card-body">'
			. ($shared ? '<p>Marked: up to ' . (int)$shared['max_chars'] . ' characters, "' . $e($shared['note']) . '" (account ' . (int)$shared['added_by'] . ', ' . Gm::when((int)$shared['added_at']) . ').</p>' : '<p>Families, cafes and mobile networks share one IP. If you know who plays here, mark it: up to that many characters hunting together raise no flag.</p>')
			. $sharedForm($ip, $shared ? (int)$shared['max_chars'] : 3, $shared['note'] ?? '') . '</div></div>';
		return;
	}

	// ------------------------------------------------------------------------------------------------------------ list
	$s = Gm::luaSettings('data/libs/systems/anti_bot.lua');
	$counts = ['review' => 0, 'watch' => 0, 'watching' => 0];
	foreach ($db->query("SELECT `status`, `level`, COUNT(*) AS `n` FROM `lunaris_bot_flags` WHERE `status` IN ('open', 'watching') GROUP BY `status`, `level`")->fetchAll(PDO::FETCH_ASSOC) as $c) {
		if ($c['status'] === 'watching') {
			$counts['watching'] += (int)$c['n'];
		} else {
			$counts[(int)$c['level'] >= 2 ? 'review' : 'watch'] += (int)$c['n'];
		}
	}
	echo '<div class="row">'
		. '<div class="col-md-3"><div class="small-box bg-danger"><div class="inner"><h3>' . $counts['review'] . '</h3><p>Open: review</p></div></div></div>'
		. '<div class="col-md-3"><div class="small-box bg-warning"><div class="inner"><h3>' . $counts['watch'] . '</h3><p>Open: watch</p></div></div></div>'
		. '<div class="col-md-3"><div class="small-box bg-info"><div class="inner"><h3>' . $counts['watching'] . '</h3><p>Keep watching</p></div></div></div>'
		. '<div class="col-md-3"><div class="small-box bg-light"><div class="inner"><h3>' . (int)$db->query('SELECT COUNT(*) FROM `lunaris_player_reports` WHERE `created_at` > ' . ($now - 7 * 86400))->fetchColumn() . '</h3><p>Player reports, 7 days</p></div></div></div>'
		. '</div>';

	$status = (string)($_GET['status'] ?? 'open');
	$kind = (string)($_GET['kind'] ?? '');
	$tabs = '';
	foreach (['open' => 'Open', 'watching' => 'Keep watching', 'cleared' => 'False alarms', 'banned' => 'Banned', 'all' => 'All'] as $value => $label) {
		$tabs .= '<li class="nav-item"><a class="nav-link' . ($status === $value ? ' active' : '') . '" href="' . $self . '&status=' . $value . ($kind !== '' ? '&kind=' . $e($kind) : '') . '">' . $label . '</a></li>';
	}
	$kinds = '<a class="btn btn-sm ' . ($kind === '' ? 'btn-secondary' : 'btn-outline-secondary') . ' mr-1" href="' . $self . '&status=' . $e($status) . '">Every kind</a>';
	foreach ($kindNames as $value => $label) {
		$kinds .= '<a class="btn btn-sm ' . ($kind === $value ? 'btn-secondary' : 'btn-outline-secondary') . ' mr-1" href="' . $self . '&status=' . $e($status) . '&kind=' . $value . '">' . $label . '</a>';
	}
	$where = [];
	$args = [];
	if ($status !== 'all') {
		$where[] = 'f.`status` = ?';
		$args[] = isset($statusNames[$status]) ? $status : 'open';
	}
	if (isset($kindNames[$kind])) {
		$where[] = 'f.`kind` = ?';
		$args[] = $kind;
	}
	$stmt = $db->prepare('SELECT f.*, p.`name`, p.`level` AS `plevel` FROM `lunaris_bot_flags` f LEFT JOIN `players` p ON p.`id` = f.`player_id`'
		. ($where ? ' WHERE ' . implode(' AND ', $where) : '') . ' ORDER BY f.`level` DESC, f.`last_at` DESC LIMIT 200');
	$stmt->execute($args);
	$rows = '';
	foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $f) {
		$who = (int)$f['player_id'] > 0 ? $playerLink((int)$f['player_id'], $f['name']) . ' <small class="text-muted">(' . (int)$f['plevel'] . ')</small>' : 'IP ' . $ipLink((int)$f['ip_key']);
		$details = mb_strlen($f['details']) > 140 ? mb_substr($f['details'], 0, 140) . '...' : $f['details'];
		$rows .= '<tr><td>' . $levelBadge((int)$f['level']) . '</td><td>' . $who . '</td><td>' . $e($kindNames[$f['kind']] ?? $f['kind']) . '</td><td><b>' . $e($f['reason']) . '</b><br/><small class="text-muted">' . $e($details) . '</small></td>'
			. '<td>' . (int)$f['hits'] . '</td><td>' . Gm::when((int)$f['last_at']) . '</td><td>' . $e($statusNames[$f['status']] ?? $f['status']) . '</td></tr>';
	}
	echo '<div class="card"><div class="card-header p-0 border-bottom-0"><ul class="nav nav-tabs">' . $tabs . '</ul></div><div class="card-body"><p>' . $kinds . '</p>'
		. ($rows === '' ? '<p class="mb-0">No flags here.</p>' : '<table class="table table-sm table-hover"><tr><th>Level</th><th>Character / IP</th><th>Kind</th><th>Why</th><th>Raised</th><th>Last</th><th>Status</th></tr>' . $rows . '</table>')
		. '<p class="text-muted mb-0">Open a character to see its hunting days, reports and checks, and to save a review. Nothing here bans anyone.</p></div></div>';

	$stmt = $db->query('SELECT r.*, rp.`name` AS `reporter`, tp.`name` AS `target` FROM `lunaris_player_reports` r LEFT JOIN `players` rp ON rp.`id` = r.`reporter_id` LEFT JOIN `players` tp ON tp.`id` = r.`target_id` ORDER BY r.`id` DESC LIMIT 20');
	echo '<div class="card"><div class="card-header"><h5 class="m-0">Latest player reports (!report)</h5></div><div class="card-body">' . $reportTable($stmt->fetchAll(PDO::FETCH_ASSOC), true) . '</div></div>';
	$stmt = $db->query('SELECT c.*, p.`name`, g.`name` AS `gm` FROM `lunaris_bot_checks` c LEFT JOIN `players` p ON p.`id` = c.`player_id` LEFT JOIN `players` g ON g.`id` = c.`gm_id` ORDER BY c.`id` DESC LIMIT 20');
	echo '<div class="card"><div class="card-header"><h5 class="m-0">Latest GM checks (/botcheck)</h5></div><div class="card-body">' . $checkTable($stmt->fetchAll(PDO::FETCH_ASSOC), true) . '</div></div>';

	$shared = $db->query('SELECT * FROM `lunaris_shared_ips` ORDER BY `added_at` DESC')->fetchAll(PDO::FETCH_ASSOC);
	$sharedRows = '';
	foreach ($shared as $row) {
		$sharedRows .= '<tr><td>' . $ipLink((int)$row['ip']) . '</td><td>' . (int)$row['max_chars'] . '</td><td>' . $e($row['note']) . '</td><td>' . Gm::when((int)$row['added_at']) . '</td><td>'
			. '<form method="post" action="' . $self . '" onsubmit="return confirm(\'Remove this mark?\');">' . $csrf . '<input type="hidden" name="action" value="unshare"/><input type="hidden" name="ip" value="' . (int)$row['ip'] . '"/><button class="btn btn-sm btn-link p-0" type="submit">remove</button></form></td></tr>';
	}
	echo '<div class="card"><div class="card-header"><h5 class="m-0">Known homes and cafes (shared IPs)</h5></div><div class="card-body">'
		. ($sharedRows === '' ? '<p>None yet.</p>' : '<table class="table table-sm"><tr><th>IP</th><th>Up to</th><th>Note</th><th>Added</th><th></th></tr>' . $sharedRows . '</table>')
		. $sharedForm(0, 3, '') . '</div></div>';

	// what raises a flag (the game's live settings)
	$v = static fn(string $key, $default) => $e($s[$key] ?? $default);
	echo '<div class="card"><div class="card-header"><h5 class="m-0">How flags are raised</h5></div><div class="card-body"><ul class="mb-0">'
		. '<li><b>Hunting time</b> (a minute counts when the character gains experience; ' . $v('breakMinutes', 20) . ' minutes without experience are a break): watch at ' . $v('stretchWatchHours', 8) . ' h without a break or ' . $v('dayWatchHours', 14) . ' h in a server day; review at ' . $v('stretchReviewHours', 12) . ' h, ' . $v('dayReviewHours', 18) . ' h, or ' . $v('streakHours', 12) . ' h+ ' . $v('streakDays', 3) . ' days in a row.</li>'
		. '<li><b>Player reports</b> (!report, level ' . $v('reportMinLevel', 20) . '+): watch from one; review from ' . $v('reportReviewPlayers', 3) . ' players on different IPs within ' . $v('reportDays', 7) . ' days.</li>'
		. '<li><b>GM check</b> (/botcheck): review when the character kept gaining experience without saying !here within ' . $v('botcheckSeconds', 300) . ' seconds.</li>'
		. '<li><b>Several characters, one IP</b>: ' . $v('sharedIpMin', 3) . '+ hunting at the same time for ' . $v('sharedIpMinutes', 30) . ' minutes (review from ' . $v('sharedIpReview', 5) . '); the rule is at most 2 per person, but families and cafes share IPs.</li>'
		. '<li>Review flags message the GMs online. A false alarm comes back only at a higher level or after ' . $v('reopenDays', 7) . ' days. Settings: <code>data/libs/systems/anti_bot.lua</code>.</li>'
		. '</ul></div></div>';
	echo Gm::auditBox('antibot');
})($account_logged);
