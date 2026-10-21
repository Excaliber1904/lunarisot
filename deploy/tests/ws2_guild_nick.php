<?php
// The website stability 2 chat (2026-10-21; cloud T4's question 5, S-03): a guild nick is never longer than Canary's
// column. guild_membership.nick is varchar(15) (server/schema.sql), while MyAAC's Validator::guildNick allowed any
// length (its pattern has no end) and the theme's form 40 letters: MariaDB's strict mode (STRICT_TRANS_TABLES, the
// server's sql_mode) refused a longer nick with "Data too long for column 'nick'", a blank page on Change Nick. Reads the
// column's length from the schema, so a schema change moves the limit the test expects. PHP CLI only.
//   php deploy/tests/ws2_guild_nick.php [Validator.php to test] [guilds.view.html.twig to test]

$root = dirname(__DIR__, 2);
$validator = $argv[1] ?? $root . '/website/system/src/Validator.php';
$template = $argv[2] ?? $root . '/website/templates/tibiacom/guilds.view.html.twig';
$passed = $failed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}

$schema = (string)file_get_contents($root . '/server/schema.sql');
$length = preg_match('/CREATE TABLE IF NOT EXISTS `guild_membership` \((?:(?!CREATE TABLE).)*?`nick` varchar\((\d+)\)/s', $schema, $m) ? (int)$m[1] : 0;
check($length > 0, "server/schema.sql: guild_membership.nick is varchar($length)");

function admin(): bool
{
	return true; // an Admin skips the name filter: the length alone is tested
}
define('MYAAC', true);
require $validator;
class_alias(\MyAAC\Validator::class, 'Validator');

$at = static fn(int $n): string => substr(str_repeat('Moonlight Wanderer ', 4), 0, $n - 1) . 'x';
check(Validator::guildNick($at($length)), "a nick of $length letters (the column's length) is accepted");
check(!Validator::guildNick($at($length + 1)), 'a nick of ' . ($length + 1) . ' letters is refused (' . (Validator::getLastError() ?? '') . ')');
check(!Validator::guildNick($at(40)), 'a nick of 40 letters is refused');
check(Validator::guildNick('Moon Rider'), 'a short nick is accepted as before');
check(!Validator::guildNick('ab'), 'a nick of 2 letters is still refused');

$tpl = (string)file_get_contents($template);
check(preg_match('/name="nick"[^>]*maxlength="(\d+)"/', $tpl, $t) === 1 && (int)$t[1] === $length, "the guild page's nick field takes at most $length letters (maxlength " . ($t[1] ?? 'none') . ')');

echo "ws2_guild_nick: $passed passed, $failed failed" . PHP_EOL;
exit($failed ? 1 : 0);
