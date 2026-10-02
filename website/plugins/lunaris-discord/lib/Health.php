<?php
/**
 * Notes about the bridge itself for the staff channel (#staff-reports): a webhook that stopped working, a pause after
 * many errors, a post Discord refused or one given up on. Kept in the state table until sent (at most 8, once per
 * subject); without a working staff webhook they are only in the log.
 */
declare(strict_types=1);

namespace LunarisDiscord;

if (!defined('LUNARIS_DISCORD')) {
	http_response_code(404);
	exit(1);
}

final class Health
{
	private const KEEP = 8;

	public function __construct(private readonly Store $store, private readonly Log $log)
	{
	}

	public function note(string $key, string $text): void
	{
		$queue = $this->pending();
		foreach ($queue as $note) {
			if ($note['key'] === $key) {
				return;
			}
		}
		$queue[] = ['key' => $key, 'text' => Text::cut(Text::clean($text), 400), 'at' => time()];
		$this->store->setJson('health', array_slice($queue, -self::KEEP));
	}

	/** @return list<array{key: string, text: string, at: int}> */
	public function pending(): array
	{
		$queue = $this->store->json('health');
		if (!is_array($queue)) {
			return [];
		}
		return array_values(array_filter($queue, static fn($n): bool => is_array($n) && isset($n['key'], $n['text'])));
	}

	public function done(string $key): void
	{
		$this->store->setJson('health', array_values(array_filter($this->pending(), static fn(array $n): bool => $n['key'] !== $key)));
	}

	public function clear(): void
	{
		if ($this->pending()) {
			$this->log->line('staff: no working staff webhook: ' . count($this->pending()) . ' bridge note(s) stay in this log only');
		}
		$this->store->del('health');
	}
}
