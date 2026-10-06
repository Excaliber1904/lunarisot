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

use MyAAC\DataLoader;

const MYAAC_ADMIN = true;
const IGNORE_SET_LAST_VISIT = true;

require '../../common.php';
require SYSTEM . 'functions.php';
require SYSTEM . 'init.php';
require SYSTEM . 'login.php';

if (!superAdmin()) // TibiaOT (Astra review 03, A-03): Super Admin only, like Admin > Server Data
	die('Access denied.');

// TibiaOT (Astra review 03, round 2, A-09): only the Server Data page's button, a POST with the page's token. A link
// opened on another site (a GET, which the session cookie goes along with) reloaded it too.
if (!isRequestMethod('post')) {
	http_response_code(405);
	die('Use the Reload button in Admin > Server Data.');
}
csrfProtect();

ini_set('max_execution_time', 300);
ob_implicit_flush();
@ob_end_flush();
header('X-Accel-Buffering: no');

require LOCALE . 'en/main.php';
require LOCALE . 'en/install.php';

DataLoader::setLocale($locale);
DataLoader::load();
