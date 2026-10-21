<?php
// The website stability 2 chat (2026-10-21; owner D119; cloud T4-15): a guild whose bank holds gold, or one with a
// member online, is not deleted. delete_guild() (website/system/functions.php) deleted the guild row and its
// guilds.balance with no record, and while a member is online the game holds the guild in memory and saves its
// balance later with a plain UPDATE of that row (IOGuild::saveGuild), so a deposit made meanwhile was lost too.
// Runs the real function (read from the file) on a SQLite copy of Canary's guild tables, with their ON DELETE CASCADE
// foreign keys as server/schema.sql has them (checked below), and stand-ins for MyAAC's guild and player objects.
// PHP CLI only (pdo_sqlite: tools-suite.ps1 passes -d extension=pdo_sqlite).
//   php -d extension=pdo_sqlite deploy/tests/ws2_guild_delete.php [functions.php to test]
//   (or WS2_FUNCTIONS=<path>); the old code: git show <commit>:website/system/functions.php into a file

require __DIR__ . '/cloud_t4_lib.php';
require __DIR__ . '/ws2_lib.php';

$functions = cloud_t4_path(1, 'WS2_FUNCTIONS', 'website/system/functions.php');
$root = cloud_t4_root();

// 1. what the fix rests on: Canary's schema removes a guild's ranks, memberships and invites with the guild's row
$schema = (string)file_get_contents($root . '/server/schema.sql');
$cascades = [];
foreach (['guild_ranks', 'guild_membership', 'guild_invites'] as $table) {
	$cascades[$table] = (bool)preg_match('/CREATE TABLE IF NOT EXISTS `' . $table . '` \((?:(?!CREATE TABLE).)*?FOREIGN KEY \(`guild_id`\) REFERENCES `guilds` \(`id`\)\s*ON DELETE CASCADE/s', $schema);
}
cloud_t4_check(!in_array(false, $cascades, true), "server/schema.sql: guild_ranks, guild_membership and guild_invites go with their guild (ON DELETE CASCADE): " . json_encode($cascades));

// the function, as it is in the file
if (!ws2_load_delete_guild($functions)) {
	cloud_t4_check(false, 'functions.php has delete_guild()');
	cloud_t4_done('ws2_guild_delete');
}

// the tables as server/schema.sql has them (the columns the code reads), with their foreign keys
$db = new CloudT4Db();
$db->exec('PRAGMA foreign_keys = ON');
$db->exec('CREATE TABLE `players` (`id` INTEGER PRIMARY KEY, `name` VARCHAR(255), `deletion` INT DEFAULT 0)');
$db->exec('CREATE TABLE `players_online` (`player_id` INT PRIMARY KEY REFERENCES `players` (`id`) ON DELETE CASCADE)');
$db->exec('CREATE TABLE `guilds` (`id` INTEGER PRIMARY KEY, `name` VARCHAR(255), `ownerid` INT REFERENCES `players` (`id`) ON DELETE CASCADE, `balance` INT NOT NULL DEFAULT 0)');
$db->exec('CREATE TABLE `guild_ranks` (`id` INTEGER PRIMARY KEY, `guild_id` INT REFERENCES `guilds` (`id`) ON DELETE CASCADE, `name` VARCHAR(255), `level` INT)');
$db->exec('CREATE TABLE `guild_membership` (`player_id` INT PRIMARY KEY REFERENCES `players` (`id`) ON DELETE CASCADE, `guild_id` INT REFERENCES `guilds` (`id`) ON DELETE CASCADE, `rank_id` INT REFERENCES `guild_ranks` (`id`) ON DELETE CASCADE, `nick` VARCHAR(15) DEFAULT \'\')');
$db->exec('CREATE TABLE `guild_invites` (`player_id` INT REFERENCES `players` (`id`) ON DELETE CASCADE, `guild_id` INT REFERENCES `guilds` (`id`) ON DELETE CASCADE, `date` INT, PRIMARY KEY (`player_id`, `guild_id`))');

/** A guild with a leader and a member, its two ranks and an invitation. */
$make = static function (int $id, int $balance, bool $memberOnline) use ($db): void {
	$leader = $id * 10 + 1;
	$member = $id * 10 + 2;
	$invited = $id * 10 + 3;
	foreach ([$leader, $member, $invited] as $p) {
		$db->exec("INSERT INTO `players` (`id`, `name`) VALUES ($p, 'Tester $p')");
	}
	$db->exec("INSERT INTO `guilds` VALUES ($id, 'Guild $id', $leader, $balance)");
	$db->exec('INSERT INTO `guild_ranks` VALUES (' . ($id * 10 + 1) . ", $id, 'The Leader', 3), (" . ($id * 10 + 2) . ", $id, 'A Member', 1)");
	$db->exec("INSERT INTO `guild_membership` VALUES ($leader, $id, " . ($id * 10 + 1) . ", ''), ($member, $id, " . ($id * 10 + 2) . ", 'nick')");
	$db->exec("INSERT INTO `guild_invites` VALUES ($invited, $id, 0)");
	if ($memberOnline) {
		$db->exec("INSERT INTO `players_online` VALUES ($member)");
	}
};
$count = static fn(string $table, int $guild): int => (int)$db->query("SELECT COUNT(*) FROM `$table` WHERE `" . ($table === 'guilds' ? 'id' : 'guild_id') . "` = $guild")->fetchColumn();
$left = static fn(int $g): string => 'guild ' . $count('guilds', $g) . ', ranks ' . $count('guild_ranks', $g) . ', members ' . $count('guild_membership', $g) . ', invites ' . $count('guild_invites', $g);
$delete = static function (int $id): array {
	$refused = null;
	$result = delete_guild($id, $refused);
	return [$result, $refused];
};

// 2. an empty guild nobody plays in is deleted with its ranks, members and invitation, as before
$make(1, 0, false);
[$ok, $why] = $delete(1);
cloud_t4_check($ok === true && $left(1) === 'guild 0, ranks 0, members 0, invites 0' && (int)$db->query('SELECT COUNT(*) FROM `players` WHERE `id` IN (11, 12, 13)')->fetchColumn() === 3,
	'an empty guild with no member online is deleted with its ranks, members and invitation; the characters stay (' . $left(1) . ')');

// 3. gold in its bank: refused, nothing removed
$make(2, 50000, false);
[$ok, $why] = $delete(2);
cloud_t4_check($ok === false && $left(2) === 'guild 1, ranks 2, members 2, invites 1' && (int)$db->query('SELECT `balance` FROM `guilds` WHERE `id` = 2')->fetchColumn() === 50000,
	'a guild with 50,000 gold in its bank is not deleted, its gold and members kept (' . $left(2) . ')');
cloud_t4_check($why === "Withdraw the guild's gold first.", 'the leader is told: ' . var_export($why, true));

// 4. a member online (the game holds the guild and its newer balance): refused, nothing removed
$make(3, 0, true);
[$ok, $why] = $delete(3);
cloud_t4_check($ok === false && $left(3) === 'guild 1, ranks 2, members 2, invites 1', 'a guild with a member online is not deleted (' . $left(3) . ')');
cloud_t4_check($why === 'A member is online: try again when all are offline.', 'the leader is told: ' . var_export($why, true));

// 5. both: the gold is named first
$make(4, 1, true);
[$ok, $why] = $delete(4);
cloud_t4_check($ok === false && $why === "Withdraw the guild's gold first.", 'gold and a member online: the gold is named (' . var_export($why, true) . ')');

// 6. a guild that is not there: false, no reason (the callers say it does not exist)
[$ok, $why] = $delete(99);
cloud_t4_check($ok === false && $why === null, 'a guild that is not there is not deleted, with no reason given');

// 7. the same guild, once the gold is withdrawn and the member logged out: deleted
$db->exec('UPDATE `guilds` SET `balance` = 0 WHERE `id` = 2');
[$ok, $why] = $delete(2);
cloud_t4_check($ok === true && $left(2) === 'guild 0, ranks 0, members 0, invites 0', 'once its bank is empty the guild is deleted (' . $left(2) . ')');

cloud_t4_done('ws2_guild_delete');
