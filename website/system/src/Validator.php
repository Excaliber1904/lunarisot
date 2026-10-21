<?php
/**
 * Validator class
 *
 * @package   MyAAC
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */

namespace MyAAC;

use MyAAC\Models\Monster;
use MyAAC\Models\Spell;

class Validator
{
	private static $lastError = '';
	public static function number($number) {
		if(!preg_match("/^([0-9]+)$/", $number)) {
			self::$lastError = 'Invalid number format.';
			return false;
		}

		return true;
	}

	/**
	 * Validate account id
	 * Id lenght must be 6-10 chars
	 *
	 * @param string $id Account id to check
	 * @return bool Is account name valid?
	 */
	public static function accountId($id)
	{
		if(!isset($id[0]))
		{
			self::$lastError = 'Please enter your account number!';
			return false;
		}

		if(!Validator::number($id)) {
			self::$lastError = 'Invalid account number format. Please use only numbers 0-9.';
			return false;
		}

		$length = strlen($id);
		if($length < 6)
		{
			self::$lastError = 'Account is too short (min. 6 chars).';
			return false;
		}

		if($length > 10)
		{
			self::$lastError = 'Account is too long (max. 10 chars).';
			return false;
		}

		return true;
	}

	/**
	 * Validate account name
	 * Name lenght must be 3-32 chars
	 *
	 * @param string $name Account name to check
	 * @return bool Is account name valid?
	 */
	public static function accountName($name)
	{
		if(!isset($name[0]))
		{
			self::$lastError = 'Please enter your account name!';
			return false;
		}

		$length = strlen($name);
		if($length < 3)
		{
			self::$lastError = 'Account name is too short (min. 3 chars).';
			return false;
		}

		if($length > 32)
		{
			self::$lastError = 'Account name is too long (max. 32 chars).';
			return false;
		}

		if(preg_match('/ {2,}/', $name))
		{
			self::$lastError = 'Invalid account name format. Use only A-Z and numbers 0-9 and no double spaces.';
			return false;
		}

		if(!preg_match("/^[A-Z0-9]+$/i", $name))
		{
			self::$lastError = 'Invalid account name format. Use only A-Z and numbers 0-9.';
			return false;
		}

		return true;
	}

	/**
	 * Advanced mail validator
	 *
	 * @param string $email
	 * @return bool Is email valid?
	 */
	public static function email($email) {
		if(empty($email)) {
			self::$lastError = 'Please enter your e-mail address.';
			return false;
		}

		if(strlen($email) > 255) {
			self::$lastError = 'E-mail is too long (max. 255 chars).';
			return false;
		}

		if(setting('core.account_mail_block_plus_sign')) {
			$explode = explode('@', $email);
			if(isset($explode[0]) && (strpos($explode[0],'+') !== false)) {
				self::$lastError = 'Please use an e-mail address without a plus sign (+).';
				return false;
			}
		}

		if(!preg_match('/^(?:[\w\!\#\$\%\&\'\*\+\-\/\=\?\^\`\{\|\}\~]+\.)*[\w\!\#\$\%\&\'\*\+\-\/\=\?\^\`\{\|\}\~]+@(?:(?:(?:[a-zA-Z0-9_](?:[A-z0-9_\-](?!\.)){0,61}[a-zA-Z0-9_]?\.)+[a-zA-Z0-9_](?:[a-zA-Z0-9_\-](?!$)){0,61}[a-zA-Z0-9_]?)|(?:\[(?:(?:[01]?\d{1,2}|2[0-4]\d|25[0-5])\.){3}(?:[01]?\d{1,2}|2[0-4]\d|25[0-5])\]))$/', $email)) {
			self::$lastError = "This doesn't look like an e-mail address.";
			return false;
		}

		return true;
	}

	/**
	 * Validate account password
	 * Name lenght must be 3-32 chars
	 *
	 * @param string $password Password to check
	 * @return bool Is password valid?
	 */
	public static function password($password)
	{
		if (!isset($password[0])) {
			self::$lastError = 'Please enter the password.';
			return false;
		}

		if (strlen($password) < 8 || strlen($password) > 29) {
			// TibiaOT (wording review W-11): every message below in plain, calm words that say what to do
			self::$lastError = 'Your password needs 8 to 29 characters.';
			return false;
		}

		if(!preg_match('/[a-zA-Z]/', $password)) {
			self::$lastError = 'Your password needs at least one letter (A-Z).';
			return false;
		}

		if(!preg_match('/[0-9]/', $password)) {
			self::$lastError = 'Your password needs at least one number (0-9).';
			return false;
		}

		return true;
	}

	/**
	 * Validate character name.
	 * Name lenght must be 3-25 chars
	 *
	 * @param  string $name Name to check
	 * @return bool Is name valid?
	 */
	public static function characterName($name)
	{
		if(empty($name)) {
			self::$lastError = 'Please enter a name for your character.';
			return false;
		}

		// installer doesn't know settings yet
		// that's why we need to ignore the nulls
		if(defined('MYAAC_INSTALL')) {
			$minLength = 4;
			$maxLength = 21;
		}
		else {
			$minLength = setting('core.create_character_name_min_length');
			$maxLength = setting('core.create_character_name_max_length');
		}

		// TibiaOT (owner, 2026-10-04: the old lines found in the wording review fixed): one plain line for both, like
		// the password's ("Your password needs 8 to 29 characters.") and the sign-up's help line
		$length = strlen($name);
		if($length < $minLength)
		{
			self::$lastError = "The name needs <b>$minLength</b> to <b>$maxLength</b> characters.";
			return false;
		}

		if($length > $maxLength)
		{
			self::$lastError = "The name needs <b>$minLength</b> to <b>$maxLength</b> characters.";
			return false;
		}

		if(strspn($name, "qwertyuiopasdfghjklzxcvbnmQWERTYUIOPASDFGHJKLZXCVBNM ") != $length)
		{
			self::$lastError = 'Use only the letters A-Z and spaces.';
			return false;
		}

		if(preg_match('/ {2,}/', $name))
		{
			self::$lastError = 'Use only letters and single spaces.';
			return false;
		}

		return true;
	}

	/**
	 * Validate new character name.
	 * Name length must be 3-25 chars
	 *
	 * @param  string $name Name to check
	 * @return bool Is name valid?
	 */
	public static function newCharacterName($name)
	{
		global $db;

		$name = trim($name);
		$name_lower = strtolower($name);

		if(strlen($name) < 1) {
			self::$lastError = 'Please enter a name.';
			return false;
		}

		// TibiaOT (owner, 2026-10-04): staff-like and vulgar names are refused first, with their own message
		// (plugins/lunaris-site/lib/NameFilter.php). Admins never get here: MyAAC skips this check for them.
		if(function_exists('tibiaot_name_filter') && ($tibiaotRefused = tibiaot_name_filter($name)) !== null) {
			self::$lastError = $tibiaotRefused;
			return false;
		}

		$first_words_blocked = array_merge(["'", '-'], setting('core.create_character_name_blocked_prefix'));
		foreach($first_words_blocked as $word) {
			if($word == substr($name_lower, 0, strlen($word))) {
				self::$lastError = "This name isn't allowed. Please pick another one.";
				return false;
			}
		}

		// TibiaOT (wording review W-11): a space as the second or the next-to-last letter = a one-letter word
		if(substr($name_lower, 1, 1) == ' ') {
			self::$lastError = 'Each word of the name needs at least two letters.';
			return false;
		}

		if(substr($name_lower, -2, 1) == " ") {
			self::$lastError = 'Each word of the name needs at least two letters.';
			return false;
		}

		if(preg_match('/ {2,}/', $name)) {
			self::$lastError = 'Use only letters and single spaces.';
			return false;
		}

		// TibiaOT (owner, 2026-10-04: "true to tibia"): at most 3 words, as in Tibia (tibia.com news 716) and the game's
		// own Name Change (data/libs/gamestore/store.lua)
		if(substr_count($name, ' ') > 2) {
			self::$lastError = 'A name can have at most 3 words.';
			return false;
		}

		if (substr($name[0], 0, 1) !== strtoupper(substr($name[0], 0, 1))) {
			self::$lastError = 'The first letter of a name has to be a capital letter.';
			return false;
		}

		$settingNameRequireVowels = setting('core.create_character_name_require_vowels');

		foreach (explode(' ', $name) as $word) {
			$wordCut = substr($word, 1, strlen($word));
			$hasUpperCase = preg_match('/[A-Z]/', $wordCut);
			if ($hasUpperCase) {
				self::$lastError = 'In names capital letters are only allowed at the beginning of a word.';
				return false;
			}

			if (strlen($word) == 1) {
				self::$lastError = 'Each word of the name needs at least two letters.';
				return false;
			}

			if ($settingNameRequireVowels) {
				$hasVowel = preg_match('/[aeiouAEIOU]/', $word);
				if (!$hasVowel) {
					self::$lastError = 'Each word of the name needs a vowel (a, e, i, o or u).';
					return false;
				}
			}
		}

		if(strtolower(configLua('serverName')) == $name_lower) {
			self::$lastError = "The name can't be the server's name.";
			return false;
		}

		$names_blocked = setting('core.create_character_name_blocked_names');
		foreach($names_blocked as $word) {
			if($word == $name_lower) {
				self::$lastError = "This name isn't allowed. Please pick another one.";
				return false;
			}
		}

		$words_blocked = array_merge(['--', "''","' ", " '", '- ', ' -', "-'", "'-"], setting('core.create_character_name_blocked_words'));
		foreach($words_blocked as $word) {
			if(str_contains($name_lower, $word)) {
				self::$lastError = "This name isn't allowed. Please pick another one.";
				return false;
			}
		}

		// TibiaOT (owner, 2026-10-04: "true to tibia"): no limit on a letter repeated in a row, as in Tibia (2026 names like
		// "Guiii Tanker"). MyAAC refused three in a row; the name rules (NameFilter.php) count a doubled letter once, so
		// "Fuuuck" or "Staaaff" are still refused.

		// check if was namelocked previously
		if($db->hasTable('player_namelocks') && $db->hasColumn('player_namelocks', 'name')) {
			$namelock = $db->query('SELECT `player_id` FROM `player_namelocks` WHERE `name` = ' . $db->quote($name));
			if($namelock->rowCount() > 0) {
				self::$lastError = 'This name is locked. Please pick another one.';
				return false;
			}
		}

		// TibiaOT (owner, 2026-10-04, D77): a name a character left through the game's Name Change stays reserved, 90 days,
		// for good when staff had locked it (server data/libs/gamestore/name_check.lua writes lunaris_old_names; the game's
		// Store checks the same rows). Asked directly, not through $db->hasTable(): MyAAC keeps that answer for good, and
		// the game makes the table at its first start, maybe after the site first asked.
		try {
			$query = $db->query('SELECT `reason` FROM `lunaris_old_names` WHERE `name` = ' . $db->quote($name)
				. " AND (`reason` = 'namelock' OR `changed_at` > " . (time() - 90 * 24 * 60 * 60) . ") ORDER BY `reason` = 'namelock' DESC LIMIT 1");
			$reserved = $query ? $query->fetchColumn() : false;
		} catch (\Throwable $e) {
			$reserved = false; // no table yet: nothing reserved
		}
		if($reserved === 'namelock') {
			self::$lastError = "This name isn't allowed. Please pick another one.";
			return false;
		}
		if($reserved !== false) {
			self::$lastError = 'Another character used this name until recently. Please pick another one.';
			return false;
		}

		$monstersCheck = setting('core.create_character_name_monsters_check');
		if ($monstersCheck) {
			if (Monster::where('name', 'like', $name_lower)->exists()) {
				self::$lastError = "This is a monster's name. Please pick another one.";
				return false;
			}
		}

		$spellsCheck = setting('core.create_character_name_spells_check');
		if ($spellsCheck) {
			if (Spell::where('name', 'like', $name_lower)->exists()) {
				self::$lastError = "This is a spell's name. Please pick another one.";
				return false;
			}

			if (Spell::where('words', $name_lower)->exists()) {
				self::$lastError = "This is a spell's name. Please pick another one.";
				return false;
			}
		}

		$npcCheck = setting('core.create_character_name_npc_check');
		if ($npcCheck) {
			NPCs::load();
			if(NPCs::$npcs) {
				foreach (NPCs::$npcs as $npc) {
					// TibiaOT patch: whole words only. With Canary's 1000+ NPCs a plain "contains" check
					// blocked names like "Samuel" (Sam) or "Tomas" (Tom).
					if(preg_match('/(?<![a-z])' . preg_quote($npc, '/') . '(?![a-z])/', $name_lower)) {
						self::$lastError = "This name contains an NPC's name. Please pick another one.";
						return false;
					}
				}
			}
		}

		global $hooks;

		$params = ['name' => $name, 'error' => ''];
		$hooks->triggerFilter(HOOK_FILTER_VALIDATE_CHARACTER_NEW_NAME, $params);

		if (!empty($params['error'])) {
			self::$lastError = $params['error'];
			return false;
		}

		return true;
	}

	/**
	 * Validate guild name
	 * Name lenght must be 3-32 chars
	 *
	 * @param  string $name Name to check
	 * @return bool Is name valid?
	 */
	public static function guildName($name)
	{
		if(empty($name)) {
			self::$lastError = 'Please enter guild name.';
			return false;
		}

		if(strspn($name, "qwertyuiopasdfghjklzxcvbnmQWERTYUIOPASDFGHJKLZXCVBNM0123456789- ") != strlen($name)) {
			self::$lastError = 'Invalid guild name format.';
			return false;
		}

		if(!preg_match("/[A-z ]{3,32}/", $name)) {
			self::$lastError = 'Invalid guild name format.';
			return false;
		}

		return true;
	}

	/**
	 * Validate guild nick
	 * Nick lenght must be 3-40 chars
	 *
	 * @param  string $name Name to check
	 * @return bool Is name valid?
	 */
	public static function guildNick($name)
	{
		if(empty($name)) {
			self::$lastError = 'Please enter guild nick.';
			return false;
		}

		if(strspn($name, "qwertyuiopasdfghjklzxcvbnmQWERTYUIOPASDFGHJKLZXCVBNM0123456789- ") != strlen($name)) {
			self::$lastError = 'Invalid guild nick format.';
			return false;
		}

		if(!preg_match("/[A-z ]{3,40}/", $name)) {
			self::$lastError = 'Invalid guild nick format.';
			return false;
		}

		// LunarisOT (the website stability 2 chat, 2026-10-21; cloud T4's question 5): no longer than Canary's column
		// (guild_membership.nick varchar(15)); the pattern above has no end, and MariaDB's strict mode refused a longer
		// nick with an error, a blank page on Change Nick
		if(strlen($name) > 15) {
			self::$lastError = 'Invalid guild nick format.';
			return false;
		}

		// TibiaOT: no staff-like or vulgar nicknames (only checked when a nickname is set; admins may)
		if(!admin() && function_exists('tibiaot_name_filter') && ($tibiaotRefused = tibiaot_name_filter($name)) !== null) {
			self::$lastError = $tibiaotRefused;
			return false;
		}

		return true;
	}

	/**
	 * Validate rank name
	 * Rank lenght must be 1-32 chars
	 *
	 * @param  string $name Name to check
	 * @return bool Is name valid?
	 */
	public static function rankName($name)
	{
		if(empty($name)) {
			self::$lastError = 'Please enter rank name.';
			return false;
		}

		if(strspn($name, "qwertyuiopasdfghjklzxcvbnmQWERTYUIOPASDFGHJKLZXCVBNM0123456789-[ ] ") != strlen($name)) {
			self::$lastError = 'Invalid rank name. Please use only a-Z, 0-9 and spaces.';
			return false;
		}

		if(!preg_match("/[A-z ]{1,32}/", $name)) {
			self::$lastError = 'Invalid rank name. Please use only a-Z, 0-9 and spaces.';
			return false;
		}

		// TibiaOT: no staff-like or vulgar rank names (only checked when ranks are named; admins may)
		if(!admin() && function_exists('tibiaot_name_filter') && ($tibiaotRefused = tibiaot_name_filter($name)) !== null) {
			self::$lastError = $tibiaotRefused;
			return false;
		}

		return true;
	}
	/**
	 * Simple string validator, checks if string contains valid characters
	 *
	 * @param string $str String to validate
	 * @param boolean $numbers Numbers should be allowed?
	 */
	public static function str($str, $numbers = false) {
		return preg_match('/^[a-z0-9\ ]*$/i', $str);
	}

	public static function getLastError() {
		return self::$lastError;
	}
}
