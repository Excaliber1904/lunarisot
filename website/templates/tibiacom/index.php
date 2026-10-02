<?php
defined('MYAAC') or die('Direct access not allowed!');

/*
 * LunarisOT theme A "Moonlit Parchment" (deploy/WEBSITE-PLAN.md D-W1, D-W2, D-W10, D-W12) on MyAAC's tibiacom
 * template: the three columns stay, the frame is our own HTML and CSS (lunaris.css), no CipSoft art or text.
 * Phones (lunaris.css, up to 800 px): one column, a sticky top bar with the logo and a Menu button (the menu and the
 * login open as a list under it), the content first and the boxes below.
 */

if(isset($config['boxes']))
	$config['boxes'] = explode(",", $config['boxes']);

$lxE = static fn($text): string => htmlspecialchars((string)$text, ENT_QUOTES, 'UTF-8');
$lxImages = $template_path . '/images/lunaris';
$lxName = (string)($config['lua']['serverName'] ?? 'LunarisOT');

// the menu item of this page (marked in the menu, its category opened)
if(PAGE !== 'news') {
	$lxActive = str_replace('/', '_', isset($_REQUEST['subtopic']) && is_string($_REQUEST['subtopic']) ? $_REQUEST['subtopic'] : PAGE);
	$lxPath = explode('/', PAGE);
	if(PAGE !== 'account/create' && PAGE !== 'account/lost' && isset($lxPath[1])) {
		if ($lxPath[0] === 'account' && $lxPath[1] === 'lost') {
			$lxActive = 'account_lost';
		} elseif ($lxPath[0] === 'account') {
			$lxActive = 'account_manage';
		} elseif ($lxPath[0] === 'news' && $lxPath[1] === 'archive') {
			$lxActive = 'news_archive';
		} elseif (in_array($lxPath[0], ['characters', 'highscores', 'guilds', 'forum', 'coins'], true)) {
			$lxActive = $lxPath[0];
		}
	}
	// old addresses of pages that are in the menu under another name
	$lxActive = ['creatures' => 'monsters', 'changelog' => 'change-log'][$lxActive] ?? $lxActive;
}
else {
	$lxActive = 'news';
}

// menu categories that are shown, each with an item sprite (website/images/items) instead of tibia.com's icon images
$lxMenus = get_template_menus();
$lxIcons = ['news' => 2820, 'account' => 2972, 'community' => 4100, 'forum' => 2817, 'library' => 3059, 'shops' => 5674];
$lxCategories = [];
foreach ($config['menu_categories'] as $lxId => $lxCat) {
	if (!isset($lxMenus[$lxId]) || ($lxId == MENU_CATEGORY_SHOP && !setting('core.gifts_system'))) {
		continue;
	}
	$lxItems = [];
	$lxHasActive = false;
	foreach ($lxMenus[$lxId] as $lxMenu) {
		$lxKey = str_replace('/', '_', $lxMenu['link']);
		$lxOn = $lxKey === $lxActive;
		$lxHasActive = $lxHasActive || $lxOn;
		$lxItems[] = ['key' => $lxKey, 'on' => $lxOn] + $lxMenu;
	}
	$lxCategories[] = ['id' => $lxCat['id'], 'name' => $lxCat['name'], 'icon' => $lxIcons[$lxCat['id']] ?? 2820,
		'items' => $lxItems, 'active' => $lxHasActive];
}
$lxMenuDefaults = '';
foreach ($lxCategories as $lxCat) {
	$lxMenuDefaults .= $lxCat['id'] . '=' . ($lxCat['id'] === 'news' ? '1' : '0') . '&';
}

// players online, staff not counted (system/functions_custom.php): the status bar and the right column show this
$lxOnline = function_exists('tibiaot_public_online_ids') ? count(tibiaot_public_online_ids()) : (int)($status['players'] ?? 0);
// the launch (D8: Saturday 12 Dec 2026, 00:00 US Eastern): until then the status bar counts the days, from then on it
// shows the players online. config.ini launch_utc; the same moment as the landing's countdown (plugins/lunaris-site)
// and the end of the Founder pack sales (plugins/lunaris-payments/lib/offers.php)
$lxLaunchAt = (int)strtotime((string)($config['launch_utc'] ?? '')) ?: (int)strtotime('2026-12-12T05:00:00Z');
// the Discord invite: config.ini social_discord, only a real invite link (the landing and the social box read the same)
$lxDiscord = trim((string)($config['social_discord'] ?? ''));
if (!preg_match('~^https://(discord\.gg|(www\.)?discord\.com/invite)/[A-Za-z0-9-]{2,64}/?$~', $lxDiscord)) {
	$lxDiscord = '';
}

// the home page: MyAAC's news page, not the archive or one post (plugins/lunaris-site puts its landing first there)
$lxHome = PAGE === 'news' && !isset($_GET['archive']) && !isset($_GET['id']);
// ... and it is titled "Welcome to <server>" instead of "Latest News"
// (page titles in Title Case: MyAAC's own are "Who is online?", "Bans list"...; owner 2026-10-02)
$lxTitle = $lxHome ? 'Welcome to ' . $lxName : (function_exists('tibiaot_title') ? tibiaot_title((string)$title) : ucfirst((string)$title));
?>
<!DOCTYPE html>
<html lang="en">
<head>
	<?php echo template_place_holder('head_start'); ?>
	<meta name="viewport" content="width=device-width, initial-scale=1" />
	<meta name="theme-color" content="#0e1424" />
	<link rel="icon" href="<?php echo $lxImages; ?>/favicon-32.png" type="image/png" sizes="32x32" />
	<link rel="shortcut icon" href="<?php echo $lxImages; ?>/favicon.ico" type="image/x-icon" />
	<link rel="apple-touch-icon" href="<?php echo $lxImages; ?>/apple-touch-icon.png" />
	<link href="<?php echo $template_path; ?>/basic.css" rel="stylesheet" type="text/css" />
	<link href="<?php echo $template_path; ?>/lunaris.css?v=<?php echo (int)@filemtime(__DIR__ . '/lunaris.css'); /* a changed file reaches visitors at once */ ?>" rel="stylesheet" type="text/css" />
	<script src="tools/basic.js"></script>
	<script src="<?php echo $template_path; ?>/ticker.js"></script>
	<script>
		var LINK_ACCOUNT = "<?php echo BASE_URL; ?>";
		var loginStatus = "<?php echo ($logged ? 'true' : 'false'); ?>";
		var activeSubmenuItem = <?php echo json_encode($lxActive, JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT); ?>;

		function rowOverEffect(object) {
			if (object.className == 'moduleRow') object.className = 'moduleRowOver';
		}
		function rowOutEffect(object) {
			if (object.className == 'moduleRowOver') object.className = 'moduleRow';
		}
	</script>
	<?php echo template_place_holder('head_end'); ?>
</head>
<body class="lx-body">
	<?php echo template_place_holder('body_start'); ?>
	<div id="top"></div>
	<div class="lx-page">
		<header class="lx-left" id="MenuColumn">
			<div class="lx-topbar">
				<a class="lx-brand" href="<?php echo $lxE(getLink('news')); ?>">
					<img class="lx-brand__moon" src="<?php echo $lxImages; ?>/moon.png" width="96" height="96" alt="" />
					<span class="lx-brand__text">
						<span class="lx-brand__name"><?php echo $lxE($lxName); ?></span>
						<span class="lx-brand__tag">Real map. Fair play. No wipes.</span>
					</span>
				</a>
				<button type="button" class="lx-menu-btn" id="lx-menu-btn" aria-controls="lx-nav" aria-expanded="false">
					<span class="lx-menu-btn__bars" aria-hidden="true"></span>Menu
				</button>
			</div>
			<div class="lx-nav" id="lx-nav">
				<div class="lx-panel lx-login" id="Loginbox">
<?php if ($logged) { ?>
					<p class="lx-login__status">Welcome back!</p>
					<a class="lx-btn lx-btn--gold lx-btn--block" href="<?php echo $lxE(getLink('account/manage')); ?>">My Account</a>
					<form class="lx-login__form" action="<?php echo $lxE(getLink('account/logout')); ?>" method="post">
						<?php echo csrf(true); ?>
						<button type="submit" class="lx-login__link">Log Out</button>
					</form>
<?php } else { ?>
					<p class="lx-login__status">You are not logged in.</p>
					<a class="lx-btn lx-btn--gold lx-btn--block" href="<?php echo $lxE(getLink('account/manage')); ?>">Log In</a>
					<a class="lx-login__link" href="<?php echo $lxE(getLink('account/create')); ?>">Create Account</a>
<?php } ?>
				</div>
				<nav class="lx-panel lx-menu" id="Menu" aria-label="Main menu">
<?php foreach ($lxCategories as $lxCat) { ?>
					<details class="lx-cat" id="<?php echo $lxE($lxCat['id']); ?>" data-cat="<?php echo $lxE($lxCat['id']); ?>"<?php echo ($lxCat['id'] === 'news' || $lxCat['active']) ? ' open' : ''; ?><?php echo $lxCat['active'] ? ' data-active="1"' : ''; ?>>
						<summary class="lx-cat__head">
							<img class="lx-cat__icon" src="images/items/<?php echo (int)$lxCat['icon']; ?>.png" width="32" height="32" alt="" />
							<span class="lx-cat__name"><?php echo $lxE($lxCat['name']); ?></span>
						</summary>
						<div class="lx-cat__items" id="<?php echo $lxE($lxCat['id']); ?>_Submenu">
<?php foreach ($lxCat['items'] as $lxItem) { ?>
							<a href="<?php echo $lxE($lxItem['link_full']); ?>" class="lx-cat__item<?php echo $lxItem['on'] ? ' is-active' : ''; ?>" id="submenu_<?php echo $lxE($lxItem['key']); ?>"<?php echo $lxItem['blank'] ? ' target="_blank" rel="noopener"' : ''; ?><?php echo $lxItem['on'] ? ' aria-current="page"' : ''; ?><?php echo $lxItem['style_color'] ? ' ' . $lxItem['style_color'] : ''; ?>><?php echo $lxE($lxItem['name']); ?></a>
<?php } ?>
						</div>
					</details>
<?php } ?>
				</nav>
			</div>
			<script>
			(function () {
				// The menu remembers which categories are open (localStorage "menus", the template's old format
				// "news=1&account=0&"); the category of the page you are on always opens. Phones: the Menu button.
				var defaults = <?php echo json_encode($lxMenuDefaults, JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT); ?>;
				var state = {};
				var read = function (text) {
					String(text || '').split('&').forEach(function (pair) {
						var i = pair.indexOf('=');
						if (i > 0) { state[pair.slice(0, i)] = pair.slice(i + 1); }
					});
				};
				read(defaults);
				try { read(window.localStorage.getItem('menus')); } catch (e) { /* storage blocked: defaults */ }
				var save = function () {
					var text = '';
					for (var key in state) { if (Object.prototype.hasOwnProperty.call(state, key)) { text += key + '=' + state[key] + '&'; } }
					try { window.localStorage.setItem('menus', text); } catch (e) { /* storage blocked */ }
				};
				var cats = document.querySelectorAll('#Menu .lx-cat');
				Array.prototype.forEach.call(cats, function (cat) {
					var id = cat.getAttribute('data-cat');
					if (cat.getAttribute('data-active') === '1') {
						cat.open = true;
					} else if (state[id] === '1' || state[id] === '0') {
						cat.open = state[id] === '1';
					}
					// only what the visitor opens or closes is remembered (a click, or Enter/Space, on the heading)
					var head = cat.querySelector('summary');
					if (head) {
						head.addEventListener('click', function () {
							state[id] = cat.open ? '0' : '1';
							save();
						});
					}
				});
				var button = document.getElementById('lx-menu-btn');
				var header = document.getElementById('MenuColumn');
				if (button && header) {
					button.addEventListener('click', function () {
						var open = !header.classList.contains('is-open');
						header.classList.toggle('is-open', open);
						button.setAttribute('aria-expanded', open ? 'true' : 'false');
					});
				}
			})();
			</script>
		</header>

		<div class="lx-statusbar" id="lx-statusbar">
<?php if ($lxLaunchAt > time()) {
	// whole days, like the landing's countdown (70 days and 12 hours = "70 days"); the last day in hours
	$lxLeft = $lxLaunchAt - time();
	$lxWait = $lxLeft >= 86400 ? intdiv($lxLeft, 86400) . (intdiv($lxLeft, 86400) === 1 ? ' Day' : ' Days')
		: (int)ceil($lxLeft / 3600) . ((int)ceil($lxLeft / 3600) === 1 ? ' Hour' : ' Hours'); ?>
			<span class="lx-statusbar__state"><img class="lx-statusbar__icon" src="images/items/17722.png" width="32" height="32" alt="" /><span>Opens in <b><?php echo $lxWait; ?></b></span></span>
<?php } elseif (!empty($status['online'])) { ?>
			<a class="lx-statusbar__state" href="<?php echo $lxE(getLink('online')); ?>"><span class="lx-statusbar__dot" aria-hidden="true"></span><span><b><?php echo $lxOnline; ?></b> <?php echo $lxOnline === 1 ? 'Player Online' : 'Players Online'; ?></span></a>
<?php } else { ?>
			<span class="lx-statusbar__state"><span class="lx-statusbar__dot is-off" aria-hidden="true"></span>Server Offline</span>
<?php } ?>
			<span class="lx-statusbar__links">
<?php if ($lxDiscord !== '') { ?>
				<a class="lx-statusbar__link" href="<?php echo $lxE($lxDiscord); ?>" target="_blank" rel="noopener"><img class="lx-statusbar__icon" src="images/items/15827.png" width="32" height="32" alt="" />Discord</a>
<?php } ?>
				<a class="lx-statusbar__link" href="<?php echo $lxE(getLink('downloads')); ?>"><img class="lx-statusbar__icon" src="images/items/9604.png" width="32" height="32" alt="" />Download</a>
			</span>
		</div>

		<main class="lx-main" id="ContentColumn">
			<div class="Content">
				<div id="ContentHelper">
					<div id="News" class="Box lx-box">
						<div class="lx-box__head">
							<h1 class="lx-box__title"><?php echo $lxE($lxTitle); ?></h1>
						</div>
						<?php $hooks->trigger(HOOK_TIBIACOM_BORDER_3); ?>
						<div class="BoxContent">
							<?php echo template_place_holder('center_top') . $content; ?>
						</div>
					</div>
					<?php
					// MyAAC's news ticker and featured article (the home page only, when one is posted): below the page, so the
					// landing (plugins/lunaris-site) stays the first thing on the home page
					echo tickers();
					?>
				</div>
			</div>
		</main>

		<aside class="lx-right" id="ThemeboxesColumn" aria-label="Server and boxes">
<?php
	// players online (staff not counted, as in the status bar), with the moon; today's boosted creature is in the
	// "today" box (boxes/events.php)
	$lxPlayers = $lxOnline;
?>
			<div class="lx-panel lx-online" id="PlayersOnline">
				<img class="lx-online__moon" src="<?php echo $lxImages; ?>/moon-128.png" width="88" height="88" alt="" />
				<a class="lx-online__count" href="<?php echo $lxE(getLink('online')); ?>">
<?php if (!empty($status['online'])) { ?>
					<b><?php echo $lxPlayers; ?></b>
					<span><?php echo $lxPlayers === 1 ? 'Player Online' : 'Players Online'; ?></span>
<?php } else { ?>
					<b class="lx-online__off">Offline</b>
					<span>The Server Is Closed</span>
<?php } ?>
				</a>
			</div>

			<div id="Themeboxes" class="lx-boxes">
<?php
	$twig_loader->prependPath(__DIR__ . '/boxes/templates');
	foreach ($config['boxes'] as $box) {
		$box = trim($box);
		$file = __DIR__ . '/boxes/' . $box . '.php';
		if ($box !== '' && preg_match('/^[a-z0-9_-]+$/i', $box) && file_exists($file)) {
			include $file;
		}
	}
?>
			</div>
		</aside>

		<footer class="lx-footer" id="Footer">
<?php
	// our own footer: no visitor or view counters, no template switcher (D-W12)
	$lxFooter = [];
	if (admin()) {
		$lxFooter[] = generateLink(ADMIN_URL, 'Admin Panel', true);
	}
	$lxCustomFooter = setting('core.footer');
	if (isset($lxCustomFooter[0])) {
		$lxFooter[] = $lxCustomFooter;
	}
	$hooks->triggerFilter(HOOK_FILTER_THEME_FOOTER, $lxFooter);
?>
			<nav class="lx-footer__links" aria-label="Legal">
				<span class="lx-footer__name"><?php echo $lxE($lxName); ?></span>
				<a href="<?php echo $lxE(getLink('rules')); ?>">Rules</a>
				<a href="<?php echo $lxE(getLink('terms')); ?>">Terms</a>
				<a href="<?php echo $lxE(getLink('refunds')); ?>">Refunds</a>
				<a href="<?php echo $lxE(getLink('privacy')); ?>">Privacy</a>
			</nav>
			<p class="lx-footer__note">Not affiliated with CipSoft GmbH.</p>
<?php if ($lxFooter) { ?>
			<p class="lx-footer__extra"><?php echo implode('<br/>', $lxFooter); ?></p>
<?php } ?>
<?php if (setting('core.footer_powered_by')) { ?>
			<p class="lx-footer__small">Powered by <a href="https://my-aac.org" target="_blank" rel="noopener">MyAAC</a></p>
<?php } ?>
		</footer>
	</div>
	<?php echo template_place_holder('body_end'); ?>
</body>
</html>
