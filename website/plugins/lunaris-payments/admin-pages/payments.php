<?php
/**
 * Admin > Payments: find payments, see their webhook events and coin ledger, refund, add or remove coins by hand
 * (with a logged reason), and lift payment locks. Money actions are for super admins only.
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisPayments\Payments;
use LunarisPayments\Providers\Provider;
use LunarisPayments\UserError;

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

$title = 'Payments';

// a closure: admin pages run in the global scope and must not overwrite the template's variables
(static function (OTS_Account $adminAccount): void {
	if (!Payments::schemaReady()) { // a page view never migrates (Payments::migrate is the installer's)
		$version = 0;
		$known = fetchDatabaseConfig('lunaris_payments_schema', $version);
		echo '<div class="alert alert-warning"><b>The payment tables are behind this code</b> (database version ' . ($known ? (int)$version : 'none') . ', code version '
			. Payments::SCHEMA_VERSION . '). Buying is paused and webhooks are answered "retry later" until the installer runs: on the VPS run '
			. '<code>sudo bash install.sh</code> again with the same options (it keeps everything), on the Windows test PC <code>tools\php\php.exe setup\myaac-bootstrap.php</code>.</div>';
		return;
	}
	$db = Payments::db();
	$adminId = (int)$adminAccount->getId();
	$canEdit = superAdmin();
	$e = static fn($text) => htmlspecialchars((string)$text, ENT_QUOTES, 'UTF-8');
	$self = ADMIN_URL . '?p=payments';
	$messages = [];

	// ---------------------------------------------------------------------------------------------------------------- actions
	if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['action'])) {
		csrfProtect();
		try {
			if (!$canEdit) {
				throw new UserError('Only super admins can change coins or payments.');
			}
			switch ($_POST['action']) {
				case 'adjust':
					$who = trim((string)($_POST['account'] ?? ''));
					$stmt = $db->prepare('SELECT `id` FROM `accounts` WHERE `id` = ? OR `email` = ? OR `name` = ? LIMIT 1');
					$stmt->execute([ctype_digit($who) ? (int)$who : 0, $who, $who]);
					$accountId = (int)$stmt->fetchColumn();
					if ($accountId === 0) {
						throw new UserError('No account matches "' . $who . '".');
					}
					$messages[] = ['success', Payments::adminAdjust($accountId, (int)($_POST['coins'] ?? 0), (string)($_POST['reason'] ?? ''), $adminId)];
					$_GET['account'] = $accountId;
					break;
				case 'refund':
					$messages[] = ['success', Payments::adminRefund((int)$_POST['payment'], $adminId, !empty($_POST['by_hand']))];
					$_GET['id'] = (int)$_POST['payment'];
					break;
				case 'unlock':
					Payments::adminUnlock((int)$_POST['account'], $adminId);
					$messages[] = ['success', 'Account ' . (int)$_POST['account'] . ' unlocked.'];
					$_GET['account'] = (int)$_POST['account'];
					break;
			}
		} catch (UserError $ex) {
			$messages[] = ['danger', $ex->getMessage()];
		}
	}

	foreach ($messages as [$kind, $text]) {
		echo '<div class="alert alert-' . $kind . '">' . $e($text) . '</div>';
	}

	// ---------------------------------------------------------------------------------------------------------------- setup
	$cfg = Payments::config();
	$providerRows = '';
	foreach (Payments::PROVIDERS as $name => $class) {
		$provider = Payments::provider($name);
		$on = !empty($cfg['providers'][$name]['enabled']);
		$providerRows .= '<tr><td>' . $e($name) . '</td><td>' . ($provider->isConfigured() ? 'keys set' : '<span class="text-danger">keys missing</span>') . '</td><td>'
			. ($on && $provider->isConfigured() ? '<b class="text-success">on</b>' : 'off') . '</td><td><code>' . $e(BASE_URL . 'payments/webhook/' . $name) . '</code></td></tr>';
	}
	echo '<div class="card card-' . (Payments::isSandbox() ? 'warning' : 'success') . ' card-outline"><div class="card-header"><h5 class="m-0">'
		. (Payments::isSandbox() ? 'Sandbox mode: test payments only' : 'Live mode: real money') . '</h5></div><div class="card-body">'
		. '<p>Key file: <code>' . $e(Payments::configPath()) . '</code> ' . ($cfg['configured'] ? '' : '<b class="text-danger">(missing: copy deploy/payments.example.php there)</b>') . '</p>'
		. '<table class="table table-sm"><tr><th>Provider</th><th>Keys</th><th>Buy button</th><th>Webhook URL (set it in the provider dashboard)</th></tr>' . $providerRows . '</table></div></div>';

	// ---------------------------------------------------------------------------------------------------------------- search
	$q = trim((string)($_GET['q'] ?? ''));
	echo '<div class="card"><div class="card-body"><form method="get" action="' . ADMIN_URL . '" class="form-inline">'
		. '<input type="hidden" name="p" value="payments"/>'
		. '<input class="form-control mr-2" style="width: 380px;" name="q" value="' . $e($q) . '" placeholder="Order LN-..., account id or e-mail, provider payment id"/>'
		. '<button class="btn btn-primary" type="submit">Search</button> <a class="btn btn-link" href="' . $self . '">Latest</a></form></div></div>';

	$paymentTable = static function (array $rows) use ($e, $self): string {
		if (!$rows) {
			return '<p>No payments.</p>';
		}
		$html = '<table class="table table-sm table-striped"><tr><th>#</th><th>Date</th><th>Order</th><th>Account</th><th>Provider</th><th>Coins</th><th>Price</th><th>Status</th><th>Mode</th></tr>';
		foreach ($rows as $r) {
			$html .= '<tr><td>' . (int)$r['id'] . '</td><td>' . date('Y-m-d H:i', (int)$r['created_at']) . '</td><td><a href="' . $self . '&id=' . (int)$r['id'] . '">' . $e($r['order_ref']) . '</a></td>'
				. '<td><a href="' . $self . '&account=' . (int)$r['account_id'] . '">' . (int)$r['account_id'] . '</a> ' . $e($r['email']) . '</td><td>' . $e($r['provider']) . '</td><td>' . (int)$r['coins'] . '</td>'
				. '<td>' . Provider::money((int)$r['amount_cents']) . ' ' . $e($r['currency']) . '</td><td>' . $e($r['status']) . ($r['locked'] ? ' <b class="text-danger">locked</b>' : '') . '</td><td>' . ($r['sandbox'] ? 'sandbox' : 'live') . '</td></tr>';
		}
		return $html . '</table>';
	};

	$ledgerTable = static function (array $rows) use ($e): string {
		if (!$rows) {
			return '<p>No coin changes.</p>';
		}
		$html = '<table class="table table-sm table-striped"><tr><th>Date</th><th>Account</th><th>Coins</th><th>Balance after</th><th>Reason</th><th>Note</th><th>Admin</th><th>Payment</th></tr>';
		foreach ($rows as $r) {
			$html .= '<tr><td>' . date('Y-m-d H:i:s', (int)$r['created_at']) . '</td><td>' . (int)$r['account_id'] . '</td><td>' . ((int)$r['coins'] > 0 ? '+' : '') . (int)$r['coins'] . '</td><td>' . $e($r['balance_after']) . '</td>'
				. '<td>' . $e($r['reason']) . '</td><td>' . $e($r['note']) . '</td><td>' . $e($r['admin_account_id'] ?? '') . '</td><td>' . $e($r['payment_id'] ?? '') . '</td></tr>';
		}
		return $html . '</table>';
	};

	$csrf = csrf(true);

	if (isset($_GET['id'])) {
		// ------------------------------------------------------------------------------------------------------------ one payment
		$p = Payments::paymentById((int)$_GET['id']);
		if ($p === null) {
			echo '<div class="alert alert-warning">No such payment.</div>';
		} else {
			$fields = '';
			foreach ($p as $key => $value) {
				if (str_ends_with($key, '_at') && $value) {
					$value = date('Y-m-d H:i:s', (int)$value) . " ({$value})";
				}
				$fields .= '<tr><th style="width: 200px;">' . $e($key) . '</th><td>' . $e($value) . '</td></tr>';
			}
			echo '<div class="card"><div class="card-header"><h5 class="m-0">Payment ' . $e($p['order_ref']) . '</h5></div><div class="card-body"><table class="table table-sm">' . $fields . '</table>';
			if ($canEdit && Payments::canAdminRefund($p)) { // also an undelivered Founder pack and a payment in review (Astra 02 A-09)
				echo '<form method="post" action="' . $self . '" onsubmit="return confirm(\'Refund ' . $e($p['order_ref']) . ' and take the coins back?\');">' . $csrf
					. '<input type="hidden" name="action" value="refund"/><input type="hidden" name="payment" value="' . (int)$p['id'] . '"/>'
					. '<button class="btn btn-danger" type="submit">Refund through ' . $e($p['provider']) . '</button> '
					. '<label class="ml-3"><input type="checkbox" name="by_hand" value="1"/> I already refunded it by hand (only take the coins back)</label></form>'
					. '<p class="text-muted small mt-2 mb-0">A refund made or marked here never locks the account, even when the Lunari were already spent. A refund made elsewhere (the provider\'s dashboard, or Stripe on its own) that takes back spent Lunari locks it: if you agree with that refund, unlock the account on its page.</p>';
			}
			echo '</div></div>';

			$stmt = $db->prepare('SELECT * FROM `lunaris_payment_events` WHERE `payment_id` = ? ORDER BY `id`');
			$stmt->execute([$p['id']]);
			$events = '';
			foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $ev) {
				$events .= '<tr><td>' . date('Y-m-d H:i:s', (int)$ev['received_at']) . '</td><td>' . $e($ev['event_id']) . '</td><td>' . $e($ev['event_type']) . '</td><td>' . $e($ev['action']) . '</td><td>' . $e($ev['result']) . '</td><td>' . $e($ev['message']) . '</td><td>' . $e($ev['ip']) . '</td></tr>';
			}
			echo '<div class="card"><div class="card-header"><h5 class="m-0">Provider events</h5></div><div class="card-body"><table class="table table-sm table-striped"><tr><th>Received</th><th>Event</th><th>Type</th><th>Action</th><th>Result</th><th>Message</th><th>IP</th></tr>' . $events . '</table></div></div>';

			$stmt = $db->prepare('SELECT * FROM `lunaris_coin_ledger` WHERE `payment_id` = ? ORDER BY `id`');
			$stmt->execute([$p['id']]);
			echo '<div class="card"><div class="card-header"><h5 class="m-0">Coin ledger for this payment</h5></div><div class="card-body">' . $ledgerTable($stmt->fetchAll(PDO::FETCH_ASSOC)) . '</div></div>';
		}
	} elseif (isset($_GET['account'])) {
		// ------------------------------------------------------------------------------------------------------------ one account
		$accountId = (int)$_GET['account'];
		$stmt = $db->prepare('SELECT `id`, `email`, `coins`, `coins_transferable`, `vip_until` FROM `accounts` WHERE `id` = ?');
		$stmt->execute([$accountId]);
		$acc = $stmt->fetch(PDO::FETCH_ASSOC);
		if (!$acc) {
			echo '<div class="alert alert-warning">No such account.</div>';
		} else {
			$locked = Payments::isLocked($accountId);
			echo '<div class="card"><div class="card-header"><h5 class="m-0">Account ' . $accountId . ' (' . $e($acc['email']) . ')</h5></div><div class="card-body">'
				. '<p>Coins: <b>' . (int)$acc['coins'] . '</b>, transferable: ' . (int)$acc['coins_transferable'] . ', VIP until: ' . ((int)$acc['vip_until'] > time() ? date('Y-m-d H:i', (int)$acc['vip_until']) : 'none')
				. ($locked ? ' &mdash; <b class="text-danger">locked by a reversed or refunded payment whose Lunari were already spent</b>' : '') . '</p>';
			if ($locked && $canEdit) {
				echo '<form method="post" action="' . $self . '">' . $csrf . '<input type="hidden" name="action" value="unlock"/><input type="hidden" name="account" value="' . $accountId . '"/><button class="btn btn-warning" type="submit">Unlock account</button></form>';
			}
			echo '</div></div>';
			echo '<div class="card"><div class="card-header"><h5 class="m-0">Payments</h5></div><div class="card-body">' . $paymentTable(Payments::paymentsOfAccount($accountId, 100)) . '</div></div>';
			$stmt = $db->prepare('SELECT * FROM `lunaris_coin_ledger` WHERE `account_id` = ? ORDER BY `id` DESC LIMIT 200');
			$stmt->execute([$accountId]);
			echo '<div class="card"><div class="card-header"><h5 class="m-0">Coin ledger (website changes)</h5></div><div class="card-body">' . $ledgerTable($stmt->fetchAll(PDO::FETCH_ASSOC)) . '</div></div>';
		}
	} else {
		// ------------------------------------------------------------------------------------------------------------ list
		if ($q !== '') {
			$stmt = $db->prepare('SELECT p.* FROM `lunaris_payments` p LEFT JOIN `accounts` a ON a.`id` = p.`account_id`
				WHERE p.`order_ref` = ? OR p.`provider_ref` = ? OR p.`provider_payment_id` = ? OR p.`account_id` = ? OR a.`email` = ? OR p.`email` = ?
				ORDER BY p.`id` DESC LIMIT 100');
			$stmt->execute([$q, $q, $q, ctype_digit($q) ? (int)$q : -1, $q, $q]);
			$rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
			$heading = 'Results for "' . $e($q) . '"';
		} else {
			$rows = $db->query('SELECT * FROM `lunaris_payments` ORDER BY `id` DESC LIMIT 50')->fetchAll(PDO::FETCH_ASSOC);
			$heading = 'Latest payments';
		}
		echo '<div class="card"><div class="card-header"><h5 class="m-0">' . $heading . '</h5></div><div class="card-body">' . $paymentTable($rows) . '</div></div>';

		// 'error' and 'retry' (a refund or dispute waiting for its payment): rows of their own, Payments::recordProblem
		$problems = $db->query("SELECT * FROM `lunaris_payment_events` WHERE `result` IN ('bad_signature', 'unknown_order', 'amount_mismatch', 'review', 'error', 'retry') ORDER BY `id` DESC LIMIT 30")->fetchAll(PDO::FETCH_ASSOC);
		$problemRows = '';
		foreach ($problems as $ev) {
			$problemRows .= '<tr><td>' . date('Y-m-d H:i:s', (int)$ev['received_at']) . '</td><td>' . $e($ev['provider']) . '</td><td>' . $e($ev['event_type']) . '</td><td>' . $e($ev['result']) . '</td><td>' . $e($ev['message']) . '</td><td>' . $e($ev['ip']) . '</td><td>'
				. ($ev['payment_id'] ? '<a href="' . $self . '&id=' . (int)$ev['payment_id'] . '">' . (int)$ev['payment_id'] . '</a>' : '') . '</td></tr>';
		}
		echo '<div class="card"><div class="card-header"><h5 class="m-0">Webhook problems (last 30)</h5></div><div class="card-body">'
			. ($problemRows === '' ? '<p>None.</p>' : '<table class="table table-sm table-striped"><tr><th>Received</th><th>Provider</th><th>Type</th><th>Result</th><th>Message</th><th>IP</th><th>Payment</th></tr>' . $problemRows . '</table>')
			. '</div></div>';
	}

	// ---------------------------------------------------------------------------------------------------------------- manual coins
	if ($canEdit) {
		echo '<div class="card"><div class="card-header"><h5 class="m-0">Add or remove coins by hand</h5></div><div class="card-body">'
			. '<form method="post" action="' . $self . '" class="form-inline" onsubmit="return confirm(\'Change this account\\\'s coins?\');">' . $csrf
			. '<input type="hidden" name="action" value="adjust"/>'
			. '<input class="form-control mr-2" name="account" placeholder="Account id or e-mail" value="' . $e($_GET['account'] ?? '') . '" required/>'
			. '<input class="form-control mr-2" name="coins" type="number" placeholder="Coins (negative removes)" required/>'
			. '<input class="form-control mr-2" style="width: 360px;" name="reason" maxlength="200" placeholder="Reason (kept in the ledger)" required/>'
			. '<button class="btn btn-primary" type="submit">Apply</button></form>'
			. '<p class="mt-2 mb-0 text-muted">The player sees "Lunari added/removed by support" in the store history; the reason stays in the ledger.</p></div></div>';
	}
})($account_logged);
