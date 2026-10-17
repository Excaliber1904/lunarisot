<?php
// Cloud T4 (2026-10-17): shared stand-ins for the T4 tests, which run website code with the PHP CLI only: no web
// server, no MariaDB. A SQLite database in memory stands in for MariaDB; the MySQL DDL the game and the website use
// (read from their own files) is translated to SQLite, and the few MariaDB-only statements the pages run are answered.
// Each test takes the path of the file it checks (an argument or an environment variable), so it runs on the base
// copy (`git show <base>:<path>`), on the fix and on main later.

class CloudT4Db extends PDO
{
	public function __construct()
	{
		if (!extension_loaded('pdo_sqlite')) {
			fwrite(STDERR, "this test needs PHP's pdo_sqlite (php.ini: extension=pdo_sqlite)\n");
			exit(2);
		}
		parent::__construct('sqlite::memory:', null, null, [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
		$this->sqliteCreateFunction('UNIX_TIMESTAMP', static fn() => time(), 0);
		$this->sqliteCreateFunction('GREATEST', static fn(...$a) => max($a));
		$this->sqliteCreateFunction('IF', static fn($c, $a, $b) => $c ? $a : $b, 3);
		$this->sqliteCreateFunction('GET_LOCK', static fn($name, $wait) => 1, 2);
		$this->sqliteCreateFunction('RELEASE_LOCK', static fn($name) => 1, 1);
		$this->sqliteCreateFunction('LEFT', static fn($s, $n) => $s === null ? null : substr((string)$s, 0, (int)$n), 2);
	}

	/** MySQL's CREATE TABLE as SQLite understands it (types are kept; SQLite ignores them). */
	public static function sqlite(string $ddl): string
	{
		$ddl = preg_replace('/\)\s*ENGINE\s*=.*$/s', ')', trim($ddl));
		$lines = preg_split('/\R/', $ddl);
		$auto = null;
		foreach ($lines as $line) {
			if (preg_match('/^\s*`(\w+)`.*AUTO_INCREMENT/i', $line, $m)) {
				$auto = $m[1];
			}
		}
		$out = [];
		foreach ($lines as $line) {
			$t = trim($line);
			if (preg_match('/^(KEY|INDEX)\s/i', $t)) {
				continue;
			}
			if ($auto !== null && preg_match('/^PRIMARY KEY\s*\(`' . $auto . '`\)/i', $t)) {
				continue;
			}
			if ($auto !== null && preg_match('/^`' . $auto . '`/', $t)) {
				$line = '`' . $auto . '` INTEGER PRIMARY KEY AUTOINCREMENT' . (str_ends_with($t, ',') ? ',' : '');
			}
			$line = preg_replace('/^(\s*)UNIQUE KEY `\w+`/i', '$1UNIQUE', $line);
			$line = preg_replace('/\bUNSIGNED\b/i', '', $line);
			$line = preg_replace('/\bCHARACTER SET\s*=?\s*\w+|\bCOLLATE\s*=?\s*\w+/i', '', $line);
			$out[] = $line;
		}
		$sql = implode("\n", $out);
		// a key line removed last leaves a comma before the closing parenthesis
		return preg_replace('/,\s*\)\s*$/', "\n)", $sql);
	}

	/** @var array<string, int> a statement matching the pattern fails with that MariaDB error number */
	public array $failOn = [];
	public int $failures = 0;

	private function failIfAsked(string $sql): void
	{
		foreach ($this->failOn as $pattern => $number) {
			if (preg_match($pattern, $sql)) {
				$this->failures++;
				$e = new PDOException("SQLSTATE[HY000]: General error: $number (a failure made by the test)");
				$e->errorInfo = ['HY000', $number, 'a failure made by the test'];
				throw $e;
			}
		}
	}

	public function query(string $query, ?int $fetchMode = null, mixed ...$fetchModeArgs): PDOStatement|false
	{
		$this->failIfAsked($query);
		return $fetchMode === null ? parent::query($query) : parent::query($query, $fetchMode, ...$fetchModeArgs);
	}

	public function exec(string $statement): int|false
	{
		$this->failIfAsked($statement);
		if (preg_match('/^\s*CREATE TABLE/i', $statement)) {
			$statement = self::sqlite($statement);
		}
		return parent::exec($statement);
	}

	public function prepare(string $query, array $options = []): PDOStatement|false
	{
		$this->failIfAsked($query);
		if (str_contains($query, '`information_schema`.`tables`')) {
			$query = "SELECT COUNT(*) FROM sqlite_master WHERE type = 'table' AND name = ?";
		} elseif (str_contains($query, '`information_schema`.`columns`')) {
			$query = 'SELECT COUNT(*) FROM pragma_table_info(?) WHERE name = ?';
		}
		return parent::prepare($query, $options);
	}

	/** MyAAC's OTS_DB_MySQL::hasTable() and hasColumn(), for website code that asks them. */
	public function hasTable(string $table): bool
	{
		return (int)parent::query("SELECT COUNT(*) FROM sqlite_master WHERE type = 'table' AND name = " . $this->quote($table))->fetchColumn() > 0;
	}

	public function hasColumn(string $table, string $column): bool
	{
		return (int)parent::query('SELECT COUNT(*) FROM pragma_table_info(' . $this->quote($table) . ') WHERE name = ' . $this->quote($column))->fetchColumn() > 0;
	}

	/** Every CREATE TABLE IF NOT EXISTS in a file (a game Lua library or a website file), run here. */
	public function tablesFrom(string $file): void
	{
		preg_match_all('/CREATE TABLE IF NOT EXISTS `\w+`\s*\((?:[^;]*?)\)\s*ENGINE\s*=\s*\w+[^\]"\']*/s', (string)file_get_contents($file), $m);
		foreach ($m[0] as $ddl) {
			$this->exec($ddl);
		}
	}
}

/** PASS/FAIL lines as the project's other tests print them. */
function cloud_t4_check(bool $ok, string $what): bool
{
	global $cloudT4Passed, $cloudT4Failed;
	$ok ? $cloudT4Passed++ : $cloudT4Failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}

function cloud_t4_done(string $name): never
{
	global $cloudT4Passed, $cloudT4Failed;
	echo $name . ': ' . (int)$cloudT4Passed . ' passed, ' . (int)$cloudT4Failed . ' failed' . PHP_EOL;
	exit($cloudT4Failed ? 1 : 0);
}

/** The repository's root (this file is in deploy/tests). */
function cloud_t4_root(): string
{
	return dirname(__DIR__, 2);
}

/** A file to test: the first argument, else the environment variable, else the repository's own copy. */
function cloud_t4_path(int $arg, string $env, string $default): string
{
	global $argv;
	$path = $argv[$arg] ?? (getenv($env) ?: cloud_t4_root() . '/' . $default);
	if (!is_file($path)) {
		fwrite(STDERR, "no such file: $path\n");
		exit(2);
	}
	return realpath($path);
}
