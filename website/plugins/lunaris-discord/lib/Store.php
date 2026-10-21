<?php
/**
 * The bridge's database side. It reads the game's and the website's tables and writes only its own two:
 * `lunaris_discord_sent` (the ledger: one row per thing posted, claimed BEFORE the call, so nothing posts twice once
 * Discord has answered; LunarisOT, the website stability 2 chat, 2026-10-21, cloud T4's improvement 10: a call with no
 * answer (a 10 s timeout, a crash in between) is tried again in a later run, so a post Discord took without its answer
 * arriving shows twice: at least once, never lost) and
 * `lunaris_discord_state` (cursors, the online-count message, back-offs, disabled webhooks). One run at a time:
 * GET_LOCK('lunaris_discord_bridge'). With --dry-run nothing is written (missing tables read as empty).
 */
declare(strict_types=1);

namespace LunarisDiscord;

if (!defined('LUNARIS_DISCORD')) {
	http_response_code(404);
	exit(1);
}

final class Store
{
	public const LOCK = 'lunaris_discord_bridge';
	/** Ledger states: pending (claimed, or waiting for a retry), sent, failed (never again), skipped (on purpose),
	 * and for Hall of Fame posts: voided / corrected (the message was edited) and deleted (gone from Discord). */
	public const FINAL = ['sent', 'failed', 'skipped', 'voided', 'corrected', 'deleted'];

	/** @var array<string, string>|null */
	private ?array $state = null;
	/** @var array<string, bool> */
	private array $tables = [];

	public function __construct(public readonly \PDO $pdo, public readonly bool $dryRun)
	{
	}

	/** @param array{host: string, port: string, name: string, user: string, password: string} $db */
	public static function connect(array $db, bool $dryRun): self
	{
		$dsn = 'mysql:host=' . $db['host'] . ';port=' . ($db['port'] !== '' ? $db['port'] : '3306') . ';dbname=' . $db['name'] . ';charset=utf8mb4';
		$pdo = new \PDO($dsn, $db['user'], $db['password'], [
			\PDO::ATTR_ERRMODE => \PDO::ERRMODE_EXCEPTION,
			\PDO::ATTR_DEFAULT_FETCH_MODE => \PDO::FETCH_ASSOC,
			\PDO::ATTR_TIMEOUT => 5,
		]);
		return new self($pdo, $dryRun);
	}

	public function lock(): bool
	{
		return (int)$this->pdo->query("SELECT GET_LOCK('" . self::LOCK . "', 0)")->fetchColumn() === 1;
	}

	public function unlock(): void
	{
		$this->pdo->query("SELECT RELEASE_LOCK('" . self::LOCK . "')");
	}

	public function ensureTables(): void
	{
		if ($this->dryRun) {
			return;
		}
		$this->pdo->exec("CREATE TABLE IF NOT EXISTS `lunaris_discord_sent` (
			`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
			`kind` VARCHAR(16) NOT NULL,
			`ref` VARCHAR(64) NOT NULL,
			`message_id` VARCHAR(32) NOT NULL DEFAULT '',
			`status` VARCHAR(12) NOT NULL DEFAULT 'pending',
			`attempts` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
			`last_error` VARCHAR(255) NOT NULL DEFAULT '',
			`created_at` INT UNSIGNED NOT NULL,
			`tried_at` INT UNSIGNED NOT NULL DEFAULT 0,
			`sent_at` INT UNSIGNED NOT NULL DEFAULT 0,
			PRIMARY KEY (`id`),
			UNIQUE KEY `ref` (`ref`),
			KEY `kind` (`kind`, `status`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4");
		$this->pdo->exec("CREATE TABLE IF NOT EXISTS `lunaris_discord_state` (
			`key` VARCHAR(64) NOT NULL,
			`value` TEXT NOT NULL,
			`updated_at` INT UNSIGNED NOT NULL DEFAULT 0,
			PRIMARY KEY (`key`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4");
		$this->tables['lunaris_discord_sent'] = $this->tables['lunaris_discord_state'] = true;
	}

	public function hasTable(string $table): bool
	{
		if (!isset($this->tables[$table])) {
			$stmt = $this->pdo->prepare('SELECT COUNT(*) FROM `information_schema`.`tables` WHERE `table_schema` = DATABASE() AND `table_name` = ?');
			$stmt->execute([$table]);
			$this->tables[$table] = (int)$stmt->fetchColumn() > 0;
		}
		return $this->tables[$table];
	}

	/** Whether a table has a column (once per run, as hasTable). */
	public function hasColumn(string $table, string $column): bool
	{
		$key = $table . '.' . $column;
		if (!isset($this->tables[$key])) {
			$stmt = $this->pdo->prepare('SELECT COUNT(*) FROM `information_schema`.`columns` WHERE `table_schema` = DATABASE() AND `table_name` = ? AND `column_name` = ?');
			$stmt->execute([$table, $column]);
			$this->tables[$key] = (int)$stmt->fetchColumn() > 0;
		}
		return $this->tables[$key];
	}

	/** @return list<array<string, mixed>> */
	public function rows(string $sql, array $args = []): array
	{
		$stmt = $this->pdo->prepare($sql);
		$stmt->execute($args);
		return $stmt->fetchAll();
	}

	/** @return array<string, mixed>|null */
	public function row(string $sql, array $args = []): ?array
	{
		$stmt = $this->pdo->prepare($sql);
		$stmt->execute($args);
		$row = $stmt->fetch();
		return $row === false ? null : $row;
	}

	public function value(string $sql, array $args = []): mixed
	{
		$stmt = $this->pdo->prepare($sql);
		$stmt->execute($args);
		return $stmt->fetchColumn();
	}

	private function write(string $sql, array $args = []): void
	{
		if (!$this->dryRun) {
			$this->pdo->prepare($sql)->execute($args);
		}
	}

	// ------------------------------------------------------------------------------------------------------ state

	private function loadState(): void
	{
		if ($this->state !== null) {
			return;
		}
		$this->state = [];
		if ($this->hasTable('lunaris_discord_state')) {
			foreach ($this->rows('SELECT `key`, `value` FROM `lunaris_discord_state`') as $r) {
				$this->state[(string)$r['key']] = (string)$r['value'];
			}
		}
	}

	public function get(string $key, ?string $default = null): ?string
	{
		$this->loadState();
		return $this->state[$key] ?? $default;
	}

	public function int(string $key, int $default = 0): int
	{
		$value = $this->get($key);
		return $value === null ? $default : (int)$value;
	}

	public function set(string $key, string|int $value): void
	{
		$this->loadState();
		$this->state[$key] = (string)$value;
		$this->write('REPLACE INTO `lunaris_discord_state` (`key`, `value`, `updated_at`) VALUES (?, ?, ?)', [$key, (string)$value, time()]);
	}

	public function del(string $key): void
	{
		$this->loadState();
		unset($this->state[$key]);
		$this->write('DELETE FROM `lunaris_discord_state` WHERE `key` = ?', [$key]);
	}

	public function json(string $key): mixed
	{
		$value = $this->get($key);
		return $value === null ? null : json_decode($value, true);
	}

	public function setJson(string $key, mixed $value): void
	{
		$this->set($key, (string)json_encode($value, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE));
	}

	// ----------------------------------------------------------------------------------------------------- ledger

	/**
	 * The ledger rows of these refs.
	 * @param list<string> $refs
	 * @return array<string, array<string, mixed>>
	 */
	public function ledger(array $refs): array
	{
		$found = [];
		if ($refs && $this->hasTable('lunaris_discord_sent')) {
			foreach (array_chunk(array_values(array_unique($refs)), 500) as $chunk) {
				foreach ($this->rows('SELECT * FROM `lunaris_discord_sent` WHERE `ref` IN (' . implode(',', array_fill(0, count($chunk), '?')) . ')', $chunk) as $r) {
					$found[(string)$r['ref']] = $r;
				}
			}
		}
		foreach ($refs as $ref) {
			if (isset($this->dry[$ref])) {
				$found[$ref] = $this->dry[$ref];
			}
		}
		return $found;
	}

	/** @return list<array<string, mixed>> */
	public function ledgerOf(string $kind, array $statuses): array
	{
		$rows = [];
		if ($statuses && $this->hasTable('lunaris_discord_sent')) {
			$rows = $this->rows('SELECT * FROM `lunaris_discord_sent` WHERE `kind` = ? AND `status` IN (' . implode(',', array_fill(0, count($statuses), '?')) . ') ORDER BY `id`', array_merge([$kind], $statuses));
		}
		if ($this->dry) {
			$rows = array_values(array_filter($rows, fn(array $r): bool => !isset($this->dry[(string)$r['ref']])));
			foreach ($this->dry as $r) {
				if ($r['kind'] === $kind && in_array($r['status'], $statuses, true)) {
					$rows[] = $r;
				}
			}
		}
		return $rows;
	}

	/**
	 * --dry-run: what this run would write to the ledger, kept in memory only, so the preview decides exactly as a
	 * real run would (a first run's "skipped" rows, for example).
	 * @var array<string, array<string, mixed>>
	 */
	private array $dry = [];

	private function dryRow(string $kind, string $ref, int $now): array
	{
		return $this->dry[$ref] ?? $this->ledger([$ref])[$ref] ?? ['kind' => $kind, 'ref' => $ref, 'message_id' => '', 'status' => 'pending', 'attempts' => 0, 'last_error' => '', 'created_at' => $now, 'tried_at' => 0, 'sent_at' => 0];
	}

	/** Claims refs before the call: new ones as pending, retried ones get one more attempt. */
	public function claim(string $kind, array $refs, int $now): void
	{
		foreach ($refs as $ref) {
			if ($this->dryRun) {
				$row = $this->dryRow($kind, $ref, $now);
				$this->dry[$ref] = ['attempts' => (int)$row['attempts'] + 1, 'tried_at' => $now] + $row;
				continue;
			}
			$this->write('INSERT INTO `lunaris_discord_sent` (`kind`, `ref`, `status`, `attempts`, `created_at`, `tried_at`) VALUES (?, ?, ?, 1, ?, ?)
				ON DUPLICATE KEY UPDATE `attempts` = `attempts` + 1, `tried_at` = VALUES(`tried_at`)', [$kind, $ref, 'pending', $now, $now]);
		}
	}

	/** The outcome of a call (or an edit) for refs already in the ledger. */
	public function finish(array $refs, string $status, int $now, string $messageId = '', string $error = ''): void
	{
		foreach ($refs as $ref) {
			if ($this->dryRun) {
				$row = $this->dryRow('', $ref, $now);
				$this->dry[$ref] = ['status' => $status, 'last_error' => mb_substr($error, 0, 255)] + ($messageId !== '' ? ['message_id' => $messageId] : []) + $row;
				continue;
			}
			if ($status === 'sent' || $messageId !== '') {
				$this->write('UPDATE `lunaris_discord_sent` SET `status` = ?, `message_id` = ?, `sent_at` = IF(`sent_at` = 0, ?, `sent_at`), `last_error` = ? WHERE `ref` = ?', [$status, $messageId, $now, mb_substr($error, 0, 255), $ref]);
			} else {
				$this->write('UPDATE `lunaris_discord_sent` SET `status` = ?, `last_error` = ? WHERE `ref` = ?', [$status, mb_substr($error, 0, 255), $ref]);
			}
		}
	}

	/** Refs whose call failed through no fault of theirs (webhook off, rate limit, pause): due again at once. */
	public function ready(array $refs): void
	{
		foreach ($refs as $ref) {
			if ($this->dryRun) {
				if (($this->dry[$ref]['status'] ?? '') === 'pending') {
					$this->dry[$ref]['tried_at'] = 0;
				}
				continue;
			}
			$this->write('UPDATE `lunaris_discord_sent` SET `tried_at` = 0 WHERE `ref` = ? AND `status` = ?', [$ref, 'pending']);
		}
	}

	/** Records refs that are never posted (first run: no backfill; staff or test characters; too old). */
	public function skip(string $kind, array $refs, int $now, string $why): void
	{
		if ($this->dryRun) {
			$known = $this->ledger($refs);
			foreach ($refs as $ref) {
				if (!isset($known[$ref])) {
					$this->dry[$ref] = ['kind' => $kind, 'ref' => $ref, 'message_id' => '', 'status' => 'skipped', 'attempts' => 0, 'last_error' => mb_substr($why, 0, 255), 'created_at' => $now, 'tried_at' => 0, 'sent_at' => 0];
				}
			}
			return;
		}
		foreach (array_chunk(array_values(array_unique($refs)), 200) as $chunk) {
			$values = [];
			$args = [];
			foreach ($chunk as $ref) {
				$values[] = '(?, ?, ?, 0, ?, ?)';
				array_push($args, $kind, $ref, 'skipped', $now, mb_substr($why, 0, 255));
			}
			$this->write('INSERT IGNORE INTO `lunaris_discord_sent` (`kind`, `ref`, `status`, `attempts`, `created_at`, `last_error`) VALUES ' . implode(', ', $values), $args);
		}
	}

	/** Pending deaths claimed over an hour ago are not posted any more; death rows older than 14 days go. */
	public function tidy(int $now): void
	{
		$this->write("UPDATE `lunaris_discord_sent` SET `status` = 'skipped', `last_error` = 'older than an hour' WHERE `kind` = 'death' AND `status` = 'pending' AND `created_at` < ?", [$now - 3600]);
		if ($now - $this->int('tidied_at') >= 86400) {
			$this->write("DELETE FROM `lunaris_discord_sent` WHERE `kind` = 'death' AND `created_at` < ?", [$now - 14 * 86400]);
			$this->set('tidied_at', $now);
		}
	}
}
