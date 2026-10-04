<?php
defined('MYAAC') or die('Direct access not allowed!');

/*
 * LunarisOT theme "Moonlit Parchment" (deploy/WEBSITE-PLAN.md D-W1, D-W2, D-W10, D-W12; polish: section "Polish") on
 * MyAAC's tibiacom template: a moonlit night scene behind the page (our own art, tools/moonart), the logo centred at
 * the top, a framed top strip, three columns (menu left, content, boxes right) and every box with a title band and
 * our own gold frame (lunaris.css). Phones (lunaris.css, up to 800 px): one column, a sticky top bar with the logo
 * and a Menu button (login, download and menu open under it), the content first and the boxes below.
 */

if(isset($config['boxes']))
	$config['boxes'] = explode(",", $config['boxes']);

$lxE = static fn($text): string => htmlspecialchars((string)$text, ENT_QUOTES, 'UTF-8');
$lxImages = $template_path . '/images/lunaris';
$lxArt = 'images/lunaris'; // the moon and the scene (website/images/lunaris, drawn by tools/moonart)
$lxName = (string)($config['lua']['serverName'] ?? 'LunarisOT');
// the background: the AI-painted scene (owner, website background chat 2026-10-03), or the drawn one (tools/moonart)
// with $config['lunaris_scene'] = 'drawn' in config.local.php
$lxScene = ($config['lunaris_scene'] ?? 'painted') === 'drawn' ? '' : ' lx-scene--painted';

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

// the launch (D8: Saturday 12 Dec 2026, 00:00 US Eastern): until then the top strip counts the days, from then on it
// shows the players online, and the Changelog joins the menu (D51). config.ini launch_utc; the same moment as the
// landing's countdown (plugins/lunaris-site) and the end of the Founder pack sales (plugins/lunaris-payments/lib/offers.php)
$lxLaunchAt = (int)strtotime((string)($config['launch_utc'] ?? '')) ?: (int)strtotime('2026-12-12T05:00:00Z');
$lxNow = function_exists('tibiaot_now') ? tibiaot_now() : time(); // a test copy can look at another moment (functions_custom.php)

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
		if ($lxMenu['link'] === 'change-log' && $lxNow < $lxLaunchAt) {
			continue; // the Changelog from the launch on (D51)
		}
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

// players online, staff not counted (system/functions_custom.php): the top strip shows this
$lxOnline = function_exists('tibiaot_public_online_ids') ? count(tibiaot_public_online_ids()) : (int)($status['players'] ?? 0);
// the Discord invite: config.ini social_discord, only a real invite link; the landing, the social box, the Support page
// and the trust pages read it through the same function (plugins/lunaris-site/lib/Contact.php, deploy/OWNER-INPUTS.md)
$lxDiscord = class_exists(\LunarisSite\Contact::class) ? \LunarisSite\Contact::discord() : '';

// the home page: MyAAC's news page, not the archive or one post (plugins/lunaris-site puts its landing first there)
$lxHome = PAGE === 'news' && !isset($_GET['archive']) && !isset($_GET['id']);
// ... and it is titled "Welcome to <server>" instead of "Latest News"
// (page titles in Title Case: MyAAC's own are "Who is online?", "Bans list"...; owner 2026-10-02)
$lxTitle = $lxHome ? 'Welcome to ' . $lxName : (function_exists('tibiaot_title') ? tibiaot_title((string)$title) : ucfirst((string)$title));
// the browser tab's title in the same words (MyAAC's said "Who is online? - LunarisOT"); the home page: name and tagline
$title_full = $lxHome ? $lxName . ' - Real map. Fair play. No wipes.' : $lxTitle . ' - ' . $lxName;
// a character's, a guild's or a house's own page: the band names the section ("Characters"), as the page shows the name
// right below it; the browser tab keeps "Sebhazard - Characters - LunarisOT" (wording review W-51)
$lxPageKey = explode('/', PAGE)[0];
if (in_array($lxPageKey, ['characters', 'guilds', 'houses'], true) && preg_match('/ - (Characters|Guilds|Houses)$/', $lxTitle, $lxSection)) {
	$lxTitle = $lxSection[1];
}

// the page title's icon (an item sprite in the title band); pages not listed get the scroll
$lxPageKey = explode('/', PAGE)[0];
$lxPageIcons = [
	'news' => 2820, 'events' => 6578, 'account' => 2972, 'rules' => 2821, 'terms' => 2817, 'refunds' => 3035,
	'privacy' => 2973, 'downloads' => 9604, 'characters' => 4100, 'online' => 6579, 'highscores' => 24390,
	'halloffame' => 3011, 'moonhunts' => 25975, 'livestreams' => 9104, 'last-kills' => 3114, 'houses' => 2972,
	'guilds' => 3422, 'bans' => 3266, 'team' => 2818, 'monsters' => 3420, 'creatures' => 3420, 'spells' => 3059,
	'commands' => 2850, 'server-info' => 2822, 'coins' => 3043, 'vip' => 22721, 'founder' => 3229,
	'where-your-money-goes' => 3031, 'gifts' => 5674, 'change-log' => 7994, 'changelog' => 7994,
	'support' => 3505, 'faq' => 2816,
];
$lxPageIcon = $lxPageIcons[$lxPageKey] ?? 2817;
if (str_starts_with(PAGE, 'news/') || (PAGE === 'news' && isset($_GET['archive']))) {
	// the archive (routes: news/archive, news/archive/{id}, news/{id})
	$lxPageIcon = 2817;
	if (isset($_GET['id'])) {
		$lxTitle = 'News'; // one post: its own title follows right under the band
	}
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
	<?php echo template_place_holder('head_start'); ?>
	<meta name="viewport" content="width=device-width, initial-scale=1" />
	<meta name="theme-color" content="#070b1d" />
	<link rel="icon" href="<?php echo $lxImages; ?>/favicon-32.png" type="image/png" sizes="32x32" />
	<link rel="shortcut icon" href="<?php echo $lxImages; ?>/favicon.ico" type="image/x-icon" />
	<link rel="apple-touch-icon" href="<?php echo $lxImages; ?>/apple-touch-icon.png" />
	<link href="<?php echo $template_path; ?>/basic.css?v=<?php echo (int)@filemtime(__DIR__ . '/basic.css'); ?>" rel="stylesheet" type="text/css" />
	<link href="<?php echo $template_path; ?>/lunaris.css?v=<?php echo (int)@filemtime(__DIR__ . '/lunaris.css'); /* a changed file reaches visitors at once */ ?>" rel="stylesheet" type="text/css" />
	<link rel="preload" as="image" href="<?php echo $lxArt; ?>/moon/moon-512.webp" imagesrcset="<?php echo $lxArt; ?>/moon/moon-512.webp 1x, <?php echo $lxArt; ?>/moon/moon-1024.webp 2x" type="image/webp" />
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
<body class="lx-body<?php echo $lxHome ? ' lx-home' : ''; ?>">
	<?php echo template_place_holder('body_start'); ?>
	<div id="top"></div>
	<!-- the night scene, fixed behind the page and always filling the window (decoration only): sky and stars, and in
	     one box of the painting's shape the moonlit clouds, the moon with its glow and fog, and the landscape
	     (tools/moonart); painted: the AI painting with its sky under the moon set (lunaris.css .lx-scene--painted) -->
	<div class="lx-scene<?php echo $lxScene; ?>" aria-hidden="true">
		<div class="lx-scene__milky"></div>
		<div class="lx-scene__stars"></div>
		<div class="lx-scene__twinkle"></div>
		<div class="lx-scene__twinkle lx-scene__twinkle--b"></div>
		<div class="lx-scene__box">
			<div class="lx-scene__clouds"></div>
			<div class="lx-scene__moonset">
				<div class="lx-scene__halo"></div>
				<div class="lx-scene__moon"></div>
				<div class="lx-scene__fog"></div>
			</div>
			<div class="lx-scene__land"></div>
		</div>
	</div>
	<div class="lx-page" id="lx-page">
		<header class="lx-header">
			<a class="lx-brand" href="<?php echo $lxE(getLink('news')); ?>">
				<picture class="lx-brand__moon">
					<source srcset="<?php echo $lxArt; ?>/moon/moon-128.webp" type="image/webp" />
					<img src="<?php echo $lxArt; ?>/moon/moon-128.png" width="128" height="128" alt="" />
				</picture>
				<span class="lx-brand__text">
					<span class="lx-brand__name"><?php echo $lxE($lxName); ?></span>
					<span class="lx-brand__tag">Real map. Fair play. No wipes.</span>
				</span>
			</a>
			<button type="button" class="lx-menu-btn" id="lx-menu-btn" aria-controls="MenuColumn" aria-expanded="false">
				<span class="lx-menu-btn__bars" aria-hidden="true"></span>Menu
			</button>
		</header>

		<nav class="lx-strip" id="lx-statusbar" aria-label="Server">
			<a class="lx-strip__item" href="<?php echo $lxE(getLink('downloads')); ?>">
				<svg class="lx-strip__icon" viewBox="0 0 24 24" width="18" height="18" aria-hidden="true"><path d="M12 3v11m0 0-4.5-4.5M12 14l4.5-4.5M4 16v3a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-3" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>
				<span>Download</span>
			</a>
			<span class="lx-strip__sep" aria-hidden="true"></span>
<?php if ($lxLaunchAt > $lxNow) {
	// whole days, like the landing's countdown (70 days and 12 hours = "70 days"); the last day in hours
	$lxLeft = $lxLaunchAt - $lxNow;
	$lxWait = $lxLeft >= 86400 ? intdiv($lxLeft, 86400) . (intdiv($lxLeft, 86400) === 1 ? ' Day' : ' Days')
		: (int)ceil($lxLeft / 3600) . ((int)ceil($lxLeft / 3600) === 1 ? ' Hour' : ' Hours'); ?>
			<span class="lx-strip__item lx-strip__state"><span class="lx-strip__moon" aria-hidden="true"></span><span>Opens in <b><?php echo $lxWait; ?></b></span></span>
<?php } elseif (!empty($status['online'])) { ?>
			<a class="lx-strip__item lx-strip__state" href="<?php echo $lxE(getLink('online')); ?>"><span class="lx-strip__dot" aria-hidden="true"></span><span><b><?php echo $lxOnline; ?></b> <?php echo $lxOnline === 1 ? 'Player Online' : 'Players Online'; ?></span></a>
<?php } else { ?>
			<span class="lx-strip__item lx-strip__state"><span class="lx-strip__dot is-off" aria-hidden="true"></span><span>Server Offline</span></span>
<?php } ?>
<?php if ($lxDiscord !== '') { ?>
			<span class="lx-strip__sep" aria-hidden="true"></span>
			<a class="lx-strip__item" href="<?php echo $lxE($lxDiscord); ?>" target="_blank" rel="noopener">
				<svg class="lx-strip__icon" viewBox="0 0 24 24" width="18" height="18" aria-hidden="true"><path d="M4 5h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H10l-4 3v-3H4a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zm4 5.5a1.5 1.5 0 1 0 0 3 1.5 1.5 0 0 0 0-3zm8 0a1.5 1.5 0 1 0 0 3 1.5 1.5 0 0 0 0-3z" fill="currentColor"/></svg>
				<span>Discord</span>
			</a>
<?php } ?>
		</nav>

		<aside class="lx-left" id="MenuColumn" aria-label="Account and menu">
			<section class="lx-sbox lx-login" id="Loginbox">
				<h2 class="lx-sbox__head"><img class="lx-sbox__icon" src="images/items/2972.png" width="32" height="32" alt="" />Account</h2>
				<div class="lx-sbox__body">
<?php if ($logged) { ?>
					<p class="lx-login__status">Welcome back!</p>
					<a class="lx-btn lx-btn--gold lx-btn--block" href="<?php echo $lxE(getLink('account/manage')); ?>">My Account</a>
					<form class="lx-login__form" action="<?php echo $lxE(getLink('account/logout')); ?>" method="post">
						<?php echo csrf(true); ?>
						<button type="submit" class="lx-btn lx-btn--block lx-login__out">Log Out</button>
					</form>
<?php } else { ?>
					<a class="lx-btn lx-btn--gold lx-btn--block" href="<?php echo $lxE(getLink('account/manage')); ?>">Log In</a>
					<a class="lx-btn lx-btn--block" href="<?php echo $lxE(getLink('account/create')); ?>">Create Account</a>
<?php } ?>
				</div>
			</section>
			<a class="lx-download" href="<?php echo $lxE(getLink('downloads')); ?>">
				<svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true"><path d="M12 3v11m0 0-4.5-4.5M12 14l4.5-4.5M4 16v3a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-3" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/></svg>
				Download
			</a>
			<nav class="lx-menu" id="Menu" aria-label="Main menu">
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
		</aside>

		<main class="lx-main" id="ContentColumn">
			<div class="Content">
				<div id="ContentHelper">
					<section id="News" class="Box lx-box">
						<header class="lx-box__head">
							<img class="lx-box__icon" src="images/items/<?php echo (int)$lxPageIcon; ?>.png" width="32" height="32" alt="" />
							<h1 class="lx-box__title"><?php echo $lxE($lxTitle); ?></h1>
						</header>
						<?php $hooks->trigger(HOOK_TIBIACOM_BORDER_3); ?>
						<div class="BoxContent">
							<?php echo template_place_holder('center_top') . $content; ?>
						</div>
					</section>
					<?php /* no tickers(): the home page shows its own News Ticker (plugins/lunaris-site, lib/Landing.php) */ ?>
				</div>
			</div>
		</main>

		<aside class="lx-right" id="ThemeboxesColumn" aria-label="Boxes">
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
				<a href="<?php echo $lxE(getLink('support')); ?>">Support</a>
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
		// a wide table that scrolls inside its box (.lx-scroll) says so: a line above it and a fade at its edge until the
		// reader reaches the end (website chat 2, Part 9; owner D-W22). Only while it really is wider than the screen.
		// a table of the content that is wider than its box and not yet in one (/spells, /halloffame) gets the wrapper first
		// (the template's own frame tables, Table1-Table5, are layout: only the content tables inside them count)
		var layout = /\bTable[1-5]\b/;
		Array.prototype.forEach.call(document.querySelectorAll('#ContentColumn table'), function (table) {
			if (!table.parentElement || table.closest('.lx-scroll') || layout.test(table.className)) { return; }
			for (var up = table.parentElement.closest('table'); up; up = up.parentElement ? up.parentElement.closest('table') : null) {
				if (!layout.test(up.className)) { return; } // inside another content table: that one is measured
			}
			var area = table.closest('.InnerTableContainer') || table.closest('.BoxContent') || table.parentElement;
			if (table.offsetWidth > area.clientWidth + 4 || table.scrollWidth > table.parentElement.clientWidth + 4) {
				var wrap = document.createElement('div');
				wrap.className = 'lx-scroll';
				table.parentNode.insertBefore(wrap, table);
				wrap.appendChild(table);
			}
		});
		var scrolls = document.querySelectorAll('.lx-scroll');
		var hint = function (box) {
			var wide = box.scrollWidth > box.clientWidth + 4;
			box.classList.toggle('is-scrollable', wide);
			box.classList.toggle('is-at-end', !wide || box.scrollLeft + box.clientWidth >= box.scrollWidth - 4);
			var note = box.previousElementSibling;
			if (wide && !(note && note.classList.contains('lx-scroll-hint'))) {
				note = document.createElement('p');
				note.className = 'lx-scroll-hint';
				note.textContent = 'Scroll sideways for more ›';
				box.parentNode.insertBefore(note, box);
			}
			if (note && note.classList.contains('lx-scroll-hint')) { note.hidden = !wide; }
		};
		// a box that opens later (a folded Server Info section, a tab) is measured when its size changes
		var watch = window.ResizeObserver ? new ResizeObserver(function (items) { items.forEach(function (item) { hint(item.target); }); }) : null;
		Array.prototype.forEach.call(scrolls, function (box) {
			hint(box);
			box.addEventListener('scroll', function () { hint(box); }, { passive: true });
			if (watch) { watch.observe(box); }
		});
		window.addEventListener('resize', function () { Array.prototype.forEach.call(scrolls, hint); });
		var button = document.getElementById('lx-menu-btn');
		var page = document.getElementById('lx-page');
		if (button && page) {
			button.addEventListener('click', function () {
				var open = !page.classList.contains('is-menu-open');
				page.classList.toggle('is-menu-open', open);
				button.setAttribute('aria-expanded', open ? 'true' : 'false');
			});
		}
	})();
	</script>
	<?php echo template_place_holder('body_end'); ?>
</body>
</html>
