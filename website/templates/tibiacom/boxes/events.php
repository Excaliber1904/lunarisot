<?php
/**
 * LunarisOT "today" box: the day's boosted creature and boss, the event on now (or the next one) and a link to the
 * Event Schedule (website/plugins/lunaris-events). Built from the template's own box frame (themeboxes/empty.png title
 * bar, the parchment of the highscores box, box-bottom.gif), with the title in the headline font (Uncial Antiqua, OFL; see headline.php).
 */
defined('MYAAC') or die('Direct access not allowed!');

if (!is_file(PLUGINS . 'lunaris-events/lib/bootstrap.php')) {
	return;
}
require_once PLUGINS . 'lunaris-events/lib/bootstrap.php';

(static function (string $templatePath): void {
	$e = [\LunarisEvents\Ui::class, 'e'];
	$now = time();
	$active = \LunarisEvents\EventCalendar::active($now)[0] ?? null;
	$next = $active ?? (\LunarisEvents\EventCalendar::upcoming($now, 1)[0] ?? null);
	$boost = function (?array $b, string $label) use ($e) {
		if ($b === null) {
			return '';
		}
		$image = $b['image'] ? '<img src="' . $e($b['image']) . '" alt="' . $e($b['name']) . '"/>' : '';
		$name = $b['link'] ? '<a href="' . $e($b['link']) . '">' . $e($b['name']) . '</a>' : $e($b['name']);
		return '<div class="lunaris-tb-boost"><div class="lunaris-tb-label">' . $label . '</div>' . $image . '<div class="lunaris-tb-name">' . $name . '</div></div>';
	};
	?>
<style>
	@font-face { font-family: 'LunarisHeadline'; src: url('<?= $e($templatePath) ?>/uncial-antiqua.ttf'); }
	#Themeboxes #LunarisTodayBox { position: relative; width: 180px; margin-bottom: 10px; top: -4px; text-align: center; }
	#Themeboxes #LunarisTodayBox .lunaris-tb-head { height: 30px; background: url('<?= $e($templatePath) ?>/images/themeboxes/empty.png') no-repeat 0 0; font-family: 'LunarisHeadline', Georgia, serif; font-size: 15px; line-height: 30px; color: #fff; text-shadow: -1px -1px 0 #3b0a0a, 1px -1px 0 #3b0a0a, -1px 1px 0 #3b0a0a, 1px 1px 0 #3b0a0a; }
	#Themeboxes #LunarisTodayBox .lunaris-tb-body { margin: 0 6px; padding: 5px 5px 7px; background: url('<?= $e($templatePath) ?>/images/themeboxes/bg_top.png') repeat-y center top; border-left: 1px solid #3e2b18; border-right: 1px solid #3e2b18; font-family: Verdana, Arial, sans-serif; font-size: 9px; color: #3e2b18; }
	#Themeboxes #LunarisTodayBox .lunaris-tb-boosts { display: flex; justify-content: space-around; }
	#Themeboxes #LunarisTodayBox .lunaris-tb-boost { width: 50%; font-size: 9px; }
	#Themeboxes #LunarisTodayBox .lunaris-tb-boost img { width: 48px; height: 48px; object-fit: scale-down; image-rendering: pixelated; }
	#Themeboxes #LunarisTodayBox .lunaris-tb-label { font-weight: bold; font-size: 8px; text-transform: uppercase; letter-spacing: .5px; color: #6b1a1a; }
	#Themeboxes #LunarisTodayBox .lunaris-tb-name { font-size: 9px; font-weight: bold; }
	#Themeboxes #LunarisTodayBox .lunaris-tb-event { margin-top: 6px; padding-top: 5px; border-top: 1px dotted #8a6d45; font-size: 9px; }
	#Themeboxes #LunarisTodayBox .lunaris-tb-event b { font-size: 10px; }
	#Themeboxes #LunarisTodayBox a { color: #6b1a1a; }
	#Themeboxes #LunarisTodayBox .lunaris-tb-link { display: inline-block; margin-top: 5px; font-weight: bold; font-size: 10px; }
	#Themeboxes #LunarisTodayBox .lunaris-tb-foot { height: 12px; background: url('<?= $e($templatePath) ?>/images/general/box-bottom.gif') no-repeat; }
</style>
<div id="LunarisTodayBox">
	<div class="lunaris-tb-head">today</div>
	<div class="lunaris-tb-body">
		<div class="lunaris-tb-boosts"><?= $boost(\LunarisEvents\Today::creature(), 'Creature') . $boost(\LunarisEvents\Today::boss(), 'Boss') ?></div>
		<?php if ($next !== null) { ?>
		<div class="lunaris-tb-event">
			<?= $active ? 'Event on now' : 'Next event' ?><br/>
			<b><?= $e($next['name']) ?></b><br/>
			<?= $active ? 'until ' . $e(\LunarisEvents\EventCalendar::formatTime($next['end'])) : $e(\LunarisEvents\EventCalendar::formatTime($next['start'])) ?> <?= $e(\LunarisEvents\EventCalendar::zone()) ?>
		</div>
		<?php } ?>
		<a class="lunaris-tb-link" href="<?= $e(getLink('events')) ?>">Event Schedule &raquo;</a>
	</div>
	<div class="lunaris-tb-foot"></div>
</div>
	<?php
})($template_path);
