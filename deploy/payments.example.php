<?php
// LunarisOT payment keys (website/plugins/lunaris-payments). Copy this file to payments.local.php:
//   local:  C:\Users\...\TibiaOT\payments.local.php (next to the website folder)
//   VPS:    /opt/tibiaot/payments.local.php (install.sh creates it from this file once; it is never overwritten)
// Fill in the keys, set 'enabled' => true for each provider you use, and keep the file private: it is git-ignored
// and must never be committed, pasted in chat or shared.
//
// Start in 'sandbox' mode with each provider's TEST keys. Switch 'mode' to 'live' (and put in the live keys) only
// when the trust pages are up and the owner has tested a sandbox payment end to end.
//
// Never run the public site in sandbox mode: sandbox orders credit real Lunari and real Founder packs, and the game
// (founder.lua) delivers those packs without looking at "sandbox". Test payments only on a local or closed copy.
//
// At launch (owner decision 2026-10-02, D-W11): crypto (NOWPayments) stays disabled, because its terms of 31 Aug 2026
// exclude residents and citizens of the US, the EU, the UK and the UAE; and Apple Pay stays off in the Stripe
// dashboard (Settings > Payment methods), because Apple's web rules forbid selling currency without its approval.
return [
	'mode' => 'sandbox', // 'sandbox' or 'live'

	'providers' => [
		// https://dashboard.stripe.com/test/apikeys and Developers > Webhooks (endpoint /payments/webhook/stripe)
		// Apple Pay: keep it off in the dashboard (see above).
		'stripe' => [
			'enabled' => false,
			// Managed Payments (owner, 2026-10-04): Stripe is the merchant of record and handles sales tax and VAT (3.5% more
			// per sale; prices stay tax-included). Live needs Stripe's approval: false = plain Stripe, tax is then ours.
			'managed_payments' => true,
			'secret_key' => '',      // sk_test_... (sandbox) / sk_live_... (live)
			'webhook_secret' => '',  // whsec_... from the endpoint of the same mode (events of the other mode are refused)
		],
		// https://developer.paypal.com/dashboard/applications (Sandbox / Live), app > Webhooks (/payments/webhook/paypal)
		'paypal' => [
			'enabled' => false,
			'client_id' => '',
			'client_secret' => '',
			'webhook_id' => '',      // the id PayPal shows for the webhook you added
		],
		// https://account-sandbox.nowpayments.io (sandbox) / https://account.nowpayments.io (live): API key + IPN secret
		'nowpayments' => [
			'enabled' => false,      // stays false at launch (D-W11, see above)
			'api_key' => '',
			'ipn_secret' => '',
		],
	],

	// The character a chargeback lock (account ban) is issued in the name of. Must exist (the GOD character).
	'lock_banned_by' => 'GOD',

	// Sandbox only (ignored in live mode): send the provider API calls to a local mock instead of the real sandboxes.
	// deploy/tests/payments-mock is such a mock (http://127.0.0.1:8099); deploy/tests/p2_payments.ps1 uses it.
	'api_base' => [
		// 'stripe' => 'http://127.0.0.1:8099/stripe',
		// 'paypal' => 'http://127.0.0.1:8099/paypal',
		// 'nowpayments' => 'http://127.0.0.1:8099/nowpayments',
	],
];
