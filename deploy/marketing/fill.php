<?php
/**
 * deploy/marketing/fill.php - fills the owner's inputs into every launch-kit text (launch kit, 2026-10-03).
 *
 *   tools\php\php.exe deploy\marketing\fill.php --website=https://lunarisot.com   the first time (remembered after)
 *   tools\php\php.exe deploy\marketing\fill.php                                   every time after that
 *   tools\php\php.exe deploy\marketing\fill.php --timestamp="2027-03-05 06:00"    a US Eastern time as <t:...:F>
 *
 * Reads the inputs where the website reads them (deploy/OWNER-INPUTS.md), so nothing is typed twice:
 *   [support e-mail]   ownerEmail in deploy/config-settings.lua
 *   [invite]           social_discord in website/templates/tibiacom/config.ini
 *   [youtube] [tiktok] [instagram] [x profile]   social_youtube, social_tiktok, social_instagram, social_x there
 *   [website]          --website=... once (until the domain exists the website's own setting is localhost);
 *                      remembered in deploy/marketing/inputs.local.json (git-ignored)
 *   [server address]   the website's host name (the VPS serves the website and the game on one domain)
 *
 * Writes deploy/marketing/out/ (git-ignored, D-L5): every text with the inputs filled in, each Discord message and
 * profile field as its own .txt file ready to paste, each news body as .html for Admin > News, and DISCORD.md's code
 * blocks filled (out/discord-setup/; DISCORD.md itself is never changed). An input still empty stays as its
 * [placeholder], and the report lists it. It also lists every {...} slot to write by hand on the day, and any text
 * longer than its limit (Discord 2,000; profile fields; X posts 280).
 */
declare(strict_types=1);

$root = str_replace('\\', '/', dirname(__DIR__, 2));
$here = "$root/deploy/marketing";
$opts = getopt('', ['website:', 'timestamp:', 'check-lengths']);
// --check-lengths: fill realistic sample inputs in memory, write nothing, report only what would be too long
$sample = isset($opts['check-lengths']);

if (isset($opts['timestamp'])) {
	$t = new DateTimeImmutable((string)$opts['timestamp'], new DateTimeZone('America/New_York'));
	printf("<t:%d:F>  (%s US Eastern = %s UTC)\n", $t->getTimestamp(), $t->format('D j M Y H:i'), gmdate('D j M Y H:i', $t->getTimestamp()));
	exit(0);
}

// ---------------------------------------------------------------------------------------------------------------
// The inputs

$localFile = "$here/inputs.local.json";
$local = is_file($localFile) ? (json_decode((string)file_get_contents($localFile), true) ?: []) : [];
if (isset($opts['website'])) {
	$site = rtrim(trim((string)$opts['website']), '/');
	if (!preg_match('#^https?://[A-Za-z0-9.-]+(:\d+)?$#', $site)) {
		fwrite(STDERR, "--website must be an address like https://lunarisot.com (no path)\n");
		exit(2);
	}
	$local['website'] = $site;
	file_put_contents($localFile, json_encode($local, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n");
}

function setting(string $file, string $key): string
{
	global $root;
	$text = is_file("$root/$file") ? (string)file_get_contents("$root/$file") : '';
	return preg_match('/^\s*' . preg_quote($key, '/') . '\s*=\s*"([^"]*)"/m', $text, $m) ? trim($m[1]) : '';
}

$ini = 'website/templates/tibiacom/config.ini';
$website = (string)($local['website'] ?? '');
$inputs = [
	'website' => [$website, '--website=https://your-domain (once; remembered)'],
	'server address' => [$website !== '' ? (string)parse_url($website, PHP_URL_HOST) : '', 'comes from the website address'],
	'support e-mail' => [setting('deploy/config-settings.lua', 'ownerEmail'), 'deploy/config-settings.lua, ownerEmail (deploy/OWNER-INPUTS.md)'],
	'invite' => [setting($ini, 'social_discord'), "$ini, social_discord (a never-expiring invite, DISCORD.md Step 9)"],
	'youtube' => [setting($ini, 'social_youtube'), "$ini, social_youtube"],
	'tiktok' => [setting($ini, 'social_tiktok'), "$ini, social_tiktok"],
	'instagram' => [setting($ini, 'social_instagram'), "$ini, social_instagram"],
	'x profile' => [setting($ini, 'social_x'), "$ini, social_x"],
];
if ($sample) {
	$samples = ['website' => 'https://www.lunarisot.com', 'server address' => 'www.lunarisot.com', 'support e-mail' => 'support@lunarisot.com',
		'invite' => 'https://discord.com/invite/AbCdEf12', 'youtube' => 'https://www.youtube.com/@LunarisOT',
		'tiktok' => 'https://www.tiktok.com/@lunarisot', 'instagram' => 'https://www.instagram.com/lunarisot', 'x profile' => 'https://x.com/LunarisOT'];
	foreach ($samples as $name => $value) {
		$inputs[$name][0] = $value;
	}
}
if (($inputs['invite'][0] !== '') && !preg_match('#^https://(discord\.gg|discord\.com/invite)/#', $inputs['invite'][0])) {
	echo "WARN  social_discord is not an invite link (https://discord.gg/... or https://discord.com/invite/...)\n";
}

function fill(string $text): string
{
	global $inputs;
	foreach ($inputs as $name => [$value]) {
		if ($value !== '') {
			$text = str_replace("[$name]", $value, $text);
		}
	}
	return $text;
}

// ---------------------------------------------------------------------------------------------------------------
// Writing out/

$out = "$here/out";
$written = 0;
$report = ['missing' => [], 'slots' => [], 'long' => []];

function put(string $rel, string $content): void
{
	global $out, $written, $sample;
	if ($sample) {
		return;
	}
	$path = "$out/$rel";
	if (!is_dir(dirname($path))) {
		mkdir(dirname($path), 0777, true);
	}
	file_put_contents($path, $content);
	$written++;
}

/** The fenced code blocks of a Markdown text: [[heading above it, the line just above it, content], ...]. */
function blocks(string $text): array
{
	$found = [];
	$heading = '';
	$before = '';
	$lines = preg_split('/\r\n|\n/', $text);
	for ($i = 0; $i < count($lines); $i++) {
		$line = $lines[$i];
		if (preg_match('/^#{1,4} (.+)$/', $line, $m)) {
			$heading = $m[1];
		}
		if (preg_match('/^```/', $line)) {
			$content = [];
			for ($i++; $i < count($lines) && !preg_match('/^```/', $lines[$i]); $i++) {
				$content[] = $lines[$i];
			}
			$found[] = [$heading, $before, implode("\n", $content)];
			continue;
		}
		if (trim($line) !== '') {
			$before = $line;
		}
	}
	return $found;
}

function slug(string $s): string
{
	return trim((string)preg_replace('/[^a-z0-9]+/', '-', strtolower($s)), '-') ?: 'text';
}

/** News bodies: the small Markdown we write -> HTML for Admin > News (TinyMCE's source view). */
function newsHtml(string $md): string
{
	$html = [];
	$list = null;
	$para = [];
	$flushPara = function () use (&$para, &$html) {
		if ($para) {
			$html[] = '<p>' . implode(' ', $para) . '</p>';
			$para = [];
		}
	};
	$closeList = function () use (&$list, &$html) {
		if ($list) {
			$html[] = "</$list>";
			$list = null;
		}
	};
	$inline = function (string $s): string {
		$s = htmlspecialchars($s, ENT_NOQUOTES | ENT_HTML5, 'UTF-8');
		$s = preg_replace('/\*\*(.+?)\*\*/', '<b>$1</b>', $s);
		$s = preg_replace('/`(.+?)`/', '<code>$1</code>', $s);
		return preg_replace('#(?<![">])(https?://[^\s<)]+)#', '<a href="$1">$1</a>', $s);
	};
	foreach (preg_split('/\r\n|\n/', trim($md)) as $line) {
		if (trim($line) === '') {
			$flushPara();
			$closeList();
		} elseif (preg_match('/^#{2,4} (.+)$/', $line, $m)) {
			$flushPara();
			$closeList();
			$html[] = '<h3>' . $inline($m[1]) . '</h3>';
		} elseif (preg_match('/^(-|\d+\.) (.+)$/', $line, $m)) {
			$flushPara();
			$want = $m[1] === '-' ? 'ul' : 'ol';
			if ($list !== $want) {
				$closeList();
				$html[] = "<$want>";
				$list = $want;
			}
			$html[] = '<li>' . $inline($m[2]) . '</li>';
		} else {
			$closeList();
			$para[] = $inline(trim($line));
		}
	}
	$flushPara();
	$closeList();
	return implode("\n", $html) . "\n";
}

$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($here, FilesystemIterator::SKIP_DOTS));
$files = [];
foreach ($it as $file) {
	$rel = substr(str_replace('\\', '/', $file->getPathname()), strlen("$here/"));
	if (preg_match('#^(discord|news|listings|social|creator-kit)/.+\.md$#', $rel)) {
		$files[] = $rel;
	}
}
sort($files);

foreach ($files as $rel) {
	$text = fill((string)file_get_contents("$here/$rel"));
	put($rel, $text);
	$base = substr($rel, 0, -3);
	foreach (blocks($text) as $n => [$heading, $before, $content]) {
		put(sprintf('%s/%02d-%s.txt', $base, $n + 1, slug($heading)), $content . "\n");
		// limits: Discord messages, profile fields
		$len = mb_strlen(rtrim($content));
		if (str_starts_with($rel, 'discord/') && $len > 2000) {
			$report['long'][] = "$rel, \"$heading\": $len characters (Discord's limit is 2,000)";
		}
		if (preg_match('/at most ([\d,]+) characters/', $before, $m) && $len > (int)str_replace(',', '', $m[1])) {
			$report['long'][] = "$rel, \"$heading\" ($before): $len characters";
		}
	}
	// X posts: a numbered list of `...` under "## X", each at most 280 characters
	if ($rel === 'social/POSTS.md' && preg_match('/^## X .*?(?=^## |\z)/ms', $text, $x)) {
		foreach (preg_split('/\r\n|\n/', $x[0]) as $line) {
			if (preg_match('/^(\d+)\. (?:\(pinned\) )?`(.+)`$/', $line, $m) && mb_strlen($m[2]) > 280) {
				$report['long'][] = "social/POSTS.md, X post $m[1]: " . mb_strlen($m[2]) . ' characters (X allows 280)';
			}
		}
	}
	// news: the body as HTML for Admin > News, with the title on top as a comment
	if (str_starts_with($rel, 'news/') && preg_match('/^## Body\s*$(.*)/ms', $text, $m)) {
		$title = preg_match('/^\| \*\*Title\*\* \| (.+?) \|$/m', $text, $t) ? $t[1] : '';
		put("$base.html", "<!-- Title: $title -->\n" . newsHtml($m[1]));
	}
	// what is still to do in this file
	foreach ($inputs as $name => [$value]) {
		if ($value === '' && str_contains($text, "[$name]")) {
			$report['missing'][$name][] = $rel;
		}
	}
	// a slot is {something}; `{...}` is only our notes' way of naming them
	if (preg_match_all('/\{(?!\.\.\.\})[^{}\n]{1,80}\}/', $text, $m)) {
		$report['slots'][$rel] = count($m[0]);
	}
}

// LAUNCH-DAY.md's SQL as files to copy to the VPS (each block names its file in a "-- file:" line)
$runbook = (string)file_get_contents("$root/deploy/LAUNCH-DAY.md");
if (preg_match_all('/```sql\R(.*?)```/s', $runbook, $sqlBlocks)) {
	foreach ($sqlBlocks[1] as $sql) {
		if (preg_match('/--\s*file:\s*([A-Za-z0-9._-]+\.sql)/', $sql, $m)) {
			put("launch/$m[1]", preg_replace('/^  /m', '', $sql));
		}
	}
}

// DISCORD.md (website chat 2 keeps it; read only): its code blocks filled in, one file each, for building the server
$discordMd = (string)file_get_contents("$root/deploy/DISCORD.md");
$setup = "# DISCORD.md's Texts, Filled In\n\nMade by fill.php from deploy/DISCORD.md (read only). Paste each block as one message.\n";
foreach (blocks(fill($discordMd)) as $n => [$heading, , $content]) {
	put(sprintf('discord-setup/%02d-%s.txt', $n + 1, slug($heading)), $content . "\n");
	$setup .= "\n## " . ($n + 1) . ". $heading\n\n```\n$content\n```\n";
	if (mb_strlen(rtrim($content)) > 2000) {
		$report['long'][] = "DISCORD.md, \"$heading\": " . mb_strlen(rtrim($content)) . ' characters';
	}
}
put('discord-setup/README.md', $setup);
foreach ($inputs as $name => [$value]) {
	if ($value === '' && str_contains($discordMd, "[$name]")) {
		$report['missing'][$name][] = 'deploy/DISCORD.md';
	}
}

// ---------------------------------------------------------------------------------------------------------------
// The report

echo "Inputs:\n";
foreach ($inputs as $name => [$value, $where]) {
	printf("  %-16s %s\n", "[$name]", $value !== '' ? $value : "EMPTY: $where");
}
echo $sample ? "\nSample inputs (--check-lengths): nothing written\n" : "\nWrote $written files to deploy/marketing/out/\n";
if ($report['missing']) {
	echo "\nStill empty (the texts keep the [placeholder] until you fill it in):\n";
	foreach ($report['missing'] as $name => $where) {
		printf("  %-16s used in %d %s: %s\n", "[$name]", count($where), count($where) === 1 ? 'file' : 'files',
			implode(', ', array_slice($where, 0, 4)) . (count($where) > 4 ? ', ...' : ''));
	}
}
if ($report['slots']) {
	echo "\nWrite by hand on the day ({...} slots):\n";
	foreach ($report['slots'] as $rel => $count) {
		echo "  $rel: $count\n";
	}
}
if ($report['long']) {
	echo "\nTOO LONG:\n";
	foreach ($report['long'] as $line) {
		echo "  $line\n";
	}
	exit(1);
}
echo $report['missing'] ? "\nOnly your inputs are missing.\n" : "\nEvery input is filled in.\n";
exit(0);
