<?php
/**
 * Project: MyAAC
 *     Automatic Account Creator for Open Tibia Servers
 *
 * This is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * This software is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 59 Temple Place, Suite 330, Boston, MA  02111-1307  USA
 *
 * @package   MyAAC
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2020 MyAAC
 * @link      https://my-aac.org
 */

namespace MyAAC;

use MyAAC\Cache\Cache;
use MyAAC\Models\Town;

class DataLoader
{
	private static $locale;
	private static $startTime;

	/**
	 * Load data from server
	 */
	public static function load()
	{
		self::$startTime = microtime(true);

		if(Items::loadFromXML()) {
			Items::$items = null;
			Items::load();
			success(self::$locale['step_database_loaded_items'] . self::count(count((array)Items::$items)) . self::getLoadedTime());
		}
		else {
			error(Items::getError());
		}

		self::$startTime = microtime(true);

		if(Monsters::loadFromXML()) {
			// TibiaOT: with Canary the list comes from the game server (no monsters.xml, so no OTS_MonstersList)
			success(self::$locale['step_database_loaded_monsters'] . self::count(Models\Monster::count(), 'from the game server') . self::getLoadedTime());

			if(Monsters::getMonstersList() && Monsters::getMonstersList()->hasErrors()) {
				self::$locale['step_database_error_monsters'] = str_replace('$LOG$', 'system/logs/error.log', self::$locale['step_database_error_monsters']);
				warning(self::$locale['step_database_error_monsters']);
			}
		}
		else {
			error(Monsters::getLastError());
		}

		self::$startTime = microtime(true);

		if(NPCs::loadFromXML()) {
			NPCs::$npcs = null;
			NPCs::load();
			success(self::$locale['step_database_loaded_npcs'] . self::count(count((array)NPCs::$npcs)) . self::getLoadedTime());
		}
		else {
			error(self::$locale['step_database_error_npcs']);
		}

		self::$startTime = microtime(true);

		if(Spells::loadFromXML()) {
			success(self::$locale['step_database_loaded_spells'] . self::count(Models\Spell::count()) . self::getLoadedTime());
		}
		else {
			error(Spells::getLastError());
		}

		self::$startTime = microtime(true);

		$cache = Cache::getInstance();
		if ($cache->enabled()) {
			$cache->delete('towns'); // will be reloaded after next page load
		}

		global $db;
		if ($db->hasTable('towns') && Town::count() > 0) {
			success(self::$locale['step_database_loaded_towns'] . self::count(Town::count()) . self::getLoadedTime());
		}
		else {
			warning(self::$locale['step_database_error_towns']);
		}

		self::$startTime = microtime(true);

		if(Weapons::loadFromXML()) {
			success(self::$locale['step_database_loaded_weapons'] . self::count(Models\Weapon::count()) . self::getLoadedTime());
		}
		else {
			error(Weapons::getError());
		}
	}

	public static function setLocale($locale) {
		self::$locale = $locale;
	}

	// TibiaOT: how many records were loaded, e.g. " 1607 (from the game server)"
	private static function count($count, $source = '')
	{
		return ' ' . $count . ($source !== '' ? ' (' . $source . ')' : '');
	}

	private static function getLoadedTime()
	{
		$endTime = round((microtime(true) - self::$startTime) * 1000); // TibiaOT: the label says ms (was seconds)
		return ' (' . str_replace('$TIME$', $endTime, self::$locale['loaded_in_ms']) . ')';
	}
}
