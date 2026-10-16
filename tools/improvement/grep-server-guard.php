<?php
// A PreToolUse hook for the Grep tool (the owner's OK, 2026-10-16; lesson L19): a Grep rooted at the repository's
// server folder finds NOTHING, because the root .gitignore has /server/* with re-includes and ripgrep started there
// skips everything (quest lane 2, 2026-10-08; engine chat M twice on 2026-10-15: "no Lua names it", which was wrong).
// It refuses that one call and says what to search instead; every other Grep passes untouched.
// Wired in .claude/settings.json (hooks.PreToolUse, matcher "Grep"); reads the hook's JSON on stdin.
//   tools\php\php.exe tools\improvement\grep-server-guard.php < payload.json     (deploy/tests/tools_improvement.php tests it)
declare(strict_types=1);

$in = json_decode((string)stream_get_contents(STDIN), true);
if (!is_array($in) || ($in['tool_name'] ?? '') !== 'Grep') exit(0);
$path = (string)($in['tool_input']['path'] ?? '');
if ($path === '') exit(0);
$repo = strtolower(rtrim(str_replace('\\', '/', getenv('GREP_GUARD_REPO') ?: dirname(__DIR__, 2)), '/'));
$cwd = strtolower(rtrim(str_replace('\\', '/', (string)($in['cwd'] ?? $repo)), '/'));
$p = strtolower(rtrim(str_replace('\\', '/', $path), '/'));
if (!preg_match('#^([a-z]:)?/#', $p)) $p = "$cwd/$p";
// "." and ".." parts, as a path is read
$parts = [];
foreach (explode('/', $p) as $seg) {
	if ($seg === '.' || $seg === '') { if (!$parts) $parts[] = ''; continue; }
	if ($seg === '..') { array_pop($parts); continue; }
	$parts[] = $seg;
}
$p = implode('/', $parts);
if ($p !== "$repo/server") exit(0);
echo json_encode(['hookSpecificOutput' => [
	'hookEventName' => 'PreToolUse',
	'permissionDecision' => 'deny',
	'permissionDecisionReason' => 'A Grep rooted at the repository\'s server folder finds nothing: the root .gitignore has /server/* with re-includes, '
		. 'so ripgrep started there skips every file (lesson L19). Search server\\data and server\\data-otservbr-global '
		. 'separately (two Grep calls), or the overrides in deploy\\server-overrides.',
]], JSON_UNESCAPED_SLASHES), "\n";
exit(0);
