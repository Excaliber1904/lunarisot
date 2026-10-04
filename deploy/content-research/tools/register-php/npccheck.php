<?php
$names = ['The Draccoon','Cheaty','Secretive Rascoohan','Sigurd','Bozo','Appaloosa','Innkeeper Alphonse','Bounac Guard','Dal the Huntress','Evrard the Miller','Evrard','Fitzmaurice','Fral the Butcher','Jehan the Baker','Kesar the Younger',"Kesar's Valet",'Onfroi','Wes the Blacksmith','John the Carpenter','Lesh the Seer','Yselda','Ahau\'s Dead Chamberlain','a Captive Forest Fury','Candra','Nihaka','Tarisu','Vrisaki','Saraki','Nilavarna','Udu','Dhira','Nagging Naga','Kaumudi','Jata','Captain Coohan',"Om'Wake Naha","Tik'hi Tak'he","Eustacio's Spy Rat",'Taya','Rascalio','Jelly','Sugar Plum Fairy','Coco','Toffee','Dulcineo','Candis','Absaan','Barzak','Blubster','Boasty Twoeyes','Bulltus','Cheesy the Chosen','The Dentist','Gnomenace','Izzkl','Kalissa','Mandly','Olhan','Yrlin','Atui','Two Lips','Petaloid','Sprout Sentinel','Quill','Death','Skullfrost','Thundergiant','Grovebeast','Omniphant','Ortelio','The Forgemaster','A vision of the past','Lai','Kito','Makao','Namasa','Tatak','an orchish ancestor spirit','Anaztassja Moroia','Garzon','A Wandering Soul','A Fading Memory','Gnomevisor','Gnomoney','Gnomonster','Gnomnerdia','GNOPS Member','Gnominer','Gnomish Operative','Avan','Mutated Assistant','Aletta','Ivora','Geoffray','Escaped Rascoohan','Absentminded Assistant','Planestrider','A Frog','Grodrik','Jimmy','The Destiny Seer','Salbra','Willow','Lucius','Menesto','Gerib','Yerga','Kiru','Tamru','Niral','Junkar','Ghost Captain','Lorenzo','Eclesius','Alberto','Emilio','Fabiana','Agostina','MUD','Frodo','Tarak','Golem Servant','Para Norbert','Spirit Speaker','Corym Worker','A Dead Bureaucrat','Inquisition Guardsman','A Bloodshade','Wyrdin\'s Apprentice','Gnomcruiter','Gunther','Fernlor','Ysbasra','Ghostly Wolf','Talila','Valindara','Awareness Of The Emperor','Demonic Messenger','Dread Guardian','Xaver','Yeo','Georgia Rainbird','A Runaway Goblin','Gruffy','Ben','The Thaian','an ominous bat','Malech','Brodraem Orcbeard','Gnomystery','Dwarven Guard','Opticorder Forge','Ghouliver','wounded Atui','Airclairebear','Theodora','Lost Traveler','Rapanaio','Mr Brandon','Elbert','Dr Merlay','Ashari','Milos','Boveas','Dreadeye','Scutty','Rafzan','Norman the Foreman','Hector the Mentor','Ambassador Manop','Lord Retro'];
$dirs = [
  'ours' => 'C:/Users/svega/TibiaOT/server/data-otservbr-global/npc',
  'c417' => 'C:/Users/svega/TibiaOT/reference/crystalserver/crystalserver-4.1.7/crystalserver-4.1.7/data-global/npc',
  'cmain' => 'C:/Users/svega/TibiaOT/reference/crystalserver/crystalserver-main/crystalserver-main/data-global/npc',
];
$idx = [];
foreach ($dirs as $k=>$d) {
  $it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($d, FilesystemIterator::SKIP_DOTS));
  foreach ($it as $f) if ($f->isFile() && str_ends_with($f->getFilename(), '.lua')) {
    $idx[$k][strtolower(basename($f->getFilename(), '.lua'))] = 1;
    // also internal name
    $t = file_get_contents($f->getPathname(), false, null, 0, 600);
    if (preg_match('/local internalNpcName\s*=\s*"([^"]+)"/', $t, $m)) $idx[$k][strtolower($m[1])] = 1;
  }
}
$res = [];
foreach ($names as $n) {
  $key = strtolower($n); $file = strtolower(str_replace([' ', "'"], ['_', ''], $n));
  $row = [];
  foreach ($dirs as $k=>$d) $row[$k] = (isset($idx[$k][$key]) || isset($idx[$k][$file])) ? 'Y' : '-';
  $res[$n] = $row;
  printf("%-30s ours=%s c417=%s cmain=%s\n", $n, $row['ours'], $row['c417'], $row['cmain']);
}
file_put_contents(__DIR__.'/npccheck.json', json_encode($res, JSON_PRETTY_PRINT));
