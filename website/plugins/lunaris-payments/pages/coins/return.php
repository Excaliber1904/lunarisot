<?php
/**
 * /coins/return?order=LN-...: where the provider sends the buyer back. Shows the order and its receipt, and lets the
 * provider finish (PayPal is captured here). While the payment is still being confirmed the page reloads itself.
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisPayments\Payments;
use LunarisPayments\Ui;

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

$title = 'Your Payment';

require SYSTEM . 'pages/account/base.php';
if (!$logged) {
	return;
}

echo Ui::styles() . '<div class="shop shop--return">';
(static function (OTS_Account $account): void {
	if (!Payments::schemaReady()) { // the webhook credits the order once the installer has run (it is sent again)
		echo Ui::notice('<b>Payments are being updated.</b> Your order is safe and arrives on its own once the update is done; you do not need to pay again. <a href="' . getLink('coins') . '">Back to Buy Lunari</a>');
		return;
	}
	$accountId = (int)$account->getId();
	$ref = is_string($_GET['order'] ?? null) ? $_GET['order'] : '';
	$payment = preg_match('/^LN-[0-9A-F]{16}$/', $ref) ? Payments::handleReturn($accountId, $ref, $_GET) : null;
	if ($payment === null) {
		echo Ui::notice('We could not find that order on your account. <a href="' . getLink('coins') . '">Back to Buy Lunari</a>', 'error');
		return;
	}

	$state = $payment['status'];
	$coins = number_format((int)$payment['coins']);
	$founder = Payments::package($payment['package_id'])['founder'] ?? false;
	$message = $state === 'paid' && $founder
		? '<b>Thank you, Founder!</b> Your ' . Ui::e(Payments::itemName($payment)) . ' is delivered to every character on your account at its first login from the launch on (' . Ui::eastern(Payments::founderUntil(), 'j F Y', false) . '). <a href="' . getLink('founder') . '">Your Founder packs</a>'
		: match ($state) {
			'paid' => "<b>Thank you!</b> {$coins} Lunari were added to your account. You now have <b>" . number_format(Payments::balance($accountId)) . ' Lunari</b>. Open the store in the game to spend them.',
			'pending' => 'We are waiting for the payment provider to confirm the payment. This page checks again every few seconds; you can also close it, the purchase arrives on its own.',
			'cancelled' => 'You canceled this payment. Nothing was charged. <a href="' . getLink('coins') . '">Try again</a>',
			'review' => 'The payment arrived but needs a quick check by support (for example the amount did not match). Support will sort it out; you do not need to pay again.',
			default => Ui::e(Payments::statusText($state, $founder)) . '.',
		};
	echo Ui::notice($message, in_array($state, ['failed', 'expired', 'chargeback'], true) ? 'error' : 'note');
	if ($state === 'pending' && empty($_GET['cancel'])) {
		$reloads = (int)($_GET['check'] ?? 0);
		if ($reloads < 60) {
			// keeps PayPal's token and Stripe's session id, so the provider is asked again (a capture that failed on the
			// first visit is tried again, it is idempotent; a Stripe payment still processing is checked again)
			$next = getLink('coins/return') . '?order=' . $ref . '&check=' . ($reloads + 1)
				. (is_string($_GET['token'] ?? null) ? '&token=' . rawurlencode($_GET['token']) : '')
				. (is_string($_GET['session_id'] ?? null) ? '&session_id=' . rawurlencode($_GET['session_id']) : '');
			echo '<script>setTimeout(function () { window.location.href = ' . json_encode($next) . '; }, 5000);</script>';
		}
	}

	echo Ui::box('Receipt ' . $payment['order_ref'], Ui::table([
		['<b>Order:</b>', Ui::e($payment['order_ref']) . ($payment['sandbox'] ? ' (test mode, no real money)' : '')],
		['<b>Bought:</b>', Ui::e(Payments::itemName($payment))],
		['<b>Price:</b>', Ui::price((int)$payment['amount_cents'], $payment['currency'])],
		['<b>Paid With:</b>', Ui::e(Ui::methodName((string)$payment['provider']))],
		['<b>Status:</b>', Ui::e(Payments::statusText($state, $founder))],
		['<b>Ordered:</b>', Ui::date($payment['created_at'], true)],
		['<b>Paid:</b>', Ui::date($payment['paid_at'], true)],
		['<b>Payment Reference:</b>', Ui::e($payment['provider_payment_id'] ?? '-')],
	]) . '<p style="text-align: center;"><a href="' . getLink('coins') . '">Back to Buy Lunari</a></p>');
})($account_logged);
echo '</div>';
