<?php
// Character name ideas (owner, 2026-10-04: a "Suggest a Name" link for players who can't think of a name, creative and
// in the Tibia theme; mixed fantasy names, one per click, on the sign-up and on Create Character).
// website/plugins/lunaris-site: lib/NameIdeas.php (the lists, the checks, GET /suggest-name), hooks/suggest-name.php,
// js/suggest-name.js. Checks: every idea passes the site's own live name check (tools/validate.php: letters, lengths,
// capitals, no monster, spell or NPC name, the blocked and vulgar words, not taken), the ideas vary, they follow the
// Sex picked, the lists hold no famous names, the answer is never cached, a session gets 40 per 10 minutes, and both
// forms show the link (hidden without JavaScript) with the script. Logs in as Bot Tester 3's account
// (setup/bot-accounts.local.sql; logging in only). Needs the website on port 8080.
//   tools\php\php.exe deploy\tests\p5_name_ideas.php
const SITE = 'http://127.0.0.1:8080';
$root = dirname(__DIR__, 2);

$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}
/** [status, headers (lower-case name => value), body]; $jar: a cookie file to keep a session, '' for none */
function http(string $method, string $url, string $jar = '', array $form = []): array
{
	$headers = [];
	$ch = curl_init($url);
	curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 60, CURLOPT_FOLLOWLOCATION => true,
		CURLOPT_HEADERFUNCTION => static function ($ch, string $line) use (&$headers): int {
			if (str_contains($line, ':')) {
				[$k, $v] = explode(':', $line, 2);
				$headers[strtolower(trim($k))] = trim($v);
			}
			return strlen($line);
		}]);
	if ($jar !== '') {
		curl_setopt_array($ch, [CURLOPT_COOKIEJAR => $jar, CURLOPT_COOKIEFILE => $jar]);
	}
	if ($method === 'POST') {
		curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_POSTFIELDS => http_build_query($form)]);
	}
	$body = (string)curl_exec($ch);
	$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
	curl_close($ch);
	return [$status, $headers, $body];
}

define('MYAAC', true);
require "$root/website/plugins/lunaris-site/lib/NameIdeas.php";
use LunarisSite\NameIdeas;

// --- the lists -----------------------------------------------------------------------------------------------------------
$words = array_merge(NameIdeas::MALE, NameIdeas::FEMALE, NameIdeas::FAMILY, NameIdeas::TITLES_MALE, NameIdeas::TITLES_FEMALE);
$bad = array_filter($words, static fn(string $w): bool => !preg_match('/^[A-Z][a-z]+$/', $w) || !preg_match('/[aeiou]/i', $w) || preg_match('/(.)\1\1/i', $w));
check(!$bad, count($words) . ' words, each a capital and small letters with a vowel, no letter three times in a row (the name rules)' . ($bad ? ': ' . implode(', ', $bad) : ''));
check(!array_intersect(NameIdeas::FAMILY, NameIdeas::FAMOUS) && !array_intersect(array_merge(NameIdeas::MALE, NameIdeas::FEMALE), ['Lunara', 'Lunaris']),
	'no famous name from other games and books, no "Lunara" or "Lunaris" (' . count(NameIdeas::FAMOUS) . ' left out)');
check(count(array_unique($words)) === count($words) && count(NameIdeas::MALE) >= 60 && count(NameIdeas::FEMALE) >= 60 && count(NameIdeas::FAMILY) >= 120,
	sprintf('no word twice; %d male, %d female and %d family names', count(NameIdeas::MALE), count(NameIdeas::FEMALE), count(NameIdeas::FAMILY)));

// --- the answer --------------------------------------------------------------------------------------------------------
[$status, $headers, $body] = http('GET', SITE . '/suggest-name');
$data = json_decode($body, true);
check($status === 200 && str_starts_with($headers['content-type'] ?? '', 'application/json') && ($headers['cache-control'] ?? '') === 'no-store' && is_string($data['name'] ?? null),
	"GET /suggest-name: JSON with a name, never cached ($body)");
[$status, $headers, $body] = http('GET', SITE . '/index.php/suggest-name');
check($status === 200 && is_string(json_decode($body, true)['name'] ?? null), 'also at /index.php/suggest-name (the address without friendly links)');
[$status, $headers] = http('POST', SITE . '/suggest-name', '', ['sex' => '1']);
check($status === 405 && ($headers['allow'] ?? '') === 'GET', 'a POST is refused (405, GET only)');

// --- 200 ideas: all pass the forms' own live check, and they vary ------------------------------------------------------
$names = [];
$refused = [];
foreach (['', '1', '0'] as $sex) {
	for ($i = 0; $i < ($sex === '' ? 80 : 60); $i++) {
		[, , $body] = http('GET', SITE . '/suggest-name' . ($sex !== '' ? "?sex=$sex" : '')); // no cookie: a new session each
		$name = json_decode($body, true)['name'] ?? null;
		if (!is_string($name)) {
			$refused[] = "no name: $body";
			continue;
		}
		$names[] = [$sex, $name];
		[, , $answer] = http('GET', SITE . '/tools/validate.php?name=' . rawurlencode($name));
		if (!isset(json_decode($answer, true)['success'])) {
			$refused[] = "$name: $answer";
		}
	}
}
check(count($names) === 200 && !$refused, count($names) . ' ideas, each passes the live name check (lengths, letters, no monster, spell or NPC name, blocked and vulgar words, not taken)'
	. ($refused ? ': ' . implode(' | ', array_slice($refused, 0, 5)) : ''));
$plain = array_column($names, 1);
$shapes = array_filter($plain, static fn(string $n): bool => preg_match('/^[A-Z][a-z]+( [A-Z][a-z]+)?$/', $n) === 1 && strlen($n) <= 21);
check(count($shapes) === count($plain), 'every idea is one or two capitalized words of 21 letters at most (Create Character keeps it as it is)');
$unique = count(array_unique($plain));
check($unique >= 170, "they vary: $unique different names in 200");
// the mix (owner: "a good number of single word names, get creative"): about 40% with a family name, 14% with a title,
// 46% single words (first names alone, nicknames, invented names)
$titles = array_merge(NameIdeas::TITLES_MALE, NameIdeas::TITLES_FEMALE);
$kinds = ['family' => 0, 'title' => 0, 'first' => 0, 'nickname' => 0, 'invented' => 0];
$syllables = '/^(' . implode('|', NameIdeas::SYLLABLES['start']) . ')[a-z]*(' . implode('|', NameIdeas::SYLLABLES['end']) . ')$/';
$strange = [];
foreach ($plain as $n) {
	$w = explode(' ', $n);
	if (count($w) === 2) {
		$kinds[in_array($w[0], $titles, true) ? 'title' : 'family']++;
	} elseif (in_array($n, NameIdeas::NICKNAMES, true)) {
		$kinds['nickname']++;
	} elseif (in_array($n, array_merge(NameIdeas::MALE, NameIdeas::FEMALE), true)) {
		$kinds['first']++;
	} else {
		$kinds['invented']++;
		if (!preg_match($syllables, $n) || strlen($n) > 12) {
			$strange[] = $n;
		}
	}
}
$single = $kinds['first'] + $kinds['nickname'] + $kinds['invented'];
check($kinds['family'] >= 55 && $kinds['title'] >= 12 && $single >= 70 && $kinds['nickname'] >= 18 && $kinds['invented'] >= 15 && $kinds['first'] >= 10 && !$strange,
	sprintf('the mix: %d with a family name, %d with a title, %d single words (%d first names alone, %d nicknames, %d invented)', $kinds['family'], $kinds['title'], $single, $kinds['first'], $kinds['nickname'], $kinds['invented'])
	. ($strange ? '; not made from the syllables: ' . implode(', ', $strange) : ''));
$wrong = [];
foreach ($names as [$sex, $n]) {
	$w = explode(' ', $n);
	if ($sex === '' || count($w) === 1) {
		continue; // nicknames and invented names suit both (one may match a first name by chance: "Elara")
	}
	$first = in_array($w[0], $titles, true) ? $w[1] : $w[0];
	$male = $sex === '1'; // MyAAC's genders setting: 0 Female, 1 Male
	if (!in_array($first, $male ? NameIdeas::MALE : NameIdeas::FEMALE, true) || in_array($w[0], $male ? NameIdeas::TITLES_FEMALE : NameIdeas::TITLES_MALE, true)) {
		$wrong[] = "$sex: $n";
	}
}
check(!$wrong, 'with a Sex picked, the first names and titles follow it (Male: Sir, Lord; Female: Lady, Dame); nicknames and invented names suit both' . ($wrong ? ': ' . implode(', ', array_slice($wrong, 0, 5)) : ''));
$nick = array_filter(NameIdeas::NICKNAMES, static fn(string $w): bool => !preg_match('/^[A-Z][a-z]+$/', $w) || strlen($w) > 21 || preg_match('/(.)\1\1/', $w));
check(count(NameIdeas::NICKNAMES) >= 90 && count(array_unique(NameIdeas::NICKNAMES)) === count(NameIdeas::NICKNAMES) && !$nick && !array_intersect(NameIdeas::NICKNAMES, NameIdeas::FAMOUS),
	count(NameIdeas::NICKNAMES) . ' nicknames, each one word of 21 letters at most, none twice, none famous');
$invented = [];
for ($i = 0; $i < 3000; $i++) {
	$invented[] = NameIdeas::invented();
}
$hard = array_filter($invented, static fn(string $n): bool => preg_match('/[aeiou]{3}|([a-z])\1\1/i', $n) === 1);
check(!$hard && count(array_unique($invented)) >= 1500, sprintf('invented names are easy to say (no three vowels or letters in a row in 3000) and vary: %d different', count(array_unique($invented))) . ($hard ? ': ' . implode(', ', array_slice($hard, 0, 5)) : ''));

// --- a session gets 40 per 10 minutes -----------------------------------------------------------------------------------
$jar = sys_get_temp_dir() . '/lunaris-names-' . getmypid() . '.txt';
@unlink($jar);
$ok = 0;
$last = '';
for ($i = 1; $i <= NameIdeas::PER_WINDOW + 1; $i++) {
	[, , $last] = http('GET', SITE . '/suggest-name', $jar);
	$ok += is_string(json_decode($last, true)['name'] ?? null) ? 1 : 0;
}
@unlink($jar);
check($ok === NameIdeas::PER_WINDOW && str_contains($last, 'That is a lot of names! Please wait a few minutes, or type your own.'), "one session: $ok names, then a plain message ($last)");
$install = (string)file_get_contents("$root/deploy/linux/install.sh");
check(str_contains($install, '"~^/(index\.php/)?suggest-name" \$binary_remote_addr;') && str_contains($install, 'limit_req zone=tibiaot_names burst=10 nodelay;'), 'nginx limits /suggest-name per address on the VPS (install.sh)');

// --- the two forms -----------------------------------------------------------------------------------------------------
$link = '~<button type="button" class="lx-suggest" id="suggest_name" data-url="[^"]*suggest-name" hidden>Suggest a Name</button>~';
[, , $signup] = http('GET', SITE . '/account/create');
check(preg_match($link, $signup) === 1 && str_contains($signup, '<span id="character_error" class="FormFieldError" aria-live="polite">') && str_contains($signup, 'plugins/lunaris-site/js/suggest-name.js"></script>'),
	'the sign-up: "Suggest a Name" beside the name (hidden until the script shows it), the message read out when it changes');
preg_match('/password: (\S+)/', (string)@file_get_contents("$root/setup/bot-accounts.local.sql"), $m);
$jar = sys_get_temp_dir() . '/lunaris-names-login-' . getmypid() . '.txt';
@unlink($jar);
[, , $form] = http('GET', SITE . '/account/manage', $jar);
preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $form, $t);
http('POST', SITE . '/account/manage', $jar, ['account_login' => '@bot3', 'password_login' => $m[1] ?? '', 'csrf_token' => $t[1] ?? '']);
[, , $create] = http('GET', SITE . '/account/characters/create', $jar);
@unlink($jar);
check(preg_match($link, $create) === 1 && str_contains($create, '<div id="character_error" aria-live="polite">') && str_contains($create, 'plugins/lunaris-site/js/suggest-name.js"></script>'),
	'Create Character (logged in as Bot Tester 3): the same link and script');
[$status, , $js] = http('GET', SITE . '/plugins/lunaris-site/js/suggest-name.js');
check($status === 200 && str_contains($js, "button.hidden = false;") && str_contains($js, "document.querySelector('input[name=\"sex\"]:checked')")
	&& str_contains($js, '/^[A-Za-z ]+$/.test(data.name)') && !str_contains($js, 'innerHTML') && !preg_match('/\beval\(|setInterval\(\s*[\'"]/', $js),
	'the script: shows the link, sends the Sex picked, takes only a name of letters and spaces, writes text (never HTML), no eval');

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
