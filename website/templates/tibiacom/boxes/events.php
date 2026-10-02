<?php
/**
 * LunarisOT "today" box: the day's boosted creature and boss, the event on now (or the next one) and a link to the
 * Event Schedule (website/plugins/lunaris-events). Styled in lunaris.css (.lx-today).
 */
defined('MYAAC') or die('Direct access not allowed!');

if (!is_file(PLUGINS . 'lunaris-events/lib/bootstrap.php')) {
	return;
}
require_once PLUGINS . 'lunaris-events/lib/bootstrap.php';

(static function (): void {
	$e = [\LunarisEvents\Ui::class, 'e'];
	$now = time();
	$active = \LunarisEvents\EventCalendar::active($now)[0] ?? null;
	$next = $active ?? (\LunarisEvents\EventCalendar::upcoming($now, 1)[0] ?? null);
	$boost = function (?array $b, string $label) use ($e) {
		if ($b === null) {
			return '';
		}
		$image = $b['image'] ? '<img src="' . $e($b['image']) . '" alt=""/>' : '<span class="lx-today__noimg" aria-hidden="true"></span>';
		$inner = $image . '<span class="lx-today__name">' . $e($b['name']) . '</span>';
		// the picture and the name are one link to the creature's page
		$body = $b['link'] ? '<a class="lx-today__link" href="' . $e($b['link']) . '">' . $inner . '</a>' : '<span class="lx-today__link">' . $inner . '</span>';
		return '<div class="lx-today__boost"><span class="lx-today__label">' . $label . '</span>' . $body . '</div>';
	};
	?>
<div id="LunarisTodayBox">
<section class="lx-panel lx-sbox lx-today">
	<h2 class="lx-sbox__head">Today&#039;s Boosted</h2>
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
