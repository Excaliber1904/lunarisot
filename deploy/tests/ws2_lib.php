<?php
// The website stability 2 chat (2026-10-21): stand-ins for the guild tests (ws2_guild_delete*.php). MyAAC's guild,
// rank and player objects, as far as delete_guild() uses them (today's version and the one before), on the global
// $db (a SQLite stand-in or a scratch MariaDB database), and the function itself read from the file under test.

/** delete_guild() as it is in that functions.php, defined here. */
function ws2_load_delete_guild(string $functionsFile): bool
{
	if (!preg_match('/\nfunction delete_guild\(.*?\n}\n/s', (string)file_get_contents($functionsFile), $m)) {
		return false;
	}
	eval($m[0]);
	return true;
}

class OTS_Guild
{
	private ?array $row = null;
	public function load($id): void
	{
		global $db;
		$this->row = $db->query('SELECT * FROM `guilds` WHERE `id` = ' . (int)$id)->fetch(PDO::FETCH_ASSOC) ?: null;
	}
	public function isLoaded(): bool
	{
		return $this->row !== null;
	}
	public function getId(): int
	{
		return (int)$this->row['id'];
	}
	public function getGuildRanksList(): Ws2Ranks
	{
		global $db;
		return new Ws2Ranks($db->query('SELECT `id` FROM `guild_ranks` WHERE `guild_id` = ' . $this->getId())->fetchAll(PDO::FETCH_COLUMN));
	}
	public function delete(): void
	{
		global $db;
		$db->exec('DELETE FROM `guilds` WHERE `id` = ' . $this->getId());
	}
}

class Ws2Ranks implements IteratorAggregate, Countable
{
	public function __construct(private array $ids)
	{
	}
	public function orderBy($field, $order = null): void
	{
	}
	public function count(): int
	{
		return count($this->ids);
	}
	public function getIterator(): Iterator
	{
		return new ArrayIterator(array_map(static fn($id) => new Ws2Rank((int)$id), $this->ids));
	}
}

class Ws2Rank
{
	public function __construct(private int $id)
	{
	}
	public function getId(): int
	{
		return $this->id;
	}
	public function delete(): void
	{
		global $db;
		$db->exec('DELETE FROM `guild_ranks` WHERE `id` = ' . $this->id);
	}
}

class OTS_Player
{
	private int $id = 0;
	public function load($id): void
	{
		$this->id = (int)$id;
	}
	public function isLoaded(): bool
	{
		return $this->id > 0;
	}
	public function setRank(): void
	{
		global $db;
		$db->exec('DELETE FROM `guild_membership` WHERE `player_id` = ' . $this->id);
	}
	public function save(): void
	{
	}
}
