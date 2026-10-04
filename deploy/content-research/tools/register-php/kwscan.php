<?php
// keyword scan across our datapack lua/xml (case-insensitive); prints files per keyword (relative)
$root = 'C:/Users/svega/TibiaOT/server/data-otservbr-global';
$kws = [
 'Braindeath'=>'braindeath', 'Elvenbane'=>'elvenbane', 'Griffin Shield'=>'griffin.?shield', 'Inukaya'=>'inukaya', 'Kormarak'=>'kormarak',
 'Lion Trophy'=>'lion.?trophy', 'Mastermind Potion'=>'mastermind.?potion', 'Berserk Potion'=>'berserk.?potion', 'Frost Dragon Quest'=>'frost.?dragon.?quest|okolnir',
 'Formorgar Mines Quest'=>'formorgar', 'Sinatuki'=>'sinatuki', 'Skeleton Decoration'=>'skeleton.?decoration|tortured.?prisoner', 'Small Ruby'=>'small.?ruby.?quest|smallruby',
 'Small Sapphire'=>'smallsapphire|small.?sapphire.?quest', 'Treasure Island'=>'treasure.?island', 'Voodoo Doll'=>'voodoo.?doll|voodoodoll', 'Waterskin'=>'waterskin',
 'Asura Palace'=>'asurapalace|asura.?palace', 'Opticording'=>'opticord', 'Hydra Egg'=>'hydra.?egg', 'Marlin'=>'marlin', 'Obsidian Knife'=>'obsidian.?knife',
 'Mermaid Marina'=>'mermaid|marina', 'Rest in Hallowed'=>'hallowed', 'Witch House'=>'witch.?house', 'Nightmare Teddy'=>'nightmare.?teddy', 'Machinery of War'=>'machinery', 'Nomads Land'=>'nomad', 'Pilgrimage'=>'pilgrimage',
 'Research and Development'=>'researchand|research.?and.?development', 'Steal from Thieves'=>'steal.?from.?thieves|stealfromthieves', 'Spirit Will Get You'=>'spirit.?will|spiritwill', 'Top of the City'=>'top.?of.?the.?city|topofthecity',
 'Treasure Hunt'=>'treasurehunt|treasure.?hunt', 'Ultimate Booze'=>'booze', 'Exterminator'=>'exterminator', 'Bone Pit'=>'bone.?pit|bonepit', 'Arito'=>'arito', 'Spider Cult'=>'spider.?cult|spidercult', 'Appease'=>'appease',
 'Kissing a Pig'=>'kissing|kissingapig', 'Loose Ends'=>'loose.?ends|looseends', 'Measuring Tibia'=>'measuring', 'Scatterbrained'=>'scatterbrain', 'Repenters'=>'repenter', 'Goblin Merchant'=>'goblinmerchant|goblin.?merchant',
 'Venore Daily'=>'venoredaily|venore.?daily', 'Child of Destiny'=>'childofdestiny|child.?of.?destiny', 'Isle of Evil'=>'isleofevil|isle.?of.?evil', 'Shadows of Yalahar'=>'shadowsofyalahar|shadows.?of.?yalahar',
 'War Against the Hive'=>'waragainstthehive|against.?the.?hive', 'Twenty Miles'=>'twentymiles|twenty.?miles', 'Within the Tides'=>'withinthetides|within.?the.?tides', 'Podzilla'=>'podzilla', 'Mystery of the Valley'=>'mysteryofthevalley|mystery.?of.?the.?valley',
 'Between the Lines'=>'betweenthelines|between.?the.?lines', 'Bloody Tusks'=>'bloodytusks|bloody.?tusks', '20 Years a Cook'=>'twentyyears|years.?a.?cook|yearsacook', '25 Years'=>'25.?years|twentyfive|lord.?retro|time.?travel',
 'Cartography'=>'cartograph', 'Hunting for Tokens'=>'huntingfortokens|hunting.?for.?tokens', 'Tainted Souls'=>'tainted', 'Lightbearer'=>'lightbearer', 'Rise of Devovorga'=>'devovorga', 'Orcsoberfest'=>'orcsoberfest',
 'Winterlight'=>'winterlight|percht', 'Nimmersatt'=>'nimmersatt', 'Piece of Cake'=>'pieceofcake|piece.?of.?cake', 'Colours of Magic'=>'colours.?of.?magic|coloursofmagic', 'Demons Lullaby'=>'lullaby', 'Last Creep'=>'last.?creep|shapeshifter',
 'Bewitched'=>'bewitched', 'Spring into Life'=>'spring.?into|springintolife', 'Pirates Death'=>'piratesdeath|pirate.?s.?death', 'Autumn Vintage'=>'vintage', 'Anniversary'=>'anniversary',
 'Thornfire'=>'thornfire', 'Overhunting'=>'overhunt', 'Swamp Fever'=>'swamp.?fever|swampfever', 'Twisted Waters'=>'twisted.?waters|twistedwaters|shimmer', 'Insectoid Invasion'=>'insectoid', 'Steamship'=>'steamship', 'Awash'=>'awash',
 'Mummys Curse'=>'mummy.?s.?curse|mummyscurse|horestis', 'Mages Tower'=>'mages.?tower|magestower|raging.?mage', 'Demon Wars'=>'demon.?wars|demonwars', 'Hive Born'=>'hiveborn|hive.?born', 'Fire-Feathered'=>'feathered',
 'Bank Robbery'=>'bank.?robbery|bankrobbery', 'Bored'=>'boredmini|torn.?teddy', 'Chakoya Iceberg'=>'chakoya.?iceberg|chakoyaiceberg', 'Chyllfroest'=>'chyllfroest', 'Devovorgas Essence'=>'essence', 'Down the Drain'=>'down.?the.?drain|downthedrain',
 'Jungle Camp'=>'jungle.?camp|junglecamp', 'Kingsday'=>'kingsday', 'Lumberjack'=>'lumberjack', 'Noodles'=>'noodles', 'Oriental Trader'=>'oriental.?trader|orientaltrader', 'Poacher Caves'=>'poacher', 'River Runs Deep'=>'river.?runs|riverrunsdeep',
 'Spirit Grounds'=>'spirit.?grounds|spiritgrounds', 'Stampede'=>'stampede', 'Thawing'=>'thawing', 'Fire from the Earth'=>'fire.?from.?the.?earth|firefromtheearth', 'Spider Nest'=>'spider.?nest|spidernest|mamma.?longlegs', 'Warpath'=>'warpath|bibby',
 'Fury Gates'=>'fury.?gate|furygate', 'Grimvale Mini'=>'grimvale', 'Hive Outpost'=>'hive.?outpost|hiveoutpost', 'Nightmare Isles'=>'nightmare.?isle', 'Horse Station'=>'horse.?station|horsestation',
 'Afflicted'=>'afflicted', 'Cave Explorer'=>'cave.?explorer|caveexplorer', 'Crystal Warlord'=>'crystal.?warlord|crystalwarlord', 'Soil Guardian'=>'soil.?guardian|soilguardian', 'Demon Outfits'=>'demon.?outfit|demonoutfit', 'Dream Warden'=>'dream.?warden|dreamwarden',
 'Dream Warrior'=>'dream.?warrior|dreamwarrior', 'Elementalist'=>'elementalist', 'Falconer'=>'falconer', 'Fire-Fighter'=>'fire.?fighter|firefighter', 'Formal Dress'=>'formal.?dress', 'Glooth Engineer'=>'glooth.?engineer|gloothengineer', 'Golden Outfit'=>'golden.?outfit|goldenoutfit',
 'Insectoid Outfit'=>'insectoid.?outfit|insectoidoutfit', 'Makeshift Warrior'=>'makeshift', 'Norseman'=>'norseman', 'Rift Warrior'=>'rift.?warrior|riftwarrior', 'Royal Costume'=>'royal.?costume|royalcostume', 'Revenant'=>'revenant',
 'Decaying Defender'=>'decaying.?defender', 'Poltergeist'=>'poltergeist', 'Fiend Slayer'=>'fiend.?slayer', 'Rascoohan'=>'rascoohan', 'Citizen of Issavi'=>'issavi.?outfit|citizenofissavi|citizen.?of.?issavi', 'Rootwalker'=>'rootwalker', 'Illuminator'=>'illuminator',
 'Draccoon'=>'draccoon', 'Dragon Slayer'=>'dragon.?slayer', 'Warmaster'=>'warmaster', 'Wayfarer'=>'wayfarer', 'Yalaharian Outfit'=>'yalahari.?outfit|yalaharian', 'Battle Mage'=>'battle.?mage|battlemage', 'Festive'=>'festive', 'Hand of the Inquisition'=>'hand.?of.?the.?inquisition|handoftheinquisition',
 'Ancient Aucar'=>'aucar', 'Royal Bounacean'=>'bounacean', 'Discoverer'=>'discoverer', 'Gravedigger'=>'gravedigger', 'Krailos'=>'krailos', 'Rathleton Quest'=>'rathleton', 'Lion Sanctum'=>'lion.?sanctum',
 'Blessed Stake'=>'blessed.?stake|blessedstake', 'Sweaty Cyclops'=>'sweaty', 'Exchange'=>'exchange', 'Tutorial'=>'tutorial', 'Sanctuary Lizard'=>'lizardgod|lizard.?god',
 'Medusa'=>'medusa', 'Serpentine'=>'serpentine', 'Shards of ancient winters'=>'shardsofancientwinters', 'Emperors Cookies'=>'emperorscookies|emperor.?s.?cookies', 'Berserker treasure'=>'berserkertreasure',
];
$files = [];
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($root, FilesystemIterator::SKIP_DOTS));
foreach ($it as $f) {
  if (!$f->isFile()) continue;
  $ext = strtolower($f->getExtension());
  if (!in_array($ext, ['lua','xml','json'])) continue;
  if (filesize($f->getPathname()) > 3000000) continue;
  $files[str_replace('\\','/',substr($f->getPathname(), strlen($root)+1))] = strtolower(file_get_contents($f->getPathname()));
}
$res = [];
foreach ($kws as $name=>$re) {
  $hits = [];
  foreach ($files as $p=>$t) if (preg_match('/'.$re.'/i', $t)) $hits[] = $p;
  $res[$name] = $hits;
  $short = array_slice($hits, 0, 6);
  printf("%-26s %3d  %s\n", $name, count($hits), implode(' | ', $short));
}
file_put_contents(__DIR__.'/kwscan.json', json_encode($res, JSON_PRETTY_PRINT));
