<?php
/**
 * What the bridge posts (deploy/DISCORD.md, "The bridge"):
 * - status:     ONE message in #server-status with the players online, edited only when the number changes and at
 *               most every 5 minutes; posted again (and its id kept) when Discord says it is gone (10008).
 * - news:       new visible website news (type news) -> #announcements: title, a short plain excerpt, a link.
 * - halloffame: Hall of Fame firsts (not beta, not voided) -> #hall-of-fame; a post whose record a GM voids later is
 *               edited to say so (and back if the void is undone).
 * - deaths:     deaths from level death_min_level -> #deaths, up to 10 per message, silent.
 * - staff:      the weekly economy summary (once per ISO week, from the week's first snapshot), anti-bot flags at
 *               "review" (once each) and notes about the bridge -> #staff-reports.
 * Staff characters and accounts (group 4+, account type 4+) and test accounts (e-mail starting with "@", as the Hall
 * of Fame does) never appear. Never IPs, e-mail addresses, account ids or order numbers. A feed's first run starts at
 * the newest rows: nothing old is posted (--backfill-news N for the latest news).
 */
declare(strict_types=1);

namespace LunarisDiscord;

if (!defined('LUNARIS_DISCORD')) {
	http_response_code(404);
	exit(1);
}

final class Feeds
{
	/** Characters the public may see (players `p`, accounts `a`): not staff, not a test account. */
	private const PUBLIC = "p.`group_id` < 4 AND a.`type` < 4 AND LEFT(COALESCE(a.`email`, ''), 1) <> '@'";
	private const HIDDEN = "COALESCE(p.`group_id` >= 4 OR a.`type` >= 4 OR LEFT(COALESCE(a.`email`, ''), 1) = '@', 0)";
	/** Seconds before a waiting post is tried again, by attempts so far. */
	private const BACKOFF = [30, 60, 120, 300, 900, 1800, 3600];
	private const SILENT = 4096;          // SUPPRESS_NOTIFICATIONS
	private const NO_PREVIEWS = 4;        // SUPPRESS_EMBEDS (link previews)
	private const STATUS_STEPS = [5 => 10, 10 => 15, 15 => 30];
	/** The Hall of Fame's vocations (vocation_base) and skills (website/plugins/lunaris-rankings/lib/HallOfFame.php). */
	private const HOF_VOCATIONS = [4 => 'knight', 3 => 'paladin', 1 => 'sorcerer', 2 => 'druid', 9 => 'monk'];
	private const HOF_SKILLS = ['magic' => 'magic level', 'fist' => 'fist fighting', 'club' => 'club fighting', 'sword' => 'sword fighting', 'axe' => 'axe fighting', 'distance' => 'distance fighting', 'shielding' => 'shielding'];
	private const BOT_KINDS = ['hunting' => 'Hunting time', 'reports' => 'Player reports', 'botcheck' => 'GM check', 'multiclient' => 'Several characters, one IP'];

	private int $now;

	public function __construct(
		private readonly Config $config,
		private readonly Store $store,
		private readonly Discord $discord,
		private readonly Health $health,
		private readonly Log $log,
		private readonly int $backfillNews = 0,
	) {
		$this->now = time();
	}

	// ======================================================================================================= helpers

	/** The webhook of a feed when it can be used now; else null (a switched-off one is recalled every 6 hours). */
	private function hook(string $name): ?Webhook
	{
		$hook = $this->config->webhooks[$name] ?? null;
		if ($hook === null || $this->config->caps[$name] < 1) {
			return null;
		}
		$why = $this->discord->blocked($hook);
		if ($why === '') {
			return $hook;
		}
		if (str_starts_with($why, 'switched off')) {
			$this->notice('off:' . $name, "$name: $why: nothing is posted to " . Config::WEBHOOKS[$name] . ' until it has a new address');
		}
		return null;
	}

	/** A log line at most every $every seconds per key (a run every minute must not fill the log). */
	public function notice(string $key, string $text, int $every = 21600): void
	{
		if ($this->now - $this->store->int('notice:' . $key) >= $every) {
			$this->log->line($text);
			$this->store->set('notice:' . $key, $this->now);
		}
	}

	/** A feed's first run: it starts at the newest rows, so nothing from before is posted. */
	private function firstRun(string $feed, callable $start): void
	{
		if ($this->store->get('seeded:' . $feed) !== null) {
			return;
		}
		$what = $start();
		$this->store->set('seeded:' . $feed, $this->now);
		$this->log->line("$feed: first run: $what");
	}

	/** May this ref be posted now? New: yes. Done (sent, failed, skipped, ...): no. Waiting: once its back-off is over. */
	private function due(?array $row, string $feed, string $ref): bool
	{
		if ($row === null) {
			return true;
		}
		if (in_array($row['status'], Store::FINAL, true)) {
			return false;
		}
		$attempts = (int)$row['attempts'];
		if ($attempts >= 6 && $this->now - (int)$row['created_at'] >= 6 * 3600) {
			$this->store->finish([$ref], 'failed', $this->now, '', 'gave up after 6 hours: ' . $row['last_error']);
			$this->log->line("$feed: gave up on $ref after $attempts tries in 6 hours (" . $row['last_error'] . ')');
			$this->health->note('gaveup:' . $ref, 'Bridge: a post for ' . (Config::WEBHOOKS[$feed] ?? $feed) . " failed for 6 hours and was dropped ($ref). See system/logs/discord.log.");
			return false;
		}
		return $this->now - (int)$row['tried_at'] >= self::BACKOFF[min(count(self::BACKOFF) - 1, max(0, $attempts - 1))];
	}

	/**
	 * LunarisOT (cloud T4-02): a condition that leaves out the rows whose ref the ledger has finished (sent, failed,
	 * skipped, ...), for a feed that reads a window with a LIMIT: without it, rows already done filled the window and
	 * newer ones were never read. $refSql builds the row's ref in SQL, as the feed builds it in PHP.
	 * @return array{0: string, 1: list<string>}
	 */
	private function notDone(string $refSql): array
	{
		if (!$this->store->hasTable('lunaris_discord_sent')) {
			return ['', []];
		}
		return [' AND NOT EXISTS (SELECT 1 FROM `lunaris_discord_sent` s WHERE s.`ref` = ' . $refSql . ' AND s.`status` IN (' . implode(', ', array_fill(0, count(Store::FINAL), '?')) . '))', Store::FINAL];
	}

	/** Stop this feed for this run (the webhook rests, is off, or Discord is not answering). */
	private function halted(Result $r): bool
	{
		return in_array($r->kind, [Discord::STOP, Discord::DISABLED, Discord::RATE_LIMITED, Discord::RETRY], true);
	}

	/** Username, avatar and flags of a new message. Silent: no push notification (always in the quiet hours). */
	private function base(bool $silent, int $flags = 0): array
	{
		$payload = ['username' => $this->config->username];
		if ($this->config->avatarUrl !== '') {
			$payload['avatar_url'] = $this->config->avatarUrl;
		}
		if ($silent || $this->config->quiet($this->now)) {
			$flags |= self::SILENT;
		}
		if ($flags !== 0) {
			$payload['flags'] = $flags;
		}
		return $payload;
	}

	/** Posts one message for these refs: claimed in the ledger first, then sent, then the outcome written. */
	private function send(Webhook $hook, string $kind, array $refs, array $payload, string $what): Result
	{
		$this->store->claim($kind, $refs, $this->now);
		$r = $this->discord->post($hook, $payload);
		if ($r->ok()) {
			$this->store->finish($refs, 'sent', $this->now, $r->messageId());
			$this->log->line($hook->name . ": posted $what (message " . $r->messageId() . ')');
		} elseif ($r->kind === Discord::REFUSED) {
			$this->store->finish($refs, 'failed', $this->now, '', $r->error);
			$this->log->line($hook->name . ": Discord refused $what: " . $r->error . '; it is never sent again');
			$this->health->note('refused:' . $refs[0], 'Bridge: Discord refused a post for ' . Config::WEBHOOKS[$hook->name] . " ($what): " . $r->error . '. It is not sent again; see system/logs/discord.log.');
		} else {
			$this->store->finish($refs, 'pending', $this->now, '', $r->kind . ($r->error !== '' ? ': ' . $r->error : ''));
			if ($r->kind !== Discord::RETRY) {
				// not this message's fault (webhook off, rate limit, pause): it goes first once the webhook works again
				$this->store->ready($refs);
			}
			if ($r->kind !== Discord::STOP) {
				$this->log->line($hook->name . ": $what not posted (" . $r->kind . ($r->error !== '' ? ': ' . $r->error : '') . '); it waits for a later run');
			}
		}
		return $r;
	}

	/** A plain one-line title (embed titles show markdown characters as typed): no markdown, no mentions, cut. */
	private static function title(string $raw, int $max = Text::TITLE): string
	{
		$text = Text::scrub(Text::clean(str_replace("\n", ' ', $raw)));
		$text = str_replace(['*', '_', '~', '`', '|'], '', $text);
		return Text::defuse(Text::cut(trim($text), $max));
	}

	/** A character's name in bold, linked to its page when messages carry links. */
	private function character(string $name, ?string $pageName = null): string
	{
		$text = Text::safe($name, 40);
		$url = $this->config->link('characters/' . urlencode($pageName ?? $name));
		return '**' . ($url === null ? $text : '[' . $text . '](' . $url . ')') . '**';
	}

	// ======================================================================================================= status

	public function status(): void
	{
		$hook = $this->hook('status');
		if ($hook === null) {
			return;
		}
		try {
			$count = (int)$this->store->value('SELECT COUNT(*) FROM `players_online` o JOIN `players` p ON p.`id` = o.`player_id` JOIN `accounts` a ON a.`id` = p.`account_id` WHERE ' . self::PUBLIC);
		} catch (\Throwable $e) {
			// never post 0 because the count failed
			$this->notice('status:count', 'status: could not count the players online (' . $e->getMessage() . '); the message is left as it is', 3600);
			return;
		}
		$messageId = (string)$this->store->get('status:message', '');
		if ($messageId !== '' && $this->store->get('status:hook') !== $hook->hash) {
			// a new webhook cannot edit the old webhook's message: post a new one (staff delete the old one)
			$this->log->line('status: the status webhook changed: posting a new online message (delete the old one by hand)');
			$messageId = '';
		}
		if ($messageId !== '') {
			if ($count === $this->store->int('status:count', -1)) {
				return;
			}
			$every = max($this->config->statusEveryMinutes, $this->store->int('status:every', $this->config->statusEveryMinutes)) * 60;
			if ($this->now - $this->store->int('status:edited_at') < $every || $this->now < $this->store->int('status:not_before')) {
				return;
			}
			$before = $this->store->int('status:count');
			$r = $this->discord->edit($hook, $messageId, ['content' => $this->statusText($count)]);
			if ($r->ok()) {
				$this->store->set('status:count', $count);
				$this->store->set('status:edited_at', $this->now);
				$this->log->line("status: players online $before -> $count (message edited)");
				return;
			}
			if ($r->kind === Discord::EDIT_LIMIT) {
				$current = max($this->config->statusEveryMinutes, $this->store->int('status:every', $this->config->statusEveryMinutes));
				$next = self::STATUS_STEPS[$current] ?? 30;
				$this->store->set('status:every', $next);
				$this->store->set('status:not_before', $this->now + 900);
				$this->log->line("status: Discord's edit limit for old messages (30046): no edit for 15 minutes, then at most every $next minutes");
				return;
			}
			if ($r->kind === Discord::REFUSED) {
				// not the same refused edit every few minutes: try again only when the number changes again
				$this->store->set('status:count', $count);
				$this->store->set('status:edited_at', $this->now);
				$this->log->line('status: Discord refused the edit (' . $r->error . ')');
				$this->health->note('refused:status', 'Bridge: Discord refused the edit of the players-online message (' . $r->error . '). See system/logs/discord.log.');
				return;
			}
			if ($r->kind !== Discord::UNKNOWN_MESSAGE) {
				if ($r->kind !== Discord::STOP) {
					$this->log->line('status: edit failed (' . $r->kind . ': ' . $r->error . ')');
				}
				return;
			}
			$this->log->line('status: the online message is gone (deleted in Discord): posting a new one');
		}
		$r = $this->discord->post($hook, $this->base(true) + ['content' => $this->statusText($count)]);
		if ($r->ok() && $r->messageId() !== '') {
			$this->store->set('status:message', $r->messageId());
			$this->store->set('status:hook', $hook->hash);
			$this->store->set('status:count', $count);
			$this->store->set('status:edited_at', $this->now);
			$this->store->set('status:every', $this->config->statusEveryMinutes);
			$this->log->line("status: posted the online message ($count online, message " . $r->messageId() . ')');
		} elseif ($r->kind !== Discord::STOP) {
			$this->log->line('status: post failed (' . $r->kind . ': ' . $r->error . ')');
		}
	}

	private function statusText(int $count): string
	{
		$lines = ['**Players online:** ' . Text::number($count), 'Last change: <t:' . $this->now . ':R>'];
		if ($this->config->launchAt > $this->now) {
			$lines[] = '**Launch:** <t:' . $this->config->launchAt . ':F> (<t:' . $this->config->launchAt . ':R>)';
		}
		return implode("\n", $lines);
	}

	// ========================================================================================================= news

	public function news(): void
	{
		$hook = $this->hook('news');
		if ($hook === null || !$this->store->hasTable('myaac_news')) {
			return;
		}
		$this->firstRun('news', function (): string {
			$max = (int)$this->store->value('SELECT COALESCE(MAX(`id`), 0) FROM `myaac_news`');
			$this->store->set('news:after', $max);
			return "news after number $max only (no backfill)";
		});
		if ($this->backfillNews > 0) {
			$ids = array_map('intval', array_column($this->store->rows('SELECT `id` FROM `myaac_news` WHERE `type` = 1 AND `hide` = 0 ORDER BY `id` DESC LIMIT ' . $this->backfillNews), 'id'));
			if ($ids && min($ids) - 1 < $this->store->int('news:after')) {
				$this->store->set('news:after', min($ids) - 1);
				$this->log->line('news: backfill: the newest ' . count($ids) . ' visible news (from number ' . min($ids) . ')');
			}
		}
		// LunarisOT (cloud T4-02): the news already done (sent, failed, skipped) are left out here.
		// `news:after` moves only at the first run and with --backfill-news, so the 50 read were the same 50 every
		// minute once 50 news had been posted, and nothing newer was ever posted. (A news published later from hidden
		// still comes: no cursor moves past it.)
		[$done, $doneArgs] = $this->notDone("CONCAT('news:', n.`id`)");
		$rows = $this->store->rows('SELECT n.`id`, n.`title`, n.`body`, n.`date` FROM `myaac_news` n WHERE n.`type` = 1 AND n.`hide` = 0 AND n.`id` > ?' . $done . ' ORDER BY n.`id` LIMIT 50', array_merge([$this->store->int('news:after')], $doneArgs));
		$ledger = $this->store->ledger(array_map(static fn(array $r): string => 'news:' . $r['id'], $rows));
		$sent = 0;
		foreach ($rows as $row) {
			$ref = 'news:' . $row['id'];
			if (!$this->due($ledger[$ref] ?? null, 'news', $ref)) {
				continue;
			}
			if ($sent >= $this->config->caps['news']) {
				break;
			}
			$sent++;
			if ($this->halted($this->send($hook, 'news', [$ref], $this->newsPayload($row), 'news ' . $row['id']))) {
				break;
			}
		}
	}

	private function newsPayload(array $row): array
	{
		$url = $this->config->link('news/archive/' . (int)$row['id']);
		$text = Text::safe(Text::plain((string)$row['body']), 300);
		if ($url !== null) {
			$text .= ($text !== '' ? "\n\n" : '') . '[Read the full news](' . $url . ')';
		}
		$embed = ['title' => self::title(Text::plain((string)$row['title'])) ?: 'News', 'color' => 0xD9B45A, 'footer' => ['text' => 'LunarisOT news']];
		if ($text !== '') {
			$embed['description'] = $text; // Discord refuses an empty description
		}
		if ($url !== null) {
			$embed['url'] = $url;
		}
		if ((int)$row['date'] > 0) {
			$embed['timestamp'] = gmdate('Y-m-d\TH:i:s\Z', (int)$row['date']);
		}
		return $this->base(false) + ['embeds' => [$embed]];
	}

	// ================================================================================================= Hall of Fame

	public function hallOfFame(): void
	{
		$hook = $this->hook('halloffame');
		if ($hook === null || !$this->store->hasTable('lunaris_hof_marks') || !$this->store->hasTable('lunaris_hof_kills')) {
			return;
		}
		$titles = [];
		if ($this->store->hasTable('lunaris_hof_subjects')) {
			foreach ($this->store->rows('SELECT `subject`, `title` FROM `lunaris_hof_subjects`') as $r) {
				$titles[(string)$r['subject']] = (string)$r['title'];
			}
		}
		// the firsts now, as the website determines them: the earliest record not voided (overall, per vocation for
		// level marks, and the first kill of each boss)
		$mark = 'SELECT m.*, p.`name` AS `current_name`, ' . self::HIDDEN . ' AS `hidden` FROM `lunaris_hof_marks` m JOIN (%s) f ON f.`id` = m.`id`
			LEFT JOIN `players` p ON p.`id` = m.`player_id` LEFT JOIN `accounts` a ON a.`id` = p.`account_id`';
		$overall = $this->store->rows(sprintf($mark, 'SELECT MIN(`id`) AS `id` FROM `lunaris_hof_marks` WHERE `voided_at` = 0 GROUP BY `subject`'));
		$byVocation = $this->store->rows(sprintf($mark, "SELECT MIN(`id`) AS `id` FROM `lunaris_hof_marks` WHERE `voided_at` = 0 AND `kind` = 'level' GROUP BY `subject`, `vocation_base`"));
		$kills = $this->store->rows('SELECT k.* FROM `lunaris_hof_kills` k JOIN (SELECT MIN(`id`) AS `id` FROM `lunaris_hof_kills` WHERE `voided_at` = 0 GROUP BY `race_id`) f ON f.`id` = k.`id`');
		$firstOf = ['m' => [], 'v' => [], 'k' => []];
		foreach ($overall as $r) {
			$firstOf['m'][(string)$r['subject']] = (int)$r['id'];
		}
		foreach ($byVocation as $r) {
			$firstOf['v'][$r['subject'] . '|' . $r['vocation_base']] = (int)$r['id'];
		}
		foreach ($kills as $k) {
			$firstOf['k'][(int)$k['race_id']] = (int)$k['id'];
		}

		$posted = $this->store->ledgerOf('hof', ['sent', 'voided', 'corrected']);
		$killIds = array_merge(array_map(static fn(array $k): int => (int)$k['id'], $kills), array_map(fn(array $p): int => $this->hofRef((string)$p['ref'])['type'] === 'k' ? $this->hofRef((string)$p['ref'])['id'] : 0, $posted));
		$withTeam = [];
		$teams = $this->hofTeams($killIds, $withTeam);

		$current = [];
		foreach ($overall as $r) {
			$current['hof:m:' . $r['id'] . ':' . $r['achieved_at']] = ['type' => 'm', 'row' => $r, 'time' => (int)$r['achieved_at'], 'beta' => (int)$r['beta'] === 1, 'hidden' => (int)$r['hidden'] === 1];
		}
		foreach ($byVocation as $r) {
			if (isset(self::HOF_VOCATIONS[(int)$r['vocation_base']]) && ($firstOf['m'][(string)$r['subject']] ?? 0) !== (int)$r['id']) {
				$current['hof:v:' . $r['id'] . ':' . $r['achieved_at']] = ['type' => 'v', 'row' => $r, 'time' => (int)$r['achieved_at'], 'beta' => (int)$r['beta'] === 1, 'hidden' => (int)$r['hidden'] === 1];
			}
		}
		foreach ($kills as $k) {
			$team = $teams[(int)$k['id']] ?? [];
			// (LunarisOT, cloud T4-11: a kill whose team the game has not written yet waits; only a team all hidden is hidden)
			$current['hof:k:' . $k['id'] . ':' . $k['killed_at']] = ['type' => 'k', 'row' => $k, 'team' => $team, 'time' => (int)$k['killed_at'], 'beta' => (int)$k['beta'] === 1, 'hidden' => $team === [], 'waiting' => !isset($withTeam[(int)$k['id']])];
		}
		$this->firstRun('halloffame', function () use ($current): string {
			$refs = array_keys(array_filter($current, static fn(array $i): bool => !$i['beta']));
			$this->store->skip('hof', $refs, $this->now, 'there at the first run (no backfill)');
			return count($refs) === 1 ? '1 first already recorded is not posted (no backfill)' : count($refs) . ' firsts already recorded are not posted (no backfill)';
		});
		$budget = $this->config->caps['halloffame'];

		// 1. posted firsts whose record changed: voided by a GM, restored, or no longer the first
		if ($posted) {
			$markIds = $killIdsPosted = [];
			foreach ($posted as $p) {
				$ref = $this->hofRef((string)$p['ref']);
				if ($ref['type'] === 'k') {
					$killIdsPosted[] = $ref['id'];
				} elseif ($ref['type'] !== '') {
					$markIds[] = $ref['id'];
				}
			}
			$records = ['m' => [], 'k' => []];
			if ($markIds) {
				foreach ($this->store->rows('SELECT m.*, p.`name` AS `current_name` FROM `lunaris_hof_marks` m LEFT JOIN `players` p ON p.`id` = m.`player_id` WHERE m.`id` IN (' . implode(',', array_unique($markIds)) . ')') as $r) {
					$records['m'][(int)$r['id']] = $r;
				}
			}
			if ($killIdsPosted) {
				foreach ($this->store->rows('SELECT * FROM `lunaris_hof_kills` WHERE `id` IN (' . implode(',', array_unique($killIdsPosted)) . ')') as $r) {
					$records['k'][(int)$r['id']] = $r;
				}
			}
			foreach ($posted as $p) {
				if ($budget <= 0) {
					return;
				}
				$ref = $this->hofRef((string)$p['ref']);
				$record = $records[$ref['type'] === 'k' ? 'k' : 'm'][$ref['id']] ?? null;
				if ($record === null || $p['message_id'] === '' || (int)($ref['type'] === 'k' ? $record['killed_at'] : $record['achieved_at']) !== $ref['time']) {
					continue; // gone from the Hall of Fame (emptied at the launch): the message stays as it is
				}
				$isFirst = match ($ref['type']) {
					'm' => ($firstOf['m'][(string)$record['subject']] ?? 0) === $ref['id'],
					'v' => ($firstOf['v'][$record['subject'] . '|' . $record['vocation_base']] ?? 0) === $ref['id'],
					default => ($firstOf['k'][(int)$record['race_id']] ?? 0) === $ref['id'],
				};
				$want = (int)$record['voided_at'] > 0 ? 'voided' : ($isFirst ? 'sent' : 'corrected');
				if ($want === $p['status']) {
					continue;
				}
				$budget--;
				$item = ['type' => $ref['type'], 'row' => $record, 'team' => $ref['type'] === 'k' ? ($teams[$ref['id']] ?? []) : [], 'time' => $ref['time']];
				$r = $this->discord->edit($hook, (string)$p['message_id'], ['embeds' => [$this->hofEmbed($item, $want, $titles)]]);
				if ($r->ok()) {
					$this->store->finish([(string)$p['ref']], $want, $this->now, (string)$p['message_id']);
					$this->log->line('halloffame: ' . ['voided' => 'marked as voided', 'corrected' => 'marked as no longer the first', 'sent' => 'shown as the first again'][$want] . ': ' . $p['ref'] . ' (message ' . $p['message_id'] . ' edited)');
				} elseif ($r->kind === Discord::UNKNOWN_MESSAGE) {
					$this->store->finish([(string)$p['ref']], 'deleted', $this->now, (string)$p['message_id'], 'the message is gone from Discord');
					$this->log->line('halloffame: ' . $p['ref'] . ': the message is gone from Discord; not edited');
				} elseif ($r->kind === Discord::REFUSED) {
					// never the same refused edit again: the ledger takes the new state, the message stays as it was
					$this->store->finish([(string)$p['ref']], $want, $this->now, (string)$p['message_id'], 'Discord refused the edit: ' . $r->error);
					$this->log->line('halloffame: Discord refused the edit of ' . $p['ref'] . ': ' . $r->error);
					$this->health->note('refused:' . $p['ref'], 'Bridge: Discord refused an edit in #hall-of-fame (' . $p['ref'] . '): ' . $r->error . '. Edit or delete that post by hand.');
				} elseif ($this->halted($r)) {
					return;
				}
			}
		}

		// 2. new firsts, the oldest first
		uasort($current, static fn(array $a, array $b): int => [$a['time'], $a['type']] <=> [$b['time'], $b['type']]);
		$ledger = $this->store->ledger(array_keys($current));
		foreach ($current as $ref => $item) {
			// beta records are never posted (they are emptied at the launch); a record "from the future" is a test's
			if ($item['beta'] || $item['time'] > $this->now + 300 || !$this->due($ledger[$ref] ?? null, 'halloffame', $ref)) {
				continue;
			}
			if (!empty($item['waiting'])) {
				// LunarisOT (cloud T4-11): the game writes a kill, then its team, in two statements (hall_of_fame.lua);
				// read in between, the kill had no team, was taken for a staff kill and skipped for good. A kill whose
				// team never came (its insert failed) is named in the log, every 6 hours
				if ($this->now - $item['time'] > 600) {
					$this->notice('hofwait:' . $ref, "halloffame: $ref has no team in lunaris_hof_kill_members after 10 minutes; it is not posted until it has one");
				}
				continue;
			}
			if ($item['hidden']) {
				$this->store->skip('hof', [$ref], $this->now, 'a staff or test character');
				continue;
			}
			if ($budget <= 0) {
				return;
			}
			$budget--;
			$r = $this->send($hook, 'hof', [$ref], $this->base(true) + ['embeds' => [$this->hofEmbed($item, 'sent', $titles)]], 'Hall of Fame first ' . $ref);
			if ($this->halted($r)) {
				return;
			}
		}
	}

	/** "hof:m:12:1790000000" -> type m (overall first) / v (vocation first) / k (first kill), record id, time. */
	private function hofRef(string $ref): array
	{
		$parts = explode(':', $ref);
		return ['type' => in_array($parts[1] ?? '', ['m', 'v', 'k'], true) ? $parts[1] : '', 'id' => (int)($parts[2] ?? 0), 'time' => (int)($parts[3] ?? 0)];
	}

	/**
	 * The teams of these kills (staff and test characters left out), the biggest share first.
	 * @return array<int, list<array>>
	 */
	/** @param array<int, true>|null $withTeam filled with the kills that have team rows at all (hidden ones included) */
	private function hofTeams(array $killIds, ?array &$withTeam = null): array
	{
		$withTeam = [];
		$killIds = array_values(array_unique(array_filter(array_map('intval', $killIds))));
		$teams = [];
		if (!$killIds || !$this->store->hasTable('lunaris_hof_kill_members')) {
			return $teams;
		}
		foreach (array_chunk($killIds, 500) as $chunk) {
			$rows = $this->store->rows('SELECT m.`kill_id`, m.`player_id`, m.`name`, m.`level`, m.`vocation`, m.`share`, p.`name` AS `current_name`, ' . self::HIDDEN . ' AS `hidden`
				FROM `lunaris_hof_kill_members` m LEFT JOIN `players` p ON p.`id` = m.`player_id` LEFT JOIN `accounts` a ON a.`id` = p.`account_id`
				WHERE m.`kill_id` IN (' . implode(',', $chunk) . ') ORDER BY m.`kill_id`, m.`share` DESC, m.`name`');
			foreach ($rows as $m) {
				$withTeam[(int)$m['kill_id']] = true;
				if ((int)$m['hidden'] !== 1) {
					$teams[(int)$m['kill_id']][] = $m;
				}
			}
		}
		return $teams;
	}

	/** "reach level 200", "complete The Inquisition" (as the website's Hall of Fame says it) */
	private function hofVerb(string $subject, array $titles): string
	{
		[$kind, $value] = array_pad(explode(':', $subject, 2), 2, '');
		if ($kind === 'level') {
			return 'reach level ' . number_format((int)$value);
		}
		if (isset(self::HOF_SKILLS[$kind])) {
			return 'reach ' . self::HOF_SKILLS[$kind] . ' ' . (int)$value;
		}
		if ($subject === 'hunt:elite-hunter') {
			return 'become an Elite Hunter';
		}
		if (str_starts_with($subject, 'hunt:moon-')) {
			return 'become a ' . preg_replace('/^Moon Hunts: /', '', $titles[$subject] ?? $subject) . ' of the Moon Hunts';
		}
		if ($subject === 'bestiary:all') {
			return 'complete the whole bestiary';
		}
		if ($kind === 'bestiary') {
			return 'complete ' . (int)$value . ' bestiary entries';
		}
		return 'complete ' . ($titles[$subject] ?? $subject);
	}

	/** One Hall of Fame embed: the first, or (after an edit) voided / no longer the first. */
	private function hofEmbed(array $item, string $state, array $titles): array
	{
		$row = $item['row'];
		$base = (int)($row['vocation_base'] ?? 0);
		$headline = match ($item['type']) {
			'm' => 'First to ' . $this->hofVerb((string)$row['subject'], $titles),
			'v' => 'First ' . (self::HOF_VOCATIONS[$base] ?? 'player') . ' to ' . $this->hofVerb((string)$row['subject'], $titles),
			default => 'First to defeat ' . (string)$row['boss'],
		};
		$url = $this->config->link('halloffame');
		if ($state === 'voided') {
			$embed = ['title' => self::title('Voided: ' . lcfirst($headline)), 'description' => 'Staff removed this record. The Hall of Fame shows who is first now.', 'color' => 0x7A7A7A];
		} elseif ($state === 'corrected') {
			$embed = ['title' => self::title('Corrected: ' . lcfirst($headline)), 'description' => 'Staff restored an earlier record, so this is no longer the first. The Hall of Fame shows who is first now.', 'color' => 0x7A7A7A];
		} elseif ($item['type'] === 'k') {
			$team = $item['team'] ?? [];
			$names = array_map(fn(array $m): string => $this->character((string)$m['name'], $m['current_name'] !== null ? (string)$m['current_name'] : null), array_slice($team, 0, 10));
			$more = count($team) - count($names);
			if ($more > 0) {
				$names[] = $more . ' more';
			}
			$list = count($names) > 1 ? implode(', ', array_slice($names, 0, -1)) . ' and ' . end($names) : ($names[0] ?? 'A team');
			$embed = ['title' => self::title($headline), 'description' => $list . (count($team) > 1 ? ' are' : ' is') . ' the first to defeat **' . Text::safe((string)$row['boss'], 80) . '**!' . (count($team) > 1 ? "\nTeam of " . count($team) . '.' : ''), 'color' => 0x9B7BD8];
		} else {
			$who = $this->character((string)$row['name'], $row['current_name'] !== null ? (string)$row['current_name'] : null)
				. ' (level ' . (int)$row['level'] . ' ' . Text::vocation((int)$row['vocation']) . ')';
			$embed = ['title' => self::title($headline), 'description' => $who . ' is the ' . lcfirst(Text::md($headline)) . '!', 'color' => $item['type'] === 'm' ? 0xD9B45A : 0xB8C4D6];
		}
		if ($url !== null) {
			$embed['url'] = $url;
		}
		$embed['footer'] = ['text' => 'Hall of Fame'];
		$embed['timestamp'] = gmdate('Y-m-d\TH:i:s\Z', (int)$item['time']);
		return $embed;
	}

	// ======================================================================================================= deaths

	public function deaths(): void
	{
		$hook = $this->hook('deaths');
		if ($hook === null || !$this->store->hasTable('player_deaths')) {
			return;
		}
		$this->firstRun('deaths', function (): string {
			$this->store->set('deaths:from', $this->now);
			return 'deaths from now on (level ' . $this->config->deathMinLevel . ' and up, no backfill)';
		});
		$this->store->tidy($this->now);
		$from = $this->store->int('deaths:from', $this->now);
		$window = $this->now - 3600;
		if ($window > $from) {
			// deaths that leave the last hour unposted (the feed was paused or off): counted for one line instead
			$old = $this->deathRows('d.`time` > ? AND d.`time` <= ?', [$from, $window], 5000);
			$ledger = $this->store->ledger(array_map([$this, 'deathRef'], $old));
			$missed = ['count' => 0, 'from' => 0, 'to' => 0];
			foreach ($old as $d) {
				$row = $ledger[$this->deathRef($d)] ?? null;
				if ($row === null || $row['status'] === 'pending') {
					$missed['count']++;
					$missed['from'] = $missed['from'] ?: (int)$d['time'];
					$missed['to'] = (int)$d['time'];
				}
			}
			if ($missed['count'] > 0) {
				$before = $this->store->json('deaths:missed');
				if (is_array($before) && ($before['count'] ?? 0) > 0) {
					$missed = ['count' => $before['count'] + $missed['count'], 'from' => (int)$before['from'], 'to' => $missed['to']];
				}
				$this->store->setJson('deaths:missed', $missed);
			}
			$this->store->set('deaths:from', $window);
			$from = $window;
		}
		$messages = 0;
		$missed = $this->store->json('deaths:missed');
		if (is_array($missed) && ($missed['count'] ?? 0) > 0) {
			$messages++;
			$when = (int)$missed['from'] === (int)$missed['to'] ? 'at <t:' . (int)$missed['from'] . ':f>' : 'between <t:' . (int)$missed['from'] . ':f> and <t:' . (int)$missed['to'] . ':f>';
			$text = $missed['count'] . ' death' . ($missed['count'] === 1 ? '' : 's') . ' (level ' . $this->config->deathMinLevel . ' and up) ' . $when . ' ' . ($missed['count'] === 1 ? 'is' : 'are') . ' not listed: this feed was paused.';
			$r = $this->discord->post($hook, $this->base(true) + ['content' => $text]);
			if ($r->ok()) {
				$this->store->del('deaths:missed');
				$this->log->line('deaths: posted the note about ' . $missed['count'] . ' death' . ($missed['count'] === 1 ? '' : 's') . ' that ' . ($missed['count'] === 1 ? 'was' : 'were') . ' not listed');
			} elseif ($this->halted($r)) {
				return;
			}
		}
		// (LunarisOT, cloud T4-02: the deaths already posted are left out, so more than 500 in an hour don't hide the newer ones)
		[$done, $doneArgs] = $this->notDone("CONCAT('death:', d.`player_id`, ':', d.`time`)");
		$rows = $this->deathRows('d.`time` > ? AND d.`time` <= ?' . $done, array_merge([$from, $this->now + 300], $doneArgs), 500); // a future time is a test's
		$ledger = $this->store->ledger(array_map([$this, 'deathRef'], $rows));
		$todo = [];
		foreach ($rows as $d) {
			if ($this->due($ledger[$this->deathRef($d)] ?? null, 'deaths', $this->deathRef($d))) {
				$todo[] = $d;
			}
		}
		$todo = $this->withoutStaffKillers($todo);
		while ($todo && $messages < $this->config->caps['deaths']) {
			// one message: up to 10 deaths within the length limit
			$batch = [];
			$lines = [];
			$length = 0;
			while ($todo && count($batch) < 10) {
				$line = $this->deathLine($todo[0]);
				if ($lines && $length + mb_strlen($line) + 1 > Text::CONTENT) {
					break;
				}
				$batch[] = array_shift($todo);
				$lines[] = $line;
				$length += mb_strlen($line) + 1;
			}
			$messages++;
			$r = $this->send($hook, 'death', array_map([$this, 'deathRef'], $batch), $this->base(true, self::NO_PREVIEWS) + ['content' => implode("\n", $lines)], count($batch) . ' death' . (count($batch) === 1 ? '' : 's'));
			if ($this->halted($r)) {
				return;
			}
		}
	}

	private function deathRef(array $d): string
	{
		return 'death:' . (int)$d['player_id'] . ':' . (int)$d['time'];
	}

	/** Public characters' deaths from the minimum level, the oldest first. */
	private function deathRows(string $where, array $args, int $limit): array
	{
		// (LunarisOT, owner D98 (3): a player's summon by its own name, once the game's death script has added the columns)
		$summons = $this->store->hasColumn('player_deaths', 'killed_by_summon') ? ', d.`killed_by_summon`, d.`mostdamage_by_summon`' : '';
		return $this->store->rows('SELECT d.`player_id`, d.`time`, d.`level`, d.`killed_by`, d.`is_player`, d.`mostdamage_by`, d.`mostdamage_is_player`' . $summons . ', p.`name`, p.`vocation`
			FROM `player_deaths` d JOIN `players` p ON p.`id` = d.`player_id` JOIN `accounts` a ON a.`id` = p.`account_id`
			WHERE ' . $where . ' AND d.`level` >= ? AND ' . self::PUBLIC . ' ORDER BY d.`time`, d.`player_id` LIMIT ' . $limit, array_merge($args, [$this->config->deathMinLevel]));
	}

	/**
	 * Deaths at the hands of a staff or test character are not posted (staff never appear). A staff character's summon
	 * is written by the game as a plain creature (LunarisOT, owner D98 (3)): its kill is posted as a creature's, with no
	 * staff name.
	 */
	private function withoutStaffKillers(array $deaths): array
	{
		$names = [];
		foreach ($deaths as $d) {
			foreach ([['killed_by', 'is_player'], ['mostdamage_by', 'mostdamage_is_player']] as [$who, $flag]) {
				if ((int)$d[$flag] === 1 && trim((string)$d[$who]) !== '') {
					$names[trim((string)$d[$who])] = true;
				}
			}
		}
		if (!$names) {
			return $deaths;
		}
		$hidden = [];
		foreach (array_chunk(array_keys($names), 200) as $chunk) {
			foreach ($this->store->rows('SELECT p.`name` FROM `players` p JOIN `accounts` a ON a.`id` = p.`account_id` WHERE p.`name` IN (' . implode(',', array_fill(0, count($chunk), '?')) . ') AND NOT (' . self::PUBLIC . ')', $chunk) as $r) {
				$hidden[mb_strtolower((string)$r['name'])] = true;
			}
		}
		$keep = [];
		foreach ($deaths as $d) {
			$byStaff = ((int)$d['is_player'] === 1 && isset($hidden[mb_strtolower(trim((string)$d['killed_by']))]))
				|| ((int)$d['mostdamage_is_player'] === 1 && isset($hidden[mb_strtolower(trim((string)$d['mostdamage_by']))]));
			if ($byStaff) {
				$this->store->skip('death', [$this->deathRef($d)], $this->now, 'killed by a staff or test character');
			} else {
				$keep[] = $d;
			}
		}
		return $keep;
	}

	/** "<t:...:t> **Name** (level 213 elite knight) died to a dragon lord and a demon." A player's summon: "a fire elemental of **Bob**". */
	private function deathLine(array $d): string
	{
		$killer = trim((string)$d['killed_by']);
		$killerSummon = trim((string)($d['killed_by_summon'] ?? ''));
		$line = '<t:' . (int)$d['time'] . ':t> ' . $this->character((string)$d['name']) . ' (level ' . (int)$d['level'] . ' ' . Text::vocation((int)$d['vocation']) . ') '
			. ((int)$d['is_player'] === 1 ? 'was killed by ' : 'died to ') . $this->killer($killer, (int)$d['is_player'], $killerSummon);
		$most = trim((string)$d['mostdamage_by']);
		$mostSummon = trim((string)($d['mostdamage_by_summon'] ?? ''));
		// (a summon's last hit and its master's most damage are two)
		if ($most !== '' && (strcasecmp($most, $killer) !== 0 || strcasecmp($mostSummon, $killerSummon) !== 0)) {
			$line .= ' and ' . $this->killer($most, (int)$d['mostdamage_is_player'], $mostSummon);
		}
		return $line . '.';
	}

	private function killer(string $name, int $isPlayer, string $summon = ''): string
	{
		if ($isPlayer === 1) {
			return ($summon !== '' ? Text::safe($summon, 60) . ' of ' : '') . $this->character($name);
		}
		return Text::safe($name === 'field item' ? 'a field' : ($name === '' ? 'something' : $name), 60);
	}

	// ======================================================================================================== staff

	public function staff(): void
	{
		$hook = $this->hook('staff');
		if ($hook === null) {
			// no working staff webhook: the notes stay only in the log (a resting or paused webhook keeps them)
			$configured = $this->config->webhooks['staff'] ?? null;
			if ($configured === null || $this->config->caps['staff'] < 1 || str_starts_with($this->discord->blocked($configured), 'switched off')) {
				$this->health->clear();
			}
			return;
		}
		$budget = $this->config->caps['staff'];
		foreach ($this->health->pending() as $note) {
			if ($budget <= 0) {
				return;
			}
			$budget--;
			$r = $this->discord->post($hook, $this->base(false) + ['content' => Text::defuse($note['text'])]);
			if ($r->ok() || $r->kind === Discord::REFUSED) {
				$this->health->done($note['key']);
				$this->log->line('staff: ' . ($r->ok() ? 'posted' : 'Discord refused') . ' the bridge note "' . $note['key'] . '"');
			} elseif ($this->halted($r)) {
				return;
			}
		}
		if ($budget > 0) {
			$budget -= $this->economy($hook);
		}
		if ($budget > 0) {
			$this->botFlags($hook, $budget);
		}
	}

	/** The weekly economy summary: once per ISO week, from the week's first snapshot (Monday's, after the server save). */
	private function economy(Webhook $hook): int
	{
		if (!$this->store->hasTable('lunaris_economy_daily')) {
			return 0;
		}
		// a snapshot "from the future" is a test's made-up day: never a summary
		$latest = $this->store->row('SELECT `day` FROM `lunaris_economy_daily` WHERE `day` <= ? ORDER BY `day` DESC LIMIT 1', [date('Y-m-d', $this->now + 86400)]);
		if ($latest === null) {
			return 0;
		}
		$day = new \DateTimeImmutable($latest['day'] . ' 12:00');
		$year = (int)$day->format('o');
		$week = (int)$day->format('W');
		$ref = sprintf('economy:%d-W%02d', $year, $week);
		$this->firstRun('economy', function () use ($ref): string {
			$this->store->skip('economy', [$ref], $this->now, 'there at the first run (no backfill)');
			return "the summary of the latest snapshot's week ($ref) is not posted; the next one comes after the next Monday snapshot";
		});
		if (!$this->due($this->store->ledger([$ref])[$ref] ?? null, 'staff', $ref)) {
			return 0;
		}
		$first = $this->store->row('SELECT * FROM `lunaris_economy_daily` WHERE `day` BETWEEN ? AND ? ORDER BY `day` LIMIT 1', [$day->setISODate($year, $week, 1)->format('Y-m-d'), $day->setISODate($year, $week, 7)->format('Y-m-d')]);
		if ($first === null) {
			return 0;
		}
		$before = $this->store->row('SELECT * FROM `lunaris_economy_daily` WHERE `day` <= ? ORDER BY `day` DESC LIMIT 1', [(new \DateTimeImmutable($first['day'] . ' 12:00'))->modify('-7 days')->format('Y-m-d')]);
		$total = (int)$first['total'];
		if ($before !== null) {
			$diff = $total - (int)$before['total'];
			$change = Text::signed($diff) . ' gold' . ((int)$before['total'] > 0 ? sprintf(' (%+.1f%%)', $diff * 100 / (int)$before['total']) : '') . ' since ' . date('D j M', strtotime($before['day'] . ' 12:00'));
		} else {
			$change = 'No snapshot a week before to compare with.';
		}
		$alerts = $this->store->hasTable('lunaris_economy_alerts') ? (int)$this->store->value("SELECT COUNT(*) FROM `lunaris_economy_alerts` WHERE `status` = 'open'") : 0;
		$url = $this->config->link('admin/?p=economy');
		$taken = (int)$first['created_at'];
		$embed = [
			'title' => sprintf('Economy, week %d of %d', $week, $year),
			'description' => 'Snapshot of ' . date('D j M', strtotime($first['day'] . ' 12:00')) . ($taken > 0 ? ', taken <t:' . $taken . ':f>' : '') . ". It is not live: a GM can say /economy in game for a fresh one.",
			'color' => 0x2E86C1,
			'fields' => [
				['name' => 'Gold in the world', 'value' => Text::number($total) . ' gold'],
				['name' => 'Change in a week', 'value' => $change],
				['name' => 'Lunari on accounts', 'value' => Text::number((int)$first['coins'])],
				['name' => 'Open alerts', 'value' => $alerts > 0 ? $alerts . ': check them on the Economy page.' : 'None.'],
			],
			'footer' => ['text' => 'Weekly economy summary'],
		];
		if ($url !== null) {
			$embed['url'] = $url;
			$embed['fields'][] = ['name' => 'Details', 'value' => '[Admin > Economy](' . $url . ')'];
		}
		$this->send($hook, 'economy', [$ref], $this->base(false) + ['embeds' => [$embed]], "the economy summary of $ref");
		return 1;
	}

	/** Anti-bot flags at "review" (level 2+, open), once each; a flag that comes back after a review is posted again. */
	private function botFlags(Webhook $hook, int $budget): void
	{
		if (!$this->store->hasTable('lunaris_bot_flags')) {
			return;
		}
		$ref = static fn(array $f): string => 'bot:' . (int)$f['id'] . ':' . (int)$f['first_at'] . ':' . (int)$f['reviewed_at'];
		$this->firstRun('botflags', function () use ($ref): string {
			// (every open review flag, not only a window of them: the window below leaves out the skipped ones)
			$flags = $this->store->rows("SELECT `id`, `first_at`, `reviewed_at` FROM `lunaris_bot_flags` WHERE `status` = 'open' AND `level` >= 2");
			$this->store->skip('botflag', array_map($ref, $flags), $this->now, 'there at the first run (no backfill)');
			return count($flags) === 1 ? '1 open review flag already there is not posted (no backfill)' : count($flags) . ' open review flags already there are not posted (no backfill)';
		});
		// (LunarisOT, cloud T4-02: the flags already posted are left out, so 200 unreviewed ones don't hide the newer ones)
		[$done, $doneArgs] = $this->notDone("CONCAT('bot:', f.`id`, ':', f.`first_at`, ':', f.`reviewed_at`)");
		$flags = $this->store->rows("SELECT f.`id`, f.`kind`, f.`player_id`, f.`reason`, f.`first_at`, f.`reviewed_at`, p.`name`, p.`level`, p.`vocation`, " . self::HIDDEN . " AS `hidden`
			FROM `lunaris_bot_flags` f LEFT JOIN `players` p ON p.`id` = f.`player_id` LEFT JOIN `accounts` a ON a.`id` = p.`account_id`
			WHERE f.`status` = 'open' AND f.`level` >= 2" . $done . " ORDER BY f.`last_at`, f.`id` LIMIT 200", $doneArgs);
		$ledger = $this->store->ledger(array_map($ref, $flags));
		foreach ($flags as $f) {
			if (!$this->due($ledger[$ref($f)] ?? null, 'staff', $ref($f))) {
				continue;
			}
			if ((int)$f['hidden'] === 1 || ((int)$f['player_id'] > 0 && $f['name'] === null)) {
				$this->store->skip('botflag', [$ref($f)], $this->now, 'a staff, test or deleted character');
				continue;
			}
			if ($budget <= 0) {
				return;
			}
			$budget--;
			if ($this->halted($this->send($hook, 'botflag', [$ref($f)], $this->base(false) + ['embeds' => [$this->flagEmbed($f)]], 'anti-bot flag ' . $f['id']))) {
				return;
			}
		}
	}

	private function flagEmbed(array $f): array
	{
		if ((int)$f['player_id'] > 0) {
			$who = $this->character((string)$f['name']) . ' (level ' . (int)$f['level'] . ' ' . Text::vocation((int)$f['vocation']) . ')';
			$url = $this->config->link('admin/?p=antibot&player=' . (int)$f['player_id']);
		} else {
			// a flag about an IP: the address is only on the admin page
			$who = '**Several characters from one IP** (the address is on the Anti-Bot page)';
			$url = $this->config->link('admin/?p=antibot&kind=multiclient');
		}
		$lines = [$who, 'Kind: ' . (self::BOT_KINDS[(string)$f['kind']] ?? Text::safe((string)$f['kind'], 30)), 'Why: ' . Text::safe((string)$f['reason'], 255)];
		if ($url !== null) {
			$lines[] = '[Admin > Anti-Bot](' . $url . ')';
		}
		$embed = ['title' => 'Anti-bot: review needed', 'description' => implode("\n", $lines), 'color' => 0xE5534B, 'footer' => ['text' => 'A flag never bans anyone: a GM checks first.']];
		if ($url !== null) {
			$embed['url'] = $url;
		}
		return $embed;
	}
}
