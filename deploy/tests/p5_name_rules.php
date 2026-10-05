<?php
// The rules for names players choose (owner, 2026-10-04):
//  - no staff-like names for players ("no public player can make a name that starts with GM, CM, GOD or any variation of
//    that or other staff names"): admin accounts only;
//  - vulgar names refused, with the tricks players use, but "not too restrictive" (innocent names that hold a bad word
//    pass: Scunthorpe, Peacock, Cockatrice, Dickens, Therapist, Nigeria, Yamashita ...);
//  - a taken name is said plainly: a character name (sign-up, Create Character, the live check) and the account's
//    login, its e-mail address ("the most important"), also on Change E-mail, which let two accounts share one before.
// website/plugins/lunaris-site/lib/NameFilter.php through tibiaot_name_filter() (system/functions_custom.php) in
// Validator::newCharacterName, rankName, guildNick and guilds/create.php; tibiaot_email_taken() on Change E-mail.
// Logs in as Bot Tester 3's account (setup/bot-accounts.local.sql) for Change E-mail (a request that is refused, so
// nothing changes). Needs the website on port 8080 and its database.
//   tools\php\php.exe deploy\tests\p5_name_rules.php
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
function http(string $method, string $url, string $jar = '', array $form = []): string
{
	$ch = curl_init($url);
	curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 60, CURLOPT_FOLLOWLOCATION => true]);
	if ($jar !== '') {
		curl_setopt_array($ch, [CURLOPT_COOKIEJAR => $jar, CURLOPT_COOKIEFILE => $jar]);
	}
	if ($method === 'POST') {
		curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_POSTFIELDS => http_build_query($form)]);
	}
	$body = (string)curl_exec($ch);
	curl_close($ch);
	return $body;
}
function db(): PDO
{
	static $pdo;
	if ($pdo === null) {
		preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', (string)file_get_contents(dirname(__DIR__, 2) . '/server/config.lua'), $m);
		$pdo = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
	}
	return $pdo;
}
/** The live check of the forms (tools/validate.php): its answer as [kind, text]. */
function live(string $field, string $value): array
{
	$answer = json_decode(http('GET', SITE . '/tools/validate.php?' . http_build_query([$field => $value])), true) ?: [];
	return isset($answer['success']) ? ['ok', (string)$answer['success']] : ['error', (string)($answer['error'] ?? '')];
}

define('MYAAC', true);
require "$root/website/plugins/lunaris-site/lib/NameFilter.php";
require "$root/website/plugins/lunaris-site/lib/NameIdeas.php";
use LunarisSite\NameFilter;
use LunarisSite\NameIdeas;

// --- staff names ----------------------------------------------------------------------------------------------------------
$staff = ['GM Bob', 'Gm Bob', 'Gmbob', 'Cm Alice', 'Cmalice', 'God Zeus', 'God', 'Gods Hand', 'Bob the Admin', 'Admln',
	'Lunaris Support', 'Support Team', 'Staff', 'Moderator', 'Mod Bob', 'Tutor Joe', 'Senior Tutor', 'Game Master', 'Gamemaster',
	'Community Manager', 'Lunaris', 'Lunarisot', 'Lunaris Team', 'Official Bob', 'The Owner', 'Developer', 'Cipsoft', 'Godd',
	'Staaff', 'Helpdesk', 'G0d Guild', 'GM1 Team', '4dmin', 'Lunaris-Staff',
	// the owner's "check thoroughly" (2026-10-04): look-alike letters (l or I for i, rn for m), a staff word inside a longer
	// word, Portuguese and Spanish titles, a word written apart, names that pass for the server itself
	'Adrnin', 'Garnemaster', 'Game Rnaster', 'Offlcial', 'Lunarls', 'Iunaris', 'Adminbob', 'Bobadmin', 'Sysadmin',
	'Administrador', 'Moderador', 'Suporte', 'Soporte', 'Bobsupport', 'Supportteam', 'Help Desk', 'Dev Team', 'Tutorbob',
	'Lunarisbob', 'Officialbob', 'Serverowner', 'Staffmember', 'Ad Min', 'Server', 'System', 'Counsellor'];
$missed = array_filter($staff, static fn(string $n): bool => NameFilter::check($n) !== NameFilter::STAFF_MESSAGE);
check(!$missed, count($staff) . ' staff-like names refused with "' . NameFilter::STAFF_MESSAGE . '" (GM, CM, God, Admin, Support, Tutor, Moderator, Owner, Official, Lunaris, Game Master, Server; digits, doubled letters, look-alike letters, inside longer words, Portuguese and Spanish)' . ($missed ? ': missed ' . implode(', ', $missed) : ''));

// --- vulgar names: the tricks ----------------------------------------------------------------------------------------------
$vulgar = ['Fuck', 'Fvck', 'Phuck', 'Fuuck', 'Fuk You', 'Fuc King', 'Fux', 'Phuq', 'Shit', 'Shyt', 'Shlt', 'Bullshit', 'Shithead',
	'Bulls Hit', 'Bitch', 'Biatch', 'Bytch', 'Bltch', 'Cunt', 'Kunt', 'Cvnt', 'Nigger', 'Nigga', 'Niqqa', 'Nlgger', 'Nibba',
	'Niger', 'Nigerlord', 'Moon Igger', 'Niiggaa', 'Faggot', 'Phaggot', 'Faqqot', 'Fag', 'Fags', 'Retard', 'Retarded', 'Rapist',
	'The Rapist', 'Rape', 'Raper', 'Raping', 'Hitler', 'Adolf Hitler', 'Nazi', 'Nazis', 'Pedo', 'Pedobear', 'Kike', 'Spic',
	'Chink', 'Gook', 'Tranny', 'Dyke', 'Whore', 'Slut', 'Penis', 'Pen Island', 'Vagina', 'Pussy', 'Dick', 'Dicks', 'Dickhead',
	'Cock', 'Cocksucker', 'Dildo', 'Porn', 'Pornstar', 'Kurwa', 'Pizda', 'Puta', 'Putas', 'Caralho', 'Buceta', 'Viado',
	'Pendejo', 'Maricon', 'Hurensohn', 'Neger', 'Fotze', 'Kys', 'Kill Yourself', 'Holocaust', 'Auschwitz', 'Bin Laden', 'Cum',
	'Anal', 'Tits', 'Twat', 'Wanker', 'Jizz', 'Molester', 'Arschloch', 'Skurwysyn', 'Jebac', 'Chuj', 'Kabron', 'Cabron', 'Foda',
	'Fodase', 'Boquete', 'Fitta', 'Kuk', 'Schlong', 'Beaner', 'F4ggot', 'Sh1t Guild', 'N1gger', 'Fu-ck', 'Wetback', 'Raghead',
	'Towelhead', 'Jigaboo', 'Cumdump', 'Orgasm',
	// the owner's "check thoroughly" (2026-10-04): l and i swapped either way, and the words the first list missed
	'Hltler', 'Siut', 'Dlido', 'Asshole', 'Arsehole', 'Butthole', 'Faggit', 'Kneegrow', 'Coon', 'Paki', 'Jap', 'Shemale',
	'Blowjob', 'Cumshot', 'Gangbang', 'Deepthroat', 'Bukkake', 'Milf', 'Incest', 'Necrophile', 'Masturbate', 'Clit', 'Prick',
	'Bellend', 'Sieg Heil', 'Ku Klux', 'White Power', 'Gas Chamber',
	// the owner's "true to tibia" (2026-10-04): Tibia's Rules 1a and 1d (drugs, dictators and killers, body fluids, names that
	// support breaking the rules)
	'Cocaine', 'Heroin', 'Meth', 'Marijuana', 'Crackhead', 'Junkie', 'Stalin', 'Pol Pot', 'Kim Jong Un', 'Mussolini',
	'Jack the Ripper', 'Piss', 'Poop', 'Spastic', 'Bot Hunter', 'Botter', 'Cavebot', 'Anti Bot', 'Hacker', 'Cheater', 'Scammer',
	'Gold Seller', 'Sell Gold', 'Buy Gold', 'Account Seller', 'Bob Gold Seller'];
$missed = array_filter($vulgar, static fn(string $n): bool => NameFilter::check($n) === null);
check(!$missed, count($vulgar) . ' vulgar names and tricks refused (sound-alike letters, digits, doubled letters, l and i swapped, split words, six languages)' . ($missed ? ': missed ' . implode(', ', $missed) : ''));
check(NameFilter::check('Fuc King') === NameFilter::VULGAR_MESSAGE && NameFilter::VULGAR_MESSAGE === "This name isn't allowed. Please pick another one.",
	'a vulgar name gets the same plain message as MyAAC\'s blocked words');

// --- not too restrictive -------------------------------------------------------------------------------------------------
$fine = ['Scunthorpe', 'Penistone', 'Peacock', 'Hancock', 'Cockatrice', 'Dickens', 'Therapist', 'Grape', 'Drape', 'Scrape',
	'Rapier', 'Assassin', 'Bass', 'Glass', 'Classic', 'Nigeria', 'Nigerian', 'Yamashita', 'Kinoshita', 'Nazir', 'Shiitake', 'Spike',
	'Spikes', 'Spicer', 'Sussex', 'Essex', 'Analyst', 'Analia', 'Titus', 'Titan', 'Cumbria', 'Kuma', 'Koki', 'Fukuda', 'Fukuoka',
	'Dong', 'Pinto', 'Verga', 'Negro', 'Bastard Sword', 'Sexy Mage', 'Hell Knight', 'Godric', 'Godfrey', 'Godwin', 'Godiva', 'Modric',
	'Supportive', 'Officer', 'Admiral', 'Staffordshire', 'Marika', 'Puttin', 'Cooke', 'Kukri', 'Riddick', 'Pussycat', 'Fagin',
	'Cumhur', 'Gokhan', 'Goker', 'Glory', 'Gemma', 'Spectre', 'Heroine', 'Robot', 'Abbot', 'Hakan', 'Scamp', 'Pisa', 'Pissarro',
	'Stalingrad', 'Pop', 'Methos', 'Hackett', 'Botswana', 'Russel Goldberg', 'Russell Charles', 'Jack Sellers',
	// after the stricter rules of the "check thoroughly" round (2026-10-04): what they must still let through
	'Cook', 'Truffle Cook', 'Cox', 'Fuchs', 'Fuchsia', 'Dido', 'Anais', 'Badminton', 'Jaap', 'Japp', 'Kon', 'Raccoon', 'Tycoon',
	'Japan', 'Pakistan', 'Stafford', 'Quarterstaff', 'Servant', 'Godslayer', 'Prickly', 'Milford', 'Dread Minion',
	'Undead Mine Worker', 'Mad Minerva', 'Luna Rise', 'Lunara', 'Uranus'];
$refused = array_filter($fine, static fn(string $n): bool => NameFilter::check($n) !== null);
check(!$refused, count($fine) . ' innocent names pass, though some hold a bad word or look like one' . ($refused ? ': refused ' . implode(', ', $refused) : ''));
// the trade-offs (refused on purpose, rare as names): kept here so a change is noticed
$tradeOffs = ['Moby Dick', 'Shitara', 'Kum', 'Kunta', 'Phuket', 'Rapeseed', 'Wankel', 'Cumming', 'Dikshit', 'Fuka', 'Officially'];
$passing = array_filter($tradeOffs, static fn(string $n): bool => NameFilter::check($n) === null);
check(!$passing, 'known trade-offs, refused on purpose: ' . implode(', ', $tradeOffs) . ($passing ? ' (now passing: ' . implode(', ', $passing) . ')' : ''));

// --- the name ideas never trip it ---------------------------------------------------------------------------------------
$firsts = array_merge(NameIdeas::MALE, NameIdeas::FEMALE);
$tripped = [];
foreach (array_merge($firsts, NameIdeas::FAMILY, NameIdeas::NICKNAMES) as $w) {
	if (NameFilter::check($w) !== null) {
		$tripped[] = $w;
	}
}
$pairs = 0;
foreach ($firsts as $f) {
	foreach (array_merge(array_map(static fn($s) => "$f $s", NameIdeas::FAMILY), array_map(static fn($t) => "$t $f", array_merge(NameIdeas::TITLES_MALE, NameIdeas::TITLES_FEMALE))) as $n) {
		$pairs++;
		if (NameFilter::check($n) !== null) {
			$tripped[] = $n;
		}
	}
}
for ($i = 0; $i < 5000; $i++) {
	$n = NameIdeas::invented();
	if (NameFilter::check($n) !== null) {
		$tripped[] = $n;
	}
}
check(!$tripped, "the name ideas pass: every word, all $pairs first and family or title pairs, 5000 invented names" . ($tripped ? ': ' . implode(', ', array_slice($tripped, 0, 8)) : ''));

// --- where it runs, and admins -------------------------------------------------------------------------------------------
$validator = (string)file_get_contents("$root/website/system/src/Validator.php");
$newName = substr($validator, (int)strpos($validator, 'public static function newCharacterName'), 1600);
check(str_contains($newName, "if(function_exists('tibiaot_name_filter') && (\$tibiaotRefused = tibiaot_name_filter(\$name)) !== null)")
	&& strpos($newName, 'tibiaot_name_filter') < strpos($newName, 'create_character_name_blocked_prefix'), 'new character names: checked first in Validator::newCharacterName (so its own message shows)');
check(substr_count($validator, "if(!admin() && function_exists('tibiaot_name_filter') && (\$tibiaotRefused = tibiaot_name_filter(\$name)) !== null)") === 2
	&& !str_contains(substr($validator, (int)strpos($validator, 'public static function guildName'), 700), 'tibiaot_name_filter'),
	'guild ranks and nicknames checked (not for admins); Validator::guildName not (guild pages check existing names with it)');
$guildCreate = (string)file_get_contents("$root/website/system/pages/guilds/create.php");
check(str_contains($guildCreate, "elseif(!admin() && (\$tibiaotRefused = tibiaot_name_filter(\$guild_name)) !== null)") && str_contains($guildCreate, "'A guild named <b>'.\$guild_name.'</b> already exists. Please pick another name.'"),
	'a new guild\'s name is checked (not for admins), and a taken guild name is said plainly');
$create = (string)file_get_contents("$root/website/system/src/CreateCharacter.php");
$validateTool = (string)file_get_contents("$root/website/tools/validate.php");
check(str_contains($create, "if(!admin() && !\\Validator::newCharacterName(\$name))") && str_contains($validateTool, 'if(!admin() && !Validator::newCharacterName($name))'),
	'admins skip it, as they skip MyAAC\'s other name rules (staff names are made by the owner and the team)');

// --- the live check says it ---------------------------------------------------------------------------------------------
check(live('name', 'GM Bob') === ['error', NameFilter::STAFF_MESSAGE] && live('name', 'Gmbob') === ['error', NameFilter::STAFF_MESSAGE], 'the live check refuses "GM Bob" and "Gmbob" with the staff message');
check(live('name', 'Fuc King') === ['error', NameFilter::VULGAR_MESSAGE] && live('name', 'Niqqa') === ['error', NameFilter::VULGAR_MESSAGE], 'the live check refuses "Fuc King" and "Niqqa"');
check(live('name', 'Scunthorpe')[0] === 'ok' && live('name', 'Cockatrice')[0] === 'ok', 'the live check lets "Scunthorpe" and "Cockatrice" through');
// an existing character whose name a player could pick (letters and spaces, no NPC or monster name ...): the first of
// them the live check calls taken
$takenMessage = 'A character with this name already exists. Please pick another one.';
$taken = '';
foreach (db()->query("SELECT `name` FROM `players` WHERE `name` REGEXP '^[A-Z][a-z]+( [A-Z][a-z]+)?$' ORDER BY `id` LIMIT 40")->fetchAll(PDO::FETCH_COLUMN) as $candidate) {
	if (live('name', $candidate) === ['error', $takenMessage]) {
		$taken = $candidate;
		break;
	}
}
$lower = $taken !== '' ? implode(' ', array_map(static fn($w, $i) => $i === 0 ? $w : strtolower($w), explode(' ', $taken), array_keys(explode(' ', $taken)))) : '';
check($taken !== '' && ($lower === $taken || live('name', $lower) === ['error', $takenMessage]), "a taken character name: \"$takenMessage\" ($taken; also with other capitals)");
$email = (string)db()->query("SELECT `email` FROM `accounts` WHERE `email` REGEXP '^[A-Za-z0-9._-]+@[A-Za-z0-9-]+\\\\.[A-Za-z.]+$' ORDER BY `id` LIMIT 1")->fetchColumn();
check($email !== '' && live('email', $email) === ['error', 'An account with this e-mail address already exists. Log in, or use Lost Account if you forgot your password.']
	&& live('email', strtoupper($email))[0] === 'error', 'a taken e-mail address (the login): "An account with this e-mail address already exists. Log in, or use Lost Account ..." (also in capitals; the address is not printed)');
$check = (string)file_get_contents("$root/website/tools/check_name.js") . (string)file_get_contents("$root/website/system/templates/account.create.js.html.twig");
check(!preg_match('/set(Interval|Timeout)\(\s*[\'"]/', $check) && substr_count($check, 'eventId = setTimeout(check') === 4,
	'the live checks wait with a function, not a string (the Content-Security-Policy blocked the string: a quick second check never ran and kept the first answer)');

// --- Change E-mail: an address another account uses -------------------------------------------------------------------
preg_match('/password: (\S+)/', (string)@file_get_contents("$root/setup/bot-accounts.local.sql"), $m);
$bot = db()->query("SELECT `id`, `email`, `email_new`, `email_new_time` FROM `accounts` WHERE `email` = '@bot3' LIMIT 1")->fetch();
$other = (string)db()->query("SELECT `email` FROM `accounts` WHERE `email` REGEXP '^[A-Za-z0-9._-]+@[A-Za-z0-9-]+\\\\.[A-Za-z.]+$' AND `email` <> '@bot3' ORDER BY `id` LIMIT 1")->fetchColumn();
if (check($bot !== false && (int)$bot['email_new_time'] < 10 && $other !== '' && ($m[1] ?? '') !== '', 'Bot Tester 3 has no e-mail change waiting, and another account\'s address is known')) {
	$jar = sys_get_temp_dir() . '/lunaris-name-rules-' . getmypid() . '.txt';
	@unlink($jar);
	preg_match('/name="csrf_token" value="([a-f0-9]+)"/', http('GET', SITE . '/account/manage', $jar), $t);
	http('POST', SITE . '/account/manage', $jar, ['account_login' => '@bot3', 'password_login' => $m[1], 'csrf_token' => $t[1] ?? '']);
	preg_match('/name="csrf_token" value="([a-f0-9]+)"/', http('GET', SITE . '/account/email', $jar), $t);
	$page = http('POST', SITE . '/account/email', $jar, ['changeemailsave' => '1', 'new_email' => strtoupper($other), 'password' => $m[1], 'csrf_token' => $t[1] ?? '']);
	$after = db()->query('SELECT `email_new`, `email_new_time` FROM `accounts` WHERE `id` = ' . (int)$bot['id'])->fetch();
	check(str_contains($page, 'Another account already uses this e-mail address.') && (int)$after['email_new_time'] === (int)$bot['email_new_time'] && (string)$after['email_new'] === (string)$bot['email_new'],
		'Change E-mail refuses an address another account uses (also in other capitals): "Another account already uses this e-mail address.", nothing changes');

	// Change Info (owner, 2026-10-04: "players cant just immitate staff or create offenssive names"): the real name and
	// the location show on the character pages, so they follow the name rules too; both requests are refused
	$info = db()->query('SELECT `rlname`, `location`, `country` FROM `accounts` WHERE `id` = ' . (int)$bot['id'])->fetch();
	$pages = [];
	foreach ([['Gm Lunaris', (string)$info['location']], [(string)$info['rlname'], 'Fvck Town']] as [$rlname, $location]) {
		preg_match('/name="csrf_token" value="([a-f0-9]+)"/', http('GET', SITE . '/account/info', $jar), $t);
		$pages[] = html_entity_decode(http('POST', SITE . '/account/info', $jar, ['changeinfosave' => '1', 'info_rlname' => $rlname, 'info_location' => $location,
			'info_country' => (string)$info['country'], 'csrf_token' => $t[1] ?? '']), ENT_QUOTES);
	}
	check(str_contains($pages[0], 'Real Name: ' . NameFilter::STAFF_MESSAGE) && str_contains($pages[1], "Location: this isn't allowed. Please write another one.")
		&& db()->query('SELECT `rlname`, `location`, `country` FROM `accounts` WHERE `id` = ' . (int)$bot['id'])->fetch() == $info,
		'Change Info refuses a staff-like real name ("Gm Lunaris") and a vulgar location ("Fvck Town"), nothing changes');
	@unlink($jar);
}
$changeInfo = (string)file_get_contents("$root/website/system/pages/account/change-info.php");
check(str_contains($changeInfo, "if(!admin() && function_exists('tibiaot_name_filter')) {"), 'Change Info: not for admins, like the other name checks');
$changeEmail =(string)file_get_contents("$root/website/system/pages/account/change-email.php");
check(str_contains($changeEmail, "&& tibiaot_email_taken((string)\$email_new, (int)\$account_logged->getId())") && str_contains($changeEmail, 'while you waited, so your e-mail address was not changed'),
	'and checks again when the change is confirmed two days later (another account may have taken the address meanwhile)');

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
