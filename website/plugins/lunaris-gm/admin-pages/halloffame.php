<?php
/**
 * Admin > Hall of Fame (Phase 3 #6): every record the game wrote (data/libs/systems/hall_of_fame.lua), newest first,
 * with its place (the first is place 1), and next to each character its open anti-bot flags and bans. A GM voids a
 * record (bug abuse, a flagged bot) with a reason, or restores it; the reason, the GM and the time are kept. The next
 * in line moves up on the website at once and in the game within a minute (the game polls lunaris_hof_meta).
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisGm\Gm;

require_once PLUGINS . 'lunaris-gm/lib/Gm.php';

$title = 'Hall of Fame';

(static function (OTS_Account $adminAccount): void {
	$e = [Gm::class, 'e'];
	$db = Gm::db();
	$self = ADMIN_URL . '?p=halloffame';
	$bot = ADMIN_URL . '?p=antibot';
	$adminId = (int)$adminAccount->getId();
	$now = time();

	$missing = Gm::missingTables(['lunaris_hof_marks', 'lunaris_hof_kills', 'lunaris_hof_kill_members', 'lunaris_hof_meta']);
	if ($missing) {
		echo '<div class="alert alert-info">The game server creates these tables at its next start: ' . $e(implode(', ', $missing)) . '.</div>';
		return;
	}
	$skills = ['magic' => 'Magic level', 'fist' => 'Fist fighting', 'club' => 'Club fighting', 'sword' => 'Sword fighting', 'axe' => 'Axe fighting', 'distance' => 'Distance fighting', 'shielding' => 'Shielding'];
	$titles = [];
	foreach ($db->query('SELECT `subject`, `title` FROM `lunaris_hof_subjects`')->fetchAll(PDO::FETCH_KEY_PAIR) as $subject => $t) {
		$titles[$subject] = $t;
	}
	$subjectTitle = static function (string $subject) use ($skills, $titles): string {
		[$kind, $value] = array_pad(explode(':', $subject, 2), 2, '');
		if ($kind === 'level') {
			return 'Level ' . number_format((int)$value);
		}
		return isset($skills[$kind]) ? $skills[$kind] . ' ' . (int)$value : ($titles[$subject] ?? $subject);
	};

	// ------------------------------------------------------------------------------------------ void / restore
	$messages = [];
	if ($_SERVER['REQUEST_METHOD'] === 'POST' && in_array($_POST['action'] ?? '', ['void', 'restore'], true)) {
		csrfProtect();
		$type = ($_POST['type'] ?? '') === 'kill' ? 'kill' : 'mark';
		$table = $type === 'kill' ? 'lunaris_hof_kills' : 'lunaris_hof_marks';
		$id = (int)($_POST['id'] ?? 0);
		$reason = mb_substr(trim((string)($_POST['reason'] ?? '')), 0, 255);
		$row = $db->query("SELECT * FROM `$table` WHERE `id` = $id")->fetch(PDO::FETCH_ASSOC);
		if (!$row) {
			$messages[] = ['danger', 'Unknown record.'];
		} elseif ($_POST['action'] === 'void' && mb_strlen($reason) < 3) {
			$messages[] = ['danger', 'Say why it is voided (the reason is kept).'];
		} elseif ($_POST['action'] === 'void' && (int)$row['voided_at'] > 0) {
			$messages[] = ['warning', 'Already voided.'];
		} else {
			if ($_POST['action'] === 'void') {
				$db->prepare("UPDATE `$table` SET `voided_at` = ?, `voided_by` = ?, `void_reason` = ? WHERE `id` = ?")->execute([$now, $adminId, $reason, $id]);
			} else {
				$db->prepare("UPDATE `$table` SET `voided_at` = 0, `voided_by` = 0, `void_reason` = '' WHERE `id` = ?")->execute([$id]);
			}
			$db->exec('UPDATE `lunaris_hof_meta` SET `version` = `version` + 1 WHERE `id` = 1');
			if (class_exists('\MyAAC\Cache\Cache')) {
				\MyAAC\Cache\Cache::getInstance()->delete('lunaris_hof_page');
			}
			$what = $type === 'kill' ? $row['boss'] . ' kill' : $row['name'] . ': ' . $subjectTitle($row['subject']);
			// the history: a restore clears who voided and why from the row, the audit log keeps it (website chat 2)
			Gm::audit($adminId, 'halloffame', $_POST['action'] === 'void' ? 'void' : 'restore', $what . ' (' . $type . ' ' . $id . ')',
				['voided_at' => (int)$row['voided_at'], 'voided_by' => (int)$row['voided_by'], 'void_reason' => (string)$row['void_reason']],
				$_POST['action'] === 'void' ? ['voided_at' => $now, 'voided_by' => $adminId, 'void_reason' => $reason] : ['voided_at' => 0, 'voided_by' => 0, 'void_reason' => '']);
			$messages[] = ['success', ($_POST['action'] === 'void' ? 'Voided: ' : 'Restored: ') . $what . '. The website shows it now, the game within a minute.'];
		}
	}
	foreach ($messages as [$kind, $text]) {
		echo '<div class="alert alert-' . $kind . '">' . $e($text) . '</div>';
	}
	$csrf = csrf(true);

	// ------------------------------------------------------------------------------------------ filters
	$show = (string)($_GET['show'] ?? 'firsts');
	$show = in_array($show, ['firsts', 'all', 'voided', 'bosses'], true) ? $show : 'firsts';
	$search = trim((string)($_GET['name'] ?? ''));
	$tabs = '';
	foreach (['firsts' => 'Firsts (places 1-3)', 'bosses' => 'Boss kills', 'all' => 'Every record', 'voided' => 'Voided'] as $value => $label) {
		$tabs .= '<li class="nav-item"><a class="nav-link' . ($show === $value ? ' active' : '') . '" href="' . $self . '&show=' . $value . ($search !== '' ? '&name=' . rawurlencode($search) : '') . '">' . $label . '</a></li>';
	}
	$form = '<form method="get" class="form-inline mb-2"><input type="hidden" name="p" value="halloffame"/><input type="hidden" name="show" value="' . $e($show) . '"/><input class="form-control form-control-sm mr-1" name="name" placeholder="Character name" value="' . $e($search) . '"/><button class="btn btn-sm btn-secondary">Search</button></form>';

	// open anti-bot flags and bans of the characters on the page
	$flagsOf = static function (array $playerIds) use ($db): array {
		$ids = implode(',', array_map('intval', array_unique($playerIds))) ?: '0';
		$flags = [];
		try {
			foreach ($db->query("SELECT `player_id`, MAX(`level`) AS `level` FROM `lunaris_bot_flags` WHERE `status` IN ('open', 'watching') AND `player_id` IN ($ids) GROUP BY `player_id`")->fetchAll(PDO::FETCH_ASSOC) as $f) {
				$flags[(int)$f['player_id']]['flag'] = (int)$f['level'];
			}
		} catch (Throwable) {
		}
		foreach ($db->query("SELECT p.`id` FROM `players` p JOIN `account_bans` b ON b.`account_id` = p.`account_id` WHERE p.`id` IN ($ids)")->fetchAll(PDO::FETCH_COLUMN) as $id) {
			$flags[(int)$id]['banned'] = true;
		}
		return $flags;
	};
	$badges = static function (int $playerId, array $flags) use ($bot): string {
		$out = '';
		if (!empty($flags[$playerId]['banned'])) {
			$out .= ' <span class="badge badge-dark">banned</span>';
		}
		if (isset($flags[$playerId]['flag'])) {
			$out .= ' <a href="' . $bot . '&player=' . $playerId . '" class="badge badge-' . ($flags[$playerId]['flag'] >= 2 ? 'danger">anti-bot review' : 'warning">anti-bot watch') . '</a>';
		}
		return $out;
	};
	$voidForm = static function (string $type, array $row) use ($self, $csrf, $e, $show, $search): string {
		$action = $self . '&show=' . $e($show) . ($search !== '' ? '&name=' . rawurlencode($search) : '');
		if ((int)$row['voided_at'] > 0) {
			return '<small class="text-muted">Voided ' . Gm::when((int)$row['voided_at']) . ' by account ' . (int)$row['voided_by'] . ': ' . $e($row['void_reason']) . '</small>'
				. '<form method="post" action="' . $action . '" class="mt-1">' . $csrf . '<input type="hidden" name="action" value="restore"/><input type="hidden" name="type" value="' . $type . '"/><input type="hidden" name="id" value="' . (int)$row['id'] . '"/><button class="btn btn-sm btn-outline-secondary" type="submit">Restore</button></form>';
		}
		return '<form method="post" action="' . $action . '" class="form-inline">' . $csrf . '<input type="hidden" name="action" value="void"/><input type="hidden" name="type" value="' . $type . '"/><input type="hidden" name="id" value="' . (int)$row['id'] . '"/>'
			. '<input class="form-control form-control-sm mr-1" name="reason" maxlength="255" placeholder="Reason (kept)" required minlength="3"/><button class="btn btn-sm btn-danger" type="submit">Void</button></form>';
	};

	$body = '';
	if ($show !== 'bosses') {
		// the marks with their place among the ones not voided
		$where = $show === 'voided' ? 'x.`voided_at` > 0' : ($show === 'firsts' ? 'x.`voided_at` = 0 AND x.`place` <= 3' : '1 = 1');
		$args = [];
		if ($search !== '') {
			$where .= ' AND x.`name` LIKE ?';
			$args[] = '%' . $search . '%';
		}
		$stmt = $db->prepare("SELECT x.* FROM (SELECT m.*, IF(m.`voided_at` = 0, ROW_NUMBER() OVER (PARTITION BY m.`subject`, m.`voided_at` = 0 ORDER BY m.`id`), NULL) AS `place` FROM `lunaris_hof_marks` m) x WHERE $where ORDER BY x.`id` DESC LIMIT 200");
		$stmt->execute($args);
		$marks = $stmt->fetchAll(PDO::FETCH_ASSOC);
		$flags = $flagsOf(array_column($marks, 'player_id'));
		$rows = '';
		foreach ($marks as $m) {
			$place = $m['place'] === null ? '<span class="text-muted">voided</span>' : '<b>' . (int)$m['place'] . '.</b>';
			$rows .= '<tr><td style="white-space: nowrap;">' . Gm::when((int)$m['achieved_at']) . ((int)$m['beta'] ? ' <span class="badge badge-secondary">beta</span>' : '') . '</td><td>' . $e($subjectTitle($m['subject'])) . '</td><td>' . $place . '</td>'
				. '<td><a href="' . $bot . '&player=' . (int)$m['player_id'] . '">' . $e($m['name']) . '</a> <small class="text-muted">level ' . (int)$m['level'] . ' ' . $e(Gm::vocation((int)$m['vocation'])) . '</small>' . $badges((int)$m['player_id'], $flags) . '</td><td>' . $voidForm('mark', $m) . '</td></tr>';
		}
		$body = $rows === '' ? '<p class="mb-0">Nothing here.</p>' : '<table class="table table-sm"><tr><th>When</th><th>Mark</th><th>Place</th><th>Character</th><th>Void</th></tr>' . $rows . '</table>';
	} else {
		$args = [];
		$where = '1 = 1';
		if ($search !== '') {
			$where = 'EXISTS (SELECT 1 FROM `lunaris_hof_kill_members` s WHERE s.`kill_id` = k.`id` AND s.`name` LIKE ?)';
			$args[] = '%' . $search . '%';
		}
		$stmt = $db->prepare("SELECT k.*, IF(k.`voided_at` = 0, ROW_NUMBER() OVER (PARTITION BY k.`race_id`, k.`voided_at` = 0 ORDER BY k.`id`), NULL) AS `place` FROM `lunaris_hof_kills` k WHERE $where ORDER BY k.`id` DESC LIMIT 200");
		$stmt->execute($args);
		$kills = $stmt->fetchAll(PDO::FETCH_ASSOC);
		$members = [];
		if ($kills) {
			foreach ($db->query('SELECT * FROM `lunaris_hof_kill_members` WHERE `kill_id` IN (' . implode(',', array_map(static fn($k) => (int)$k['id'], $kills)) . ') ORDER BY `share` DESC')->fetchAll(PDO::FETCH_ASSOC) as $m) {
				$members[(int)$m['kill_id']][] = $m;
			}
		}
		$flags = $flagsOf(array_merge([0], ...array_map(static fn($list) => array_column($list, 'player_id'), $members ?: [[]])));
		$rows = '';
		foreach ($kills as $k) {
			$team = [];
			foreach ($members[(int)$k['id']] ?? [] as $m) {
				$team[] = '<a href="' . $bot . '&player=' . (int)$m['player_id'] . '">' . $e($m['name']) . '</a> <small class="text-muted">' . (int)$m['share'] . '%</small>' . $badges((int)$m['player_id'], $flags);
			}
			$place = $k['place'] === null ? '<span class="text-muted">voided</span>' : '<b>' . (int)$k['place'] . '.</b> kill';
			$rows .= '<tr><td style="white-space: nowrap;">' . Gm::when((int)$k['killed_at']) . ((int)$k['beta'] ? ' <span class="badge badge-secondary">beta</span>' : '') . '</td><td>' . $e($k['boss']) . ' <small class="text-muted">' . $e($k['class']) . '</small></td><td>' . $place . '</td><td>' . implode(', ', $team) . '</td><td>' . $voidForm('kill', $k) . '</td></tr>';
		}
		$body = $rows === '' ? '<p class="mb-0">No boss kills recorded.</p>' : '<table class="table table-sm"><tr><th>When</th><th>Boss</th><th>Place</th><th>Team (share)</th><th>Void</th></tr>' . $rows . '</table>';
	}
	echo '<div class="card"><div class="card-header p-0 border-bottom-0"><ul class="nav nav-tabs">' . $tabs . '</ul></div><div class="card-body table-responsive">' . $form . $body
		. '<p class="text-muted mb-0">Place 1 is the first. Voiding keeps the record (with your reason) but leaves it out: the next in line moves up on the website now and in the game within a minute. A voided character does not become a first again for the same mark. Firsts recorded before the launch are marked beta and are emptied on launch day.</p></div></div>';
	echo Gm::auditBox('halloffame');
})($account_logged);
