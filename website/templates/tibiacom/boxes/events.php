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
		$image = $b['image'] ? '<img src="' . $e($b['image']) . '" alt="' . $e($b['name']) . '"/>' : '<span class="lx-today__noimg" aria-hidden="true"></span>';
		$name = $b['link'] ? '<a href="' . $e($b['link']) . '">' . $e($b['name']) . '</a>' : $e($b['name']);
		return '<div class="lx-today__boost"><span class="lx-today__label">' . $label . '</span>' . $image . '<span class="lx-today__name">' . $name . '</span></div>';
	};
	?>
<section class="lx-panel lx-sbox lx-today" id="LunarisTodayBox">
	<h2 class="lx-sbox__head">Today</h2>
	<div class="lx-today__boosts"><?= $boost(\LunarisEvents\Today::creature(), 'Creature') . $boost(\LunarisEvents\Today::boss(), 'Boss') ?></div>
	<?php if ($next !== null) { ?>
	<p class="lx-today__event">
		<span class="lx-today__label"><?= $active ? 'Event on now' : 'Next event' ?></span>
		<b><?= $e($next['name']) ?></b>
		<span><?= $active ? 'until ' . $e(\LunarisEvents\EventCalendar::formatTime($next['end'])) : $e(\LunarisEvents\EventCalendar::formatTime($next['start'])) ?> <?= $e(\LunarisEvents\EventCalendar::zone()) ?></span>
	</p>
	<?php } ?>
	<div class="lx-sbox__foot"><a class="lx-sbox__more" href="<?= $e(getLink('events')) ?>">Event Schedule &rsaquo;</a></div>
</section>
	<?php
})();
