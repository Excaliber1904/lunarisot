<?php
/**
 * LunarisOT "Today's Boosted" box: the day's boosted creature and boss as two framed tiles (title centred over them),
 * the event on now (or the next one) and a link to the Event Schedule (website/plugins/lunaris-events). Styled in
 * lunaris.css (.lx-today). Not on the Event Schedule itself, which shows today's boosts in full.
 */
defined('MYAAC') or die('Direct access not allowed!');

if (!is_file(PLUGINS . 'lunaris-events/lib/bootstrap.php') || PAGE === 'events') {
	return;
}
require_once PLUGINS . 'lunaris-events/lib/bootstrap.php';

(static function (): void {
	$e = [\LunarisEvents\Ui::class, 'e'];
	$now = function_exists('tibiaot_now') ? tibiaot_now() : time();
	$active = \LunarisEvents\EventCalendar::active($now)[0] ?? null;
	$next = $active ?? (\LunarisEvents\EventCalendar::upcoming($now, 1)[0] ?? null);
	// small badges of our own: crossed swords for the creature, a skull for the boss
	$badges = [
		'Creature' => '<svg viewBox="0 0 16 16" width="13" height="13" aria-hidden="true"><path d="M2.5 2.5l6 6M13.5 2.5l-6 6M4 11l-2 2M12 11l2 2M3 9l4 4M13 9l-4 4" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/></svg>',
		'Boss' => '<svg viewBox="0 0 16 16" width="13" height="13" aria-hidden="true"><path d="M8 1.6c-3.3 0-5.6 2.3-5.6 5.3 0 1.8.9 3.1 2.1 3.9v2.4h1.8v-1.4h1.1v1.4h1.2v-1.4h1.1v1.4h1.8v-2.4c1.2-.8 2.1-2.1 2.1-3.9 0-3-2.3-5.3-5.6-5.3zM5.6 6.4a1.4 1.4 0 1 1 0 2.8 1.4 1.4 0 0 1 0-2.8zm4.8 0a1.4 1.4 0 1 1 0 2.8 1.4 1.4 0 0 1 0-2.8z" fill="currentColor"/></svg>',
	];
	$boost = function (?array $b, string $label) use ($e, $badges) {
		if ($b === null) {
			return '';
		}
		$image = $b['image'] ? '<img src="' . $e($b['image']) . '" alt="" loading="lazy"/>' : '<span class="lx-today__noimg" aria-hidden="true"></span>';
		$inner = '<span class="lx-today__frame"><span class="lx-today__badge">' . $badges[$label] . '</span>' . $image . '</span>'
			. '<span class="lx-today__label">' . $label . '</span><span class="lx-today__name">' . $e($b['name']) . '</span>';
		// the picture and the name are one link to the creature's page
		$body = $b['link'] ? '<a class="lx-today__link" href="' . $e($b['link']) . '">' . $inner . '</a>' : '<span class="lx-today__link">' . $inner . '</span>';
		return '<div class="lx-today__boost">' . $body . '</div>';
	};
	?>
<div id="LunarisTodayBox">
<section class="lx-sbox lx-today">
	<h2 class="lx-sbox__head"><img class="lx-sbox__icon" src="images/items/3420.png" width="32" height="32" alt="" />Today&#039;s Boosted</h2>
	<div class="lx-today__boosts"><?= $boost(\LunarisEvents\Today::creature(), 'Creature') . $boost(\LunarisEvents\Today::boss(), 'Boss') ?></div>
	<?php if ($next !== null) { ?>
	<p class="lx-today__event">
		<span class="lx-today__label"><?= $active ? 'Event On Now' : 'Next Event' ?></span>
		<b><?= $e($next['name']) ?></b>
		<?php $at = $active ? $next['end'] : $next['start']; // the zone of that time (December is EST, not today's EDT) ?>
		<span><?= ($active ? 'until ' : '') . $e(\LunarisEvents\EventCalendar::formatTime($at)) ?> <?= $e(\LunarisEvents\EventCalendar::zone($at)) ?></span>
	</p>
	<?php } ?>
	<div class="lx-sbox__foot"><a class="lx-sbox__more" href="<?= $e(getLink('events')) ?>">Event Schedule &raquo;</a></div>
</section>
</div>
	<?php
})();
