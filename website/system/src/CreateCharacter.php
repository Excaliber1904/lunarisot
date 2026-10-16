<?php

namespace MyAAC;

use MyAAC\Models\Player;

/**
 * CreateCharacter
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */

class CreateCharacter
{
	/**
	 * @param $name
	 * @param $errors
	 * @return bool
	 */
	public function checkName($name, &$errors)
	{
		if (!\Validator::characterName($name)) {
			$errors['name'] = \Validator::getLastError();
			return false;
		}

		if(!admin() && !\Validator::newCharacterName($name)) {
			$errors['name'] = \Validator::getLastError();
			return false;
		}

		if(Player::where('name', '=', $name)->exists()) {
			// TibiaOT (owner, 2026-10-04: tell players clearly when a name is taken)
			$errors['name'] = 'A character with this name already exists. Please pick another one.';
			return false;
		}

		return empty($errors);
	}

	/**
	 * @param string $name
	 * @param int $sex
	 * @param int $vocation
	 * @param int $town
	 * @param array $errors
	 * @return bool
	 */
	public function check($name, $sex, ?int &$vocation, ?int &$town, &$errors)
	{
		$this->checkName($name, $errors);

		// TibiaOT (owner, 2026-10-04: the lines found in the wording review fixed): plain words that say what to do
		if(empty($sex) && $sex != "0") {
			$errors['sex'] = "Please pick your character's sex.";
		}

		if(count(config('character_samples')) > 1)
		{
			if(!isset($vocation))
				$errors['vocation'] = "Please pick your character's vocation.";
		}
		else {
			$vocation = config('character_samples')[0];
		}

		if(count(config('character_towns')) > 1) {
			if(!isset($town)) {
				$errors['town'] = "Please pick your character's town.";
			}
		}
		else {
			$town = config('character_towns')[0];
		}

		if(empty($errors)) {
			if(!isset(config('genders')[$sex]))
				$errors['sex'] = "Please pick your character's sex.";
			if(!in_array($town, config('character_towns'), false))
				$errors['town'] = 'Please pick one of the towns.';
			if(count(config('character_samples')) > 1)
			{
				$newchar_vocation_check = false;
				foreach((array)config('character_samples') as $char_vocation_key => $sample_char)
					if($vocation === $char_vocation_key)
						$newchar_vocation_check = true;
				if(!$newchar_vocation_check)
					$errors['vocation'] = 'Please pick one of the vocations.';
			}
			else
				$vocation = 0;
		}

		return empty($errors);
	}

	/**
	 * @param string $name
	 * @param int $sex
	 * @param int $vocation
	 * @param int $town
	 * @param \OTS_Account $account
	 * @param array $errors
	 * @return bool
	 * @throws \E_OTS_NotLoaded
	 */
	public function doCreate($name, $sex, $vocation, $town, $account, &$errors)
	{
		if(!$this->check($name, $sex, $vocation, $town, $errors)) {
			return false;
		}

		global $db;
		if(empty($errors))
		{
			// TibiaOT (Astra review 03, round 3, A-12): one creation at a time per account, from the count until the row
			// exists. Counted and inserted in separate steps, creations sent at once all counted the same number and the
			// account passed its limit. (The connection's end releases it too, e.g. after an error.)
			$createLock = $db->quote('tibiaot_create_character_' . (int)$account->getId());
			$db->query("SELECT GET_LOCK($createLock, 10)");
			$number_of_players_on_account = $account->getPlayersList(true)->count();
			// TibiaOT (Astra review 03, A-06): a deleted character counts until the game removes it at its next start, after
			// the daily server save (server_initialization.lua), so the text says when its place is free
			if($number_of_players_on_account >= setting('core.characters_per_account'))
				$errors[] = 'Your account has as many characters as it can have (<b>' . $number_of_players_on_account . ' of ' . setting('core.characters_per_account') . '</b>). A deleted character keeps its place until the next server save (' . substr((string)(configLua('globalServerSaveTime') ?? '06:00'), 0, 5) . ' US Eastern): delete one, then make the new one after the save.';
		}

		if(empty($errors))
		{
			$char_to_copy_name = config('character_samples')[$vocation];
			$playerSample = new \OTS_Player();
			$playerSample->find($char_to_copy_name);
			if(!$playerSample->isLoaded()) {
				// TibiaOT: the admin's instructions go to the log, the player gets plain words
				log_append('create-character.log', "The character to copy for vocation $vocation, '$char_to_copy_name', doesn't exist: set it in Admin > Settings > Create Character.");
				$errors[] = tibiaot_try_again_later("New characters can't be made right now.");
			}
		}

		if(!empty($errors)) {
			if (isset($createLock)) {
				$db->query("SELECT RELEASE_LOCK($createLock)");
			}
			return false;
		}

		if($sex == "0")
			$playerSample->setLookType(136);

		$player = new \OTS_Player();
		$player->setName($name);
		$player->setAccount($account);
		$player->setGroupId(1);
		$player->setSex($sex);
		$player->setVocation($playerSample->getVocation());
		if($db->hasColumn('players', 'promotion'))
			$player->setPromotion($playerSample->getPromotion());

		if($db->hasColumn('players', 'direction'))
			$player->setDirection($playerSample->getDirection());

		if($db->hasColumn('players', 'conditions')) {
			$player->setConditions($playerSample->getConditions());
		}

		$rank = $playerSample->getRank();
		if($rank->isLoaded()) {
			$player->setRank($playerSample->getRank());
		}

		if($db->hasColumn('players', 'lookaddons'))
			$player->setLookAddons($playerSample->getLookAddons());

		$player->setTownId($town);
		$player->setExperience($playerSample->getExperience());
		$player->setLevel($playerSample->getLevel());
		$player->setMagLevel($playerSample->getMagLevel());
		$player->setHealth($playerSample->getHealth());
		$player->setHealthMax($playerSample->getHealthMax());
		$player->setMana($playerSample->getMana());
		$player->setManaMax($playerSample->getManaMax());
		$player->setManaSpent($playerSample->getManaSpent());
		$player->setSoul($playerSample->getSoul());

		for($skill = \POT::SKILL_FIRST; $skill <= \POT::SKILL_LAST; $skill++) {
			$value = 10;
			if (setting('core.use_character_sample_skills')) {
				$value = $playerSample->getSkill($skill);
			}

			$player->setSkill($skill, $value);
		}

		$player->setLookBody($playerSample->getLookBody());
		$player->setLookFeet($playerSample->getLookFeet());
		$player->setLookHead($playerSample->getLookHead());
		$player->setLookLegs($playerSample->getLookLegs());
		$player->setLookType($playerSample->getLookType());

		if($db->hasColumn('players', 'cap')) {
			$player->setCap($playerSample->getCap());
		}

		$player->setBalance(0);
		$player->setPosX(0);
		$player->setPosY(0);
		$player->setPosZ(0);

		if($db->hasColumn('players', 'stamina')) {
			$player->setStamina($playerSample->getStamina());
		}

		if($db->hasColumn('players', 'loss_experience')) {
			$player->setLossExperience($playerSample->getLossExperience());
			$player->setLossMana($playerSample->getLossMana());
			$player->setLossSkills($playerSample->getLossSkills());
		}
		if($db->hasColumn('players', 'loss_items')) {
			$player->setLossItems($playerSample->getLossItems());
			$player->setLossContainers($playerSample->getLossContainers());
		}

		$player->save();
		$player->setCustomField('created', time());
		$db->query("SELECT RELEASE_LOCK($createLock)"); // TibiaOT (A-12): it counts now; the next creation may count

		$player = new \OTS_Player();
		$player->find($name);

		if(!$player->isLoaded()) {
			error(tibiaot_try_again_later('Your character could not be made right now.')); // TibiaOT: plain words
			return false;
		}

		if($db->hasTable('player_skills')) {
			for($skill = \POT::SKILL_FIRST; $skill <= \POT::SKILL_LAST; $skill++) {
				$value = 10;
				if (setting('core.use_character_sample_skills')) {
					$value = $playerSample->getSkill($skill);
				}
				$skillExists = $db->query('SELECT `skillid` FROM `player_skills` WHERE `player_id` = ' . $player->getId() . ' AND `skillid` = ' . $skill);
				if($skillExists->rowCount() <= 0) {
					$db->query('INSERT INTO `player_skills` (`player_id`, `skillid`, `value`, `count`) VALUES ('.$player->getId().', '.$skill.', ' . $value . ', 0)');
				}
			}
		}

		if ($db->hasTable('player_items') && $db->hasColumn('player_items', 'pid') && $db->hasColumn('player_items', 'sid') && $db->hasColumn('player_items', 'itemtype')) {
			$loaded_items_to_copy = $db->query("SELECT * FROM player_items WHERE player_id = ".$playerSample->getId()."");
			foreach($loaded_items_to_copy as $save_item) {
				$blob = $db->quote($save_item['attributes']);
				$db->query("INSERT INTO `player_items` (`player_id` ,`pid` ,`sid` ,`itemtype`, `count`, `attributes`) VALUES ('".$player->getId()."', '".$save_item['pid']."', '".$save_item['sid']."', '".$save_item['itemtype']."', '".$save_item['count']."', $blob);");
			}
		}

		global $hooks;
		if (!$hooks->trigger(HOOK_ACCOUNT_CREATE_CHARACTER_AFTER,
			[
				'account' => $account,
				'player' => $player,
				'playerSample' => $playerSample,
				'name' => $name,
				'sex' => $sex,
				'vocation' => $vocation,
				'town' => $town,
			]
		)) {
			return false;
		}

		global $twig;
		// TibiaOT (owner, 2026-10-04: plain words): true, the game opens the outfit window at a character's first login
		// (data/scripts/creaturescripts/player/login.lua)
		$twig->display('success.html.twig', array(
			'title' => 'Character Created',
			'description' => '<b>' . escapeHtml((string)$name) . '</b> is ready. At its first login the game opens the outfit window, so you can pick its look.<br/><br/>'
				. '<b>See you in the game!</b>'
		));

		tibiaot_log_action($account, 'Created character <b>' . $name . '</b>.'); // LunarisOT: a failed history line never stops the page (the quality backlog chat, 2026-10-15; Astra review 04, round 3, (3))
		return true;
	}
}
