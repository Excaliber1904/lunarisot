<?php
/**
 * Changelog
 *
 * @package   MyAAC
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');
$title = 'Changelog';

use MyAAC\Models\Changelog;

$_page = isset($_GET['page']) ? (int)$_GET['page'] : 0;
$limit = 30;
$offset = $_page * $limit;
$next_page = false;

$canEdit = hasFlag(FLAG_CONTENT_NEWS) || superAdmin();

// TibiaOT (website chat 2, Part 3): each row is filed under an area by its "[Area]" tag (plugins/lunaris-site/lib/
// Changelog.php): chips with each area's count filter the list (?area=quests), the tag is left out of the text.
require_once PLUGINS . 'lunaris-site/lib/bootstrap.php';
$tibiaotArea = \LunarisSite\Changelog::area(isset($_GET['area']) && is_string($_GET['area']) ? $_GET['area'] : null);
$tibiaotCounts = [];
foreach (Changelog::isPublic()->pluck('body') as $tibiaotBody) {
	[$tibiaotTag] = \LunarisSite\Changelog::split((string)$tibiaotBody);
	if ($tibiaotTag !== null) {
		$tibiaotCounts[$tibiaotTag] = ($tibiaotCounts[$tibiaotTag] ?? 0) + 1;
	}
}
$tibiaotAreas = [];
foreach (\LunarisSite\Changelog::AREAS as $tibiaotName => $tibiaotIcon) {
	if (isset($tibiaotCounts[$tibiaotName])) {
		$tibiaotAreas[] = ['name' => $tibiaotName, 'icon' => $tibiaotIcon, 'key' => \LunarisSite\Changelog::key($tibiaotName), 'count' => $tibiaotCounts[$tibiaotName], 'on' => $tibiaotName === $tibiaotArea];
	}
}

$changelogs = Changelog::isPublic()->when($tibiaotArea !== null, function ($query) use ($tibiaotArea) {
	$query->where('body', 'LIKE', '[' . $tibiaotArea . ']%');
})->orderByDesc('date')->orderByDesc('id')->limit($limit + 1)->offset($offset)->get()->toArray();

$i = 0;
foreach($changelogs as $key => &$log)
{
	if($i < $limit) {
		$log['type'] = getChangelogType($log['type']);
		$log['where'] = getChangelogWhere($log['where']);
		[$log['area'], $log['body']] = \LunarisSite\Changelog::split((string)$log['body']); // TibiaOT
		$log['area_icon'] = $log['area'] !== null ? \LunarisSite\Changelog::AREAS[$log['area']] : null;
	}
	else {
		unset($changelogs[$key]);
	}

	if ($i >= $limit)
		$next_page = true;

	$i++;
}

$twig->display('changelog.html.twig', array(
	'changelogs' => $changelogs,
	'page' => $_page,
	'next_page' => $next_page,
	'canEdit' => $canEdit,
	'lx_areas' => $tibiaotAreas, // TibiaOT: the chips (named apart from MyAAC's own variables)
	'lx_area' => $tibiaotArea !== null ? \LunarisSite\Changelog::key($tibiaotArea) : '',
	'lx_total' => (int)Changelog::isPublic()->count(),
));
