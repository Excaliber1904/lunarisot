<?php
/**
 * LunarisOT payments: coins bought on the website, VIP bought with coins.
 *
 * Flow: /coins creates a pending row in lunaris_payments and sends the buyer to the provider. The provider's
 * webhook (/payments/webhook/<provider>, caught in hooks/webhook.php) is signature-checked by the provider class,
 * then every event is processed exactly once: its (provider, event id) is inserted into lunaris_payment_events in
 * the same database transaction that credits accounts.coins, and the payment row is locked (FOR UPDATE) and only
 * credited while coins_credited is 0. So a repeated webhook, or the webhook plus the buyer's return, credit once.
 * PayPal's transmission id goes into the same row: a signed PayPal delivery can carry one event only.
 *
 * Every coin change is in lunaris_coin_ledger (the dispute record), in Canary's coins_transactions and in
 * store_history (the player sees it in the in-game store history).
 *
 * Refunds take the refunded share of the coins back. Chargebacks (disputes) take back all remaining coins. If coins a
 * chargeback or a refund takes back were already spent, the account is locked with a Canary ban (reason LOCK_REASON)
 * (owner, 2026-10-04: refunds too, since with Stripe's Managed Payments Stripe may refund a card purchase on its own);
 * a refund made or marked in the admin panel never locks: the admin chose it. One ban per account, and every payment
 * that still misses spent coins is marked `locked`: a won dispute (or an admin's own refund) releases its payment, and
 * the ban goes when no payment of the account holds it any more. An admin's unlock releases them all for good.
 * `refund_short` is what a payment's refunds still miss and nobody forgave: an admin's unlock or own refund clears it
 * (the ledger keeps the history), and a won dispute keeps the lock while it is above 0 (Astra 02 A-05, A-15).
 *
 * Canary reads accounts.coins from the database on every store action (Account::getCoins), so crediting while the
 * player is online is safe. Canary's own coin updates are one locked step since our engine fix h01 (Astra 02 X-01):
 * they read and then wrote back an absolute number, so a website change landing in between was lost.
 *
 * A refund or dispute that comes before its payment was credited (the providers don't keep their order, and after an
 * outage their retries come back in any order) is not used up: it is answered "retry later" (HTTP 503) and sent again
 * (Astra 02 A-04). Such answers and failed deliveries get a row of their own that Admin > Payments lists (B-03).
 */

namespace LunarisPayments;

use LunarisPayments\Providers\NowPayments;
use LunarisPayments\Providers\PayPal;
use LunarisPayments\Providers\Provider;
use LunarisPayments\Providers\SignatureException;
use LunarisPayments\Providers\Stripe;

defined('MYAAC') or die('Direct access not allowed!');

class ProviderException extends \RuntimeException
{
}

/** An error whose message can be shown to the player. */
class UserError extends \RuntimeException
{
}

/** The database's payment tables are older than this code: the installer has not run since the update. */
class SchemaBehind extends \RuntimeException
{
}

final class Payments
{
	public const SCHEMA_VERSION = 6; // 5: accounts.vip_days_bought (D78, loyalty); 6: lunaris_founders.vip_taken (D82)
	// the reason the game shows a locked account at login (refunds lock too since 2026-10-04); a lock made with the old
	// wording still counts and is lifted the same way, and the bans page hides both (system/pages/bans.php)
	public const LOCK_REASON = 'Payment reversed or refunded. Contact support on the website.';
	public const LOCK_REASON_OLD = 'Payment reversed (chargeback). Contact support on the website.';
	public const PROVIDERS = ['stripe' => Stripe::class, 'paypal' => PayPal::class, 'nowpayments' => NowPayments::class];
	private const MAX_BODY = 262144;
	private const MAX_PENDING_PER_HOUR = 5;
	private const MAX_ORDERS_PER_HOUR = 10; // checkouts started, whatever became of them (Astra 02 B-04, owner D79)
	private const STORE_COIN = 0;     // GameStore.CoinType.Coin (store_history)
	private const CANARY_COIN = 1;    // CoinType::Normal (coins_transactions)

	private static ?array $config = null;
	private static ?array $offers = null;
	private static array $providers = [];
	private static ?bool $schemaOk = null; // null: the stored version not read yet in this request

	private const SCHEMA = [
		"CREATE TABLE IF NOT EXISTS `lunaris_payments` (
			`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
			`order_ref` VARCHAR(24) NOT NULL,
			`account_id` INT UNSIGNED NOT NULL,
			`provider` VARCHAR(16) NOT NULL,
			`package_id` VARCHAR(16) NOT NULL,
			`coins` INT UNSIGNED NOT NULL,
			`amount_cents` INT UNSIGNED NOT NULL,
			`currency` CHAR(3) NOT NULL,
			`status` VARCHAR(16) NOT NULL DEFAULT 'pending',
			`sandbox` TINYINT(1) NOT NULL DEFAULT 1,
			`provider_ref` VARCHAR(128) NULL,
			`provider_payment_id` VARCHAR(128) NULL,
			`coins_credited` INT UNSIGNED NOT NULL DEFAULT 0,
			`refunded_cents` INT UNSIGNED NOT NULL DEFAULT 0,
			`refund_coins` INT UNSIGNED NOT NULL DEFAULT 0,
			`refund_short` INT UNSIGNED NOT NULL DEFAULT 0,
			`dispute_coins` INT UNSIGNED NOT NULL DEFAULT 0,
			`dispute_short` INT UNSIGNED NOT NULL DEFAULT 0,
			`locked` TINYINT(1) NOT NULL DEFAULT 0,
			`email` VARCHAR(255) NOT NULL DEFAULT '',
			`ip` VARCHAR(45) NOT NULL DEFAULT '',
			`receipt` VARCHAR(16) NOT NULL DEFAULT '',
			`note` VARCHAR(255) NOT NULL DEFAULT '',
			`created_at` INT UNSIGNED NOT NULL,
			`paid_at` INT UNSIGNED NULL,
			`updated_at` INT UNSIGNED NOT NULL,
			PRIMARY KEY (`id`),
			UNIQUE KEY `order_ref` (`order_ref`),
			KEY `account` (`account_id`, `created_at`),
			KEY `provider_ref` (`provider`, `provider_ref`),
			KEY `provider_payment` (`provider`, `provider_payment_id`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
		"CREATE TABLE IF NOT EXISTS `lunaris_payment_events` (
			`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
			`provider` VARCHAR(16) NOT NULL,
			`event_id` VARCHAR(190) NOT NULL,
			`event_type` VARCHAR(64) NOT NULL DEFAULT '',
			`action` VARCHAR(16) NOT NULL DEFAULT '',
			`payment_id` INT UNSIGNED NULL,
			`result` VARCHAR(32) NOT NULL DEFAULT '',
			`message` VARCHAR(255) NOT NULL DEFAULT '',
			`ip` VARCHAR(45) NOT NULL DEFAULT '',
			`received_at` INT UNSIGNED NOT NULL,
			`payload` MEDIUMTEXT NULL,
			PRIMARY KEY (`id`),
			UNIQUE KEY `provider_event` (`provider`, `event_id`),
			KEY `payment` (`payment_id`),
			KEY `received` (`received_at`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
		// PayPal: the transmission id of the delivery that carried the event; one signed delivery serves one event only
		"ALTER TABLE `lunaris_payment_events` ADD COLUMN IF NOT EXISTS `transmission` VARCHAR(190) NULL AFTER `event_id`",
		"ALTER TABLE `lunaris_payment_events` ADD UNIQUE INDEX IF NOT EXISTS `provider_transmission` (`provider`, `transmission`)",
		"CREATE TABLE IF NOT EXISTS `lunaris_coin_ledger` (
			`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
			`account_id` INT UNSIGNED NOT NULL,
			`payment_id` INT UNSIGNED NULL,
			`coins` INT NOT NULL,
			`balance_after` INT UNSIGNED NULL,
			`reason` VARCHAR(24) NOT NULL,
			`note` VARCHAR(255) NOT NULL DEFAULT '',
			`admin_account_id` INT UNSIGNED NULL,
			`created_at` INT UNSIGNED NOT NULL,
			PRIMARY KEY (`id`),
			KEY `account` (`account_id`, `created_at`),
			KEY `payment` (`payment_id`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
		// the game reads new ledger rows every few seconds to refresh online players' store balance
		// (data/scripts/globalevents/tibiaot_store_balance.lua)
		"ALTER TABLE `lunaris_coin_ledger` ADD INDEX IF NOT EXISTS `created` (`created_at`)",
		// normally added by the game server (data/libs/systems/vip.lua); the website sells VIP too
		"ALTER TABLE `accounts` ADD COLUMN IF NOT EXISTS `vip_until` INT UNSIGNED NOT NULL DEFAULT 0",
		// the VIP days the account bought, for loyalty (D78: 1 point per 30 days; server/data/libs/systems/loyalty.lua);
		// the game adds it too (vip.lua)
		"ALTER TABLE `accounts` ADD COLUMN IF NOT EXISTS `vip_days_bought` INT UNSIGNED NOT NULL DEFAULT 0",
		// Founder packs bought: the game delivers them (data/libs/systems/founder.lua creates the same table)
		"CREATE TABLE IF NOT EXISTS `lunaris_founders` (
			`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
			`account_id` INT UNSIGNED NOT NULL,
			`payment_id` INT UNSIGNED NOT NULL,
			`pack` VARCHAR(16) NOT NULL,
			`name` VARCHAR(32) NOT NULL,
			`coins` INT UNSIGNED NOT NULL,
			`vip_days` INT UNSIGNED NOT NULL DEFAULT 0,
			`mounts` VARCHAR(64) NOT NULL DEFAULT '',
			`outfits` VARCHAR(64) NOT NULL DEFAULT '',
			`deliver_after` INT UNSIGNED NOT NULL,
			`delivered_at` INT UNSIGNED NOT NULL DEFAULT 0,
			`revoked` TINYINT(1) NOT NULL DEFAULT 0,
			`created_at` INT UNSIGNED NOT NULL,
			PRIMARY KEY (`id`),
			UNIQUE KEY `payment` (`payment_id`),
			KEY `account` (`account_id`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
		// the VIP time (seconds) a refund or chargeback really took from a delivered pack, which a won dispute gives back
		// (owner D82: exactly what was taken, nothing when the pack's VIP had run out)
		"ALTER TABLE `lunaris_founders` ADD COLUMN IF NOT EXISTS `vip_taken` INT UNSIGNED NOT NULL DEFAULT 0 AFTER `revoked`",
	];

	// ------------------------------------------------------------------------------------------------------------
	// setup

	public static function db(): \PDO
	{
		global $db;
		return $db;
	}

	/**
	 * Brings the plugin's tables to SCHEMA_VERSION (every statement is safe to repeat). Only the installer runs it
	 * (setup/myaac-bootstrap.php, which install.sh runs on every install) and the tests on their scratch databases: a
	 * page view or a webhook never changes the database's structure (Phase 5 chat 1 finding (8)).
	 */
	public static function migrate(): void
	{
		foreach (self::SCHEMA as $sql) {
			self::db()->exec($sql);
		}
		$version = 0;
		fetchDatabaseConfig('lunaris_payments_schema', $version)
			? updateDatabaseConfig('lunaris_payments_schema', self::SCHEMA_VERSION)
			: registerDatabaseConfig('lunaris_payments_schema', self::SCHEMA_VERSION);
		self::$schemaOk = true;
	}

	/**
	 * Whether the database's payment tables match this code: one read of the stored version per request. When they are
	 * behind (new code, installer not run yet) pages show Ui::updating(), webhooks answer 503 so the provider sends
	 * them again later, and payments.log says so (at most every 10 minutes).
	 */
	public static function schemaReady(): bool
	{
		if (self::$schemaOk === null) {
			$version = 0;
			$known = fetchDatabaseConfig('lunaris_payments_schema', $version);
			self::$schemaOk = $known && (int)$version >= self::SCHEMA_VERSION;
			if (!self::$schemaOk) {
				$mark = (defined('CACHE') ? CACHE : sys_get_temp_dir() . '/') . 'lunaris-payments-schema-behind';
				if (!is_file($mark) || (int)@filemtime($mark) < time() - 600) {
					@touch($mark);
					self::log(sprintf('schema behind: the database has version %s, this code needs %d; buying is paused until the installer runs (setup/myaac-bootstrap.php)',
						$known ? (string)(int)$version : 'none', self::SCHEMA_VERSION));
				}
			}
		}
		return self::$schemaOk;
	}

	/** For code that reads or writes the payment tables: refuses (SchemaBehind) while they are behind, never migrates. */
	public static function ensureSchema(): void
	{
		if (!self::schemaReady()) {
			throw new SchemaBehind('The payment tables are behind this code: run the installer.');
		}
	}

	/** The owner's key file: next to the website folder, or where config.local.php points (VPS: /opt/tibiaot). */
	public static function configPath(): string
	{
		global $config;
		$path = $config['lunaris_payments_config'] ?? '';
		return $path !== '' ? $path : dirname(BASE) . '/payments.local.php';
	}

	public static function config(): array
	{
		if (self::$config === null) {
			$file = self::configPath();
			$loaded = is_file($file) ? (static fn(string $f) => require $f)($file) : [];
			$cfg = array_replace_recursive([
				'mode' => 'sandbox',
				'providers' => [],
				'api_base' => [],
				'lock_banned_by' => 'GOD',
				'support_email' => '',
			], is_array($loaded) ? $loaded : []);
			$cfg['mode'] = $cfg['mode'] === 'live' ? 'live' : 'sandbox';
			$cfg['configured'] = is_array($loaded) && $loaded !== [];
			self::$config = $cfg;
		}
		return self::$config;
	}

	public static function isSandbox(): bool
	{
		return self::config()['mode'] !== 'live';
	}

	public static function offers(): array
	{
		return self::$offers ??= require __DIR__ . '/offers.php';
	}

	public static function currency(): string
	{
		return self::offers()['currency'];
	}

	/** A coin package, or a Founder pack (then 'founder' is true). */
	public static function package(string $id): ?array
	{
		$package = self::offers()['coins'][$id] ?? null;
		if ($package !== null) {
			return $package + ['id' => $id, 'total' => $package['coins'] + $package['bonus'], 'founder' => false];
		}
		$pack = self::offers()['founder']['packs'][$id] ?? null;
		return $pack === null ? null : $pack + ['id' => $id, 'total' => $pack['coins'], 'founder' => true];
	}

	/** @return array<string, array> Founder packs by id */
	public static function founderPacks(): array
	{
		$out = [];
		foreach (array_keys(self::offers()['founder']['packs']) as $id) {
			$out[$id] = self::package($id);
		}
		return $out;
	}

	/** Launch time: Founder packs are sold until then and delivered from then on. */
	public static function founderUntil(): int
	{
		return (int)strtotime(self::offers()['founder']['until']);
	}

	public static function founderOnSale(): bool
	{
		return time() < self::founderUntil();
	}

	/** What the buyer pays for, as the provider shows it ("790 Lunari", "Full Moon Founder Pack"). */
	public static function itemName(array $payment): string
	{
		$pack = self::offers()['founder']['packs'][$payment['package_id']] ?? null;
		return $pack !== null ? $pack['name'] . ' Founder Pack' : number_format((int)$payment['coins']) . ' Lunari';
	}

	/** The account's Founder packs (newest first). */
	public static function foundersOfAccount(int $accountId): array
	{
		self::ensureSchema();
		$stmt = self::db()->prepare('SELECT * FROM `lunaris_founders` WHERE `account_id` = ? ORDER BY `id` DESC');
		$stmt->execute([$accountId]);
		return $stmt->fetchAll(\PDO::FETCH_ASSOC);
	}

	/** Name of the account's best Founder pack that was not refunded or charged back, or null. */
	public static function founderName(int $accountId): ?string
	{
		$best = null;
		foreach (self::foundersOfAccount($accountId) as $row) {
			if (!(int)$row['revoked'] && ($best === null || (int)$row['coins'] > (int)$best['coins'])) {
				$best = $row;
			}
		}
		return $best['name'] ?? null;
	}

	/** What a pack contains, in words. */
	public static function founderContents(array $pack): array
	{
		$items = [number_format($pack['coins']) . ' Lunari'];
		foreach ($pack['mounts'] as $name => $id) {
			$items[] = "the {$name} mount";
		}
		foreach ($pack['outfits'] as $name => $looks) {
			$items[] = "the {$name} outfit with both addons";
		}
		if ($pack['vip_days'] > 0) {
			$items[] = "{$pack['vip_days']} days of VIP";
		}
		$items[] = 'the Founder mark';
		return $items;
	}

	/** @return array<string, array> */
	public static function packages(): array
	{
		$out = [];
		foreach (array_keys(self::offers()['coins']) as $id) {
			$out[$id] = self::package($id);
		}
		return $out;
	}

	public static function provider(string $name): ?Provider
	{
		$class = self::PROVIDERS[$name] ?? null;
		if ($class === null) {
			return null;
		}
		if (!isset(self::$providers[$name])) {
			$cfg = self::config();
			self::$providers[$name] = new $class($cfg['providers'][$name] ?? [], $cfg);
		}
		return self::$providers[$name];
	}

	/** Providers switched on in the key file and with their keys filled in. @return array<string, Provider> */
	public static function enabledProviders(): array
	{
		$out = [];
		foreach (array_keys(self::PROVIDERS) as $name) {
			$provider = self::provider($name);
			if (!empty(self::config()['providers'][$name]['enabled']) && $provider->isConfigured()) {
				$out[$name] = $provider;
			}
		}
		return $out;
	}

	// ------------------------------------------------------------------------------------------------------------
	// buying coins

	/** Creates the order and returns the provider URL to send the buyer to. */
	public static function createOrder(int $accountId, string $email, string $packageId, string $providerName, string $ip): string
	{
		self::ensureSchema();
		$package = self::package($packageId);
		if ($package === null) {
			throw new UserError('Please choose a coin package.');
		}
		$provider = self::enabledProviders()[$providerName] ?? null;
		if ($provider === null) {
			throw new UserError('That payment method is not available.');
		}
		if (self::isLocked($accountId)) {
			throw new UserError('This account is locked because of a reversed or refunded payment. Please contact support.');
		}
		$db = self::db();
		if ($package['founder'] && !self::founderOnSale()) {
			throw new UserError('Founder packs were only sold until the launch, and they never come back.');
		}
		// the limits below and the new order in one short transaction behind the account's row lock, so two requests at
		// once can't both pass them (Astra 02 A-23); the provider is called after the commit, never inside it. (The lock
		// comes first: the counts' snapshot is taken after it, so they see what the other request committed.)
		$ref = 'LN-' . strtoupper(bin2hex(random_bytes(8)));
		$db->beginTransaction();
		try {
			self::balance($accountId, true);
			if ($package['founder']) {
				$stmt = $db->prepare("SELECT COUNT(*) FROM `lunaris_payments` WHERE `account_id` = ? AND `package_id` = ?
					AND (`status` IN ('paid', 'review') OR (`status` = 'pending' AND `created_at` > ?))");
				$stmt->execute([$accountId, $package['id'], time() - 3600]);
				if ((int)$stmt->fetchColumn() > 0) {
					throw new UserError("This account already has the {$package['name']} Founder pack (or a payment for it is still open).");
				}
			}
			$stmt = $db->prepare("SELECT COUNT(*) FROM `lunaris_payments` WHERE `account_id` = ? AND `created_at` > ? AND `status` = 'pending'");
			$stmt->execute([$accountId, time() - 3600]);
			if ((int)$stmt->fetchColumn() >= self::MAX_PENDING_PER_HOUR) {
				throw new UserError('You have too many unfinished payments from the last hour. Please try again later.');
			}
			// "cancel" frees a place under that cap, so a script could start checkouts without end (each one a provider call)
			$stmt = $db->prepare('SELECT COUNT(*) FROM `lunaris_payments` WHERE `account_id` = ? AND `created_at` > ?');
			$stmt->execute([$accountId, time() - 3600]);
			if ((int)$stmt->fetchColumn() >= self::MAX_ORDERS_PER_HOUR) {
				throw new UserError('You started too many payments in the last hour. Please try again later.');
			}
			$now = time();
			$db->prepare('INSERT INTO `lunaris_payments` (`order_ref`, `account_id`, `provider`, `package_id`, `coins`, `amount_cents`, `currency`, `sandbox`, `email`, `ip`, `created_at`, `updated_at`)
				VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)')
				->execute([$ref, $accountId, $providerName, $packageId, $package['total'], $package['cents'], self::currency(), self::isSandbox() ? 1 : 0, $email, $ip, $now, $now]);
			$db->commit();
		} catch (\Throwable $e) {
			if ($db->inTransaction()) {
				$db->rollBack();
			}
			throw $e;
		}
		$payment = self::paymentByRef($ref);

		$return = getLink('coins/return') . '?order=' . $ref;
		$urls = ['success' => $return, 'cancel' => $return . '&cancel=1', 'webhook' => BASE_URL . 'payments/webhook/' . $providerName];
		try {
			$checkout = $provider->createCheckout($payment, $package, $urls);
		} catch (ProviderException $e) {
			self::setStatus((int)$payment['id'], 'failed', $e->getMessage());
			self::log("checkout failed {$ref} ({$providerName}): " . $e->getMessage());
			throw new UserError('The payment provider did not answer. Please try again in a few minutes, or pick another payment method.');
		}
		$db->prepare('UPDATE `lunaris_payments` SET `provider_ref` = ?, `updated_at` = ? WHERE `id` = ?')->execute([$checkout['ref'], time(), $payment['id']]);
		self::log("order {$ref}: account {$accountId}, {$package['total']} coins, {$providerName} {$checkout['ref']}");
		return $checkout['url'];
	}

	/** The buyer is back from the provider: cancel, or let the provider finish (PayPal captures). */
	public static function handleReturn(int $accountId, string $ref, array $query): ?array
	{
		self::ensureSchema();
		$payment = self::paymentByRef($ref);
		if ($payment === null || (int)$payment['account_id'] !== $accountId) {
			return null;
		}
		if (!empty($query['cancel'])) {
			// only while it is still pending in the database: a webhook may have changed it since the read above (Astra 02
			// A-25: a refund that came before its payment was overwritten with "cancelled", and the late payment then credited)
			self::db()->prepare("UPDATE `lunaris_payments` SET `status` = 'cancelled', `note` = 'cancelled by the buyer', `updated_at` = ? WHERE `id` = ? AND `status` = 'pending'")
				->execute([time(), (int)$payment['id']]);
		} elseif ($payment['status'] === 'pending') {
			$provider = self::provider($payment['provider']);
			try {
				foreach ($provider->onReturn($payment, $query) as $event) {
					self::processEvent($provider->name(), $event, self::clientIp(), '');
				}
			} catch (ProviderException $e) {
				self::log("return {$ref}: " . $e->getMessage());
			}
		}
		return self::paymentByRef($ref);
	}

	// ------------------------------------------------------------------------------------------------------------
	// webhooks

	/** Answers a provider's webhook request and exits. */
	public static function serveWebhook(string $providerName): never
	{
		while (ob_get_level() > 0) {
			ob_end_clean();
		}
		if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
			[$status, $message] = [405, 'POST only'];
		} else {
			$body = (string)file_get_contents('php://input', false, null, 0, self::MAX_BODY + 1);
			[$status, $message] = self::handleWebhook($providerName, self::requestHeaders(), $body, self::clientIp());
		}
		http_response_code($status);
		header('Content-Type: application/json');
		header('Cache-Control: no-store');
		echo json_encode(['result' => $message]);
		exit;
	}

	/** @return array{0: int, 1: string} HTTP status and a short result */
	public static function handleWebhook(string $providerName, array $headers, string $body, string $ip): array
	{
		if (!self::schemaReady()) {
			return [503, 'payments are being updated, retry later']; // the providers send it again (Stripe and PayPal for 3 days)
		}
		$provider = self::provider($providerName);
		if ($provider === null) {
			return [404, 'unknown provider'];
		}
		if (!$provider->isConfigured()) {
			return [503, 'provider not configured'];
		}
		if (strlen($body) > self::MAX_BODY) {
			return [413, 'body too large'];
		}
		try {
			$events = $provider->parseWebhook($headers, $body);
		} catch (SignatureException $e) {
			self::recordRejected($providerName, $e->getMessage(), $ip, $body);
			return [400, 'invalid signature'];
		} catch (ProviderException $e) {
			self::log("webhook {$providerName}: " . $e->getMessage());
			return [500, 'provider error, retry later'];
		}
		$results = [];
		foreach ($events as $event) {
			$result = self::processEvent($providerName, $event, $ip, $body);
			if ($result === 'replayed') {
				self::recordRejected($providerName, 'transmission ' . ($event['transmission'] ?? '?') . ' already carried another event: a replayed delivery', $ip, $body);
				return [400, 'replayed delivery'];
			}
			$results[] = $result;
		}
		// 'retry': an event that can't apply yet (Astra 02 A-04); the providers send it again on any answer but 2xx
		$status = in_array('error', $results, true) ? 500 : (in_array('retry', $results, true) ? 503 : 200);
		return [$status, implode(',', $results)];
	}

	/** Processes one verified event exactly once. Returns the result (credited, duplicate, ...). */
	public static function processEvent(string $providerName, array $event, string $ip, string $payload): string
	{
		$db = self::db();
		$credited = null;
		$db->beginTransaction();
		try {
			try {
				$db->prepare('INSERT INTO `lunaris_payment_events` (`provider`, `event_id`, `transmission`, `event_type`, `action`, `ip`, `received_at`, `payload`) VALUES (?, ?, ?, ?, ?, ?, ?, ?)')
					->execute([$providerName, substr((string)$event['id'], 0, 190), isset($event['transmission']) ? substr((string)$event['transmission'], 0, 190) : null,
						substr((string)$event['type'], 0, 64), $event['action'], $ip, time(), $payload]);
			} catch (\PDOException $e) {
				if ((int)($e->errorInfo[1] ?? 0) === 1062) { // duplicate key: seen before
					$db->rollBack();
					// the same event again is a duplicate; a PayPal transmission id that already carried another
					// event is a signed delivery replayed with another body (PayPal signs only a CRC32 of the body)
					$stmt = $db->prepare('SELECT 1 FROM `lunaris_payment_events` WHERE `provider` = ? AND `event_id` = ?');
					$stmt->execute([$providerName, substr((string)$event['id'], 0, 190)]);
					return $stmt->fetchColumn() ? 'duplicate' : 'replayed';
				}
				throw $e;
			}
			$eventRow = (int)$db->lastInsertId();
			$payment = self::findPaymentForEvent($providerName, $event);
			if ($payment === null) {
				$wanted = 'no payment matches ' . ($event['order'] ?? $event['payment_id'] ?? '?');
				[$result, $message] = match (true) {
					$event['action'] === 'ignore' => ['ignored', $event['note']],
					// a refund or dispute of a payment not credited yet (Stripe's carry only the payment intent, which the payment
					// event brings): it waits for that event
					in_array($event['action'], ['refund', 'dispute', 'dispute_won'], true) => ['retry', $wanted . ' yet'],
					default => ['unknown_order', $wanted],
				};
			} else {
				[$result, $message] = self::apply($payment, $event);
				if ($result === 'credited') {
					$credited = (int)$payment['id'];
				}
			}
			if ($result === 'retry') {
				$db->rollBack(); // not used up: the provider's next delivery of it is taken
				self::recordProblem($providerName, $event, 'retry', $message, $ip, $payload, $payment['id'] ?? null);
				self::log("event {$providerName} {$event['id']} {$event['type']}: retry later ({$message})");
				return 'retry';
			}
			$db->prepare('UPDATE `lunaris_payment_events` SET `payment_id` = ?, `result` = ?, `message` = ? WHERE `id` = ?')
				->execute([$payment['id'] ?? null, $result, substr($message, 0, 255), $eventRow]);
			$db->commit();
		} catch (\Throwable $e) {
			if ($db->inTransaction()) {
				$db->rollBack();
			}
			self::log("event {$providerName} {$event['id']} failed: " . $e->getMessage());
			self::recordProblem($providerName, $event, 'error', $e->getMessage(), $ip, $payload, null);
			return 'error';
		}
		self::log("event {$providerName} {$event['id']} {$event['type']}: {$result} ({$message})");
		if ($credited !== null) {
			self::sendReceipt($credited);
		}
		return $result;
	}

	private static function findPaymentForEvent(string $providerName, array $event): ?array
	{
		$lookups = [
			['order_ref', $event['order'] ?? null],
			['provider_payment_id', $event['payment_id'] ?? null],
			['provider_ref', $event['provider_ref'] ?? null],
		];
		foreach ($lookups as [$column, $value]) {
			if ($value === null || $value === '') {
				continue;
			}
			$stmt = self::db()->prepare("SELECT * FROM `lunaris_payments` WHERE `{$column}` = ? AND `provider` = ? LIMIT 1 FOR UPDATE");
			$stmt->execute([(string)$value, $providerName]);
			$row = $stmt->fetch(\PDO::FETCH_ASSOC);
			if ($row) {
				return $row;
			}
		}
		return null;
	}

	/** Applies an event to a locked payment row. @return array{0: string, 1: string} */
	private static function apply(array $p, array $event): array
	{
		$id = (int)$p['id'];
		$account = (int)$p['account_id'];
		$ref = $p['order_ref'];
		// a Founder pack's coins are credited by the game at delivery (coins_credited is 0 until then)
		$pack = self::offers()['founder']['packs'][$p['package_id']] ?? null;
		$credited = (int)$p['coins_credited'];
		$remaining = $credited - (int)$p['refund_coins'] - (int)$p['dispute_coins'];

		switch ($event['action']) {
			case 'paid':
				self::rememberProviderIds($id, $event);
				if ($credited > 0 || ($pack !== null && self::founderRow($id) !== null)) {
					return ['already_credited', 'credited before'];
				}
				if (in_array($p['status'], ['refunded', 'chargeback'], true)) {
					return ['ignored', 'payment is ' . $p['status']];
				}
				if ((int)$p['refunded_cents'] >= (int)$p['amount_cents']) {
					return ['ignored', 'payment is refunded already']; // whatever its status says (Astra 02 A-25)
				}
				if ($event['amount_cents'] !== (int)$p['amount_cents'] || strtoupper((string)$event['currency']) !== $p['currency']) {
					self::setStatus($id, 'review', sprintf('amount mismatch: paid %s %s, order %s %s', $event['amount_cents'] ?? '?', $event['currency'] ?? '?', $p['amount_cents'], $p['currency']));
					return ['amount_mismatch', 'paid amount differs from the order: needs review'];
				}
				if ($pack !== null) {
					// each pack once per account (the Founder page says so; Astra 02 A-10, owner D79): a second paid copy, from a
					// checkout left open, is held for review instead of delivered, and support refunds it in Admin > Payments.
					// The account row is locked first, so two payments of the same account settle one after the other.
					// The check is a locking read: a plain one would see the snapshot this transaction took at its first read
					// (REPEATABLE READ), not a pack the other payment committed while this one waited (Astra 02 A-22).
					self::balance($account, true);
					$first = self::otherActivePack($account, (string)$p['package_id'], $id);
					if ($first !== false) {
						self::db()->prepare("UPDATE `lunaris_payments` SET `status` = 'review', `paid_at` = ?, `note` = ?, `updated_at` = ? WHERE `id` = ?")
							->execute([time(), "a second {$pack['name']} Founder pack (the account has payment {$first}'s): refund this one", time(), $id]);
						return ['review', "a second {$pack['name']} Founder pack for account {$account} (it has payment {$first}'s): held for review, refund it"];
					}
					self::addFounder($p, $pack);
					self::db()->prepare("UPDATE `lunaris_payments` SET `status` = 'paid', `paid_at` = ?, `updated_at` = ? WHERE `id` = ?")->execute([time(), time(), $id]);
					self::record($account, 0, $id, 'founder', "{$pack['name']} Founder pack bought ({$ref}), the game delivers it from the launch", null, '', false);
					return ['credited', "{$pack['name']} Founder pack for account {$account}, delivered in the game from the launch"];
				}
				$coins = (int)$p['coins'];
				self::addCoins($account, $coins, $id, 'purchase', "{$ref} {$p['provider']}", null,
					sprintf('%s Lunari bought on the website (%s)', number_format($coins), $ref));
				self::db()->prepare("UPDATE `lunaris_payments` SET `status` = 'paid', `coins_credited` = ?, `paid_at` = ?, `updated_at` = ? WHERE `id` = ?")
					->execute([$coins, time(), time(), $id]);
				return ['credited', "+{$coins} coins to account {$account}"];

			case 'refund':
				$refunded = (int)($event['refunded_cents'] ?? $p['amount_cents']);
				if (!empty($event['refund_increment'])) {
					$refunded += (int)$p['refunded_cents'];
				}
				$refunded = min((int)$p['amount_cents'], max($refunded, (int)$p['refunded_cents']));
				$full = $refunded >= (int)$p['amount_cents'];
				if ($pack !== null && $full) {
					self::setFounderRevoked($id, true); // the game takes the outfits, mounts and mark away again
				}
				if ($credited === 0) {
					if ($pack !== null && self::founderRow($id) !== null) {
						// during an open dispute the payment stays 'chargeback', as a credited one does below, so the won
						// dispute still finds its dispute and gives the pack back (Astra 02 A-14); one held for review stays
						// there through a part refund, so support can still refund the rest in the panel (A-28)
						$status = $p['status'] === 'chargeback' ? 'chargeback' : ($full ? 'refunded' : ($p['status'] === 'review' ? 'review' : 'part_refunded'));
						self::db()->prepare('UPDATE `lunaris_payments` SET `status` = ?, `refunded_cents` = ?, `updated_at` = ? WHERE `id` = ?')
							->execute([$status, $refunded, time(), $id]);
						// a part refund: the game holds back the refunded share of the pack's Lunari at the delivery (founder.lua;
						// Astra 02 A-06, owner D79), the rule after a delivery
						return ['refunded', $full ? 'Founder pack cancelled before delivery' : 'part refunded before delivery: the pack comes without the refunded share of its Lunari'];
					}
					// nothing credited yet (Astra 02 A-04): a full refund closes the order, so its payment event, if that comes
					// later, finds it refunded; a part refund waits until the payment is credited (in review, support decides)
					if (in_array($p['status'], ['pending', 'cancelled', 'expired', 'failed', 'review'], true)) {
						if ($full) {
							self::db()->prepare("UPDATE `lunaris_payments` SET `status` = 'refunded', `refunded_cents` = ?, `note` = 'refunded before it was credited', `updated_at` = ? WHERE `id` = ?")
								->execute([$refunded, time(), $id]);
							return ['refunded', 'refunded before it was credited: the order is closed'];
						}
						if ($p['status'] !== 'review') {
							return ['retry', 'part refund before the payment was credited: it waits for the payment'];
						}
						self::db()->prepare('UPDATE `lunaris_payments` SET `refunded_cents` = ?, `updated_at` = ? WHERE `id` = ?')->execute([$refunded, time(), $id]);
						return ['ignored', 'part refunded while in review: support decides'];
					}
					// disputed while held for review (A-13: nothing credited): the refund is recorded, so the won dispute and
					// the panel know it (Astra 02 A-26: it was lost, and the panel offered the refund again)
					if ($p['status'] === 'chargeback') {
						self::db()->prepare('UPDATE `lunaris_payments` SET `refunded_cents` = ?, `updated_at` = ? WHERE `id` = ?')->execute([$refunded, time(), $id]);
						return ['refunded', 'refund recorded during its dispute (nothing was credited)'];
					}
					return ['ignored', 'nothing was credited'];
				}
				$target = (int)ceil($credited * $refunded / max(1, (int)$p['amount_cents']));
				$take = min($target - (int)$p['refund_coins'], $remaining);
				$short = 0;
				if ($take > 0) {
					[, $short] = self::takeBack($account, $take, $id, 'refund', "{$ref} refunded " . Provider::money($refunded) . ' ' . $p['currency'], null,
						sprintf('Refund of %s: %s Lunari removed', $ref, number_format($take)));
				}
				// coins it could not take back were spent: the account is locked as for a chargeback (owner, 2026-10-04;
				// Stripe may refund a card purchase on its own). A refund made or marked in the admin panel ('approved')
				// never locks, and lifts a lock this payment holds: the provider's webhook for that same refund may
				// have come first
				$locked = (int)$p['locked'];
				$lock = '';
				$approved = !empty($event['approved']);
				if ($approved) {
					if ($locked === 1) {
						$locked = 0;
						$lock = ', lock lifted (an admin refund)' . self::releaseLock($account, $id);
					}
				} elseif ($short > 0) {
					[$holds, $words] = self::holdLock($account);
					$locked = max($locked, $holds);
					$lock = ", account {$words}";
				}
				// what the refunds still miss: the admin's own refund forgives its own and the earlier ones (the ledger keeps
				// what was already spent), the provider's adds to it (Astra 02 A-15)
				$owed = $approved ? 0 : (int)$p['refund_short'] + $short;
				$status = $p['status'] === 'chargeback' ? 'chargeback' : ($refunded >= (int)$p['amount_cents'] ? 'refunded' : 'part_refunded');
				self::db()->prepare('UPDATE `lunaris_payments` SET `status` = ?, `refunded_cents` = ?, `refund_coins` = `refund_coins` + ?, `refund_short` = ?, `locked` = ?, `updated_at` = ? WHERE `id` = ?')
					->execute([$status, $refunded, max(0, $take), $owed, $locked, time(), $id]);
				return ['refunded', sprintf('-%d coins%s', max(0, $take), $short > 0 ? ", {$short} already spent" : '') . $lock];

			case 'dispute':
				if ((int)$p['dispute_coins'] > 0 || $p['status'] === 'chargeback') {
					return ['already_disputed', 'coins were taken back before'];
				}
				if ($pack !== null && self::founderRow($id) !== null) {
					self::setFounderRevoked($id, true);
					if ($credited === 0) {
						self::db()->prepare("UPDATE `lunaris_payments` SET `status` = 'chargeback', `updated_at` = ? WHERE `id` = ?")->execute([time(), $id]);
						return ['charged_back', 'Founder pack cancelled before delivery'];
					}
				}
				if ($credited === 0) {
					// not credited yet (Astra 02 A-04): it waits until it is
					if (in_array($p['status'], ['pending', 'cancelled', 'expired', 'failed'], true)) {
						return ['retry', 'dispute before the payment was credited: it waits for the payment'];
					}
					// held for review (a second pack, an amount that did not match) when the bank took the money back:
					// nothing to take, but the dispute is kept, so a later payment event delivers nothing and the panel no
					// longer refunds it; a won dispute puts it back in review (Astra 02 A-13)
					if ($p['status'] === 'review') {
						self::db()->prepare("UPDATE `lunaris_payments` SET `status` = 'chargeback', `note` = ?, `updated_at` = ? WHERE `id` = ?")
							->execute([substr('disputed while in review: ' . $p['note'], 0, 255), time(), $id]);
						return ['charged_back', 'disputed while in review: nothing was credited'];
					}
					return ['ignored', 'nothing was credited'];
				}
				$short = 0;
				$locked = (int)$p['locked'];
				$words = '';
				if ($remaining > 0) {
					[, $short] = self::takeBack($account, $remaining, $id, 'chargeback', "{$ref} disputed: " . $event['note'], null,
						sprintf('Payment %s was reversed: %s Lunari removed', $ref, number_format($remaining)));
					if ($short > 0) {
						// every payment that misses spent coins holds the lock (2026-10-04: not only the one that made the ban)
						[$holds, $words] = self::holdLock($account);
						$locked = max($locked, $holds);
					}
				}
				self::db()->prepare("UPDATE `lunaris_payments` SET `status` = 'chargeback', `dispute_coins` = ?, `dispute_short` = ?, `locked` = ?, `updated_at` = ? WHERE `id` = ?")
					->execute([max(0, $remaining), $short, $locked, time(), $id]);
				return ['charged_back', sprintf('-%d coins%s', max(0, $remaining), $short > 0 ? ", {$short} already spent, account {$words}" : '')];

			case 'dispute_won':
				if ((int)$p['dispute_coins'] === 0 && $p['status'] !== 'chargeback') {
					// closed in our favour before its dispute arrived (out of order, Astra 02 A-04): it waits for the dispute.
					// Only a dispute that applied counts, not a delivery of one that waited: those leave a row of their own
					// (`recordProblem`, result 'retry' or 'error'; Astra 02 A-12)
					$stmt = self::db()->prepare("SELECT 1 FROM `lunaris_payment_events` WHERE `payment_id` = ? AND `action` = 'dispute' AND `result` NOT IN ('retry', 'error') LIMIT 1");
					$stmt->execute([$id]);
					return $stmt->fetchColumn() ? ['ignored', 'no dispute to undo'] : ['retry', 'closed before its dispute arrived: it waits for the dispute'];
				}
				// a refund made while the dispute was open took no coins (the dispute had taken them all): its share
				// stays taken now instead of coming back, and what the dispute could not recover of that share
				// becomes the refund's shortfall, the same as if the refund had come without the dispute
				$refundShare = min($credited, (int)ceil($credited * (int)$p['refunded_cents'] / max(1, (int)$p['amount_cents'])));
				$refundNew = max(0, $refundShare - (int)$p['refund_coins']);
				$recovered = (int)$p['dispute_coins'] - (int)$p['dispute_short'];
				$back = max(0, $recovered - $refundNew);
				if ($back > 0) {
					self::addCoins($account, $back, $id, 'dispute_won', "{$ref} dispute won", null,
						sprintf('Payment %s dispute closed in your favor: %s Lunari back', $ref, number_format($back)));
				}
				$refundShort = max(0, $refundNew - $recovered);
				// the Lunari this payment's refunds still miss: that refund's, and what earlier refunds missed unless an admin
				// forgave it (Astra 02 A-05: a won dispute lifted that lock too; A-15: refund_short counts only what nobody
				// forgave, so a later dispute no longer revives it)
				$owed = $refundShort + (int)$p['refund_short'];
				$lock = '';
				$locked = 0;
				if ($owed > 0) {
					// the refund (the provider's: an admin cannot refund a payment in dispute) misses coins already spent,
					// so this payment keeps (or takes) the lock, as any refund of spent coins does (2026-10-04)
					[$locked, $words] = self::holdLock($account);
					$lock = $locked ? ', account ' . ($words === 'locked' ? 'locked' : 'stays locked') . ": the refund misses {$owed} spent coins" : ", account {$words}";
				} elseif ((int)$p['locked'] === 1) {
					// one ban per account, held by every payment that still misses spent coins (a chargeback's or a
					// refund's): it stays while another one holds it (its own won dispute, or an admin, releases that)
					$lock = self::releaseLock($account, $id);
				}
				$status = (int)$p['refunded_cents'] > 0 ? ((int)$p['refunded_cents'] >= (int)$p['amount_cents'] ? 'refunded' : 'part_refunded') : 'paid';
				$note = $p['note'];
				$hasPack = $pack !== null && self::founderRow($id) !== null;
				if ($credited === 0 && !$hasPack) {
					// nothing was ever credited and there is no pack: it was held for review when the dispute came (A-13), and
					// goes back there unless the refunds since cover it (Astra 02 A-26)
					$status = (int)$p['refunded_cents'] >= (int)$p['amount_cents'] ? 'refunded' : 'review';
				} elseif ($hasPack && (int)$p['refunded_cents'] < (int)$p['amount_cents']) {
					// the pack is theirs again, unless the account bought it again meanwhile: each pack once per account, so
					// this payment goes to review and support refunds it (Astra 02 A-21; if the other copy goes instead, by a
					// refund or a dispute, this one comes back: restoreHeldCopy)
					$other = self::otherActivePack($account, (string)$p['package_id'], $id);
					if ($other === false) {
						self::setFounderRevoked($id, false);
					} else {
						$status = 'review';
						$note = "dispute won, but the account bought this pack again (payment {$other}): refund this one (if {$other} goes instead, this pack comes back)";
					}
				}
				self::db()->prepare('UPDATE `lunaris_payments` SET `status` = ?, `note` = ?, `refund_coins` = `refund_coins` + ?, `refund_short` = ?, `dispute_coins` = 0, `dispute_short` = 0, `locked` = ?, `updated_at` = ? WHERE `id` = ?')
					->execute([$status, substr($note, 0, 255), $refundNew, $owed, $locked, time(), $id]);
				return ['dispute_won', "+{$back} coins back" . ($refundNew > 0 ? ", {$refundNew} stay taken for the refund" : '') . ($status === 'review' ? ', back in review' : '') . $lock];

			case 'failed':
			case 'expired':
				if (in_array($p['status'], ['pending', 'cancelled'], true)) {
					self::setStatus($id, $event['action'], $event['note']);
					return [$event['action'], 'order closed'];
				}
				return ['ignored', 'payment is ' . $p['status']];

			case 'partial':
				if ($credited === 0 && in_array($p['status'], ['pending', 'cancelled'], true)) {
					self::setStatus($id, 'review', 'partially paid: ' . $event['note']);
					return ['review', 'partially paid, credit it by hand if it is enough'];
				}
				return ['ignored', 'payment is ' . $p['status']];
		}
		return ['ignored', $event['note'] !== '' ? $event['note'] : 'event not used'];
	}

	private static function rememberProviderIds(int $id, array $event): void
	{
		self::db()->prepare('UPDATE `lunaris_payments` SET `provider_payment_id` = COALESCE(`provider_payment_id`, ?), `provider_ref` = COALESCE(`provider_ref`, ?) WHERE `id` = ?')
			->execute([$event['payment_id'] ?? null, $event['provider_ref'] ?? null, $id]);
	}

	private static function recordRejected(string $providerName, string $why, string $ip, string $body): void
	{
		self::db()->prepare("INSERT INTO `lunaris_payment_events` (`provider`, `event_id`, `event_type`, `action`, `result`, `message`, `ip`, `received_at`, `payload`) VALUES (?, ?, '', '', 'bad_signature', ?, ?, ?, ?)")
			->execute([$providerName, 'rejected-' . bin2hex(random_bytes(8)), substr($why, 0, 255), $ip, time(), substr($body, 0, 4000)]);
		self::log("rejected {$providerName} webhook from {$ip}: {$why}");
	}

	/**
	 * A delivery that was not applied (an error, or "retry later") gets a row of its own, under a made-up event id so the
	 * provider's next delivery of the event is still taken: the event's own row is rolled back with the rest, so Admin >
	 * Payments never saw these (Astra 02 B-03). The providers stop retrying after about 3 days. Never throws.
	 */
	private static function recordProblem(string $providerName, array $event, string $result, string $why, string $ip, string $payload, ?int $paymentId): void
	{
		try {
			self::db()->prepare('INSERT INTO `lunaris_payment_events` (`provider`, `event_id`, `event_type`, `action`, `payment_id`, `result`, `message`, `ip`, `received_at`, `payload`) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)')
				->execute([$providerName, $result . '-' . bin2hex(random_bytes(8)), substr((string)$event['type'], 0, 64), substr((string)$event['action'], 0, 16), $paymentId, $result,
					substr(substr((string)$event['id'], 0, 80) . ': ' . $why, 0, 255), $ip, time(), substr($payload, 0, 4000)]);
		} catch (\Throwable) {
			// (the database itself failing: payments.log has the line)
		}
	}

	// ------------------------------------------------------------------------------------------------------------
	// coins, VIP, locks

	public static function balance(int $accountId, bool $forUpdate = false): int
	{
		$stmt = self::db()->prepare('SELECT `coins` FROM `accounts` WHERE `id` = ?' . ($forUpdate ? ' FOR UPDATE' : ''));
		$stmt->execute([$accountId]);
		return (int)$stmt->fetchColumn();
	}

	/** Adds coins (inside the caller's transaction) and records it everywhere. */
	private static function addCoins(int $accountId, int $coins, ?int $paymentId, string $reason, string $note, ?int $adminId, string $historyText): void
	{
		self::db()->prepare('UPDATE `accounts` SET `coins` = `coins` + ? WHERE `id` = ?')->execute([$coins, $accountId]);
		self::record($accountId, $coins, $paymentId, $reason, $note, $adminId, $historyText);
	}

	/** Takes back up to $coins (inside the caller's transaction). @return array{0: int, 1: int} taken, not recovered */
	private static function takeBack(int $accountId, int $coins, ?int $paymentId, string $reason, string $note, ?int $adminId, string $historyText): array
	{
		$taken = min($coins, self::balance($accountId, true));
		if ($taken > 0) {
			self::db()->prepare('UPDATE `accounts` SET `coins` = `coins` - ? WHERE `id` = ?')->execute([$taken, $accountId]);
		}
		$short = $coins - $taken;
		self::record($accountId, -$taken, $paymentId, $reason, $note . ($short > 0 ? " ({$short} coins were already spent)" : ''), $adminId, $historyText, $taken > 0);
		return [$taken, $short];
	}

	private static function record(int $accountId, int $coins, ?int $paymentId, string $reason, string $note, ?int $adminId, string $historyText, bool $history = true): void
	{
		$db = self::db();
		$db->prepare('INSERT INTO `lunaris_coin_ledger` (`account_id`, `payment_id`, `coins`, `balance_after`, `reason`, `note`, `admin_account_id`, `created_at`) VALUES (?, ?, ?, ?, ?, ?, ?, ?)')
			->execute([$accountId, $paymentId, $coins, self::balance($accountId), $reason, substr($note, 0, 255), $adminId, time()]);
		if (!$history || $coins === 0) {
			return;
		}
		// the in-game store history (mode 0 = normal entry) and Canary's coin log (1 = added, 2 = removed)
		$db->prepare('INSERT INTO `store_history` (`account_id`, `mode`, `description`, `coin_type`, `coin_amount`, `time`) VALUES (?, 0, ?, ?, ?, ?)')
			->execute([$accountId, $historyText, self::STORE_COIN, $coins, time()]);
		$db->prepare('INSERT INTO `coins_transactions` (`account_id`, `type`, `coin_type`, `amount`, `description`) VALUES (?, ?, ?, ?, ?)')
			->execute([$accountId, $coins > 0 ? 1 : 2, self::CANARY_COIN, abs($coins), 'Website: ' . $historyText]);
	}

	private static function founderRow(int $paymentId): ?array
	{
		$stmt = self::db()->prepare('SELECT * FROM `lunaris_founders` WHERE `payment_id` = ?');
		$stmt->execute([$paymentId]);
		return $stmt->fetch(\PDO::FETCH_ASSOC) ?: null;
	}

	/**
	 * The payment id of another payment's copy of this pack that the account still has, or false. A locking read, so it
	 * sees a copy another transaction committed after this one's snapshot (Astra 02 A-22).
	 */
	private static function otherActivePack(int $accountId, string $pack, int $paymentId): int|false
	{
		$stmt = self::db()->prepare('SELECT `payment_id` FROM `lunaris_founders` WHERE `account_id` = ? AND `pack` = ? AND `revoked` = 0 AND `payment_id` <> ? LIMIT 1 FOR UPDATE');
		$stmt->execute([$accountId, $pack, $paymentId]);
		$other = $stmt->fetchColumn();
		return $other === false ? false : (int)$other;
	}

	/** Records a bought Founder pack for the game to deliver from the launch (mounts "145,146", outfits "male/female;..."). */
	private static function addFounder(array $payment, array $pack): void
	{
		$outfits = array_map(fn(array $looks) => $looks[0] . '/' . $looks[1], array_values($pack['outfits']));
		self::db()->prepare('INSERT INTO `lunaris_founders` (`account_id`, `payment_id`, `pack`, `name`, `coins`, `vip_days`, `mounts`, `outfits`, `deliver_after`, `created_at`)
			VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)')
			->execute([$payment['account_id'], $payment['id'], $payment['package_id'], $pack['name'], $pack['coins'], $pack['vip_days'],
				implode(',', array_values($pack['mounts'])), implode(';', $outfits), self::founderUntil(), time()]);
	}

	/**
	 * Cancels (or restores) a pack; a delivered pack's VIP goes (or comes back) with it, and so do the VIP days bought
	 * that count for loyalty (D78; the game added them at the delivery, founder.lua). The game handles the items.
	 * Owner D82 (Astra 02 question 6): the cancel takes the pack's days or what is left of the account's VIP if less, and
	 * keeps that (`vip_taken`); a won dispute gives back exactly that, so a pack whose VIP had run out gets nothing back
	 * (it gave 30 fresh days before).
	 */
	private static function setFounderRevoked(int $paymentId, bool $revoked): void
	{
		$row = self::founderRow($paymentId);
		if ($row === null || (bool)(int)$row['revoked'] === $revoked) {
			return;
		}
		self::db()->prepare('UPDATE `lunaris_founders` SET `revoked` = ? WHERE `payment_id` = ?')->execute([$revoked ? 1 : 0, $paymentId]);
		if ((int)$row['delivered_at'] > 0 && (int)$row['vip_days'] > 0) {
			$account = (int)$row['account_id'];
			if ($revoked) {
				$stmt = self::db()->prepare('SELECT `vip_until` FROM `accounts` WHERE `id` = ? FOR UPDATE');
				$stmt->execute([$account]);
				$seconds = min((int)$row['vip_days'] * 86400, max(0, (int)$stmt->fetchColumn() - time()));
				self::db()->prepare('UPDATE `accounts` SET `vip_until` = `vip_until` - ? WHERE `id` = ?')->execute([$seconds, $account]);
				self::db()->prepare('UPDATE `lunaris_founders` SET `vip_taken` = ? WHERE `payment_id` = ?')->execute([$seconds, $paymentId]);
				self::db()->prepare('UPDATE `accounts` SET `vip_days_bought` = GREATEST(0, CAST(`vip_days_bought` AS SIGNED) - ?) WHERE `id` = ?')->execute([(int)$row['vip_days'], $account]);
			} else {
				$seconds = (int)$row['vip_taken'];
				if ($seconds > 0) {
					self::db()->prepare('UPDATE `accounts` SET `vip_until` = GREATEST(`vip_until`, UNIX_TIMESTAMP()) + ? WHERE `id` = ?')->execute([$seconds, $account]);
				}
				self::db()->prepare('UPDATE `lunaris_founders` SET `vip_taken` = 0 WHERE `payment_id` = ?')->execute([$paymentId]);
				self::db()->prepare('UPDATE `accounts` SET `vip_days_bought` = `vip_days_bought` + ? WHERE `id` = ?')->execute([(int)$row['vip_days'], $account]);
			}
			$time = $seconds >= 86400 ? round($seconds / 86400, 1) . ' days' : round($seconds / 3600, 1) . ' hours';
			self::record($account, 0, $paymentId, 'founder', ($revoked ? 'removed ' : 'gave back ') . "{$time} of VIP ({$row['name']} Founder pack)", null, '', false);
		}
		if ($revoked) {
			self::restoreHeldCopy((int)$row['account_id'], (string)$row['pack'], $paymentId);
		}
	}

	/**
	 * A copy of this pack held for review because the account bought the pack again while its dispute was open (A-21:
	 * its Founder row revoked, the payment in review) comes back when the account has just lost its other copy, by a
	 * refund or a dispute: so whichever copy support (or the buyer's provider) refunds, the account keeps one pack (Astra
	 * 02, round 3's question). A second paid copy held under D79 (2) has no Founder row and is not touched.
	 */
	private static function restoreHeldCopy(int $accountId, string $pack, int $lostPaymentId): void
	{
		if (self::otherActivePack($accountId, $pack, $lostPaymentId) !== false) {
			return; // the account still has a copy
		}
		$stmt = self::db()->prepare("SELECT p.`id`, p.`refunded_cents` FROM `lunaris_founders` f JOIN `lunaris_payments` p ON p.`id` = f.`payment_id`
			WHERE f.`account_id` = ? AND f.`pack` = ? AND f.`revoked` = 1 AND f.`payment_id` <> ? AND p.`status` = 'review' AND p.`refunded_cents` < p.`amount_cents`
			ORDER BY p.`id` LIMIT 1 FOR UPDATE");
		$stmt->execute([$accountId, $pack, $lostPaymentId]);
		$held = $stmt->fetch(\PDO::FETCH_ASSOC);
		if (!$held) {
			return;
		}
		$heldId = (int)$held['id'];
		self::setFounderRevoked($heldId, false);
		$status = (int)$held['refunded_cents'] > 0 ? 'part_refunded' : 'paid';
		self::db()->prepare('UPDATE `lunaris_payments` SET `status` = ?, `note` = ?, `updated_at` = ? WHERE `id` = ?')
			->execute([$status, "pack restored: the account's other copy (payment {$lostPaymentId}) was refunded or disputed", time(), $heldId]);
		self::record($accountId, 0, $heldId, 'founder', "Founder pack restored: payment {$lostPaymentId}, the other copy, was refunded or disputed", null, '', false);
	}

	/** VIP bought on the website with coins. @return array{vip_until: int, balance: int} */
	public static function buyVip(int $accountId, int $days): array
	{
		self::ensureSchema();
		$price = self::offers()['vip'][$days] ?? null;
		if ($price === null) {
			throw new UserError('Please choose how many days of VIP to buy.');
		}
		$db = self::db();
		$db->beginTransaction();
		try {
			$stmt = $db->prepare('UPDATE `accounts` SET `coins` = `coins` - ? WHERE `id` = ? AND `coins` >= ?');
			$stmt->execute([$price, $accountId, $price]);
			if ($stmt->rowCount() !== 1) {
				$db->rollBack();
				throw new UserError(sprintf('You need %s Lunari for %d days of VIP. You have %s.', number_format($price), $days, number_format(self::balance($accountId))));
			}
			$db->prepare('UPDATE `accounts` SET `vip_until` = GREATEST(`vip_until`, UNIX_TIMESTAMP()) + ? WHERE `id` = ?')->execute([$days * 86400, $accountId]);
			// D78: VIP bought counts for loyalty (1 point per 30 days, counted when bought; the game's minute sync gives the title)
			$db->prepare('UPDATE `accounts` SET `vip_days_bought` = `vip_days_bought` + ? WHERE `id` = ?')->execute([$days, $accountId]);
			self::record($accountId, -$price, null, 'vip', "{$days} days of VIP", null, sprintf('VIP (%d days), bought on the website', $days));
			$db->commit();
		} catch (\Throwable $e) {
			if ($db->inTransaction()) {
				$db->rollBack();
			}
			throw $e;
		}
		self::log("vip: account {$accountId} bought {$days} days for {$price} coins");
		return ['vip_until' => self::vipUntil($accountId), 'balance' => self::balance($accountId)];
	}

	public static function vipUntil(int $accountId): int
	{
		$stmt = self::db()->prepare('SELECT `vip_until` FROM `accounts` WHERE `id` = ?');
		$stmt->execute([$accountId]);
		return (int)$stmt->fetchColumn();
	}

	public static function isLocked(int $accountId): bool
	{
		$stmt = self::db()->prepare('SELECT 1 FROM `account_bans` WHERE `account_id` = ? AND `reason` IN (?, ?)');
		$stmt->execute([$accountId, self::LOCK_REASON, self::LOCK_REASON_OLD]);
		return (bool)$stmt->fetchColumn();
	}

	/**
	 * A payment whose spent coins could not be taken back keeps the account locked: bans it if it is not yet (one ban
	 * per account). @return array{0: int, 1: string} 1 when the account is locked now, and the words for the event log
	 */
	private static function holdLock(int $accountId): array
	{
		if (self::lockAccount($accountId)) {
			return [1, 'locked'];
		}
		return self::isLocked($accountId) ? [1, 'already locked by another reversed payment'] : [0, 'NOT locked (already banned, or no GOD character)'];
	}

	/** After a payment stopped holding the lock: the ban goes unless another payment of the account still holds it. */
	private static function releaseLock(int $accountId, int $paymentId): string
	{
		$stmt = self::db()->prepare('SELECT `id` FROM `lunaris_payments` WHERE `account_id` = ? AND `id` <> ? AND `locked` = 1 LIMIT 1 FOR UPDATE');
		$stmt->execute([$accountId, $paymentId]);
		$other = $stmt->fetchColumn();
		if ($other === false) {
			self::unlockAccount($accountId);
			return ', account unlocked';
		}
		return ", account stays locked (payment {$other} is still reversed)";
	}

	/** Bans the account (permanent until unlocked) in the name of the lock character; false if it could not. */
	private static function lockAccount(int $accountId): bool
	{
		$db = self::db();
		$stmt = $db->prepare('SELECT `id` FROM `players` WHERE `name` = ?');
		$stmt->execute([self::config()['lock_banned_by']]);
		$by = $stmt->fetchColumn();
		if ($by === false) {
			$by = $db->query('SELECT `id` FROM `players` WHERE `group_id` >= 5 ORDER BY `group_id` DESC, `id` LIMIT 1')->fetchColumn();
		}
		if ($by === false) {
			self::log("lock account {$accountId}: no GOD/GM character to ban in the name of");
			return false;
		}
		$stmt = $db->prepare('INSERT IGNORE INTO `account_bans` (`account_id`, `reason`, `banned_at`, `expires_at`, `banned_by`) VALUES (?, ?, ?, 0, ?)');
		$stmt->execute([$accountId, self::LOCK_REASON, time(), (int)$by]);
		return $stmt->rowCount() === 1;
	}

	private static function unlockAccount(int $accountId): void
	{
		self::db()->prepare('DELETE FROM `account_bans` WHERE `account_id` = ? AND `reason` IN (?, ?)')->execute([$accountId, self::LOCK_REASON, self::LOCK_REASON_OLD]);
	}

	// ------------------------------------------------------------------------------------------------------------
	// admin

	/** Adds (positive) or removes (negative) coins by hand, with a reason. Returns what happened. */
	public static function adminAdjust(int $accountId, int $coins, string $reason, int $adminId): string
	{
		self::ensureSchema();
		$reason = trim($reason);
		if ($coins === 0 || $reason === '') {
			throw new UserError('Enter a number of coins (not 0) and a reason.');
		}
		$db = self::db();
		if (!$db->query('SELECT 1 FROM `accounts` WHERE `id` = ' . $accountId)->fetchColumn()) {
			throw new UserError('No account with id ' . $accountId . '.');
		}
		$db->beginTransaction();
		try {
			if ($coins > 0) {
				self::addCoins($accountId, $coins, null, 'manual_credit', $reason, $adminId, sprintf('%s Lunari added by support', number_format($coins)));
				$result = "Added {$coins} coins.";
			} else {
				[$taken, $short] = self::takeBack($accountId, -$coins, null, 'manual_debit', $reason, $adminId, sprintf('%s Lunari removed by support', number_format(-$coins)));
				$result = "Removed {$taken} coins" . ($short > 0 ? " ({$short} more were not there)." : '.');
			}
			$db->commit();
		} catch (\Throwable $e) {
			if ($db->inTransaction()) {
				$db->rollBack();
			}
			throw $e;
		}
		self::log("admin {$adminId}: account {$accountId} {$coins} coins ({$reason})");
		return $result . ' Balance: ' . self::balance($accountId) . '.';
	}

	/** Refunds through the provider's API (or records a refund done by hand) and takes the coins back. */
	public static function adminRefund(int $paymentId, int $adminId, bool $alreadyRefundedByHand): string
	{
		self::ensureSchema();
		$payment = self::paymentById($paymentId);
		if ($payment === null) {
			throw new UserError('No such payment.');
		}
		if ($payment['status'] === 'chargeback') {
			// the page hides the button for these, but a hand-made request reached the provider's refund (or marked a
			// refund) while the bank or PayPal already holds the money: the dispute's outcome settles it by webhook
			throw new UserError('This payment is in a dispute (chargeback): its coins were already taken back. To refund it anyway, do it in the provider\'s dashboard; its webhooks then settle the coins.');
		}
		if (!self::canAdminRefund($payment)) {
			throw new UserError('This payment has nothing to refund here: it was never paid, or it is refunded already.');
		}
		// both ways refund what is left, so afterwards the whole payment is refunded (Astra 02 A-08: the provider's answer
		// carries this refund's amount only, which undercounted after an earlier part refund)
		$refunded = (int)$payment['amount_cents'];
		if ($alreadyRefundedByHand) {
			$message = 'marked refunded by hand';
		} else {
			$result = self::provider($payment['provider'])->refund($payment);
			if (!$result['ok']) {
				throw new UserError($result['message']);
			}
			$message = $result['message'];
			if (!empty($result['pending'])) {
				// (Astra 02 A-07) the Lunari go now; a refund the provider can't complete comes back to us, not to the buyer
				$name = ['stripe' => 'Stripe', 'paypal' => 'PayPal', 'nowpayments' => 'NOWPayments'][$payment['provider']] ?? $payment['provider'];
				$message .= " (still pending: check it in {$name}'s dashboard in a few days; if it failed, refund another way or give the Lunari back under \"Add or remove coins by hand\")";
			}
		}
		// 'approved': the admin chose this refund, so it never locks the account even when the coins were spent, and it
		// lifts a lock this payment got from the provider's webhook for the same refund (if that came first)
		$event = ['id' => 'admin-refund-' . $payment['order_ref'] . '-' . $refunded, 'type' => 'admin refund by account ' . $adminId, 'action' => 'refund',
			'order' => $payment['order_ref'], 'provider_ref' => null, 'payment_id' => null, 'amount_cents' => null, 'currency' => $payment['currency'],
			'refunded_cents' => $refunded, 'note' => $message, 'approved' => true];
		$outcome = self::processEvent($payment['provider'], $event, self::clientIp(), '');
		return "{$message}. Coins: {$outcome}.";
	}

	/**
	 * Whether Admin > Payments can refund this payment (its button and adminRefund ask the same): Lunari credited, a paid
	 * Founder pack not refunded, delivered or not (its refund window is before the launch, when none is delivered: Astra
	 * 02 A-09), or a payment held for review (money received, nothing credited). A charged-back one never: its dispute
	 * settles it.
	 */
	public static function canAdminRefund(array $p): bool
	{
		if (in_array($p['status'], ['refunded', 'chargeback'], true)) {
			return false;
		}
		if ((int)$p['coins_credited'] > 0 || $p['status'] === 'review') {
			return true;
		}
		$row = self::founderRow((int)$p['id']);
		return $row !== null && !(int)$row['revoked'];
	}

	/**
	 * Lifts the payment lock for good: the ban goes, no payment holds it, and what their refunds still missed is forgiven
	 * (Astra 02 A-15), also the shortfall of a refund still inside an open dispute (A-27). One transaction that locks the account's payments first, the order an event takes, so a refund or
	 * dispute landing at the same moment comes wholly before or after it (A-16: it could keep a ban no payment held).
	 */
	public static function adminUnlock(int $accountId, int $adminId): void
	{
		$db = self::db();
		$db->beginTransaction();
		try {
			$stmt = $db->prepare('SELECT `id`, `status`, `coins_credited`, `amount_cents`, `refunded_cents`, `refund_coins`, `dispute_coins`, `dispute_short` FROM `lunaris_payments` WHERE `account_id` = ? FOR UPDATE');
			$stmt->execute([$accountId]);
			$forgiven = 0;
			foreach ($stmt->fetchAll(\PDO::FETCH_ASSOC) as $p) {
				// a refund made while a dispute is open takes nothing (the dispute took the coins) and finds its shortfall only
				// when the dispute is won: that part is forgiven now too, as far as the dispute's recovered coins won't cover
				// it (counted as accounted), so the win neither locks again nor gives back coins of refunded money; refunds
				// after the unlock still count (Astra 02 A-27)
				$credited = (int)$p['coins_credited'];
				if ($p['status'] !== 'chargeback' || $credited === 0 || (int)$p['refunded_cents'] === 0) {
					continue;
				}
				$share = min($credited, (int)ceil($credited * (int)$p['refunded_cents'] / max(1, (int)$p['amount_cents'])));
				$latent = max(0, $share - (int)$p['refund_coins'] - ((int)$p['dispute_coins'] - (int)$p['dispute_short']));
				if ($latent > 0) {
					$db->prepare('UPDATE `lunaris_payments` SET `refund_coins` = `refund_coins` + ? WHERE `id` = ?')->execute([$latent, $p['id']]);
					$forgiven += $latent;
				}
			}
			self::unlockAccount($accountId);
			$db->prepare('UPDATE `lunaris_payments` SET `locked` = 0, `refund_short` = 0, `updated_at` = ? WHERE `account_id` = ? AND (`locked` = 1 OR `refund_short` > 0)')->execute([time(), $accountId]);
			$note = 'payment lock lifted' . ($forgiven > 0 ? ", and {$forgiven} coins of refunds made during open disputes forgiven" : '');
			$db->prepare("INSERT INTO `lunaris_coin_ledger` (`account_id`, `coins`, `balance_after`, `reason`, `note`, `admin_account_id`, `created_at`) VALUES (?, 0, ?, 'unlock', ?, ?, ?)")
				->execute([$accountId, self::balance($accountId), $note, $adminId, time()]);
			$db->commit();
		} catch (\Throwable $e) {
			if ($db->inTransaction()) {
				$db->rollBack();
			}
			throw $e;
		}
		self::log("admin {$adminId}: unlocked account {$accountId}");
	}

	// ------------------------------------------------------------------------------------------------------------
	// helpers

	public static function paymentByRef(string $ref): ?array
	{
		$stmt = self::db()->prepare('SELECT * FROM `lunaris_payments` WHERE `order_ref` = ?');
		$stmt->execute([$ref]);
		return $stmt->fetch(\PDO::FETCH_ASSOC) ?: null;
	}

	public static function paymentById(int $id): ?array
	{
		$stmt = self::db()->prepare('SELECT * FROM `lunaris_payments` WHERE `id` = ?');
		$stmt->execute([$id]);
		return $stmt->fetch(\PDO::FETCH_ASSOC) ?: null;
	}

	/** @return array<int, array> newest first */
	public static function paymentsOfAccount(int $accountId, int $limit = 20): array
	{
		self::ensureSchema();
		$stmt = self::db()->prepare('SELECT * FROM `lunaris_payments` WHERE `account_id` = ? ORDER BY `id` DESC LIMIT ' . max(1, $limit));
		$stmt->execute([$accountId]);
		return $stmt->fetchAll(\PDO::FETCH_ASSOC);
	}

	private static function setStatus(int $id, string $status, string $note): void
	{
		self::db()->prepare('UPDATE `lunaris_payments` SET `status` = ?, `note` = ?, `updated_at` = ? WHERE `id` = ?')
			->execute([$status, substr($note, 0, 255), time(), $id]);
	}

	/** Player-facing status text. A paid Founder pack is delivered at the launch, so it says only "Paid". */
	public static function statusText(string $status, bool $founder = false): string
	{
		return [
			'pending' => 'Waiting for payment',
			'paid' => $founder ? 'Paid' : 'Paid, Lunari delivered',
			'cancelled' => 'Canceled',
			'failed' => 'Failed',
			'expired' => 'Expired',
			'review' => 'Being checked by support',
			'refunded' => 'Refunded',
			'part_refunded' => 'Partly refunded',
			'chargeback' => 'Reversed by the bank',
		][$status] ?? $status;
	}

	/**
	 * A time in US Eastern, the server's zone, day first like every date on the site (wording review W-25, S-3):
	 * "4 Oct 2026, 13:00". (Ui::eastern does the same for the pages; the webhook path loads no Ui.)
	 */
	private static function eastern(int $time, string $format): string
	{
		return (new \DateTimeImmutable('@' . $time))->setTimezone(new \DateTimeZone('America/New_York'))->format($format);
	}

	public static function sendReceipt(int $paymentId): void
	{
		$p = self::paymentById($paymentId);
		if ($p === null) {
			return;
		}
		$server = self::serverName();
		$founder = self::offers()['founder']['packs'][$p['package_id']] ?? null;
		$delivery = $founder !== null
			? 'Your Founder pack (' . htmlspecialchars(implode(', ', self::founderContents($founder + ['id' => $p['package_id']]))) . ') is delivered to every character on your account at its first login from the launch on (' . self::eastern(self::founderUntil(), 'j F Y') . ').'
			: 'Your Lunari are on your account now: open the Store in the game to spend them.';
		$html = sprintf(
			'<p>Thank you for supporting %1$s.</p><p><b>Receipt %2$s</b><br/>%3$s for %4$s %5$s<br/>Paid with %6$s on %7$s<br/>Payment reference: %8$s</p>'
			. '<p>%10$s Keep this e-mail for your records.</p>%9$s',
			htmlspecialchars($server), $p['order_ref'], htmlspecialchars(self::itemName($p)), Provider::money((int)$p['amount_cents']), $p['currency'],
			htmlspecialchars(self::provider($p['provider'])?->label() ?? $p['provider']), self::eastern((int)$p['paid_at'], 'j M Y, H:i') . ' US Eastern',
			htmlspecialchars((string)$p['provider_payment_id']), $p['sandbox'] ? '<p><i>Test mode: no real money was charged.</i></p>' : '', $delivery);
		$state = 'logged';
		if (setting('core.mail_enabled') && filter_var($p['email'], FILTER_VALIDATE_EMAIL)) {
			$state = _mail($p['email'], "Your {$server} receipt {$p['order_ref']}", $html) ? 'mailed' : 'mail_failed';
		}
		self::db()->prepare('UPDATE `lunaris_payments` SET `receipt` = ? WHERE `id` = ?')->execute([$state, $paymentId]);
		self::log("receipt {$p['order_ref']}: {$state}");
	}

	public static function serverName(): string
	{
		global $config;
		return $config['lua']['serverName'] ?? 'LunarisOT';
	}

	public static function clientIp(): string
	{
		return substr((string)($_SERVER['REMOTE_ADDR'] ?? ''), 0, 45);
	}

	/** @return array<string, string> request headers with lower-case names */
	public static function requestHeaders(): array
	{
		$headers = [];
		foreach ($_SERVER as $key => $value) {
			if (str_starts_with($key, 'HTTP_')) {
				$headers[strtolower(str_replace('_', '-', substr($key, 5)))] = (string)$value;
			}
		}
		if (isset($_SERVER['CONTENT_TYPE'])) {
			$headers['content-type'] = (string)$_SERVER['CONTENT_TYPE'];
		}
		return $headers;
	}

	public static function log(string $line): void
	{
		log_append('payments.log', $line);
	}
}
