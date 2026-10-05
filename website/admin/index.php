<?php

// few things we'll need
use MyAAC\Plugins;

require '../common.php';

const ADMIN_PANEL = true;
const MYAAC_ADMIN = true;

if(file_exists(BASE . 'install') && (!isset($config['installed']) || !$config['installed']))
{
	header('Location: ' . BASE_URL . 'install/');
	throw new RuntimeException('Setup detected that <b>install/</b> directory exists. Please visit <a href="' . BASE_URL . 'install">this</a> url to start MyAAC Installation.<br/>Delete <b>install/</b> directory if you already installed MyAAC.<br/>Remember to REFRESH this page when you\'re done!');
}

$content = '';

// validate page
$page = $_GET['p'] ?? '';
if(empty($page) || preg_match("/[^a-zA-Z0-9_\-\/.]/", $page))
	$page = 'dashboard';

$page = strtolower($page);
define('PAGE', $page);

require SYSTEM . 'functions.php';
require SYSTEM . 'init.php';

require __DIR__ . '/includes/debugbar.php';
require SYSTEM . 'status.php';
require SYSTEM . 'login.php';
require __DIR__ . '/includes/functions.php';

$twig->addGlobal('config', $config);
$twig->addGlobal('status', $status);

// TibiaOT (website chat 2, Part 9; Phase 5 chat 1 finding (3)): a plain link (GET ?action=logout) logged an admin out, so
// any other site could do it with a hidden picture. Only a POST with the page's own token logs out; the links are forms.
if (ACTION == 'logout' && isRequestMethod('post') && isValidToken()) {
	require SYSTEM . 'logout.php';
}

// if we're not logged in - show login box
if(!$logged || !admin()) {
	$page = 'login';
}

// TibiaOT (Astra review 03, A-03; owner, 2026-10-05): plain Admin (a GM, for the daily jobs in deploy/GM-HANDBOOK.md)
// opens only these pages; every other page (accounts, players, payments, settings, plugins, logs, mass actions ...)
// needs Super Admin. Before, plain Admin could change any password, make itself Super Admin and read the server's files.
// The side menu (template/template.php) and the admin tools follow the same list.
const TIBIAOT_STAFF_ADMIN_PAGES = ['antibot', 'economy', 'halloffame'];
$tibiaotOwnerOnly = false;
if ($page !== 'login' && !superAdmin() && !in_array($page, TIBIAOT_STAFF_ADMIN_PAGES, true)) {
	$tibiaotOwnerOnly = $page !== 'dashboard'; // the start page simply opens Anti-Bot
	$page = TIBIAOT_STAFF_ADMIN_PAGES[0];
}

$pluginsAdminPages = Plugins::getAdminPages();
if(isset($pluginsAdminPages[$page]) && file_exists(BASE . $pluginsAdminPages[$page])) {
	$file = BASE . $pluginsAdminPages[$page];
}
else {
	// include our page
	$file = __DIR__ . '/pages/' . $page . '.php';
	if(!@file_exists($file)) {
		if (str_contains($page, 'plugins/') && preg_match('/^[A-z0-9.\/\-]+$/', $page) && !str_contains($page, '..') && is_sub_dir(BASE . $page, BASE . 'plugins/')) {
			$file = BASE . $page;
		}
		else {
			$page = '404';
			$file = SYSTEM . 'pages/404.php';
		}
	}
}

ob_start();
if ($tibiaotOwnerOnly) {
	echo '<div class="alert alert-info">That page is for the owner (Super Admin) only. Your pages: Anti-Bot, Economy and Hall of Fame.</div>';
}
if($hooks->trigger(HOOK_ADMIN_BEFORE_PAGE)) {
	require $file;
}

$content .= ob_get_contents();
ob_end_clean();

// template
$title_full =  (isset($title) ? $title . ' - ' : '') . $config['lua']['serverName'];
$template_path = 'template/';
require __DIR__ . '/' . $template_path . 'template.php';
