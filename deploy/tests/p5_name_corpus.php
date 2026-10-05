<?php
// The name rules are not too strict (owner, 2026-10-04: "not too restrictive", then "check thoroughly ... so players cant
// just immitate staff or create offenssive names"): thousands of innocent names must pass
// website/plugins/lunaris-site/lib/NameFilter.php. Four lists: real first names and surnames (English, Portuguese,
// Spanish, Polish, German, Swedish) with words known to trip filters, every NPC and every creature name of the server
// (read from server/data-otservbr-global, so new ones count too), and every single word of the name ideas. The few names
// refused on purpose are listed below, so a change either way is noticed. deploy/tests/p5_name_rules.php checks the
// other side: the staff look-alikes and offensive tricks that must be refused. No server or database needed.
//   tools\php\php.exe deploy\tests\p5_name_corpus.php
$root = dirname(__DIR__, 2);
$failed = 0;
$passed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}

define('MYAAC', true);
require "$root/website/plugins/lunaris-site/lib/NameFilter.php";
require "$root/website/plugins/lunaris-site/lib/NameIdeas.php";
use LunarisSite\NameFilter;
use LunarisSite\NameIdeas;

$real = preg_split('/\s+/', trim(<<<'NAMES'
James John Robert Michael William David Richard Joseph Thomas Charles Christopher Daniel Matthew Anthony Mark Donald Steven
Paul Andrew Joshua Kenneth Kevin Brian George Timothy Ronald Edward Jason Jeffrey Ryan Jacob Gary Nicholas Eric Jonathan
Stephen Larry Justin Scott Brandon Benjamin Samuel Gregory Alexander Frank Patrick Raymond Jack Dennis Jerry Tyler Aaron Jose
Adam Nathan Henry Douglas Zachary Peter Kyle Ethan Walter Noah Jeremy Christian Keith Roger Terry Gerald Harold Sean Austin
Carl Arthur Lawrence Dylan Jesse Jordan Bryan Billy Bruce Gabriel Logan Albert Willie Alan Juan Wayne Elijah Randy Roy Vincent
Ralph Eugene Russell Bobby Mason Philip Louis Dick Willy Butch Mary Patricia Jennifer Linda Elizabeth Barbara Susan Jessica
Sarah Karen Lisa Nancy Betty Margaret Sandra Ashley Kimberly Emily Donna Michelle Carol Amanda Dorothy Melissa Deborah
Stephanie Rebecca Sharon Laura Cynthia Kathleen Amy Angela Shirley Anna Brenda Pamela Emma Nicole Helen Samantha Katherine
Christine Debra Rachel Carolyn Janet Catherine Maria Heather Diane Ruth Julie Olivia Joyce Virginia Victoria Kelly Lauren
Christina Joan Evelyn Judith Megan Andrea Cheryl Hannah Jacqueline Martha Gloria Teresa Ann Sara Madison Frances Kathryn
Janice Jean Abigail Alice Judy Sophia Grace Denise Amber Doris Marilyn Danielle Beverly Isabella Theresa Diana Natalie
Brittany Charlotte Marie Kayla Alexis Lori Fanny Dido Anais Anai Analise Annalise Cassandra Vanessa Nikita Nika Nigella
Smith Johnson Williams Brown Jones Garcia Miller Davis Rodriguez Martinez Hernandez Lopez Gonzalez Wilson Anderson Taylor
Moore Jackson Martin Lee Perez Thompson White Harris Sanchez Clark Ramirez Lewis Robinson Walker Young Allen King Wright
Torres Nguyen Hill Flores Green Adams Nelson Baker Hall Rivera Campbell Mitchell Carter Roberts Cox Dickens Dickinson Dickson
Hancock Peacock Babcock Woodcock Alcock Cockburn Hitchcock Glasscock Cumming Cummings Cumberbatch Sexton Bassett Glass Moss
Hess Gay Butts Wang Hooker Bender Fuchs Fuchsia Shitara Fukuda Fukushima Assad Hassan Cassidy Lassiter Grassley Hore Dyke
Spicer Coon Lynch Dikshit Analla Joao Pedro Lucas Matheus Rafael Felipe Bruno Gustavo Rodrigo Thiago Diego Leonardo Eduardo
Vinicius Caio Juliana Fernanda Camila Beatriz Larissa Leticia Bruna Silva Santos Oliveira Souza Rodrigues Ferreira Alves
Pereira Lima Gomes Costa Ribeiro Martins Carvalho Almeida Lopes Soares Fernandes Vieira Barbosa Rocha Dias Nascimento
Andrade Moreira Nunes Marques Machado Mendes Freitas Cardoso Ramos Goncalves Santana Teixeira Cunha Pinto Luis Carlos Jorge
Miguel Javier Alejandro Manuel Francisco Antonio Sergio Pablo Raul Fernando Ricardo Alberto Enrique Ramon Jesus Lucia Sofia
Paula Elena Carmen Isabel Pilar Dolores Mercedes Rosario Gomez Jimenez Ruiz Diaz Moreno Munoz Alvarez Romero Alonso
Gutierrez Navarro Dominguez Vazquez Gil Serrano Blanco Molina Morales Suarez Ortega Delgado Castro Ortiz Rubio Marin Sanz
Iglesias Nunez Medina Garrido Putin Jan Piotr Krzysztof Andrzej Tomasz Pawel Marcin Michal Marek Grzegorz Jozef Lukasz
Zbigniew Jerzy Tadeusz Mateusz Dariusz Mariusz Wojciech Katarzyna Malgorzata Agnieszka Ewa Krystyna Elzbieta Magdalena
Joanna Zofia Nowak Kowalski Wisniewski Wojcik Kowalczyk Kaminski Lewandowski Zielinski Szymanski Wozniak Dabrowski
Kozlowski Jankowski Mazur Kwiatkowski Krawczyk Piotrowski Grabowski Pawlowski Michalski Nowicki Adamczyk Dudek Zajac
Wieczorek Jablonski Krol Majewski Olszewski Jaworski Wrobel Malinowski Pawlak Witkowski Walczak Stepien Gorski Rutkowski
Sikora Ostrowski Baran Duda Szewczyk Pietrzak Marciniak Zalewski Jakubowski Jasinski Zawadzki Sadowski Bak Chmielewski
Borkowski Czarnecki Sawicki Sokolowski Kubiak Maciejewski Szczepanski Kucharski Wilk Kalinowski Lis Wysocki Kazmierczak
Wasilewski Sobczak Czerwinski Cieslak Glowacki Zakrzewski Kolodziej Krajewski Gajewski Szulc Baranowski Laskowski
Brzezinski Makowski Przybylski Lukas Leon Finn Jonas Felix Maximilian Elias Ben Emil Anton Theo Mia Lea Lina Lena Mueller
Schmidt Schneider Fischer Weber Meyer Wagner Becker Schulz Hoffmann Schaefer Koch Bauer Richter Klein Wolf Schroeder
Neumann Schwarz Zimmermann Braun Krueger Hartmann Lange Schmitt Werner Schmitz Krause Meier Lehmann Schulze Maier Koehler
Herrmann Koenig Mayer Huber Kaiser Peters Lang Scholz Moeller Weiss Jung Hahn Schubert Vogel Friedrich Keller Guenther
Berger Winkler Roth Beck Lorenz Baumann Franke Albrecht Schuster Simon Ludwig Boehm Winter Kraus Schumacher Kraemer Vogt
Stein Jaeger Otto Sommer Gross Seidel Heinrich Brandt Haas Schreiber Graf Schulte Dietrich Ziegler Kuhn Pohl Engel Horn
Busch Bergmann Voigt Sauer Arnold Wolff Pfeiffer Lars Anders Johan Erik Per Karl Nils Mikael Hans Olof Gunnar Sven Fredrik
Bengt Bo Ake Mats Margareta Elisabeth Eva Kristina Birgitta Karin Ingrid Andersson Johansson Karlsson Nilsson Eriksson
Larsson Olsson Persson Svensson Gustafsson Pettersson Jonsson Jansson Hansson Bengtsson Lindberg Jakobsson Magnusson
Olofsson Lindstrom Lindqvist Lindgren Axelsson Berg Bergstrom Lundberg Lind Lundgren Lundqvist Mattsson Berglund
Fredriksson Sandberg Henriksson Forsberg Sjoberg Wallin Engstrom Eklund Danielsson Lundin Hakansson Bjork Bergman Holm
Wikstrom Samuelsson Isaksson Fransson Bergqvist Nystrom Holmberg Arvidsson Lofgren Soderberg Nyberg Blomqvist Claesson
Nordstrom Lundstrom Viklund Bjorklund Eliasson Palsson Berggren Sandstrom Lund Nordin Strom Aberg Hermansson Ekstrom
Holmgren Sundberg Hedlund Dahlberg Hellstrom Sjogren Abrahamsson Gandalf Aragorn Legolas Frodo Elrond Galadriel Arwen Eowyn
Faramir Boromir Saruman Sauron Bilbo Thorin Gimli Radagast Merlin Lancelot Guinevere Morgana Percival Gawain Tristan
Beowulf Grendel Siegfried Brunhilde Odin Thor Loki Freya Baldur Tyr Heimdall Fenrir Ragnar Bjorn Ivar Ubbe Lagertha Rollo
Floki Athelstan Zeus Hera Apollo Artemis Ares Athena Hermes Hades Poseidon Dionysus Hephaestus Aphrodite Persephone Demeter
Hestia Kronos Gaia Uranus Titania Oberon Puck Ariel Prospero Caliban Miranda Horatio Ophelia Hamlet Macbeth Banquo Cordelia
Goneril Regan Lear Othello Iago Desdemona Romeo Juliet Mercutio Tybalt Benvolio Scunthorpe Penistone Shiitake Shitake
Cockatrice Therapist Grape Drape Scrape Rapier Assassin Bass Essex Sussex Middlesex Wessex Sextant Godric Godfrey Godwin
Godiva Godslayer Admiral Officer Tibiana Analyst Canal Banal Arsenal Shell Cocktail Spike Nigeria Nigerian Nigel Raccoon
Tycoon Cocoon Japan Jasper Pakistan Cumbria Cumberland Kumquat Kumar Fukuoka Fucus Fuka Stafford Staffordshire Downer
Badminton Modesty Modena Modric Supportive Servant Systema Lunara Luna Lunar Master Grandmaster Beastmaster Dungeon Mastery
Prickly Bellamy Clitheroe Milford Coonhound Kobold Kraken Paladin Sorcerer Druid Knight Monk Shadow Storm Dragon Elder Mage
Warlock Ranger Hunter Rogue Cleric Bard Shaman Valkyrie Templar Crusader Necromancer Cook Cooke Kon Jaap Japp Admir
Dread_Minion Undead_Minion Mad_Minerva Brad_Minton Luna_Rise Luna_Risa Glad_Mind Truffle_Cook Big_Kahuna Moon_Igor
NAMES));
$real = array_values(array_unique(array_map(static fn(string $n): string => str_replace('_', ' ', $n), $real)));

$scan = static function (string $dir, string $pattern) use ($root): array {
	$names = [];
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator("$root/$dir", FilesystemIterator::SKIP_DOTS)) as $file) {
		if ($file->getExtension() === 'lua' && preg_match_all($pattern, (string)file_get_contents($file->getPathname()), $m)) {
			array_push($names, ...$m[1]);
		}
	}
	return array_values(array_unique($names));
};
// [the names, the ones refused on purpose (each: why)]
$lists = [
	'real first names, surnames and words known to trip filters' => [$real, [
		'Dick' => 'WORD dick', 'Cumming' => 'cum + ing', 'Shitara' => 'START shit', 'Dyke' => 'a slur', 'Coon' => 'a slur',
		'Dikshit' => 'END shit', 'Fuka' => 'fuk + a',
	]],
	'NPC names (server/data-otservbr-global/npc)' => [$scan('server/data-otservbr-global/npc', '/internalNpcName\s*=\s*"([^"]+)"/'), [
		'Test Server' => 'staff word server',
	]],
	'creature names (server/data-otservbr-global/monster)' => [$scan('server/data-otservbr-global/monster', '/createMonsterType\("([^"]+)"/'), [
		'Snake God Essence' => 'staff word god', 'The False God' => 'staff word god', 'Hacker' => 'Tibia\'s Rule 1d: hack',
	]],
	'every single word of the name ideas' => [array_merge(NameIdeas::MALE, NameIdeas::FEMALE, NameIdeas::FAMILY, NameIdeas::NICKNAMES), []],
];
foreach ($lists as $label => [$names, $onPurpose]) {
	$refused = array_values(array_filter($names, static fn(string $n): bool => NameFilter::check($n) !== null));
	$unexpected = array_diff($refused, array_keys($onPurpose));
	$nowPassing = array_diff(array_keys($onPurpose), $refused);
	check(count($names) > 50 && !$unexpected && !$nowPassing, sprintf('%s: %d names, %d pass%s%s%s', $label, count($names), count($names) - count($refused),
		$onPurpose ? '; refused on purpose: ' . implode(', ', array_map(static fn($n, $why) => "$n ($why)", array_keys($onPurpose), $onPurpose)) : '',
		$unexpected ? '; REFUSED: ' . implode(', ', $unexpected) : '', $nowPassing ? '; NOW PASSING: ' . implode(', ', $nowPassing) : ''));
}

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
