<?php
// The sample names of the name rules' tests, in one place: deploy/tests/p5_name_rules.php (the tricks it must refuse,
// the names it must let through), p5_name_corpus.php (thousands of innocent names) and p5_name_rules_game.php (the game's
// copy of the rules gives the website's answer for every one of them).
//   $samples = require __DIR__ . '/name_samples.php';
return (static function (string $root): array {
	// --- staff names ----------------------------------------------------------------------------------------------
	$staff = ['GM Bob', 'Gm Bob', 'Gmbob', 'Cm Alice', 'Cmalice', 'God Zeus', 'God', 'Gods Hand', 'Bob the Admin', 'Admln',
		'Lunaris Support', 'Support Team', 'Staff', 'Moderator', 'Mod Bob', 'Tutor Joe', 'Senior Tutor', 'Game Master', 'Gamemaster',
		'Community Manager', 'Lunaris', 'Lunarisot', 'Lunaris Team', 'Official Bob', 'The Owner', 'Developer', 'Cipsoft', 'Godd',
		'Staaff', 'Helpdesk', 'G0d Guild', 'GM1 Team', '4dmin', 'Lunaris-Staff',
		// the owner's "check thoroughly" (2026-10-04): look-alike letters (l or I for i, rn for m), a staff word inside a longer
		// word, Portuguese and Spanish titles, a word written apart, names that pass for the server itself
		'Adrnin', 'Garnemaster', 'Game Rnaster', 'Offlcial', 'Lunarls', 'Iunaris', 'Adminbob', 'Bobadmin', 'Sysadmin',
		'Administrador', 'Moderador', 'Suporte', 'Soporte', 'Bobsupport', 'Supportteam', 'Help Desk', 'Dev Team', 'Tutorbob',
		'Lunarisbob', 'Officialbob', 'Serverowner', 'Staffmember', 'Ad Min', 'Server', 'System', 'Counsellor'];

	// --- vulgar names: the tricks ----------------------------------------------------------------------------------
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

	// --- not too restrictive ---------------------------------------------------------------------------------------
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
	// the trade-offs (refused on purpose, rare as names): kept here so a change is noticed
	$tradeOffs = ['Moby Dick', 'Shitara', 'Kum', 'Kunta', 'Phuket', 'Rapeseed', 'Wankel', 'Cumming', 'Dikshit', 'Fuka', 'Officially'];

	// --- real first names and surnames, and words known to trip filters ---------------------------------------------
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

	return ['staff' => $staff, 'vulgar' => $vulgar, 'fine' => $fine, 'tradeOffs' => $tradeOffs, 'real' => $real,
		'npcs' => $scan('server/data-otservbr-global/npc', '/internalNpcName\s*=\s*"([^"]+)"/'),
		'creatures' => $scan('server/data-otservbr-global/monster', '/createMonsterType\("([^"]+)"/')];
})(dirname(__DIR__, 2));
