<?php
// Fixes the "a"/"an" articles in Canary's items.xml (loot messages and look texts use them).
// Canary 3.6.1 gave every soul core "an" ("an badger soul core") and many items "a" before a vowel
// ("a amber with a dragonfly"). Articles follow TibiaWiki (real Tibia) where it records them - including
// real Tibia's own quirks - and English pronunciation otherwise. Only `article` attributes change.
//
//   tools\php\php.exe tools\item-articles.php <canary items.xml>                          (list the changes)
//   tools\php\php.exe tools\item-articles.php <canary items.xml> --apply deploy\server-overrides\data\items\items.xml
//
// Run it on Canary's own items.xml whenever Canary is updated, then check the list for new items.

$src = $argv[1] ?? null;
$apply = ($argv[2] ?? '') === '--apply' ? ($argv[3] ?? null) : null;
if ($src === null || !is_file($src) || (($argv[2] ?? '') === '--apply' && $apply === null)) {
	fwrite(STDERR, "Usage: php item-articles.php <items.xml> [--apply <out.xml>]\n");
	exit(2);
}
$lines = file($src);

// "an" before a vowel sound; the first word decides.
function soundsVowel(string $name): bool
{
	$w = strtolower($name);
	if (preg_match('/^[aeiou]/', $w)) {
		// vowel letters that start with a consonant sound: "a unicorn", "a used", "a ewer", "a one-..."
		return !preg_match('/^(uni(?![nmd])|use|usu|uti|ura|uri|uro|uku|eu|ewe|one\b|one-|once)/', $w);
	}
	// consonant letters with a silent h: "an hourglass", "an honour"
	return (bool)preg_match('/^(hour|honest|honou?r|heir)/', $w);
}

// TibiaWiki (checked 2026-09-27) where real Tibia differs from the pronunciation rule; 'keep' = it confirms
// Canary's current article. Plurals it has no data for get no article, like the plurals it does list.
$tibiaWiki = [
	'overcooked noodles' => 'keep', 'one hit wonder' => 'keep', 'eye of the chasm' => 'keep',
	'incandescent crown' => 'keep', 'sparkion claw' => 'keep',
	"alchemist's boots" => '', 'all knowing sausages' => '', 'armageddon plans' => '', 'iks footwraps' => '',
	'old iron' => '', 'Old Nasty' => '', 'salt' => '',
	'incomprehensible riches' => '', 'small stones' => '', 'small glowing fruits' => '',
];

$changes = [];
foreach ($lines as $i => $line) {
	if (!preg_match('/^(\s*<item\b[^>]*?\barticle=")(a|an)(" name=")([^"]*)(")/', $line, $m)) {
		continue;
	}
	[$all, $pre, $article, $mid, $name, $post] = $m;
	$flags = [];
	if (array_key_exists($name, $tibiaWiki)) {
		if ($tibiaWiki[$name] === 'keep' || $tibiaWiki[$name] === $article) {
			continue;
		}
		$want = $tibiaWiki[$name];
		$flags[] = 'tibiawiki';
	} elseif (preg_match('/^(the|a|an) /i', $name)) {
		$want = ''; // the name carries its own article: "the horn of sundering"
		$flags[] = 'own-article';
	} else {
		$want = soundsVowel($name) ? 'an' : 'a';
	}
	if ($want === $article) {
		continue;
	}
	$id = preg_match('/\bid="(\d+)"/', $line, $x) ? $x[1] : (preg_match('/fromid="(\d+)"\s+toid="(\d+)"/', $line, $x) ? "{$x[1]}-{$x[2]}" : '?');
	if (preg_match('/[^s]s$/', $name) && !preg_match('/(ss|us|is|ys)$/', $name)) {
		$flags[] = 'plural?'; // check these: plurals usually take no article
	}
	$changes[] = [$i, $id, $article, $want, $name, implode(',', $flags)];
	if ($apply) {
		$lines[$i] = str_replace($all, $pre . $want . $mid . $name . $post, $line);
	}
}

foreach ($changes as [$i, $id, $from, $to, $name, $flags]) {
	printf("%6d  %-12s %-3s -> %-3s %-45s %s\n", $i + 1, $id, $from, $to === '' ? "''" : $to, $name, $flags);
}
fprintf(STDERR, "%d changes\n", count($changes));
if ($apply) {
	file_put_contents($apply, implode('', $lines));
	fprintf(STDERR, "written %s\n", $apply);
}
